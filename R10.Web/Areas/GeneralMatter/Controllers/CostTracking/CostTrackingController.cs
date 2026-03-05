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
using R10.Web.Helpers;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Core;
using R10.Core.Exceptions;
using AutoMapper.QueryableExtensions;
using R10.Core.Interfaces;
using R10.Core.Entities.GeneralMatter;
using R10.Web.Areas.GeneralMatter.ViewModels;
using Microsoft.EntityFrameworkCore;
using R10.Core.Helpers;
using R10.Core.Entities;
using R10.Web.Services;
using Newtonsoft.Json;
using R10.Core.Entities.Documents;
using R10.Core.Entities.Shared;
using Microsoft.AspNetCore.Identity;
using R10.Core.Identity;
using R10.Web.Services.SharePoint;
using Microsoft.Extensions.Options;
using R10.Core.Entities.Patent;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using R10.Core.DTOs;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessCostTracking)]
    public class CostTrackingController : BaseController
    {
        private readonly UserManager<CPiUser> _userManager;
        protected readonly ICostTrackingService<GMCostTrack> _costTrackingService;
        private readonly IAuthorizationService _authService;
        private readonly IGMCostTrackingViewModelService _costTrackingViewModelService;
        private readonly IStringLocalizer<CostTrackingResource> _localizer;
        private readonly IReportService _reportService;
        private readonly IParentEntityService<Attorney, TimeTracker> _attorneyTimeTrackerService;
        private readonly IGMMatterService _gmMatterService;
        private readonly ISystemSettings<GMSetting> _settings;
        private readonly IEntityService<GMCostType> _auxService;
        private readonly IDocumentService _docService;
        private readonly IWorkflowViewModelService _workflowViewModelService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly ISharePointViewModelService _sharePointViewModelService;

        private readonly string _dataContainer = "costTrackingDetail";

        public CostTrackingController(
                UserManager<CPiUser> userManager,
                ICostTrackingService<GMCostTrack> costTrackingService,
                IAuthorizationService authService, 
                IGMCostTrackingViewModelService costTrackingViewModelService,
                IReportService reportService,
                IStringLocalizer<CostTrackingResource> localizer,
                IParentEntityService<Attorney, TimeTracker> attorneyTimeTrackerService,
                IGMMatterService gmMatterService,
                ISystemSettings<GMSetting> settings,
                IEntityService<GMCostType> auxService,
                IDocumentService docService,
                IWorkflowViewModelService workflowViewModelService,
                ISharePointService sharePointService, IOptions<GraphSettings> graphSettings, ISharePointViewModelService sharePointViewModelService)
        {
            _userManager = userManager;
            _costTrackingService = costTrackingService;
            _authService = authService;
            _costTrackingViewModelService = costTrackingViewModelService;
            _localizer = localizer;
            _reportService = reportService;
            _attorneyTimeTrackerService = attorneyTimeTrackerService;
            _gmMatterService = gmMatterService;
            _settings = settings;
            _auxService = auxService;
            _docService = docService;
            _workflowViewModelService = workflowViewModelService;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
            _sharePointViewModelService = sharePointViewModelService;
        }

        protected IQueryable<GMCostTrack> CostTrackings => _costTrackingService.QueryableList;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "costTrackingSearch",
                Title = _localizer["Cost Tracking Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.CostTrackingModify)).Succeeded,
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
                PageId = "costTrackingSearchResults",
                Title = _localizer["Cost Tracking Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.CostTrackingModify)).Succeeded,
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
            var page = await PrepareEditScreen(this.CostTrackings, id);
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
                Title = _localizer["Cost Tracking Detail"].ToString(),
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
            ViewBag.DownloadName = "Cost Tracking Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] GMCostTrackingPrintViewModel gMCostTrackingPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(gMCostTrackingPrintModel, ReportType.GMCostTrackingPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.CostTrackingModify)]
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
                Title = _localizer["New Cost Tracking"].ToString(),
                RecordId = detail.CostTrackId,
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
            var cost = await _costTrackingViewModelService.CreateViewModelForDetailScreen(id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, cost.RespOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.GeneralMatter,
                ScreenCode = "Cost-QEmail",
                ParentScreenName = ScreenName.GmCostTracking,
                ParentKey = "CostTrackId",
                ParentId = id,
                ParentTable = "GM",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"GM,{cost.MatId}",
                SharePointDocLibrary = SharePointDocLibrary.GeneralMatter,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Cost,
                SharePointRecKey = cost.CaseNumber + (string.IsNullOrEmpty(cost.SubCase) ? "" : "~" + cost.SubCase) + "~" + cost.CostType + "~" + cost.InvoiceNumber + "~" + ((DateTime?)cost.InvoiceDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "G", screenCode = "Cost-QEmail", parentScreenName = ScreenName.GmCostTracking, parentKey = "CostTrackId", parentId = id, parentTable = "GM", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"GM,{cost.MatId}" });
        }

        //standardize method signature to simplify ajax call
        [Authorize(Policy = GeneralMatterAuthorizationPolicy.CostTrackingDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            TimeTracker tt = _attorneyTimeTrackerService.ChildService.QueryableList.FirstOrDefault(t => t.MatId != null && t.CostTrackId == id);
            if (tt != null)
            {
                tt.CostTrackId = null;
                tt.Exported = false;
                await _attorneyTimeTrackerService.ChildService.Update(tt);
            }

            await _costTrackingService.Delete(new GMCostTrack { CostTrackId = id, tStamp = System.Convert.FromBase64String(tStamp) });
            return Ok();
        }


        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.CostTrackingModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] GMCostTrackingDetailViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                var costTracking = _costTrackingViewModelService.ConvertViewModelToCostTracking(viewModel);
                UpdateEntityStamps(costTracking, costTracking.CostTrackId);

                var settings = await _settings.GetSetting();

                if (costTracking.CostTrackId > 0) {
                    var syncToSharePoint = false;
                    var oldCostTracking = new GMCostTrack();
                    if (settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                    {
                        oldCostTracking = await _costTrackingService.GetByIdAsync(costTracking.CostTrackId);
                        if (oldCostTracking.CaseNumber.ToLower() != costTracking.CaseNumber.ToLower() || (oldCostTracking.SubCase ?? "").ToLower() != (costTracking.SubCase ?? "").ToLower() ||
                         oldCostTracking.CostType.ToLower() != costTracking.CostType.ToLower() || oldCostTracking.InvoiceNumber.ToLower() != costTracking.InvoiceNumber.ToLower() ||
                         oldCostTracking.InvoiceDate != costTracking.InvoiceDate)
                        {
                            syncToSharePoint = true;
                        }
                    }
                    await _costTrackingService.Update(costTracking);

                    if (syncToSharePoint)
                    {
                        var oldRecordKey = SharePointViewModelService.BuildGMCostTrackingRecKey(oldCostTracking.CaseNumber, oldCostTracking.SubCase, oldCostTracking.CostType, oldCostTracking.InvoiceNumber, oldCostTracking.InvoiceDate);
                        var newRecordKey = SharePointViewModelService.BuildGMCostTrackingRecKey(costTracking.CaseNumber, costTracking.SubCase, costTracking.CostType, costTracking.InvoiceNumber, costTracking.InvoiceDate);
                        await _sharePointViewModelService.RenameRecordKey(SharePointDocLibrary.GeneralMatter, SharePointDocLibraryFolder.Cost, oldRecordKey, newRecordKey);
                    }
                }
                else {
                    var copySharePointFiles = false;
                    var copySourceId = 0;
                    if (!string.IsNullOrEmpty(viewModel.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<CostTrackingCopyViewModel>(viewModel.CopyOptions);
                        if (copyOptions.CopyDocuments)
                        {
                            copySharePointFiles = settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User);
                            copySourceId = copyOptions.CostTrackId;

                            if (!settings.IsSharePointIntegrationOn)
                            {
                                var documents = await _docService.DocFolders.Where(f => f.SystemType == SystemTypeCode.GeneralMatter && f.DataKey == "CostTrackId" && f.DataKeyValue == copyOptions.CostTrackId).Include(f => f.DocDocuments).ToListAsync();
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
                        var sourceRecKey = SharePointViewModelService.BuildGMCostTrackingRecKey(sourceRecord.CaseNumber, sourceRecord.SubCase, sourceRecord.CostType, sourceRecord.InvoiceNumber, sourceRecord.InvoiceDate);

                        var dtnRecKey = SharePointViewModelService.BuildGMCostTrackingRecKey(costTracking.CaseNumber, costTracking.SubCase, costTracking.CostType, costTracking.InvoiceNumber, costTracking.InvoiceDate);
                        var graphClient = _sharePointService.GetGraphClient();

                        var sourceList = new List<SharePointGraphDriveItemViewModel>();

                        //make sure that source is in the doc tables
                        if (settings.IsSharePointIntegrationByMetadataOn)
                        {
                            sourceList = await graphClient.GetSiteDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointDocLibraryFolder.Cost, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                        }
                        else
                        {
                            sourceList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Cost, sourceRecKey));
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
                                    ParentId = sourceRecord.CostTrackId.ToString(),
                                    DocLibrary = SharePointDocLibrary.GeneralMatter,
                                    DocLibraryFolder = SharePointDocLibraryFolder.Cost,
                                    IsImage = item.DriveItem.Image != null,
                                    Author = item.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                                };
                                _sharePointViewModelService.GetListItemValues(sync, item.DriveItem.ListItem);
                                sourceSyncs.Add(sync);
                            }
                            await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), sourceSyncs);

                            if (settings.IsSharePointIntegrationByMetadataOn)
                            {
                                var docs = await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointDocLibraryFolder.Cost, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field), dtnRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                                if (docs.Any())
                                {
                                    docs.Each(d => { d.DataKey = DataKey.CostTracking; d.ParentId = sourceRecord.CostTrackId; d.RecordId = costTracking.CostTrackId; });
                                    await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetEmail(), docs);
                                };
                            }
                            else
                            {
                                var dtnParentKey = sourceRecord.CaseNumber.ToLower() == costTracking.CaseNumber.ToLower() ? "" : costTracking.CaseNumber;
                                await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointDocLibraryFolder.Cost, sourceRecKey, dtnRecKey, dtnParentKey);
                                var dtnList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Cost, SharePointViewModelService.BuildGMCostTrackingRecKey(costTracking.CaseNumber, costTracking.SubCase, costTracking.CostType, costTracking.InvoiceNumber, costTracking.InvoiceDate)));
                                var dtnSyncs = new List<SharePointSyncDTO>();
                                foreach (var item in dtnList)
                                {
                                    var sync = new SharePointSyncDTO
                                    {
                                        Id = item.DriveItem.Id,
                                        Name = item.DriveItem.Name,
                                        ParentId = costTracking.CostTrackId.ToString(),
                                        DocLibrary = SharePointDocLibrary.GeneralMatter,
                                        DocLibraryFolder = SharePointDocLibraryFolder.Cost,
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
                
                if (settings.IsWorkflowOn && viewModel.CostTrackId == 0)
                {
                    var existingRecord = await _costTrackingService.QueryableList.Where(c => c.CostTrackId == costTracking.CostTrackId).Include(c => c.GMMatter).FirstOrDefaultAsync();
                    var workFlows = new List<WorkflowViewModel>();
                    var workflowActions = await _workflowViewModelService.GetGMCostTrackingWorkflowActions(existingRecord, GMWorkflowTriggerType.NewCostRecord, false);

                    if (workflowActions.Any())
                    {
                        var costType = await _auxService.QueryableList.Where(c => c.CostType == viewModel.CostType).FirstOrDefaultAsync();
                        if (costType != null)
                        {
                            workflowActions = workflowActions.Where(a => costType.CostTypeID == a.Workflow.TriggerValueId || a.Workflow.TriggerValueId == 0).ToList();
                            workflowActions = _workflowViewModelService.ClearGMBaseWorkflowActions(workflowActions);

                            var emailUrl = Url.Action("Email", "CostTracking");
                            foreach (var item in workflowActions)
                            {
                                workFlows.Add(new WorkflowViewModel
                                {
                                    ActionTypeId = item.ActionTypeId,
                                    ActionValueId = item.ActionValueId,
                                    Preview = item.Preview,
                                    AutoAttachImages = item.IncludeAttachments
                                });
                            }

                            var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CreateAction).Distinct().ToList();
                            foreach (var item in createActionWorkflows)
                            {
                                await _gmMatterService.GenerateWorkflowAction(existingRecord.GMMatter.MatId, item.ActionValueId);
                            }

                            var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CloseAction).Distinct().ToList();
                            foreach (var item in closeActionWorkflows)
                            {
                                await _gmMatterService.CloseWorkflowAction(existingRecord.GMMatter.MatId, item.ActionValueId);
                            }

                            var emailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.SendEmail).ToList();
                            if (emailWorkflows.Any())
                            {
                                var wfs = emailWorkflows.Select(wf => new WorkflowEmailViewModel
                                {
                                    isAutoEmail = !wf.Preview,
                                    qeSetupId = wf.ActionValueId,
                                    autoAttachImages = wf.AutoAttachImages,
                                    id = costTracking.CostTrackId,
                                    fileNames = new string[] { },
                                    emailUrl = emailUrl
                                }).ToList();
                                return Json(new { id = costTracking.CostTrackId, sendEmail = true, emailUrl, emailWorkflows = wfs });
                            }
                        }
                    }
                }
                return Json(costTracking.CostTrackId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.RemarksOnlyModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] GMCostTrack costTracking)
        {
            UpdateEntityStamps(costTracking, costTracking.CostTrackId);
            await _costTrackingService.UpdateRemarks(costTracking);
            return Json(costTracking.CostTrackId);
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

        private async Task<DetailPageViewModel<GMCostTrackingDetailViewModel>> PrepareAddScreen(int parentId)
        {
            var viewModel = new DetailPageViewModel<GMCostTrackingDetailViewModel>();

            viewModel.Detail = await _costTrackingViewModelService.CreateViewModelForDetailScreen(0);
            if (parentId > 0)
            {
                var detail = await _costTrackingViewModelService.MatterInfo.Where(gm => gm.MatId == parentId).ProjectTo<GMCostTrackingDetailViewModel>().SingleOrDefaultAsync();
                if (detail != null)
                {
                    viewModel.Detail = detail;
                }
            }
            viewModel.AddGeneralMatterCostTrackingSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        private async Task<DetailPageViewModel<GMCostTrackingDetailViewModel>> PrepareEditScreen(IQueryable<GMCostTrack> costTracks, int id)
        {
            var viewModel = new DetailPageViewModel<GMCostTrackingDetailViewModel>();
            viewModel.Detail = await _costTrackingViewModelService.CreateViewModelForDetailScreen(id);

            if (viewModel.Detail != null)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.GeneralMatter);
                viewModel.AddGeneralMatterCostTrackingSecurityPolicies(hasRespOfficeFilter);
                if (hasRespOfficeFilter)
                {
                    await viewModel.ApplyDetailPagePermission(User, viewModel.Detail.RespOffice, _authService);
                }
                else
                {
                    await viewModel.ApplyDetailPagePermission(User, _authService);
                }

                viewModel.CanGenerateLetter = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.CanAccessLetters)).Succeeded;
                this.AddDefaultNavigationUrls(viewModel);
                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{id}";
                viewModel.LetterScreenUrl = $"{viewModel.LetterScreenUrl}/{id}";
                viewModel.Container = _dataContainer;

                //search screen and delete confirmation urls
                viewModel.SearchScreenUrl = Url.Action("Index");
                viewModel.DeleteConfirmationUrl = Url.DeleteConfirmWithCodeLink();

                if (viewModel.Detail.BillingUserPkId != null && viewModel.Detail.BillingUserPkId != 0)
                {
                    var user = _userManager.Users.FirstOrDefault(c => c.PkId == viewModel.Detail.BillingUserPkId);
                    if (user != null)
                    {
                        viewModel.Detail.BillingUserName = user.FullName;
                    }
                }
            }
            return viewModel;
        }

        public async Task<IActionResult> Letter(int id)
        {
            var cost = await _costTrackingService.GetByIdAsync(id); //make sure that user has permission to this record
            var recordInfo = $"{cost.CaseNumber} {cost.SubCase} - {cost.InvoiceNumber} {cost.InvoiceDate.ToString("dd-MMM-yyyy")}";
            return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "G", screenCode = "Cost-Letter", recordInfo = recordInfo, recordKey = "CostTrackId", recordId = id });
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> CaseNumberSearchValueMapper(string value)
        {
            var result = await _costTrackingViewModelService.CaseNumberSearchValueMapper(CostTrackings, value);
            return Json(result);
        }

        public async Task<IActionResult> GetMatterInfo(string caseNumber, string subCase)
        {
            if (string.IsNullOrEmpty(subCase))
                subCase = "";

            var matters = await _costTrackingViewModelService.GetMatterInfoList(caseNumber, subCase);
            return Json(matters);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(CostTrackings, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetMatterTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(CostTrackings.Select(ct => new { MatterType = ct.GMMatter.MatterType }), request, property, text, filterType, requiredRelation, false);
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
            return await GetPicklistData(CostTrackings.Select(s => new ClientListViewModel { ClientCode = s.GMMatter.Client.ClientCode, ClientName = s.GMMatter.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetClientNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(CostTrackings.Select(s => new ClientListViewModel { ClientName = s.GMMatter.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetMatterSubCaseList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", string caseNumber = "")
        {
            return await GetPicklistData(_costTrackingViewModelService.MatterInfo.Where(ca => ca.CaseNumber == caseNumber), request, property, text, filterType, requiredRelation, true);
        }

        //grid from general matters
        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = (await _costTrackingService.QueryableList.Where(ct => ct.MatId == parentId).ToListAsync()).ToDataSourceResult(request);
            return Json(result);
        }

        //zoom from general matters
        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id, int parentId)
        {
            if (id > 0)
            {
                var cost = await _costTrackingService.GetByIdAsync(id);
                if (cost == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = cost.CostTrackId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true, parentId = parentId });
        }

        private async Task ExtractCopyParams(DetailPageViewModel<GMCostTrackingDetailViewModel> page)
        {
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<CostTrackingCopyViewModel>(copyOptionsString);
            if (copyOptions != null)
            {

                var source = await _costTrackingService.QueryableList.Where(a => a.CostTrackId == copyOptions.CostTrackId).ProjectTo<GMCostTrackingDetailViewModel>().FirstOrDefaultAsync();
                page.Detail = source;

                page.Detail.CostTrackId = 0;
                page.Detail.Remarks = copyOptions.CopyRemarks ? source.Remarks : "";
            }
        }
    }
}