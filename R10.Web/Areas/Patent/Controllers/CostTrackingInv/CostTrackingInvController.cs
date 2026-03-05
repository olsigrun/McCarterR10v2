using System;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Patent;
using R10.Web.Helpers;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Core;
using R10.Web.Areas.Patent.ViewModels;
using R10.Core.Exceptions;
using AutoMapper.QueryableExtensions;
using R10.Core.Interfaces;
using Microsoft.EntityFrameworkCore;
using R10.Core.Helpers;
using R10.Core.Entities;
using R10.Web.Services;
using Newtonsoft.Json;
using R10.Core.Interfaces.Patent;
using R10.Core.Entities.Documents;
using R10.Core.Entities.Shared;
using R10.Web.Services.SharePoint;
using Microsoft.Extensions.Options;
using R10.Core.Entities.GeneralMatter;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using R10.Core.DTOs;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostTracking)]
    public class CostTrackingInvController : BaseController
    {
        protected readonly ICostTrackingService<PatCostTrackInv> _costTrackingService;
        private readonly IAuthorizationService _authService;
        private readonly IPatCostTrackingInvViewModelService _costTrackingViewModelService;
        private readonly IStringLocalizer<CostTrackingResource> _localizer;
        private readonly IReportService _reportService;
        //private readonly IParentEntityService<Attorney, TimeTracker> _attorneyTimeTrackerService;
        private readonly IInventionService _inventionService;
        private readonly IEntityService<PatCostType> _auxService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IDocumentService _docService;
        private readonly ISharePointViewModelService _sharePointViewModelService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;

        private readonly string _dataContainer = "costTrackingInvDetail";

        public CostTrackingInvController(
                ICostTrackingService<PatCostTrackInv> costTrackingService,
                IAuthorizationService authService,
                IPatCostTrackingInvViewModelService costTrackingViewModelService,
                IReportService reportService,
                IStringLocalizer<CostTrackingResource> localizer,
                //IParentEntityService<Attorney, TimeTracker> attorneyTimeTrackerService,
                IInventionService inventionService,
                IEntityService<PatCostType> auxService,
                ISystemSettings<PatSetting> settings,
                IDocumentService docService,
                ISharePointViewModelService sharePointViewModelService,
                ISharePointService sharePointService, IOptions<GraphSettings> graphSettings)
        {
            _costTrackingService = costTrackingService;
            _authService = authService;
            _costTrackingViewModelService = costTrackingViewModelService;
            _localizer = localizer;
            _reportService = reportService;
            //_attorneyTimeTrackerService = attorneyTimeTrackerService;
            _inventionService = inventionService;
            _auxService = auxService;
            _settings = settings;
            _docService = docService;
            _sharePointViewModelService = sharePointViewModelService;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
        }

        protected IQueryable<PatCostTrackInv> CostTrackings => _costTrackingService.QueryableList;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "costTrackingInvSearch",
                Title = _localizer["Invention Cost Tracking Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CostTrackingModify)).Succeeded,
                HasSavedCriteria = true
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpGet()]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "costTrackingInvSearchResults",
                Title = _localizer["Invention Cost Tracking Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CostTrackingModify)).Succeeded,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var costTrackings = _costTrackingViewModelService.AddCriteria(mainSearchFilters, CostTrackings);
                var result = await _costTrackingViewModelService.CreateViewModelForGrid(request, costTrackings);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpGet()]
        public IActionResult Copy(int id)
        {
            var viewModel = new CostTrackingCopyViewModel
            {
                CostTrackId = id,
                CopyRemarks = true,
                CopyDocuments = true
            };
            return PartialView("_Copy", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EditCopied([FromBody] CostTrackingCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var actionDue = _costTrackingService.GetByIdAsync(copy.CostTrackId); //validate source permission
            if (actionDue == null)
                return BadRequest();

            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");
        }

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                Guard.Against.NoRecordPermission(!Request.IsAjax());
                return RedirectToAction("Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Invention Cost Tracking Detail"].ToString(),
                RecordId = id,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail
            };

            if (Request.IsAjax())
            {
                if (!singleRecord && !fromSearch)
                    model.Page = PageType.DetailContent;

                return PartialView("Index", model);
            }

            return View("Index", model);
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Invention Cost Tracking Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PatCostTrackingPrintViewModel patCostTrackingPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patCostTrackingPrintModel, ReportType.PatCostTrackingInvPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostTrackingModify)]
        public async Task<IActionResult> Add(bool fromSearch = false, int parentId = 0)
        {
            var page = await PrepareAddScreen(parentId);
            if (page.Detail == null)
                return RedirectToAction("Index");

            if (TempData["CopyOptions"] != null)
            {
                await ExtractCopyParams(page);
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,    //container name
                Title = _localizer["New Invention Cost Tracking"].ToString(),
                RecordId = detail.CostTrackInvId,
                //SingleRecord = singleRecord || !Request.IsAjax(),
                //ActiveTab = tab,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);

        }


        public async Task<IActionResult> Email(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var cost = await _costTrackingService.QueryableList.Include(ct => ct.Invention).FirstOrDefaultAsync(ct => ct.CostTrackInvId == id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, cost.Invention.RespOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "P", screenCode = "CostInv-QEmail", parentScreenName = ScreenName.PatCostTrackingInv, 
            //    parentKey = "CostTrackInvId", parentId = id, parentTable = "PC", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, 
            //    autoAttachImages = autoAttachImages, roleLink = $"PI,{cost.Invention.InvId}" });

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "CostInv-QEmail",
                ParentScreenName = ScreenName.PatCostTrackingInv,
                ParentKey = "CostTrackInvId",
                ParentId = id,
                ParentTable = "PC",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"PI,{cost.Invention.InvId}",
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Cost,
                SharePointRecKey = cost.CaseNumber + "-" + cost.CostType + "-" + cost.InvoiceNumber + "-" + ((DateTime?)cost.InvoiceDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
        }

        //standardize method signature to simplify ajax call
        [Authorize(Policy = PatentAuthorizationPolicy.CostTrackingDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            //TimeTracker tt = _attorneyTimeTrackerService.ChildService.QueryableList.FirstOrDefault(t => t.AppId != null && t.CostTrackId == id);
            //if (tt != null)
            //{
            //    tt.CostTrackId = null;
            //    tt.Exported = false;
            //    await _attorneyTimeTrackerService.ChildService.Update(tt);
            //}

            await _costTrackingService.Delete(new PatCostTrackInv { CostTrackInvId = id, tStamp = System.Convert.FromBase64String(tStamp) });
            return Ok();
        }


        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CostTrackingModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatCostTrackingInvDetailViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                var costTracking = _costTrackingViewModelService.ConvertViewModelToCostTracking(viewModel);
                UpdateEntityStamps(costTracking, costTracking.CostTrackInvId);

                var settings = await _settings.GetSetting();

                if (costTracking.CostTrackInvId > 0) {
                    var syncToSharePoint = false;
                    var oldCostTracking = new PatCostTrackInv();
                    if (settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                    {
                        oldCostTracking = await _costTrackingService.GetByIdAsync(costTracking.CostTrackInvId);
                        if (oldCostTracking.CaseNumber.ToLower() != costTracking.CaseNumber.ToLower() ||
                         oldCostTracking.CostType.ToLower() != costTracking.CostType.ToLower() || oldCostTracking.InvoiceNumber.ToLower() != costTracking.InvoiceNumber.ToLower() ||
                         oldCostTracking.InvoiceDate != costTracking.InvoiceDate)
                        {
                            syncToSharePoint = true;
                        }
                    }
                    await _costTrackingService.Update(costTracking);

                    if (syncToSharePoint)
                    {
                        var oldRecordKey = SharePointViewModelService.BuildInventionCostTrackingRecKey(oldCostTracking.CaseNumber, oldCostTracking.CostType, oldCostTracking.InvoiceNumber, oldCostTracking.InvoiceDate);
                        var newRecordKey = SharePointViewModelService.BuildInventionCostTrackingRecKey(costTracking.CaseNumber,  costTracking.CostType, costTracking.InvoiceNumber, costTracking.InvoiceDate);
                        await _sharePointViewModelService.RenameRecordKey(SharePointDocLibrary.Patent, SharePointDocLibraryFolder.InventionCostTracking, oldRecordKey, newRecordKey);
                    }
                }
                else
                {
                    var copySharePointFiles = false;
                    var copySourceId = 0;

                    if (!string.IsNullOrEmpty(viewModel.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<CostTrackingCopyViewModel>(viewModel.CopyOptions);
                        if (copyOptions.CopyDocuments)
                        {
                            copySharePointFiles = settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User);
                            copySourceId = copyOptions.CostTrackId;

                            if (!settings.IsSharePointIntegrationOn) {
                                var documents = await _docService.DocFolders.Where(f => f.SystemType == SystemTypeCode.Patent && f.DataKey == "CostTrackInvId" && f.DataKeyValue == copyOptions.CostTrackId).Include(f => f.DocDocuments).ToListAsync();
                                if (documents.Count > 0)
                                {
                                    costTracking.DocFolders = new List<DocFolder>();
                                    costTracking.DocFolders.AddRange(documents);
                                }
                            }
                            
                        }
                    }
                    await _costTrackingService.Add(costTracking);

                    //only when add is a success
                    if (copySharePointFiles)
                    {
                        var sourceRecord = await _costTrackingService.GetByIdAsync(copySourceId);
                        var sourceRecKey = SharePointViewModelService.BuildInventionCostTrackingRecKey(sourceRecord.CaseNumber, sourceRecord.CostType, sourceRecord.InvoiceNumber, sourceRecord.InvoiceDate);
                        
                        var graphClient = _sharePointService.GetGraphClient();
                        var sourceList = new List<SharePointGraphDriveItemViewModel>();

                        //make sure that source is in the doc tables
                        if (settings.IsSharePointIntegrationByMetadataOn)
                        {
                            sourceList = await graphClient.GetSiteDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.InventionCostTracking, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                        }
                        else
                        {
                            sourceList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.InventionCostTracking, sourceRecKey));
                        }
                        if (sourceList.Any())
                        {
                            var sourceSyncs = new List<SharePointSyncDTO>();
                            foreach (var item in sourceList)
                            {
                                var sync = new SharePointSyncDTO
                                {
                                    Id = item.DriveItem.Id,
                                    Name = item.DriveItem.Name,
                                    ParentId = sourceRecord.CostTrackInvId.ToString(),
                                    DocLibrary = SharePointDocLibrary.Patent,
                                    DocLibraryFolder = SharePointDocLibraryFolder.InventionCostTracking,
                                    IsImage = item.DriveItem.Image != null,
                                    Author = item.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                                };
                                _sharePointViewModelService.GetListItemValues(sync, item.DriveItem.ListItem);
                                sourceSyncs.Add(sync);
                            }
                            await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), sourceSyncs);

                            if (settings.IsSharePointIntegrationByMetadataOn)
                            {
                                var dtnRecKey = SharePointViewModelService.BuildInventionCostTrackingRecKey(costTracking.CaseNumber, costTracking.CostType, costTracking.InvoiceNumber, costTracking.InvoiceDate);
                                var docs = await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.InventionCostTracking, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field), dtnRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                                if (docs.Any())
                                {
                                    docs.Each(d => { d.DataKey = DataKey.CostTracking; d.ParentId = sourceRecord.CostTrackInvId; d.RecordId = costTracking.CostTrackInvId; });
                                    await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetEmail(), docs);
                                };
                            }
                            else
                            {
                                var dtnParentKey = sourceRecord.CaseNumber.ToLower() == costTracking.CaseNumber.ToLower() ? "" : costTracking.CaseNumber;
                                var dtnRecKey = SharePointViewModelService.BuildFieldsRecKey(costTracking.CostType, costTracking.InvoiceNumber, costTracking.InvoiceDate.FormatToDisplay());
                                await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.InventionCostTracking, sourceRecKey, dtnRecKey, dtnParentKey);
                                var dtnList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.InventionCostTracking, SharePointViewModelService.BuildInventionCostTrackingRecKey(costTracking.CaseNumber, costTracking.CostType, costTracking.InvoiceNumber, costTracking.InvoiceDate)));
                                var dtnSyncs = new List<SharePointSyncDTO>();
                                foreach (var item in dtnList)
                                {
                                    var sync = new SharePointSyncDTO
                                    {
                                        Id = item.DriveItem.Id,
                                        Name = item.DriveItem.Name,
                                        ParentId = costTracking.CostTrackInvId.ToString(),
                                        DocLibrary = SharePointDocLibrary.Patent,
                                        DocLibraryFolder = SharePointDocLibraryFolder.InventionCostTracking,
                                        IsImage = item.DriveItem.Image != null,
                                        Author = item.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                                    };
                                    _sharePointViewModelService.GetListItemValues(sync, item.DriveItem.ListItem);
                                    dtnSyncs.Add(sync);
                                }
                                await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), dtnSyncs);
                            }
                        }
                    }
                }

                
                //if (settings.IsWorkflowOn && viewModel.CostTrackInvId == 0)
                //{
                //    var existingRecord = await _costTrackingService.QueryableList.Where(c => c.CostTrackId == costTracking.CostTrackId).Include(a => a.CountryApplication).ThenInclude(c => c.Invention).FirstOrDefaultAsync();
                //    var workFlows = new List<WorkflowViewModel>();
                //    var workflowActions = (await _applicationService.CheckWorkflowAction(PatWorkflowTriggerType.NewCostRecord))
                //                                  .Where(w => string.IsNullOrEmpty(w.Workflow.ClientFilter) || (w.Workflow.ClientFilter != null && w.Workflow.ClientFilter.Contains("|" + existingRecord.CountryApplication.Invention.ClientID.ToString() + "|"))).ToList();

                //    if (workflowActions.Any())
                //    {
                //        //client specific will override the base
                //        foreach (var item in workflowActions.Where(wf => !string.IsNullOrEmpty(wf.Workflow.ClientFilter)).ToList())
                //        {
                //            workflowActions.RemoveAll(bf => string.IsNullOrEmpty(bf.Workflow.ClientFilter) && bf.ActionTypeId == item.ActionTypeId);
                //        }

                //        var costType = await _auxService.QueryableList.Where(c => c.CostType == viewModel.CostType).FirstOrDefaultAsync();
                //        if (costType != null) {
                //            workflowActions = workflowActions.Where(a => costType.CostTypeID == a.Workflow.TriggerValueId || a.Workflow.TriggerValueId == 0).ToList();

                //            var emailUrl = Url.Action("Email", "CostTracking");
                //            foreach (var item in workflowActions)
                //            {
                //                workFlows.Add(new WorkflowViewModel
                //                {
                //                    ActionTypeId = item.ActionTypeId,
                //                    ActionValueId = item.ActionValueId,
                //                    Preview = item.Preview,
                //                    AutoAttachImages = item.IncludeAttachments
                //                });
                //            }

                //            var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.CreateAction).Distinct().ToList();
                //            foreach (var item in createActionWorkflows)
                //            {
                //                await _applicationService.GenerateWorkflowAction(existingRecord.CountryApplication.AppId, item.ActionValueId, DateTime.Now);
                //            }

                //            var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.CloseAction).Distinct().ToList();
                //            foreach (var item in closeActionWorkflows)
                //            {
                //                await _applicationService.CloseWorkflowAction(existingRecord.CountryApplication.AppId, item.ActionValueId);
                //            }

                //            var emailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.SendEmail).ToList();
                //            if (emailWorkflows.Any())
                //            {
                //                var wfs = emailWorkflows.Select(wf => new WorkflowEmailViewModel
                //                {
                //                    isAutoEmail = !wf.Preview,
                //                    qeSetupId = wf.ActionValueId,
                //                    autoAttachImages = wf.AutoAttachImages,
                //                    id = costTracking.CostTrackId,
                //                    fileNames = new string[] { },
                //                    emailUrl = emailUrl
                //                }).ToList();
                //                return Json(new { id = costTracking.CostTrackId, sendEmail = true, emailUrl, emailWorkflows = wfs });
                //            }
                //        }
                //    }
                //}

                return Json(costTracking.CostTrackInvId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.RemarksOnlyModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] PatCostTrackInv costTracking)
        {
            UpdateEntityStamps(costTracking, costTracking.CostTrackInvId);
            await _costTrackingService.UpdateRemarks(costTracking);
            return Json(costTracking.CostTrackInvId);
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var costTracking = await _costTrackingService.GetByIdAsync(id);
            if (costTracking == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = costTracking.CreatedBy, dateCreated = costTracking.DateCreated, updatedBy = costTracking.UpdatedBy, lastUpdate = costTracking.LastUpdate, tStamp = costTracking.tStamp });
        }

        public async Task<IActionResult> UpdateRecordStamps(int id)
        {
            var costTracking = await _costTrackingService.GetByIdAsync(id);
            if (costTracking != null)
            {
                costTracking.UpdatedBy = User.GetUserName();
                costTracking.LastUpdate = DateTime.Now;
                await _costTrackingService.Update(costTracking);
            }

            return Ok();
        }

        private async Task<DetailPageViewModel<PatCostTrackingInvDetailViewModel>> PrepareAddScreen(int parentId)
        {
            var viewModel = new DetailPageViewModel<PatCostTrackingInvDetailViewModel>();

            viewModel.Detail = await _costTrackingViewModelService.CreateViewModelForDetailScreen(0);
            if (parentId > 0)
            {
                var detail = await _costTrackingViewModelService.InvInfo.Where(ca => ca.InvId == parentId).ProjectTo<PatCostTrackingInvDetailViewModel>().SingleOrDefaultAsync();
                if (detail != null)
                {
                    viewModel.Detail = detail;
                }
            }

            viewModel.AddPatentCostTrackingSecurityPolicies(false);
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        private async Task<DetailPageViewModel<PatCostTrackingInvDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatCostTrackingInvDetailViewModel>();
            viewModel.Detail = await _costTrackingViewModelService.CreateViewModelForDetailScreen(id);

            if (viewModel.Detail != null)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
                viewModel.AddPatentCostTrackingSecurityPolicies(hasRespOfficeFilter);
                if (hasRespOfficeFilter)
                {
                    await viewModel.ApplyDetailPagePermission(User, viewModel.Detail.RespOffice, _authService);
                }
                else
                {
                    await viewModel.ApplyDetailPagePermission(User, _authService);
                }

                viewModel.CanGenerateLetter = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessLetters)).Succeeded;

                this.AddDefaultNavigationUrls(viewModel);
                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{id}";
                viewModel.LetterScreenUrl = $"{viewModel.LetterScreenUrl}/{id}";
                viewModel.Container = _dataContainer;

                //search screen and delete confirmation urls
                viewModel.SearchScreenUrl = Url.Action("Index");
                viewModel.DeleteConfirmationUrl = Url.DeleteConfirmWithCodeLink();
            }
            return viewModel;
        }

        public async Task<IActionResult> Letter(int id)
        {
            var cost = await _costTrackingService.GetByIdAsync(id); //make sure that user has permission to this record
            var recordInfo = $"{cost.CaseNumber} - {cost.InvoiceNumber} {cost.InvoiceDate.ToString("dd-MMM-yyyy")}";
            return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "P", screenCode = "CostInv-Letter", recordInfo = recordInfo, recordKey = "CostTrackInvId", recordId = id });
        }


        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> CaseNumberSearchValueMapper(string value)
        {
            var result = await _costTrackingViewModelService.CaseNumberSearchValueMapper(CostTrackings, value);
            return Json(result);
        }

        public async Task<IActionResult> GetInvInfo(string caseNumber)
        {
            var apps = await _costTrackingViewModelService.GetInvInfoList(caseNumber);
            return Json(apps);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var list = await QueryHelper.BuildQueryableStringPicklist(CostTrackings, property, text, filterType, requiredRelation).ToListAsync();
            var result = list.Select(d => new Dictionary<string, string> { { property, d } });
            return Json(result);
        }

        public async Task<IActionResult> GetAgentList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(CostTrackings.Select(s => new AgentListViewModel { AgentCode = s.Agent.AgentCode, AgentName = s.Agent.AgentName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAgentNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(CostTrackings.Select(s => new AgentListViewModel { AgentName = s.Agent.AgentName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetBillingAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(CostTrackings.Select(s => new AttorneyListViewModel { AttorneyCode = s.BillingAttorney.AttorneyCode, AttorneyName = s.BillingAttorney.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetBillingAttorneyNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(CostTrackings.Select(s => new AttorneyListViewModel { AttorneyName = s.BillingAttorney.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(CostTrackings.Select(s => new ClientListViewModel { ClientCode = s.Invention.Client.ClientCode, ClientName = s.Invention.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetClientNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(CostTrackings.Select(s => new ClientListViewModel { ClientName = s.Invention.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }


        //grid from invention
        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = (await _costTrackingService.QueryableList.Where(ct => ct.InvId == parentId).ToListAsync()).ToDataSourceResult(request);
            return Json(result);
        }

        //zoom from invention
        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id, int parentId)
        {
            if (id > 0)
            {
                var cost = await _costTrackingService.GetByIdAsync(id);
                if (cost == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = cost.CostTrackInvId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true, parentId = parentId });
        }

        private async Task ExtractCopyParams(DetailPageViewModel<PatCostTrackingInvDetailViewModel> page)
        {
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<CostTrackingCopyViewModel>(copyOptionsString);
            if (copyOptions != null)
            {
                var source = await _costTrackingService.QueryableList.Where(a => a.CostTrackInvId == copyOptions.CostTrackId).ProjectTo<PatCostTrackingInvDetailViewModel>().FirstOrDefaultAsync();
                page.Detail = source;

                page.Detail.CostTrackInvId = 0;
                page.Detail.Remarks = copyOptions.CopyRemarks ? source.Remarks : "";
            }
        }
    }
}