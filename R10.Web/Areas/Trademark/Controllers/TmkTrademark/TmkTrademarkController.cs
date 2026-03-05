using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json.Linq;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Newtonsoft.Json;
using R10.Web.Services;
using System.Linq.Expressions;
using R10.Core.Entities.Clearance;
using Kendo.Mvc;
using R10.Core.Interfaces.Shared;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Shared;
using R10.Web.Areas.Patent.Services;
using R10.Web.Areas.Patent.ViewModels;
using System.Reflection;
using R10.Web.Services.SharePoint;
using Microsoft.Extensions.Options;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using R10.Core.Entities.GeneralMatter;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkTrademarkController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly ITmkTrademarkViewModelService _trademarkViewModelService;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IParentEntityService<TmkCountry, TmkAreaCountry> _tmkCountryService;
        private readonly IStringLocalizer<TrademarkResource> _localizer;
        private readonly IChildEntityService<GMMatter, GMMatterTrademark> _matterTrademarkService;
        private readonly ISystemSettings<TmkSetting> _settings;
        private readonly ISystemSettings<Core.Entities.AMS.AMSSetting> _amssettings;
        private readonly IClientService _clientService;
        private readonly ICPiUserSettingManager _userSettingManager;
        private readonly IReportService _reportService;
        private readonly ITLInfoService _tlInfoService;
        private readonly IStringLocalizer<TmkTrademarkSearchResultViewModel> _searchResultLocalizer;
        private readonly ExportHelper _exportHelper;
        private readonly IDocumentsViewModelService _docViewModelService;
        private readonly IDeleteLogService _deleteLogService;
        private readonly IChildEntityService<TmcClearance, TmcRelatedTrademark> _searchRequestTrademarkService;
        private readonly IDelegationService _delegationService;
        private readonly IEntityService<TimeTrack> _timeTrackEntityService;
        private readonly ICPiUserEntityFilterRepository _userEntityFilterStore;
        private readonly IMyFavoriteService _myFavoriteService;
        private readonly IWorkflowViewModelService _workflowViewModelService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly ISharePointViewModelService _sharePointViewModelService;

        private readonly string _dataContainer = "tmkTrademarkDetail";
        private readonly string _exportSettingName = "ExportToExcelSettings_Tmk";

        private IQueryable<TmkTrademark> TmkTrademarks => _trademarkService.TmkTrademarks;

        public TmkTrademarkController(
                IAuthorizationService authService,
                ITmkTrademarkViewModelService tmkViewModelService,
                ITmkTrademarkService trademarkService,
                IParentEntityService<TmkCountry, TmkAreaCountry> tmkCountryService,
                IStringLocalizer<TrademarkResource> localizer,
                IChildEntityService<GMMatter, GMMatterTrademark> matterTrademarkService,
                ISystemSettings<TmkSetting> settings,
                IReportService reportService,
                IClientService clientService,
                ICPiUserSettingManager userSettingManager,
                ITLInfoService tlInfoService,
                IStringLocalizer<TmkTrademarkSearchResultViewModel> searchResultLocalizer,
                IDocumentsViewModelService docViewModelService,
                ExportHelper exportHelper,
                IDeleteLogService deleteLogService,
                IChildEntityService<TmcClearance, TmcRelatedTrademark> searchRequestTrademarkService,
                IDelegationService delegationService,
                IEntityService<TimeTrack> timeTrackEntityService,
                ISystemSettings<Core.Entities.AMS.AMSSetting> amssettings,
                ICPiUserEntityFilterRepository userEntityFilterStore,
                IMyFavoriteService myFavoriteService,
                IWorkflowViewModelService workflowViewModelService,
                ISharePointService sharePointService, IOptions<GraphSettings> graphSettings,
                ISharePointViewModelService sharePointViewModelService
            )
        {
            _authService = authService;
            _settings = settings;
            _trademarkViewModelService = tmkViewModelService;
            _trademarkService = trademarkService;
            _tmkCountryService = tmkCountryService;
            _matterTrademarkService = matterTrademarkService;
            _localizer = localizer;
            _reportService = reportService;
            _clientService = clientService;
            _userSettingManager = userSettingManager;
            _tlInfoService = tlInfoService;
            _searchResultLocalizer = searchResultLocalizer;
            _docViewModelService = docViewModelService;
            _exportHelper = exportHelper;
            _deleteLogService = deleteLogService;
            _searchRequestTrademarkService = searchRequestTrademarkService;
            _delegationService = delegationService;
            _timeTrackEntityService = timeTrackEntityService;
            _amssettings = amssettings;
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
                Page = PageType.Search,
                PageId = "tmkTrademarkSearch",
                Title = _localizer["Trademark Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            var settings = await _settings.GetSetting();
            if (settings.IsShowCustomFieldOn)
            {
                ViewBag.SysCustomFieldSettings = await _trademarkService.GetCustomFields();
            }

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
                PageId = "tmkTrademarkSearchResults",
                Title = _localizer["Trademark Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var trademarks = _trademarkViewModelService.AddCriteria(mainSearchFilters, TmkTrademarks);
                var result = await _trademarkViewModelService.CreateViewModelForGrid(request, trademarks);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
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
                Title = _localizer["Trademark Detail"].ToString(),
                RecordId = detail.TmkId,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail,
                BeforeSubmit = "tmkTrademarkPage.calculateRenewal"
            };

            ViewBag.CanHaveDesignatedCountry = await CanHaveDesignatedCountry(page.Detail.Country, page.Detail.CaseType);
            ViewBag.ShowPublicDataTab = await ShowPublicDataTab(page.Detail.Country);
            ViewBag.HasLicensees = await _trademarkService.HasLicensees(id);
            ViewBag.HasProducts = await _trademarkService.HasProducts(id);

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
            ViewBag.DownloadName = "Trademark Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] TmkTrademarkPrintViewModel tmkTrademarkPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(tmkTrademarkPrintModel, ReportType.TmkTrademarkPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add(bool fromSearch = false, string caseNumber = "", string country = "", string subCase = "")
        {
            if (!Request.IsAjax())
                fromSearch = true;

            var page = await PrepareAddScreen(caseNumber, country, subCase);
            if (page.Detail == null)
                return RedirectToAction("Index");

            var detail = page.Detail;

            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,    //container name
                Title = _localizer["New Trademark"].ToString(),
                RecordId = detail.TmkId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch,
                BeforeSubmit = "tmkTrademarkPage.calculateRenewal"
            };

            ModelState.Clear();
            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        public async Task<IActionResult> Email(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var trademark = await _trademarkService.GetByIdAsync(id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, trademark.RespOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = "Tmk-QEmail",
                ParentScreenName = ScreenName.TmkTrademark,
                ParentKey = "TmkId",
                ParentId = id,
                ParentTable = "TM",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"TM,{id}",
                SharePointDocLibrary = SharePointDocLibrary.Trademark,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Trademark,
                SharePointRecKey = trademark.CaseNumber + "`" + trademark.Country + (string.IsNullOrEmpty(trademark.SubCase) ? "" : "~" + trademark.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Trademark, screenCode = "Tmk-QEmail", parentScreenName = ScreenName.TmkTrademark, parentKey = "TmkId", parentId = id, parentTable = "TM", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"TM,{id}" });
        }

        public async Task<IActionResult> EmailSaveWorkflow(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var trademark = await _trademarkService.GetByIdAsync(id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, trademark.RespOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = "Tmk-QEmail",
                ParentScreenName = ScreenName.TmkTrademark,
                ParentKey = "TmkId",
                ParentId = id,
                ParentTable = "TM",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"TM,{id}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Trademark,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Trademark,
                SharePointRecKey = trademark.CaseNumber + "`" + trademark.Country + (string.IsNullOrEmpty(trademark.SubCase) ? "" : "~" + trademark.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Trademark, screenCode = "Tmk-QEmail", parentScreenName = ScreenName.TmkTrademark, parentKey = "TmkId", parentId = id, parentTable = "TM", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"TM,{id}", quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });
        }

        public async Task<IActionResult> EmailDeleted(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var deleted = await _deleteLogService.TmkTrademarksDeleted.FirstOrDefaultAsync(d => d.TmkId == id);

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = "Tmk-Deleted-QEmail",
                ParentScreenName = ScreenName.TmkTrademarkDeleted,
                ParentKey = "TmkId",
                ParentId = id,
                ParentTable = "TM",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"TM,{id}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Trademark,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Trademark,
                SharePointRecKey = deleted.CaseNumber + "`" + deleted.Country + (string.IsNullOrEmpty(deleted.SubCase) ? "" : "~" + deleted.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Trademark, screenCode = "Tmk-Deleted-QEmail", parentScreenName = ScreenName.TmkTrademarkDeleted, parentKey = "TmkId", parentId = id, parentTable = "TM", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"TM,{id}", quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });
        }

        public async Task<IActionResult> EmailAttyChanged(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var trademark = await _trademarkService.GetByIdAsync(id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, trademark.RespOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = "Atty-Modified",
                ParentScreenName = ScreenName.TmkTrademarktAttyChanged,
                ParentKey = "TmkId",
                ParentId = id,
                ParentTable = "TM",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"TM,{id}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Trademark,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Trademark,
                SharePointRecKey = trademark.CaseNumber + "`" + trademark.Country + (string.IsNullOrEmpty(trademark.SubCase) ? "" : "~" + trademark.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Trademark, screenCode = "Atty-Modified", parentScreenName = ScreenName.TmkTrademarktionAttyChanged, parentKey = "TmkId", parentId = id, parentTable = "TM", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"TM,{id}", quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });
        }

        public async Task<IActionResult> Letter(int id)
        {
            // todo: (fsn) - add check permission
            var trademark = await _trademarkService.GetByIdAsync(id); //make sure that user has permission to this record
            var recordInfo = $"{trademark.CaseNumber} {trademark.Country} {trademark.SubCase}";
            return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "T", screenCode = "Tmk-Letter", recordInfo = recordInfo, recordKey = "TmkId", recordId = id });
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            TmkTrademark? existingRecord = null;
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            var canDelete = false;
            var validateRecordFilter = true;
            if (!hasRespOfficeFilter)
                canDelete = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CanDelete)).Succeeded;
            else
            {
                //make sure that user has permission to this record
                existingRecord = await _trademarkService.GetByIdAsync(id);
                canDelete = (await _authService.AuthorizeAsync(User, existingRecord.RespOffice, TrademarkAuthorizationPolicy.CanDeleteByRespOffice)).Succeeded;
                validateRecordFilter = false;
            }

            if (!canDelete) throw new NoRecordPermissionException();

            var settings = await _settings.GetSetting();
            if (settings.IsWorkflowOn && existingRecord == null)
            {
                existingRecord = await _trademarkService.GetByIdAsync(id);
            }

            var trademark = new TmkTrademark { TmkId = id, tStamp = System.Convert.FromBase64String(tStamp) };
            await _trademarkService.DeleteTrademark(trademark, validateRecordFilter);

            if (settings.IsWorkflowOn)
            {
                var workFlows = new List<WorkflowViewModel>();
                var workflowActions = await _workflowViewModelService.GetTrademarkWorkflowActions(existingRecord, TmkWorkflowTriggerType.RecordDeleted, false);
                workflowActions = workflowActions.Where(a => (a.Workflow.SystemScreen == null || a.Workflow.SystemScreen.ScreenCode.ToLower() == "tmk-workflow")).ToList();
                workflowActions = _workflowViewModelService.ClearTmkBaseWorkflowActions(workflowActions);

                if (workflowActions.Any())
                {
                    //client specific will override the base
                    foreach (var item in workflowActions.Where(wf => !string.IsNullOrEmpty(wf.Workflow.ClientFilter)).ToList())
                    {
                        workflowActions.RemoveAll(bf => string.IsNullOrEmpty(bf.Workflow.ClientFilter) && bf.ActionTypeId == item.ActionTypeId);
                    }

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

                    var emailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)TmkWorkflowActionType.SendEmail).ToList();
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
            return Json(new { id = id });

        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] TmkTrademarkDetailViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);

                var canModify = hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, viewModel.RespOffice, TrademarkAuthorizationPolicy.FullModifyByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded;
                if (!canModify) throw new NoRecordPermissionException();

                var settings = await _settings.GetSetting();
                var oldTrademarkStatus = "";
                var oldTrademark = new TmkTrademark();

                if (viewModel.TmkId > 0)
                {
                    oldTrademark = await _trademarkService.TmkTrademarks.Where(c => c.TmkId == viewModel.TmkId).FirstOrDefaultAsync();
                    oldTrademarkStatus = oldTrademark.TrademarkStatus;
                }

                var dateCreated = DateTime.Now;
                viewModel.CaseNumber = viewModel.CaseNumber.Trim();
                viewModel.CaseNumber = await BuildCaseNumber(viewModel);
                var trademark = _trademarkViewModelService.ConvertViewModelToTmkTrademark(viewModel);
                UpdateEntityStamps(trademark, trademark.TmkId);

                var checkStatusChangeWorkFlow = false;
                var delegationId = 0;
                if (trademark.TmkId > 0)
                {
                    delegationId = await _trademarkService.UpdateTrademark(trademark, dateCreated);
                    checkStatusChangeWorkFlow = true;

                    if (settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User) && (oldTrademark.CaseNumber.ToLower() != trademark.CaseNumber.ToLower() || oldTrademark.Country.ToLower() != trademark.Country.ToLower() || oldTrademark.SubCase.ToLower() != trademark.SubCase.ToLower()))
                    {
                        var oldRecordKey = SharePointViewModelService.BuildRecKey(oldTrademark.CaseNumber,oldTrademark.Country, oldTrademark.SubCase);
                        var newRecordKey = SharePointViewModelService.BuildRecKey(trademark.CaseNumber, trademark.Country, trademark.SubCase);
                        await _sharePointViewModelService.RenameRecordKey(SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Trademark, oldRecordKey, newRecordKey);
                    }
                }

                else
                    await _trademarkService.AddTrademark(
                        trademark, dateCreated
                        // below is only for multiple entities such as pat inventors, gm attorneys; not applicable to tm
                        //string.IsNullOrEmpty(viewModel.RequiredEntities) ? new List<int>() : viewModel.RequiredEntities.Split(',').Select(int.Parse).ToList()
                        );

                if (settings.IsWorkflowOn)
                {
                    var emailUrl = Url.Action("EmailSaveWorkflow");
                    var attyEmailUrl = Url.Action("EmailAttyChanged");
                    var delegatedEmailUrl = Url.Action("EmailDeletedDelegation", "ActionDue");
                    var actionEmailUrl = Url.Action("Email", "ActionDue");

                    var checkAttyChangeWorkFlow = viewModel.OldAttorney1ID != viewModel.Attorney1ID || viewModel.OldAttorney2ID != viewModel.Attorney2ID || viewModel.OldAttorney3ID != viewModel.Attorney3ID || viewModel.OldAttorney4ID != viewModel.Attorney4ID || viewModel.OldAttorney5ID != viewModel.Attorney5ID;
                    var emailWorkflows = await _trademarkViewModelService.ProcessSaveWorkflow(trademark, checkStatusChangeWorkFlow, checkAttyChangeWorkFlow, oldTrademarkStatus, emailUrl, attyEmailUrl, User.GetUserName(), delegationId, delegatedEmailUrl, actionEmailUrl);
                    if (emailWorkflows.Any())
                    {
                        return Json(new { id = trademark.TmkId, sendEmail = true, emailWorkflows });
                    }
                    return Json(new { id = trademark.TmkId });
                }
                return Json(trademark.TmkId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] TmkTrademark viewModel)
        {
            if (ModelState.IsValid)
            {
                var trademark = await _trademarkService.GetByIdAsync(viewModel.TmkId);
                if (trademark != null)
                {
                    var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
                    var canModifyRemarks = hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, trademark.RespOffice, TrademarkAuthorizationPolicy.RemarksOnlyModifyByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.RemarksOnlyModify)).Succeeded;
                    if (!canModifyRemarks) throw new NoRecordPermissionException();

                    trademark.Remarks = viewModel.Remarks;
                    trademark.tStamp = viewModel.tStamp;
                    UpdateEntityStamps(trademark, trademark.TmkId);

                    await _trademarkService.UpdateTrademark(trademark, null);
                    return Json(trademark.TmkId);
                }
                return new NoRecordFoundResult();
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveDeDocket([FromBody] TmkTrademarkDetailViewModel viewModel)
        {
            var settings = await _settings.GetSetting();
            var isDeDocketer = settings.IsDeDocketOn && User.IsDeDocketer(SystemType.Trademark, viewModel.RespOffice ?? "");

            if (!isDeDocketer)
                return Forbid();

            var trademark = _trademarkViewModelService.ConvertViewModelToTmkTrademark(viewModel);

            UpdateEntityStamps(trademark, trademark.TmkId);

            await _trademarkService.UpdateDeDocket(trademark);

            if (settings.IsWorkflowOn)
            {
                var emailUrl = Url.Action("EmailSaveWorkflow");
                var attyEmailUrl = Url.Action("EmailAttyChanged");
                var delegatedEmailUrl = Url.Action("EmailDeletedDelegation", "ActionDue");
                var actionEmailUrl = Url.Action("Email", "ActionDue");

                var checkAttyChangeWorkFlow = viewModel.OldAttorney1ID != viewModel.Attorney1ID || viewModel.OldAttorney2ID != viewModel.Attorney2ID || viewModel.OldAttorney3ID != viewModel.Attorney3ID || viewModel.OldAttorney4ID != viewModel.Attorney4ID || viewModel.OldAttorney5ID != viewModel.Attorney5ID;
                var emailWorkflows = await _trademarkViewModelService.ProcessSaveWorkflow(trademark, false, checkAttyChangeWorkFlow, trademark.TrademarkStatus, emailUrl, attyEmailUrl, User.GetUserName(), 0, delegatedEmailUrl, actionEmailUrl);

                if (emailWorkflows != null && emailWorkflows.Any())
                    return Json(new { id = trademark.TmkId, sendEmail = true, emailWorkflows });
            }

            return Json(trademark.TmkId);
        }

        [HttpGet()]
        public async Task<IActionResult> Copy(int id)
        {
            var trademark = await _trademarkService.TmkTrademarks.Where(t => t.TmkId == id).FirstOrDefaultAsync();
            if (trademark != null)
            {
                var viewModel = new TmkTrademarkCopyViewModel();

                var userCopySettings = await _trademarkService.GetMainCopySettings(User.GetUserIdentifier());
                if (userCopySettings != null)
                {
                    viewModel = JsonConvert.DeserializeObject<TmkTrademarkCopyViewModel>(userCopySettings.Settings);
                }
                viewModel.CopyTmkId = id;
                viewModel.CopyCaseNumber = trademark.CaseNumber;
                viewModel.CopySubCase = trademark.SubCase;
                viewModel.CountryList = await _tmkCountryService.QueryableList.OrderBy(c => c.Country)
                                        .Select(c => new TmkTrademarkCopyCountry { Country = c.Country, CountryName = c.CountryName }).ToListAsync();

                viewModel.CountryRangeList = await GetCountryRanges();
                return PartialView("_CopyTrademark", viewModel);

            }
            return BadRequest();
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CopyTrademark(TmkTrademarkCopyParameters copy)
        {
            var trademark = await _trademarkService.GetByIdAsync(copy.CopyTmkId); //validate permission
            if (trademark == null)
                return BadRequest();

            var ctryList = await _tmkCountryService.QueryableList.Where(c => copy.CopiedCountries.Contains("|" + c.Country + "|"))
                            .Select(c => c.CountryID).ToListAsync();


            var result = await _trademarkService.CopyTrademark(copy.CopyTmkId, copy.CopyCaseNumber, copy.CopySubCase, ctryList,
                                            copy.CopyCaseInfo, copy.CopyRemarks, copy.CopyAssignments, copy.CopyGoods, copy.CopyImages,
                                            copy.CopyKeywords, copy.CopyDesCountries, copy.CopyLicenses, copy.CopyRelatedCases, User.GetUserName(), copy.CopyRelationship, copy.CopyProducts, copy.CopyOwners);

            string message = "";
            if (result.Item1 != "") message += _localizer.GetString("\nAdded trademarks: ") + result.Item1.ToString();
            if (result.Item2 != "") message += _localizer.GetString("\nExisting trademarks: ") + result.Item2.ToString();
            if (result.Item3 != "") message += _localizer.GetString("\nNot added, no required Country Law: ") + result.Item3.ToString();

            var settings = await _settings.GetSetting();
            if (result.Item4 != "" && copy.CopyImages && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
            {
                var sourceRecKey = SharePointViewModelService.BuildRecKey(trademark.CaseNumber, trademark.Country, trademark.SubCase);
                var newTmkIds = result.Item4.ToString().Split(";");

                var graphClient = _sharePointService.GetGraphClient();
                var sourceList = new List<SharePointGraphDriveItemViewModel>();

                //make sure that source is in the doc tables
                if (settings.IsSharePointIntegrationByMetadataOn)
                {
                    sourceList = await graphClient.GetSiteDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Trademark, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                }
                else
                {
                    sourceList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Trademark, sourceRecKey));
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
                            ParentId = copy.CopyTmkId.ToString(),
                            DocLibrary = SharePointDocLibrary.Trademark,
                            DocLibraryFolder = SharePointDocLibraryFolder.Trademark,
                            IsImage = item.DriveItem.Image != null,
                            Author = item.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                        };
                        _sharePointViewModelService.GetListItemValues(sync, item.DriveItem.ListItem);
                        sourceSyncs.Add(sync);
                    }
                    await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), sourceSyncs);

                    foreach (var item in newTmkIds)
                    {
                        var dtnTrademark = await _trademarkService.GetByIdAsync(Convert.ToInt32(item));
                        if (settings.IsSharePointIntegrationByMetadataOn)
                        {
                            var dtnRecKey = SharePointViewModelService.BuildRecKey(dtnTrademark.CaseNumber, dtnTrademark.Country, dtnTrademark.SubCase);
                            var docs = await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Trademark, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field), dtnRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                            if (docs.Any())
                            {
                                docs.Each(d => { d.DataKey = DataKey.Trademark; d.ParentId = copy.CopyTmkId; d.RecordId = Convert.ToInt32(item); });
                                await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetEmail(), docs);
                            };
                        }
                        else
                        {
                            var dtnParentKey = trademark.CaseNumber.ToLower() == dtnTrademark.CaseNumber.ToLower() ? "" : dtnTrademark.CaseNumber;
                            var dtnRecKey = SharePointViewModelService.BuildDesignationRecKey(dtnTrademark.CaseNumber, dtnTrademark.Country, dtnTrademark.SubCase);
                            await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Trademark, sourceRecKey, dtnRecKey, dtnParentKey);

                            var dtnList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Trademark, SharePointViewModelService.BuildRecKey(dtnTrademark.CaseNumber, dtnTrademark.Country, dtnTrademark.SubCase)));
                            var dtnSyncs = new List<SharePointSyncDTO>();
                            foreach (var dtn in dtnList)
                            {
                                var sync = new SharePointSyncDTO
                                {
                                    Id = dtn.DriveItem.Id,
                                    Name = dtn.DriveItem.Name,
                                    ParentId = dtnTrademark.TmkId.ToString(),
                                    DocLibrary = SharePointDocLibrary.Trademark,
                                    DocLibraryFolder = SharePointDocLibraryFolder.Trademark,
                                    IsImage = dtn.DriveItem.Image != null,
                                    Author = dtn.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                                };
                                _sharePointViewModelService.GetListItemValues(sync, dtn.DriveItem.ListItem);
                                dtnSyncs.Add(sync);
                            }
                            await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), dtnSyncs);
                        }

                    }
                }
            }
            //if (message != "") message = _localizer.GetString("Copy results:\n") + message;

            return Json(new { Message = message });
        }

        [HttpGet()]
        public async Task<IActionResult> GetCopySettings()
        {
            var userName = User.GetUserName();
            var list = await _trademarkService.TmkTrademarkCopySettings.Where(s => s.UserName == userName).OrderBy(s => s.FieldDesc).ToListAsync();
            if (list.Count == 0)
            {
                var defaults = await _trademarkService.TmkTrademarkCopySettings.Where(s => string.IsNullOrEmpty(s.UserName)).OrderBy(s => s.FieldDesc).ToListAsync();
                defaults.Each(s => { s.UserName = userName; s.CopySettingId = 0; });
                await _trademarkService.AddCopySettings(defaults);
                list = await _trademarkService.TmkTrademarkCopySettings.Where(s => s.UserName == userName).OrderBy(s => s.FieldDesc).ToListAsync();
            }
            return PartialView("_CopySettings", list);
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopySetting(TmkTrademarkCopySetting setting)
        {
            if (ModelState.IsValid)
            {
                await _trademarkService.UpdateCopySetting(setting);
                return Ok();
            }
            return BadRequest();
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopyMainSetting(string name, bool copy)
        {
            if (ModelState.IsValid)
            {
                var userCopySettings = await _trademarkService.GetMainCopySettings(User.GetUserIdentifier());
                if (userCopySettings != null)
                {
                    var previousCopySetting = JsonConvert.DeserializeObject<TmkTrademarkCopyViewModel>(userCopySettings.Settings);
                    PropertyInfo info = previousCopySetting.GetType().GetProperty(name);
                    if (info != null)
                        info.SetValue(previousCopySetting, copy, null);

                    var inventionCopySetting = JsonConvert.SerializeObject(previousCopySetting);
                    userCopySettings.Settings = inventionCopySetting;
                    await _trademarkService.UpdateMainCopySettings(userCopySettings);


                }
                else
                {
                    var settings = new TmkTrademarkCopyViewModel();
                    PropertyInfo info = settings.GetType().GetProperty(name);
                    if (info != null)
                        info.SetValue(settings, copy, null);

                    userCopySettings = new CPiUserSetting();
                    userCopySettings.UserId = User.GetUserIdentifier();
                    userCopySettings.SettingId = await _trademarkService.GetMainCopySettingId();
                    userCopySettings.Settings = JsonConvert.SerializeObject(settings);
                    await _trademarkService.UpdateMainCopySettings(userCopySettings);
                }
                return Ok();
            }
            return BadRequest();
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> CaseNumberSearchValueMapper(string value)
        {
            var result = await _trademarkService.TmkTrademarks.Where(i => i.CaseNumber == value)
                .Select(i => new CaseNumberLookupViewModel { Id = i.TmkId, CaseNumber = i.CaseNumber }).FirstOrDefaultAsync();
            return Json(result);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> TrademarkNameSearchValueMapper(string value)
        {
            var result = await _trademarkService.TmkTrademarks.Where(t => t.TrademarkName == value)
                .Select(t => new TrademarkNameLookupViewModel { TrademarkName = t.TrademarkName }).FirstOrDefaultAsync();
            return Json(result);
        }

        public async Task<IActionResult> GetRespOfficeList()
        {
            var data = await _trademarkService.GetAllowedRespOffices(new List<string>());
            return Json(data);
        }

        public async Task<IActionResult> GetModifyRespOfficeList()
        {
            var data = await _trademarkService.GetAllowedRespOffices(CPiPermissions.FullModify);
            return Json(data);
        }

        private async Task<List<TmkTrademarkCopyRange>> GetCountryRanges()
        {
            var settings = await _settings.GetSetting();
            var rangeSetting = settings.CountryCopyRanges.Split("~|~");                                                       //      A|A|AZZZZ~|~B|B|BZZZZ~|~C|C|CZZZZZ
            var countryRanges = new List<TmkTrademarkCopyRange>();

            foreach (var settingItem in rangeSetting)
            {
                string[] values = settingItem.Split("|");
                if (values.Count() == 3)
                {
                    countryRanges.Add(new TmkTrademarkCopyRange { RangeLabel = values[0], CountryStart = values[1], CountryEnd = values[2] });
                }
            }
            return countryRanges;
        }


        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var trademark = await _trademarkService.GetByIdAsync(id);
            if (trademark == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = trademark.CreatedBy, dateCreated = trademark.DateCreated, updatedBy = trademark.UpdatedBy, lastUpdate = trademark.LastUpdate, tStamp = trademark.tStamp });
        }

        public async Task<IActionResult> UpdateRecordStamps(int id)
        {
            var trademark = await _trademarkService.GetByIdAsync(id);
            if (trademark != null)
            {
                trademark.UpdatedBy = User.GetUserName();
                trademark.LastUpdate = DateTime.Now;
                await _trademarkService.UpdateTrademark(trademark, DateTime.Now);
            }
            return Ok();
        }

        public bool AnyRenewalDateParametersModified(TmkTrademark param)
        {
            //var trademark = _trademarkViewModelService.ConvertRenewalParameterToTmkTrademark(param);
            return _trademarkService.AnyRenewalDateParametersModified(param);
        }

        [HttpGet]
        public IActionResult GetTrademarkRenewal(TmkTrademarkRenewalParameters param)
        {
            string msg = string.Empty;
            var result = _trademarkService.GetTrademarkRenewal(param);
            result.MessageTitle = _localizer.GetString("Please Confirm");
            result.OkLabel = _localizer.GetString("Ok");
            result.CancelLabel = _localizer.GetString("Cancel");

            if (result.NoOfRenDates == 1)
            {
                if (result.CalcRenewalDate != param.NextRenewalDate)        // prompt only if calculated is not the same as the one on the screen
                {
                    msg = _localizer.GetString("Please confirm computed Renewal Date: {0:dd-MMM-yyyy}.\n\nSelect 'OK' to change Renewal to this value, or select 'Cancel' to enter your own value.");
                    result.Message = string.Format(msg, result.CalcRenewalDate);
                }
                else
                    result.Message = string.Empty;
            }
            else if (result.NoOfRenDates > 1)
            {
                msg = _localizer.GetString("Multiple active versions of the Country Law result in multiple options of Next Renewal Date calculation.\n\nSelect 'OK' to clear the Next Renewal Date and do further verification, or select 'Cancel' to enter your own value.");
                result.Message = msg;
            }

            return Json(result);
        }

        private async Task<DetailPageViewModel<TmkTrademarkDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<TmkTrademarkDetailViewModel>();
            await _delegationService.DelegationSetUp();

            if (User.HasRespOfficeFilter(SystemType.Trademark) || User.HasEntityFilter())
            {
                if (!TmkTrademarks.Any(t => t.TmkId == id))
                {
                    return viewModel;
                }
            }

            viewModel.Detail = await _trademarkViewModelService.CreateViewModelForDetailScreen(id);
            if (viewModel.Detail == null) return viewModel;

            viewModel.PageActions = await GetMorePageActions(viewModel);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            viewModel.AddTrademarkSecurityPolicies(hasRespOfficeFilter);
            if (hasRespOfficeFilter)
            {
                await viewModel.ApplyDetailPagePermission(User, viewModel.Detail.RespOffice, _authService);
            }
            else
            {
                await viewModel.ApplyDetailPagePermission(User, _authService);
            }
            //viewModel.Detail.DefaultImage = await _docViewModelService.GetDefaultImage(SystemType.Trademark, ScreenCode.Trademark, SystemTypeCode.Trademark, "TmkId", id);

            //check default image permission
            //var userAccountSettings = await _userSettingManager.GetUserSetting<UserAccountSettings>(User.GetUserIdentifier());
            //if (viewModel.Detail.DefaultImage != null && !viewModel.Detail.DefaultImage.IsPublic && userAccountSettings.RestrictPrivateDocuments)
            //    viewModel.Detail.DefaultImage = null;

            viewModel.CanGenerateLetter = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CanAccessLetters)).Succeeded;

            this.AddDefaultNavigationUrls(viewModel);

            viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
            viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
            viewModel.LetterScreenUrl = $"{viewModel.LetterScreenUrl}/{id}";
            viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{id}";
            viewModel.Container = _dataContainer;

            //search screen and delete confirmation urls
            viewModel.SearchScreenUrl = Url.Action("Index");
            viewModel.DeleteConfirmationUrl = Url.DeleteConfirmWithCodeLink();

            var setting = await _settings.GetSetting();
            if (setting.IsMapOn)
            {
                viewModel.CanViewMap = true;
                viewModel.MapScreenUrl = Url.Action("Trademark", "Map", new { area = "Shared", id = $"{id}" });
            }
            if (setting.IsShowCustomFieldOn)
            {
                viewModel.Detail.SysCustomFieldSettings = await _trademarkService.GetCustomFields();
            }

            //products permission
            var productPermission = new DetailPagePermission();
            var settings = await _settings.GetSetting();
            var isProductsOn = settings.IsProductsOn && (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CanAccessProducts)).Succeeded;
            if (isProductsOn)
            {
                var canModifyProducts = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.ProductsModify)).Succeeded;

                productPermission.CanAddRecord = canModifyProducts;
                productPermission.CanEditRecord = canModifyProducts;
                productPermission.CanDeleteRecord = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.ProductsCanDelete)).Succeeded; ;
            }
            ViewBag.ProductPermission = productPermission;
            ViewBag.IsProductsOn = isProductsOn;

            if (settings.IsMyFavoriteOn)
            {
                viewModel.Detail.FavoriteCount = _myFavoriteService.GetFavoriteCount(SystemTypeCode.Trademark, "TmkId", id);
                viewModel.Detail.IsFavorite = _myFavoriteService.IsFavorite(SystemTypeCode.Trademark, "TmkId", id, User.GetEmail());
            }
            return viewModel;
        }

        private async Task<DetailPageViewModel<TmkTrademarkDetailViewModel>> PrepareAddScreen(string caseNumber, string country, string subCase)
        {
            var viewModel = new DetailPageViewModel<TmkTrademarkDetailViewModel>();

            viewModel.Detail = await _trademarkViewModelService.CreateViewModelForDetailScreen(0);
            viewModel.Detail.CaseNumber = caseNumber;
            viewModel.Detail.Country = country;
            viewModel.Detail.SubCase = subCase;

            viewModel.AddTrademarkSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            var setting = await _settings.GetSetting();
            if (setting.IsShowCustomFieldOn)
            {
                viewModel.Detail.SysCustomFieldSettings = await _trademarkService.GetCustomFields();
            }
            return viewModel;
        }


        private async Task<string> BuildCaseNumber(TmkTrademarkDetailViewModel model)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsClientMatterOn && model.CaseNumber == "-1")
            {
                Guard.Against.NullOrEmpty(model.MatterNumber, "Matter Number");

                var client = await _clientService.QueryableList.FirstOrDefaultAsync(c => c.ClientID == model.ClientID);
                if (client != null)
                {
                    string divider = settings.ClientMatterDivider;
                    return client.ClientCode + divider + model.MatterNumber;
                }
                throw new NoRecordPermissionException(_localizer[$"{settings.LabelClient} is not on file or you don't have permission to this record."].ToString());
            }
            else
            {
                return model.CaseNumber;
            }
        }

        private async Task<bool> CanHaveDesignatedCountry(string country, string caseType)
        {
            return await _trademarkService.CanHaveDesignatedCountry(country, caseType);
        }

        private async Task<bool> ShowPublicDataTab(string country)
        {
            var settings = await _settings.GetSetting();
            return settings.IsTLOn && await _tlInfoService.HasTL(country);
        }


        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id, string caseNumber, string country, string subCase)
        {
            subCase = subCase ?? "";

            if (id > 0)
            {
                var trademark = await _trademarkService.GetByIdAsync(id);
                if (trademark == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = trademark.TmkId, singleRecord = true, fromSearch = true });
            }
            else if (!string.IsNullOrEmpty(caseNumber) && !string.IsNullOrEmpty(country))
            {
                var trademark = await _trademarkService.TmkTrademarks.FirstOrDefaultAsync(ca => ca.CaseNumber == caseNumber && ca.Country == country && ca.SubCase == subCase);
                if (trademark != null)
                    return RedirectToAction(nameof(Detail), new { id = trademark.TmkId, singleRecord = true, fromSearch = true });
            }


            if ((await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded)
                return RedirectToAction(nameof(Add), new { fromSearch = true, caseNumber = caseNumber, country = country, subCase = subCase });
            else
                return new RecordDoesNotExistResult();
        }

        public async Task<IActionResult> RelatedSearchRequestsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var relatedSearchRequests = (await _searchRequestTrademarkService.QueryableList.Where(rm => rm.TmkId == parentId)
                                 .Select(t => new RelatedSearchRequestViewModel { TmcId = t.Clearance.TmcId, CaseNumber = t.Clearance.CaseNumber, TrademarkTagline = t.Clearance.MarkName, Requestor = t.Clearance.Requestor, DateRequested = t.Clearance.DateRequested, ClearanceStatus = t.Clearance.ClearanceStatus }).ToListAsync()).ToDataSourceResult(request);
            return Json(relatedSearchRequests);
        }

        private async Task<List<DetailPageAction>> GetMorePageActions(DetailPageViewModel<TmkTrademarkDetailViewModel> pagePermission)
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
                }
                else if (pagePermission.Detail.Attorney1Code != null)
                    showStartTimeTrack = true;
                else if (pagePermission.Detail.Attorney2Code != null)
                    showStartTimeTrack = true;
                else if (pagePermission.Detail.Attorney3Code != null)
                    showStartTimeTrack = true;
                else if (pagePermission.Detail.Attorney4Code != null)
                    showStartTimeTrack = true;
                else if (pagePermission.Detail.Attorney5Code != null)
                    showStartTimeTrack = true;

                if (showStartTimeTrack)
                    pageActions.Add(new DetailPageAction { Url = Url.Action("StartTimeTrack", "TimeTracker", new { area = "Shared", id = pagePermission.Detail.TmkId, systemType = "T" }), Label = _localizer[$"Start Timer"], IsPopup = true, IconClass = "fa-clock", ControlId = "StartTimeTrack", IsPageNav = false });
            }

            return pageActions;
        }

        #region Family Tree View

        public IActionResult FamilyLink(int id)
        {
            ViewBag.RecordId = id;
            ViewBag.RecordType = "C";
            ViewBag.TrademarkName = _trademarkService.TmkTrademarks.FirstOrDefault(c => c.TmkId == id).TrademarkName;

            ViewBag.Url = Url.Action("FamilyLinkPrint");

            return PartialView("_FamilyTree");
        }

        [HttpPost]
        public IActionResult FamilyLinkPrint([FromBody] TmkFamilyTreePrintViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                if (Int32.Parse(viewModel.ID) < 0)
                {
                    viewModel.ID = viewModel.ID.Substring(1);
                }

                try
                {
                    return _reportService.GetReport(viewModel, ReportType.TmkFamilyTreePrintScreen).Result;
                }
                catch
                {
                    return BadRequest(_reportService.GetErrorMessage());
                }
            }

            return BadRequest(_reportService.GetUnhandledErrorMessage());
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> GetFamilyTreeDiagram(string paramType, string paramValue)
        {
            List<FamilyTreeDiagramDTO> subTree = new List<FamilyTreeDiagramDTO>();
            FamilyTreeDiagramDTO tree;
            tree = await _trademarkViewModelService.GetFamilyTreeDiagram(paramType, paramValue);
            subTree.Add(tree);
            return Json(subTree);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> GetFamilyTree(string paramType, string paramValue, string id)
        {
            IEnumerable<FamilyTreeDTO> subTree;
            subTree = await _trademarkService.GetFamilyTree(paramType, paramValue, id);
            return Json(subTree);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> GetNodeDetail(string paramType, string paramValue)
        {
            FamilyTreeTmkDTO nodeDetail;
            if (paramType == "F")
            {
                nodeDetail = new FamilyTreeTmkDTO();
                nodeDetail.TrademarkName = paramValue;
            }
            else
                nodeDetail = await _trademarkService.GetNodeDetails(paramType, paramValue);

            nodeDetail.NodeType = paramType;
            return PartialView("_FamilyTreeDetail", nodeDetail);
        }

        public void UpdateNodeParent(int childId, int newParentId, string parentInfo)
        {
            _trademarkService.UpdateParent(childId, newParentId, parentInfo, User.GetUserName());
        }

        #endregion
        [HttpPost]
        public async Task<IActionResult> ExportToPowerPoint(string contentType, string base64, string fileName)
        {
            try
            {
                var ppMS = await _exportHelper.DataToPowerPointMemoryStream(contentType, base64, fileName);
                return File(ppMS.ToArray(), ImageHelper.GetContentType(".pptx"), fileName.Split("|")[0] + ".pptx");
            }
            catch (Exception e)
            {
                var error = e.Message;
            }
            return Ok();
        }
        #region ExportToExcel
        public async Task<IActionResult> GetExportSettings(bool showExport)
        {
            var userId = User.GetUserIdentifier();
            var defaults = GetFirstDefaults();

            defaults = await _exportHelper.GetUserExportDefaultProperties(_exportSettingName, defaults, userId);
            var properties = await _exportHelper.GetExportPropertyNames(typeof(TmkTrademarkSearchResultExportOutputViewModel), _searchResultLocalizer);
            var isSettingDefault = await _exportHelper.ExportScreenHasUserDefault(ScreenCode.Trademark, userId);

            properties.ForEach(p =>
            {
                if (defaults.Any(d => d == p.PropertyName))
                    p.Include = true;
            });
            ViewBag.ShowExport = showExport;
            ViewBag.DefaultSetting = isSettingDefault;
            ViewBag.ScreenCode = ScreenCode.Trademark;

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
            var hasExportSetting = await _exportHelper.ExportScreenHasUserDefault(ScreenCode.Trademark, userId);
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
            var trademarks = _trademarkViewModelService.AddCriteria(mainSearchFilters, TmkTrademarks).ProjectTo<TmkTrademarkSearchResultExportViewModel>();

            if (!string.IsNullOrEmpty(sortField))
            {
                var sort = new SortDescriptor { Member = sortField, SortDirection = sortDirection == "asc" ? ListSortDirection.Ascending : ListSortDirection.Descending };
                trademarks = trademarks.ApplySorting(new List<SortDescriptor> { sort });
            }
            var data = trademarks.ToList();

            data.ForEach(a =>
            {
                var goods = "";
                var ownerNames = "";
                var nextActionDues = "";
                if (a.TrademarkClasses != null && a.TrademarkClasses.Count > 0)
                {
                    a.TrademarkClasses.ForEach(c =>
                    {
                        var good = $"{c.Class} {c.ClassType}/{c.Goods}";
                        goods += good + "; " + $"{Environment.NewLine}";
                    });
                }

                if (goods.Length > Int16.MaxValue)
                {
                    goods = goods.Substring(0, Int16.MaxValue);
                }
                a.Goods = goods;

                if (a.Owners != null && a.Owners.Count > 0)
                {
                    a.Owners.ForEach(o => ownerNames += o + "; ");
                }
                a.OwnerNames = ownerNames;

                if (a.ActionDues != null)
                {
                    a.ActionDues = a.ActionDues.Where(ad => ad.DateTaken == null && ad.Indicator.ToLower() != "reminder" && ad.DueDate >= DateTime.Now.Date).OrderBy(ad => ad.DueDate).ToList();
                    a.ActionDues.ForEach(ad =>
                    {
                        var dueDate = $"{ad.ActionType}/{ad.ActionDue}/{ad.DueDate.FormatToDisplay()}/{ad.Indicator}";
                        nextActionDues += dueDate + "; ";
                    });
                    a.NextActionDues = nextActionDues;
                }
            });

            var exportData = data.AsQueryable().ProjectTo<TmkTrademarkSearchResultExportOutputViewModel>().ToList();
            var userId = User.GetUserIdentifier();
            var defaults = GetFirstDefaults();

            var exportFields = await _exportHelper.GetUserExportDefaultProperties(_exportSettingName, defaults, userId);
            var properties = await _exportHelper.GetExportPropertyNames(typeof(TmkTrademarkSearchResultExportOutputViewModel), _searchResultLocalizer);
            var excludeColumns = new List<string>();
            var imageColumn = "ImageFile";

            properties.ForEach(p =>
            {
                if (!exportFields.Any(d => d == p.PropertyName))
                    excludeColumns.Add(p.PropertyName);
            });

            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn && !excludeColumns.Any(c => c == imageColumn))
            {
                imageColumn = "DriveId";
                if (await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                {
                    var graphClient = _sharePointService.GetGraphClient();
                    excludeColumns.Add("ImageFile");
                    excludeColumns.Remove("SharePointItemDriveId");

                    foreach (var item in exportData)
                    {
                        var image = new DefaultImageViewModel();
                        var recordKey = SharePointViewModelService.BuildRecKey(item.CaseNumber, item.Country, item.SubCase);

                        if (settings.IsSharePointIntegrationByMetadataOn)
                        {
                            image = await graphClient.GetDefaultImageByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Trademark, recordKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                        }
                        else
                        {
                            var folderList = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Trademark, recordKey);
                            image = await graphClient.GetDefaultImage(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, folderList);
                        }
                        if (image != null)
                        {
                            item.SharePointDriveId = image.SharePointDriveId;
                            item.SharePointItemDriveId = image.SharePointDriveItemId;
                        }
                    }
                }
            }


            var imageFolder = _docViewModelService.GetDocumentBasePath();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(exportData, "List", _searchResultLocalizer, true, imageColumn, imageFolder, 50, false, excludeColumns);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), "TrademarkSearchList.xlsx");
        }

        private List<string> GetFirstDefaults()
        {
            var defaults = new List<string>();
            defaults.Add("CaseNumber"); defaults.Add("Country"); defaults.Add("SubCase");
            defaults.Add("CaseType"); defaults.Add("TrademarkName"); defaults.Add("TrademarkStatus"); defaults.Add("AppNumber");
            defaults.Add("FilDate"); defaults.Add("RegNumber"); defaults.Add("RegDate"); defaults.Add("ImageFile");

            return defaults;
        }
        #endregion

    }

}
