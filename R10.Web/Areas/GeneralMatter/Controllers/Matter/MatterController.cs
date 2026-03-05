using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;
using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Microsoft.Extensions.Options;
using Microsoft.SharePoint.Client;
using Newtonsoft.Json;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Shared;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Shared;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services.SharePoint;
using R10.Web.Services;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using R10.Core.DTOs;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class MatterController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IGMMatterViewModelService _gmMatterViewModelService;
        private readonly IGMMatterService _gmMatterService;
        private readonly IStringLocalizer<MatterResource> _localizer;
        private readonly ISystemSettings<GMSetting> _settings;
        private readonly ISystemSettings<Core.Entities.AMS.AMSSetting> _amssettings;
        private readonly IClientService _clientService;
        private readonly IReportService _reportService;
        private readonly IDeleteLogService _deleteLogService;
        private readonly IDelegationService _delegationService;
        private readonly IEntityService<TimeTrack> _timeTrackEntityService;
        private readonly IMultipleEntityService<GMMatter, GMMatterAttorney> _matterAttorneyService;
        private readonly ExportHelper _exportHelper;
        private readonly IStringLocalizer<GMMatterSearchResultViewModel> _searchResultLocalizer;
        private readonly ICPiUserEntityFilterRepository _userEntityFilterStore;
        private readonly IMyFavoriteService _myFavoriteService;
        private readonly IWorkflowViewModelService _workflowViewModelService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly ISharePointViewModelService _sharePointViewModelService;

        private readonly string _dataContainer = "gmMatterDetail";
        private readonly string _exportSettingName = "ExportToExcelSettings_GM";

        public MatterController(
            IAuthorizationService authService,
            IGMMatterViewModelService gmMatterViewModelService,
            IGMMatterService gmMatterService,
            IReportService reportService,
            ISystemSettings<GMSetting> settings,
            IClientService clientService,
            IStringLocalizer<MatterResource> localizer,
            IDeleteLogService deleteLogService,
            IDelegationService delegationService,
            IEntityService<TimeTrack> timeTrackEntityService,
            ISystemSettings<Core.Entities.AMS.AMSSetting> amssettings,
            IMultipleEntityService<GMMatter, GMMatterAttorney> matterAttorneyService,
            ExportHelper exportHelper,
            IStringLocalizer<GMMatterSearchResultViewModel> searchResultLocalizer,
            ICPiUserEntityFilterRepository userEntityFilterStore,
            IMyFavoriteService myFavoriteService,
            IWorkflowViewModelService workflowViewModelService,
            ISharePointService sharePointService, IOptions<GraphSettings> graphSettings,
            ISharePointViewModelService sharePointViewModelService
            )
        {
            _authService = authService;
            _gmMatterViewModelService = gmMatterViewModelService;
            _gmMatterService = gmMatterService;
            _localizer = localizer;
            _settings = settings;
            _reportService = reportService;
            _clientService = clientService;
            _deleteLogService = deleteLogService;
            _delegationService = delegationService;
            _timeTrackEntityService = timeTrackEntityService;
            _amssettings = amssettings;
            _matterAttorneyService = matterAttorneyService;
            _exportHelper = exportHelper;
            _searchResultLocalizer = searchResultLocalizer;
            _userEntityFilterStore = userEntityFilterStore;
            _myFavoriteService = myFavoriteService;
            _workflowViewModelService = workflowViewModelService;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
            _sharePointViewModelService = sharePointViewModelService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = Models.PageViewModels.PageType.Search,
                PageId = "gmMatterSearch",
                Title = _localizer["General Matter Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            var settings = await _settings.GetSetting();
            if (settings.IsShowCustomFieldOn)
            {
                ViewBag.SysCustomFieldSettings = await _gmMatterService.GetCustomFields();
            }

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = Models.PageViewModels.PageType.SearchResults,
                PageId = "gmMatterSearchResults",
                Title = _localizer["General Matter Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var matters = _gmMatterViewModelService.AddCriteria(mainSearchFilters, GMMatters);
                var result = await _gmMatterViewModelService.CreateViewModelForGrid(request, matters);
                return Json(result);
            }

            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<GMMatterDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<GMMatterDetailViewModel>();
            viewModel.Detail = await _gmMatterViewModelService.CreateViewModelForDetailScreen(id);
            await _delegationService.DelegationSetUp();

            if (viewModel.Detail != null)
            {

                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.GeneralMatter);
                viewModel.AddGeneralMatterSecurityPolicies(hasRespOfficeFilter);
                if (hasRespOfficeFilter)
                {
                    await viewModel.ApplyDetailPagePermission(User, viewModel.Detail.RespOffice, _authService);
                }
                else
                {
                    await viewModel.ApplyDetailPagePermission(User, _authService);
                }

                ////hide copy button
                //viewModel.CanCopyRecord = false;
                viewModel.CanGenerateLetter = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.CanAccessLetters)).Succeeded;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.PageActions = await GetMorePageActions(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.DeleteConfirmationUrl = this.Url.DeleteConfirmWithCodeLink();
                viewModel.LetterScreenUrl = $"{viewModel.LetterScreenUrl}/{id}";
                viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{id}";
                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";

                //products permission
                var productPermission = new DetailPagePermission();
                var settings = await _settings.GetSetting();
                var isProductsOn = settings.IsProductsOn && (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.CanAccessProducts)).Succeeded;
                if (isProductsOn)
                {
                    var canModifyProducts = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.ProductsModify)).Succeeded;

                    productPermission.CanAddRecord = canModifyProducts;
                    productPermission.CanEditRecord = canModifyProducts;
                    productPermission.CanDeleteRecord = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.ProductsCanDelete)).Succeeded; ;
                }
                ViewBag.ProductPermission = productPermission;
                ViewBag.IsProductsOn = isProductsOn;

                if (settings.IsShowCustomFieldOn)
                {
                    viewModel.Detail.SysCustomFieldSettings = await _gmMatterService.GetCustomFields();
                }

                if (settings.IsMyFavoriteOn)
                {
                    viewModel.Detail.FavoriteCount = _myFavoriteService.GetFavoriteCount(SystemTypeCode.GeneralMatter, "MatId", id);
                    viewModel.Detail.IsFavorite = _myFavoriteService.IsFavorite(SystemTypeCode.GeneralMatter, "MatId", id, User.GetEmail());
                }
            }

            return viewModel;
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
                Page = Models.PageViewModels.PageType.Detail,
                PageId = page.Container,
                Title = _localizer["General Matter Detail"].ToString(), // + $"<span class='detail-id'>{detail.CaseNumber}{(string.IsNullOrEmpty(detail.SubCase) ? "" : $"<span class='detail-id-sub'>{detail.SubCase}</span>")}</span>",
                RecordId = detail.MatId,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail
            };

            ViewBag.HasProducts = await _gmMatterService.HasProducts(id);

            if (Request.IsAjax())
            {
                if (!singleRecord && !fromSearch)
                    model.Page = Models.PageViewModels.PageType.DetailContent;

                return PartialView("Index", model);
            }

            return View("Index", model);
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "General Matter Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] GMMatterPrintViewModel gMMatterPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(gMMatterPrintModel, ReportType.GMMatterPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        private IQueryable<GMMatter> GMMatters => _gmMatterService.QueryableList;

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> CaseNumberSearchValueMapper(string value)
        {
            var result = await _gmMatterViewModelService.CaseNumberSearchValueMapper(GMMatters, value);
            return Json(result);
        }

        private async Task<DetailPageViewModel<GMMatterDetailViewModel>> PrepareAddScreen(string caseNumber)
        {
            var viewModel = new DetailPageViewModel<GMMatterDetailViewModel>();

            viewModel.Detail = await _gmMatterViewModelService.CreateViewModelForDetailScreen(0);
            viewModel.Detail.CaseNumber = caseNumber;

            viewModel.AddGeneralMatterSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            var settings = await _settings.GetSetting();
            if (settings.IsShowCustomFieldOn)
            {
                viewModel.Detail.SysCustomFieldSettings = await _gmMatterService.GetCustomFields();
            }

            return viewModel;
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add(bool fromSearch = false, string caseNumber = "")
        {
            if (!Request.IsAjax())
                fromSearch = true;

            var page = await PrepareAddScreen(caseNumber);
            if (page.Detail == null)
                return RedirectToAction("Index");

            if (TempData["CopyOptions"] != null)
            {
                var customFieldSettings = page.Detail.SysCustomFieldSettings;
                await ExtractCopyParams(page);
                page.Detail.SysCustomFieldSettings = customFieldSettings;
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? Models.PageViewModels.PageType.Detail : Models.PageViewModels.PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer["New Matter"].ToString(),
                RecordId = detail.MatId,
                //SingleRecord = singleRecord || !Request.IsAjax(),
                //ActiveTab = tab,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch,
                BeforeSubmit = _gmMatterService.IsAttorneyRequired ? "gmMatterPage.requiredEntityFilter" : ""
            };

            ModelState.Clear();
            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] GMMatterDetailViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                viewModel.CaseNumber = viewModel.CaseNumber.Trim();
                viewModel.CaseNumber = await BuildCaseNumber(viewModel);
                var matter = _gmMatterViewModelService.ConvertViewModelToMatter(viewModel);
                UpdateEntityStamps(matter, matter.MatId);
                matter.SubCase = string.IsNullOrEmpty(matter.SubCase) ? "" : matter.SubCase;

                var settings = await _settings.GetSetting();
                var oldMatterStatus = "";
                var oldMatter = new GMMatter();
                if (viewModel.MatId > 0) {
                    oldMatter = await GMMatters.Where(m => m.MatId == viewModel.MatId).FirstOrDefaultAsync();
                    oldMatterStatus = oldMatter.MatterStatus;
                }

                var checkStatusChangeWorkFlow = false;
                if (matter.MatId > 0)
                {
                    await _gmMatterService.Update(matter);
                    checkStatusChangeWorkFlow = true;


                    if ((oldMatter.CaseNumber.ToLower() != matter.CaseNumber.ToLower() || oldMatter.SubCase.ToLower() != matter.SubCase.ToLower()) 
                        && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                    {
                        var oldRecordKey = SharePointViewModelService.BuildGMRecKey(oldMatter.CaseNumber, oldMatter.SubCase);
                        var newRecordKey = SharePointViewModelService.BuildGMRecKey(matter.CaseNumber, matter.SubCase);
                        await _sharePointViewModelService.RenameRecordKey(SharePointDocLibrary.GeneralMatter, SharePointDocLibraryFolder.GeneralMatter, oldRecordKey, newRecordKey);
                    }
                }
                else
                {
                    await _gmMatterService.Add(
                        matter,
                        string.IsNullOrEmpty(viewModel.RequiredEntities) ? new List<int>() : viewModel.RequiredEntities.Split(',').Select(int.Parse).ToList()
                        );
                    if (!string.IsNullOrEmpty(viewModel.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<GMMatterCopyViewModel>(viewModel.CopyOptions);
                        var userName = User.GetUserName();
                        await _gmMatterService.CopyMatter(copyOptions.CopyMatId, matter.MatId, userName, 
                            copyOptions.CopyCaseInfo, copyOptions.CopyCountries, copyOptions.CopyAttorney, 
                            copyOptions.CopyOtherParties, copyOptions.CopyTrademarks, copyOptions.CopyPatents, 
                            copyOptions.CopyKeywords, copyOptions.CopyImages, copyOptions.CopyRelatedCases, copyOptions.CopyProducts);

                        if (copyOptions.CopyImages && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                        {
                            var sourceMatter = await _gmMatterService.GetByIdAsync(copyOptions.CopyMatId);
                            var sourceRecKey = SharePointViewModelService.BuildGMRecKey(sourceMatter.CaseNumber, sourceMatter.SubCase);

                            var dtnRecKey = SharePointViewModelService.BuildGMRecKey(viewModel.CaseNumber, viewModel.SubCase);
                            var graphClient = _sharePointService.GetGraphClient();
                            var sourceList = new List<SharePointGraphDriveItemViewModel>();

                            //make sure that source is in the doc tables
                            if (settings.IsSharePointIntegrationByMetadataOn)
                            {
                                sourceList = await graphClient.GetSiteDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointDocLibraryFolder.GeneralMatter, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                            }
                            else
                            {
                                sourceList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.GeneralMatter, sourceRecKey));
                            }
                            if (sourceList.Any()) {
                                var sourceSyncs = new List<SharePointSyncDTO>();
                                foreach (var item in sourceList)
                                {
                                    var sync = new SharePointSyncDTO
                                    {
                                        Id = item.DriveItem.Id,
                                        Name = item.DriveItem.Name,
                                        ParentId = copyOptions.CopyMatId.ToString(),
                                        DocLibrary = SharePointDocLibrary.GeneralMatter,
                                        DocLibraryFolder = SharePointDocLibraryFolder.GeneralMatter,
                                        IsImage = item.DriveItem.Image != null,
                                        Author = item.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                                    };
                                    _sharePointViewModelService.GetListItemValues(sync, item.DriveItem.ListItem);
                                    sourceSyncs.Add(sync);
                                }
                                await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), sourceSyncs);

                                if (settings.IsSharePointIntegrationByMetadataOn)
                                {
                                    var docs = await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointDocLibraryFolder.GeneralMatter, sourceRecKey, dtnRecKey);
                                    if (docs.Any())
                                    {
                                        docs.Each(d => { d.DataKey = DataKey.GeneralMatter; d.ParentId = copyOptions.CopyMatId; d.RecordId = matter.MatId; });
                                        await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetEmail(), docs);
                                    };
                                }
                                else
                                {
                                    await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointDocLibraryFolder.GeneralMatter, sourceRecKey, dtnRecKey);
                                    var dtnList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.GeneralMatter, SharePointViewModelService.BuildGMRecKey(matter.CaseNumber, matter.SubCase)));
                                    var dtnSyncs = new List<SharePointSyncDTO>();
                                    foreach (var item in dtnList)
                                    {
                                        var sync = new SharePointSyncDTO
                                        {
                                            Id = item.DriveItem.Id,
                                            Name = item.DriveItem.Name,
                                            ParentId = matter.MatId.ToString(),
                                            DocLibrary = SharePointDocLibrary.GeneralMatter,
                                            DocLibraryFolder = SharePointDocLibraryFolder.GeneralMatter,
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
                }

                if (settings.IsWorkflowOn)
                {
                    var workFlows = new List<WorkflowViewModel>();

                    if (checkStatusChangeWorkFlow)
                    {
                        var workflowActions = await _workflowViewModelService.GetGeneralMatterWorkflowActions(matter, GMWorkflowTriggerType.StatusChanged, false);
                        if (workflowActions.Any())
                        {
                            var newStatus = await GMMatters.Where(m => m.MatId == viewModel.MatId).Select(m => m.GMMatterStatus).FirstOrDefaultAsync();
                            if (newStatus.MatterStatus != oldMatterStatus)
                            {
                                var newStatusId = newStatus.MatterStatusID;
                                var emailUrl = Url.Action("EmailSaveWorkflow");
                                var workFlowActions = workflowActions.Where(a => a.Workflow.TriggerValueId == newStatusId || a.Workflow.TriggerValueId == 0).ToList();
                                workFlowActions = _workflowViewModelService.ClearGMBaseWorkflowActions(workFlowActions);
                                foreach (var item in workFlowActions)
                                {
                                    workFlows.Add(new WorkflowViewModel
                                    {
                                        ActionTypeId = item.ActionTypeId,
                                        ActionValueId = item.ActionValueId,
                                        Preview = item.Preview,
                                        AutoAttachImages = item.IncludeAttachments,
                                        EmailUrl = emailUrl
                                    });
                                }
                            }
                        }
                    }

                    var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CreateAction).Distinct().ToList();
                    foreach (var item in createActionWorkflows)
                    {
                        await _gmMatterService.GenerateWorkflowAction(matter.MatId, item.ActionValueId);
                    }

                    var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CloseAction).Distinct().ToList();
                    foreach (var item in closeActionWorkflows)
                    {
                        await _gmMatterService.CloseWorkflowAction(matter.MatId, item.ActionValueId);
                    }

                    var emailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.SendEmail)
                        .Select(wf => new WorkflowEmailViewModel
                        {
                            isAutoEmail = !wf.Preview,
                            qeSetupId = wf.ActionValueId,
                            autoAttachImages = wf.AutoAttachImages,
                            id = matter.MatId,
                            fileNames = new string[] { },
                            emailUrl = wf.EmailUrl
                        }).Distinct().ToList();
                    if (emailWorkflows.Any())
                    {
                        return Json(new { id = matter.MatId, sendEmail = true, emailWorkflows });
                    }
                    return Json(new { id = matter.MatId });
                }
                else
                    return Json(matter.MatId);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.RemarksOnlyModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] GMMatter matter)
        {
            UpdateEntityStamps(matter, matter.MatId);
            await _gmMatterService.UpdateRemarks(matter);
            return Json(matter.MatId);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveDeDocket([FromBody] GMMatterDetailViewModel viewModel)
        {
            var settings = await _settings.GetSetting();
            var isDeDocketer = settings.IsDeDocketOn && User.IsDeDocketer(SystemType.GeneralMatter, viewModel.RespOffice ?? "");

            if (!isDeDocketer)
                return Forbid();

            var matter = _gmMatterViewModelService.ConvertViewModelToMatter(viewModel);

            UpdateEntityStamps(matter, matter.MatId);

            await _gmMatterService.UpdateDeDocket(matter);

            if (settings.IsWorkflowOn)
            {
            }

            return Json(matter.MatId);
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsWorkflowOn)
            {
                var existingRecord = await _gmMatterService.GetByIdAsync(id);

                //delete after above query
                await _gmMatterService.Delete(new GMMatter { MatId = id, tStamp = Convert.FromBase64String(tStamp) });

                var workFlows = new List<WorkflowViewModel>();
                var workflowActions = await _workflowViewModelService.GetGeneralMatterWorkflowActions(existingRecord, GMWorkflowTriggerType.RecordDeleted, false);
                workflowActions = workflowActions.Where(a => (a.Workflow.SystemScreen == null || a.Workflow.SystemScreen.ScreenCode.ToLower() == "gm-workflow")).ToList();
                workflowActions = _workflowViewModelService.ClearGMBaseWorkflowActions(workflowActions);

                if (workflowActions.Any())
                {
                    var emailUrl = Url.Action("EmailDeleted");
                    foreach (var item in workflowActions)
                    {
                        var workFlow = new WorkflowViewModel
                        {
                            ActionTypeId = item.ActionTypeId,
                            ActionValueId = item.ActionValueId,
                            Preview = item.Preview
                            //AutoAttachImages = item.IncludeAttachments,
                        };
                        workFlows.Add(workFlow);
                    }

                    var emailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.SendEmail).ToList();
                    if (emailWorkflows.Any())
                    {
                        var wfs = emailWorkflows.Select(wf => new WorkflowEmailViewModel
                        {
                            isAutoEmail = !wf.Preview,
                            qeSetupId = wf.ActionValueId,
                            autoAttachImages = wf.AutoAttachImages,
                            id = id,
                            fileNames = new string[] { },
                            emailUrl = emailUrl
                        }).ToList();
                        return Json(new { id = id, sendEmail = true, emailUrl, emailWorkflows = wfs });
                    }
                }
            }
            else
                await _gmMatterService.Delete(new GMMatter { MatId = id, tStamp = Convert.FromBase64String(tStamp) });

            return Ok();
        }

        //public IActionResult Print()
        //{
        //    if (!Request.IsAjax())
        //        return RedirectToAction("Index");

        //    throw new NotImplementedException();
        //}
        public IActionResult Copy()
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            throw new NotImplementedException();
        }

        [HttpGet()]
        public async Task<IActionResult> Copy(int id)
        {
            var settings = await _settings.GetSetting();
            var matter = await _gmMatterService.QueryableList.Where(t => t.MatId == id).FirstOrDefaultAsync();
            if (matter != null)
            {
                var viewModel = new GMMatterCopyViewModel();

                var userCopySettings = await _gmMatterService.GetMainCopySettings(User.GetUserIdentifier());
                if (userCopySettings != null)
                {
                    viewModel = JsonConvert.DeserializeObject<GMMatterCopyViewModel>(userCopySettings.Settings);
                }
                viewModel.CopyMatId = id;
                viewModel.CaseNumber = settings.IsClientMatterOn ? "copy" + matter.MatterNumber : matter.CaseNumber;
                viewModel.SubCase = matter.SubCase;
                return PartialView("_CopyMatter", viewModel);
            }
            return BadRequest();
        }

        [HttpGet()]
        public async Task<IActionResult> GetCopySettings(int copyMatId)
        {
            var userName = User.GetUserName();

            var copyMatterType = await _gmMatterService.QueryableList.Where(t => t.MatId == copyMatId).Select(t => t.MatterType).FirstOrDefaultAsync() ?? "";
            var list = await _gmMatterService.GMMatterCopySettings.Where(s => s.UserName == userName).OrderBy(s => s.FieldDesc).ToListAsync();
            if (list.Count == 0) {
                var defaults = await _gmMatterService.GMMatterCopySettings.Where(s => string.IsNullOrEmpty(s.UserName)).OrderBy(s => s.FieldDesc).ToListAsync();
                defaults.Each(s => { s.UserName = userName; s.CopySettingId = 0; });
                await _gmMatterService.AddCopySettings(defaults);
                list = await _gmMatterService.GMMatterCopySettings.Where(s => s.UserName == userName).AsNoTracking().OrderBy(s => s.FieldDesc).ToListAsync();
            }

            var agreementType = list.FirstOrDefault(f => f.FieldName == "AgreementType");
            var extent = list.FirstOrDefault(f => f.FieldName == "Extent");
            var court = list.FirstOrDefault(f => f.FieldName == "Court");
            var courtDocketNumer = list.FirstOrDefault(f => f.FieldName == "CourtDocketNumber");
            var courtJudgeMagistrate = list.FirstOrDefault(f => f.FieldName == "CourtJudgeMagistrate");

            var newFields = new List<GMMatterCopySetting>();
            var deleteFields = new List<GMMatterCopySetting>();

            if (copyMatterType.ToLower() == "agreement")
            {
                if (agreementType == null)
                    newFields.Add(new GMMatterCopySetting { FieldName = "AgreementType", FieldDesc = "Agreement", Copy = true });

                if (extent == null)
                    newFields.Add(new GMMatterCopySetting { FieldName = "Extent", FieldDesc = "Extent", Copy = true });

                if (court != null)
                    deleteFields.Add(court);

                if (courtDocketNumer != null)
                    deleteFields.Add(courtDocketNumer);

                if (courtJudgeMagistrate != null)
                    deleteFields.Add(courtJudgeMagistrate);
            }
            else if (copyMatterType.ToLower() == "litigation")
            {
                if (court == null)
                    newFields.Add(new GMMatterCopySetting { FieldName = "Court", FieldDesc = "Court", Copy = true });

                if (courtDocketNumer == null)
                    newFields.Add(new GMMatterCopySetting { FieldName = "CourtDocketNumber", FieldDesc = "Court Docket No.", Copy = true });

                if (courtJudgeMagistrate == null)
                    newFields.Add(new GMMatterCopySetting { FieldName = "CourtJudgeMagistrate", FieldDesc = "Judge/Magistrate", Copy = true });

                if (agreementType != null)
                    deleteFields.Add(agreementType);

                if (extent != null)
                    deleteFields.Add(extent);
            }
            else
            {
                if (agreementType != null)
                    deleteFields.Add(agreementType);

                if (extent != null)
                    deleteFields.Add(extent);

                if (court != null)
                    deleteFields.Add(court);

                if (courtDocketNumer != null)
                    deleteFields.Add(courtDocketNumer);

                if (courtJudgeMagistrate != null)
                    deleteFields.Add(courtJudgeMagistrate);
            }

            if (newFields.Count > 0 || deleteFields.Count > 0)
            {
                await _gmMatterService.RefreshCopySetting(newFields, deleteFields);
                list = await _gmMatterService.GMMatterCopySettings.Where(s => s.UserName == userName).AsNoTracking().OrderBy(s => s.FieldDesc).ToListAsync();
            }
            return PartialView("_CopySettings", list);
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopySetting(GMMatterCopySetting setting)
        {
            if (ModelState.IsValid)
            {
                await _gmMatterService.UpdateCopySetting(setting);
                return Ok();
            }
            return BadRequest();
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopyMainSetting(string name, bool copy)
        {
            if (ModelState.IsValid)
            {
                var userCopySettings = await _gmMatterService.GetMainCopySettings(User.GetUserIdentifier());
                if (userCopySettings != null)
                {
                    var previousCopySetting = JsonConvert.DeserializeObject<GMMatterCopyViewModel>(userCopySettings.Settings);
                    PropertyInfo info = previousCopySetting.GetType().GetProperty(name);
                    if (info != null)
                        info.SetValue(previousCopySetting, copy, null);

                    var inventionCopySetting = JsonConvert.SerializeObject(previousCopySetting);
                    userCopySettings.Settings = inventionCopySetting;
                    await _gmMatterService.UpdateMainCopySettings(userCopySettings);


                }
                else
                {
                    var settings = new GMMatterCopyViewModel();
                    PropertyInfo info = settings.GetType().GetProperty(name);
                    if (info != null)
                        info.SetValue(settings, copy, null);

                    userCopySettings = new CPiUserSetting();
                    userCopySettings.UserId = User.GetUserIdentifier();
                    userCopySettings.SettingId = await _gmMatterService.GetMainCopySettingId();
                    userCopySettings.Settings = JsonConvert.SerializeObject(settings);
                    await _gmMatterService.UpdateMainCopySettings(userCopySettings);
                }
                return Ok();
            }
            return BadRequest();
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditCopied([FromBody] GMMatterCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
        
            var matter = await _gmMatterService.GetByIdAsync(copy.CopyMatId);
            if (matter == null)
                return BadRequest();

            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");

        }

        private async Task ExtractCopyParams(DetailPageViewModel<GMMatterDetailViewModel> page)
        {
            var settings = await _settings.GetSetting();
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<GMMatterCopyViewModel>(copyOptionsString);            
            if (copyOptions.CopyCaseInfo)
            {
                var source = await _gmMatterViewModelService.CreateViewModelForDetailScreen(copyOptions.CopyMatId);
                var userName = User.GetUserName();
                var copySetting = await _gmMatterService.GMMatterCopySettings.Where(s => s.UserName == userName).FirstOrDefaultAsync();
                if (copySetting == null)
                {
                    var defaults = await _gmMatterService.GMMatterCopySettings.Where(s => string.IsNullOrEmpty(s.UserName)).ToListAsync();
                    defaults.Each(s => { s.UserName = userName; s.CopySettingId = 0; });
                    await _gmMatterService.AddCopySettings(defaults);
                }
                var copySettings = await _gmMatterService.GMMatterCopySettings.Where(s => s.UserName == userName && s.Copy).ToListAsync();

                page.Detail = new GMMatterDetailViewModel();
                page.Detail.MatId = 0;
                if (settings.IsClientMatterOn)
                {
                    page.Detail.MatterNumber = copyOptions.CaseNumber;
                    page.Detail.ClientCode = source.ClientCode;
                    page.Detail.ClientID = source.ClientID;
                }
                else
                {
                    page.Detail.CaseNumber = copyOptions.CaseNumber;
                }
                page.Detail.RespOffice = source.RespOffice;
                page.Detail.SubCase = copyOptions.SubCase;
                page.Detail.MatterType = source.MatterType;
                page.Detail.MatterStatus = source.MatterStatus;
                page.Detail.MatterStatusDate = source.MatterStatusDate;
                page.Detail.MatterTitle = source.MatterTitle;                
                
                foreach (var item in copySettings)
                {
                    if (item.FieldName.Contains(";"))
                    {
                        var fieldNames = item.FieldName.Split(";").ToList();
                        foreach (var name in fieldNames)
                        {
                            var value = source.GetType().GetProperty(name).GetValue(source, null);
                            page.Detail.GetType().GetProperty(name).SetValue(page.Detail, value);
                        }
                    }
                    else
                    {
                        var value = source.GetType().GetProperty(item.FieldName).GetValue(source, null);
                        page.Detail.GetType().GetProperty(item.FieldName).SetValue(page.Detail, value);
                    }                    
                }
            }            
        }

        public async Task<IActionResult> Email(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var matter = await _gmMatterService.GetByIdAsync(id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.GeneralMatter);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, matter.RespOffice, GeneralMatterAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.GeneralMatter,
                ScreenCode = "GM-QEmail",
                ParentScreenName = ScreenName.GmMatter,
                ParentKey = "MatId",
                ParentId = id,
                ParentTable = "GM",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"GM,{id}",
                SharePointDocLibrary = SharePointDocLibrary.GeneralMatter,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Cost,
                SharePointRecKey = matter.CaseNumber + (string.IsNullOrEmpty(matter.SubCase) ? "" : "~" + matter.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.GeneralMatter, screenCode = "GM-QEmail", parentScreenName = ScreenName.GmMatter, parentKey = "MatId", parentId = id, parentTable = "GM", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"GM,{id}" });
        }

        public async Task<IActionResult> EmailSaveWorkflow(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var matter = await _gmMatterService.GetByIdAsync(id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.GeneralMatter);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, matter.RespOffice, GeneralMatterAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();
            
            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.GeneralMatter,
                ScreenCode = "GM-QEmail",
                ParentScreenName = ScreenName.GmMatter,
                ParentKey = "MatId",
                ParentId = id,
                ParentTable = "GM",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"GM,{id}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.GeneralMatter,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Cost,
                SharePointRecKey = matter.CaseNumber + (string.IsNullOrEmpty(matter.SubCase) ? "" : "~" + matter.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.GeneralMatter, screenCode = "GM-QEmail", parentScreenName = ScreenName.GmMatter, parentKey = "MatId", parentId = id, parentTable = "GM", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"GM,{id}", quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });
        }

        public async Task<IActionResult> EmailDeleted(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var deleted = await _deleteLogService.GmMattersDeleted.FirstOrDefaultAsync(d => d.MatId == id);

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.GeneralMatter,
                ScreenCode = "GM-Deleted-QEmail",
                ParentScreenName = ScreenName.GmMatterDeleted,
                ParentKey = "MatId",
                ParentId = id,
                ParentTable = "GM",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"GM,{id}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.GeneralMatter,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Cost,
                SharePointRecKey = deleted.CaseNumber + (string.IsNullOrEmpty(deleted.SubCase) ? "" : "~" + deleted.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.GeneralMatter, screenCode = "GM-Deleted-QEmail", parentScreenName = ScreenName.GmMatterDeleted, parentKey = "MatId", parentId = id, parentTable = "GM", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"GM,{id}", quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });
        }

        public async Task<IActionResult> Letter(int id)
        {
            // todo: (fsn) - add check permission
            var matter = await _gmMatterService.GetByIdAsync(id); //make sure that user has permission to this record
            var recordInfo = $"{matter.CaseNumber} {matter.SubCase}";
            return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "G", screenCode = "GM-Letter", recordInfo = recordInfo, recordKey = "MatId", recordId = id });
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var entity = await _gmMatterService.GetByIdAsync(id);
            if (entity == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = entity.CreatedBy, dateCreated = entity.DateCreated, updatedBy = entity.UpdatedBy, lastUpdate = entity.LastUpdate, tStamp = entity.tStamp });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(GMMatters, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(GMMatters.Select(s => new ClientListViewModel { ClientID = s.Client.ClientID, ClientCode = s.Client.ClientCode, ClientName = s.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetClientNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(GMMatters.Select(s => new ClientListViewModel { ClientName = s.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAgentList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {;
            return await GetPicklistData(GMMatters.Select(s => new AgentListViewModel { AgentCode = s.Agent.AgentCode, AgentName = s.Agent.AgentName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAgentNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(GMMatters.Select(s => new AgentListViewModel { AgentName = s.Agent.AgentName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetParentMatterList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var list = GMMatters.Where(pm => GMMatters.Any(m => m.ParentMatId == pm.MatId));
            return await GetPicklistData(list.Select(m => new {ParentId=m.MatId, ParentCase = m.CaseNumber + (!string.IsNullOrEmpty(m.SubCase) ? "/" : "") + m.SubCase + "/" + m.MatterType }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetRespOfficeList()
        {
            var data = await _gmMatterService.GetRespOffices(SystemType.GeneralMatter,new List<string>());
            return Json(data);
        }

        public async Task<IActionResult> GetModifyRespOfficeList()
        {
            var data = await _gmMatterService.GetRespOffices(SystemType.GeneralMatter, CPiPermissions.FullModify);
            return Json(data);
        }

        public async Task<IActionResult> GetCaseNumbersList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var result = _gmMatterViewModelService.GetCaseNumbersList(GMMatters, request, property, text, filterType);
            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetProductList(string property, string text, FilterType filterType)
        {
            var products = _gmMatterService.Products;
            products = products.Where(p => this.GMMatters.Any(gm => gm.GMProducts.Any(gp => gp.ProductId == p.ProductId)));
            products = products.BuildCriteria(property, text, filterType);
            var orderBy = Helpers.ExpressionHelper.GetPropertyExpression<Product>(property);
            var list = await products.OrderBy(orderBy).Select(p => new { ProductId = p.ProductId, ProductName = p.ProductName }).ToListAsync();
            return Json(list);
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id, string caseNumber, string subCase)
        {

            if (id > 0)
            {
                var matter = await _gmMatterService.GetByIdAsync(id);
                if (matter == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = matter.MatId, singleRecord = true, fromSearch = true });
            }
            else if (!string.IsNullOrEmpty(caseNumber))
            {
                var matter = await _gmMatterService.QueryableList.FirstOrDefaultAsync(i => i.CaseNumber == caseNumber && i.SubCase == (subCase ?? ""));
                if (matter != null)
                    return RedirectToAction(nameof(Detail), new { id = matter.MatId, singleRecord = true, fromSearch = true });
            }

            if ((await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.FullModify)).Succeeded)
                return RedirectToAction(nameof(Add), new { fromSearch = true, caseNumber = caseNumber });
            else
                return new RecordDoesNotExistResult();
        }

        private async Task<string> BuildCaseNumber(GMMatterDetailViewModel viewModel)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsClientMatterOn && viewModel.CaseNumber == "-1")
            {
                Guard.Against.NullOrEmpty(viewModel.MatterNumber, "Matter Number");

                var client = await _clientService.QueryableList.FirstOrDefaultAsync(c => c.ClientID == viewModel.ClientID);
                if (client != null)
                {
                    string divider = settings.ClientMatterDivider;
                    return client.ClientCode + divider + viewModel.MatterNumber;
                }
                throw new NoRecordPermissionException(_localizer[$"{settings.LabelClient} is not on file or you don't have permission to this record."].ToString());
            }
            else
            {
                return viewModel.CaseNumber;
            }
        }

        public async Task<IActionResult> GetAllMatterReferences()
        {
            var result = await GMMatters.Select(t => new {
                ParentId = t.MatId,                
                ParentCase = t.CaseNumber + (!string.IsNullOrEmpty(t.SubCase) ? "/" : "") + t.SubCase + "/" + t.MatterType,
                t.MatterTitle
            }).OrderBy(t => t.ParentCase).ToListAsync();

            return Json(result);
        }

        //public async Task<IActionResult> GetMatterList()
        //{
        //    var result = await GMMatters.Select(t => new
        //    {
        //        t.MatId,
        //        t.CaseNumber,
        //        t.SubCase,
        //        t.MatterType,
        //        t.MatterTitle,
        //    })
        //    .OrderBy(t => t.CaseNumber).ThenBy(t => t.SubCase).ToListAsync();
        //    return Json(result);
        //}

        public async Task<IActionResult> GetMatterList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var result = GMMatters.Select(c => new { c.MatId, c.CaseNumber, c.SubCase, c.MatterType, c.MatterTitle })
                                    .OrderBy(property)
                                    .BuildCriteria(property, text, filterType);
            result = result.Take(5000);
            return await GetPicklistData(result, request);
        }

        private async Task<List<DetailPageAction>> GetMorePageActions(DetailPageViewModel<GMMatterDetailViewModel> pagePermission)
        {
            var settings = await _settings.GetSetting();
            var pageActions = new List<DetailPageAction>();
            var timeTrack = _timeTrackEntityService.QueryableList.FirstOrDefault(c => c.StopDate == null && c.UserId == User.GetUserIdentifier());
            bool isTimeTrackerOn = settings.IsTimeTrackerOn && !(await _amssettings.GetSetting()).IsCorporation;
            if (timeTrack != null && ((decimal)(timeTrack.StartDate - DateTime.Now).TotalHours) >= settings.TimeTrackMaxHours)
            {
                timeTrack = null;
            }
            if (isTimeTrackerOn && timeTrack == null)
            {
                bool showStartTimeTrack = false;
                if (User.GetUserType() == Core.Identity.CPiUserType.Attorney)
                {
                    var entityFilter = _userEntityFilterStore.GetUserEntityFilters(User.GetUserIdentifier()).Result.FirstOrDefault();
                    if (entityFilter != null)
                        showStartTimeTrack = true;
                }else if(_matterAttorneyService.QueryableList.Any(c => c.MatId == pagePermission.Detail.MatId))
                    showStartTimeTrack = true;
                if(showStartTimeTrack)
                    pageActions.Add(new DetailPageAction { Url = Url.Action("StartTimeTrack", "TimeTracker", new { area = "Shared", id = pagePermission.Detail.MatId, systemType = "G" }), Label = _localizer[$"Start Timer"], IsPopup = true, IconClass = "fa-clock", ControlId = "StartTimeTrack", IsPageNav = false });
            }

            return pageActions;
        }

        #region ExportToExcel
        public async Task<IActionResult> GetExportSettings(bool showExport)
        {
            var userId = User.GetUserIdentifier();
            var defaults = GetFirstDefaults();

            defaults = await _exportHelper.GetUserExportDefaultProperties(_exportSettingName, defaults, userId);
            var properties = await _exportHelper.GetExportPropertyNames(typeof(GMMatterSearchResultExportOutputViewModel), _searchResultLocalizer);
            var isSettingDefault = await _exportHelper.ExportScreenHasUserDefault(ScreenCode.GeneralMatter, userId);

            properties.ForEach(p =>
            {
                if (defaults.Any(d => d == p.PropertyName))
                    p.Include = true;
            });
            ViewBag.ShowExport = showExport;
            ViewBag.DefaultSetting = isSettingDefault;
            ViewBag.ScreenCode = ScreenCode.GeneralMatter;

            return PartialView("_ExportSettings", properties);
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateExportSetting(ExportSettingViewModel exportSetting)
        {
            var userId = User.GetUserIdentifier();
            await _exportHelper.UpdateUserExportSetting(_exportSettingName, exportSetting, userId);
            return Ok();
        }

        public async Task<IActionResult> HasExportSetting()
        {
            var userId = User.GetUserIdentifier();
            var hasExportSetting = await _exportHelper.ExportScreenHasUserDefault(ScreenCode.GeneralMatter, userId);
            return Json(new { hasExportSetting });
        }

        public async Task<IActionResult> UpdateExportSettingDefault(string screenCode, bool isDefault)
        {
            var userId = User.GetUserIdentifier();
            await _exportHelper.ExportScreenUpdateUserDefaultSetting(screenCode, isDefault, userId);
            return Ok();
        }

        [HttpPost()]
        public async Task<IActionResult> ExportToExcel(string mainSearchFiltersJSON, string sortField, string sortDirection)
        {
            var mainSearchFilters = JsonConvert.DeserializeObject<List<QueryFilterViewModel>>(mainSearchFiltersJSON);
            var matters = _gmMatterViewModelService.AddCriteria(mainSearchFilters, GMMatters).ProjectTo<GMMatterSearchResultExportViewModel>();

            if (!string.IsNullOrEmpty(sortField))
            {
                var sort = new SortDescriptor { Member = sortField, SortDirection = sortDirection == "asc" ? ListSortDirection.Ascending : ListSortDirection.Descending };
                matters = matters.ApplySorting(new List<SortDescriptor> { sort });
            }

            var data = matters.ToList();

            data.ForEach(a =>
            {
                var nextActionDues = "";
                var countries = "";
                var attorneys = "";
                if (a.AllCountries != null && a.AllCountries.Count > 0)
                {
                    a.AllCountries.ForEach(c => countries += c + "; ");
                }
                a.Countries = countries;

                if (a.AllAttorneys != null && a.AllAttorneys.Count > 0)
                {
                    a.AllAttorneys.ForEach(c => attorneys += c + "; ");
                }
                a.Attorneys = attorneys;

                if (a.ActionDues != null)
                {
                    a.ActionDues = a.ActionDues.Where(ad => ad.DateTaken == null && ad.Indicator.ToLower() != "reminder" && ad.DueDate >= DateTime.Now.Date).OrderBy(ad => ad.DueDate).ToList();
                    a.ActionDues.ForEach(ad => {
                        var dueDate = $"{ad.ActionType}/{ad.ActionDue}/{ad.DueDate.FormatToDisplay()}/{ad.Indicator}";
                        nextActionDues += dueDate + "; ";
                    });
                    a.NextActionDues = nextActionDues;
                }
            });

            var exportData = data.AsQueryable().ProjectTo<GMMatterSearchResultExportOutputViewModel>().ToList();
            var userId = User.GetUserIdentifier();
            var defaults = GetFirstDefaults();

            var exportFields = await _exportHelper.GetUserExportDefaultProperties(_exportSettingName, defaults, userId);
            var properties = await _exportHelper.GetExportPropertyNames(typeof(GMMatterSearchResultExportOutputViewModel), _searchResultLocalizer);
            var excludeColumns = new List<string>();

            properties.ForEach(p =>
            {
                if (!exportFields.Any(d => d == p.PropertyName))
                    excludeColumns.Add(p.PropertyName);
            });

            var settings = await _settings.GetSetting();
            var imageFolder = settings.ImageFolder;

            var fileStream = await _exportHelper.ListToExcelMemoryStream(exportData, "List", _searchResultLocalizer, true, "", imageFolder, 0, false, excludeColumns);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), "MatterSearchList.xlsx");
        }

        private List<string> GetFirstDefaults()
        {
            var defaults = new List<string>();
            defaults.Add("CaseNumber"); defaults.Add("SubCase");
            defaults.Add("MatterType"); defaults.Add("MatterStatus"); defaults.Add("MatterTitle");
            return defaults;
        }
        #endregion
    }
}