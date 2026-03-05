using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Documents;
using R10.Core.Entities.Trademark;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services;
using iText.Commons.Utils;
using R10.Core.Entities.Shared;
using R10.Core.Identity;
using OpenIddict.Validation.AspNetCore;
using R10.Web.Services.SharePoint;
using Microsoft.Extensions.Options;
using R10.Web.Areas.Shared.ViewModels.SharePoint;

namespace R10.Web.Areas.Trademark.Controllers.ActionDue
{
    [Area("Trademark"), Authorize(AuthenticationSchemes = AuthSchemes, Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class ActionDueController : BaseController
    {
        private readonly IActionDueDeDocketService<TmkActionDue, TmkDueDate> _actionDueService;
        private readonly IDueDateService<TmkActionDue, TmkDueDate> _dueDateService;
        private readonly IAuthorizationService _authService;
        private readonly ITmkActionDueViewModelService _actionDueViewModelService;
        private readonly IStringLocalizer<ActionDueResource> _localizer;
        private readonly IReportService _reportService;
        private readonly ISystemSettings<TmkSetting> _settings;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IDeleteLogService _deleteLogService;
        private readonly IEntityService<TmkDueDateDelegation> _dueDateDelegationEntityService;
        private readonly IDelegationService _delegationService;
        private readonly INotificationSettingManager _userSettingManager;
        private readonly IDocumentService _docService;
        private readonly ISharePointViewModelService _sharePointViewModelService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly IParentEntityService<TmkActionType, TmkActionParameter> _actionTypeService;

        private readonly string _dataContainer = "actionDueDetail";
        private const string AuthSchemes = "Identity.Application" + "," + OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme;

        public ActionDueController(IActionDueDeDocketService<TmkActionDue, TmkDueDate> actionDueService,
            IDueDateService<TmkActionDue, TmkDueDate> dueDateService,
            IAuthorizationService authService, ITmkActionDueViewModelService actionDueViewModelService,
            IReportService reportService, IStringLocalizer<ActionDueResource> localizer,
            ISystemSettings<TmkSetting> settings, ITmkTrademarkService trademarkService,
            IDeleteLogService deleteLogService,
            IEntityService<TmkDueDateDelegation> dueDateDelegationEntityService,
            IDelegationService delegationService,
            INotificationSettingManager userSettingManager,
            IDocumentService docService,
            IParentEntityService<TmkActionType, TmkActionParameter> actionTypeService,
            ISharePointViewModelService sharePointViewModelService,
            ISharePointService sharePointService, IOptions<GraphSettings> graphSettings)
        {
            _actionDueService = actionDueService;
            _dueDateService = dueDateService;
            _authService = authService;
            _actionDueViewModelService = actionDueViewModelService;
            _localizer = localizer;
            _reportService = reportService;
            _settings = settings;
            _trademarkService = trademarkService;
            _deleteLogService = deleteLogService;
            _dueDateDelegationEntityService = dueDateDelegationEntityService;
            _delegationService = delegationService;
            _userSettingManager = userSettingManager;
            _docService = docService;
            _actionTypeService = actionTypeService;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
            _sharePointViewModelService = sharePointViewModelService;
        }

        protected IQueryable<TmkActionDue> ActionsDue => _actionDueService.QueryableList;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "actionDueSearch",
                Title = _localizer["Action Due Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded,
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
                PageId = "actionDueSearchResults",
                Title = _localizer["Action Due Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var dueDateFilter = mainSearchFilters.Where(f => f.Property.StartsWith("DueDates.")).ToList();
                var actionsDue = _actionDueViewModelService.AddCriteria(mainSearchFilters, ActionsDue);
                
                var result = await _actionDueViewModelService.CreateViewModelForGrid(request, actionsDue, dueDateFilter);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpGet()]
        public IActionResult Copy(int id)
        {
            var viewModel = new ActionCopyViewModel
            {
                ActId = id,
                CopyDueDates = true,
                CopyRemarks = true,
                CopyDocuments = true
            };
            return PartialView("_Copy", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EditCopied([FromBody] ActionCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var actionDue = _actionDueService.GetByIdAsync(copy.ActId); //validate source permission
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

        private async Task<DetailPageViewModel<TmkActionDueDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<TmkActionDueDetailViewModel>();
            viewModel.Detail = await _actionDueViewModelService.CreateViewModelForDetailScreen(id);
            await _delegationService.DelegationSetUp();

            if (viewModel.Detail != null)
            {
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

                viewModel.CanGenerateLetter = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CanAccessLetters)).Succeeded;
                this.AddDefaultNavigationUrls(viewModel);

                if (await _dueDateService.QueryableList.AnyAsync(dd => dd.ActId == id && dd.DateTaken == null))
                {
                    viewModel.PageActions = await GetMorePageActions(viewModel);
                }

                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.LetterScreenUrl = $"{viewModel.LetterScreenUrl}/{id}";
                viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{id}";
                viewModel.Container = _dataContainer;

                //search screen and delete confirmation urls
                viewModel.SearchScreenUrl = Url.Action("Index");
                //viewModel.DeleteConfirmationUrl = Url.DeleteConfirmWithCodeLink();

                var settings = await _settings.GetSetting();
                if (settings.IsDocumentVerificationOn)
                {
                    var hasDocVerification = false;
                    //DocVerification is linked from main record                 
                    var docVerification = await _docService.GetDocVerification(SystemTypeCode.Trademark, viewModel.Detail.ActId, viewModel.Detail.TmkId);
                    hasDocVerification = docVerification != null;

                    if (hasDocVerification)
                    {
                        viewModel.Detail.ShowVerifyAction = true;
                    }

                    if ((viewModel.Detail.CreatedBy != User.GetUserName() && (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.DocumentVerificationModify)).Succeeded)) { viewModel.Detail.CanVerifyAction = true; }
                }
            }
            return viewModel;
        }

        private async Task<List<DetailPageAction>> GetMorePageActions(DetailPageViewModel<TmkActionDueDetailViewModel> pagePermission)
        {
            var settings = await _settings.GetSetting();
            var pageActions = new List<DetailPageAction>();
            var isDelegationOn = settings.IsDelegationOn;
            if (isDelegationOn && ((pagePermission.CanEditRecord && !pagePermission.CanEditRemarksOnly) || User.GetUserType() == CPiUserType.Attorney || (settings.IsDeDocketOn && User.IsDeDocketer(SystemType.Trademark, pagePermission.Detail.RespOffice))))
                pageActions.Add(new DetailPageAction
                {
                    Url = Url.Action("DelegateDueDate", "ActionDue", new { area = "Trademark", actId = pagePermission.Detail.ActId, caseId = pagePermission.Detail.TmkId }),
                    Label = _localizer[$"Delegate"],
                    IconClass = _dueDateDelegationEntityService.QueryableList.Any(c => c.ActId == pagePermission.Detail.ActId) ? "fa-users delegation-icon-" + pagePermission.Detail.ActId.ToString() : "fa-user delegation-icon-" + pagePermission.Detail.ActId.ToString(),
                    ControlId = "delegateActionButton"
                });

            return pageActions;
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
                Title = _localizer["Action Due Detail"].ToString(),
                RecordId = id,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail
            };

            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                ViewBag.IsAuthenticatedToSharePoint = await _sharePointViewModelService.IsAuthenticatedToSharePoint(User);
            }

            if (Request.IsAjax())
            {
                if (!singleRecord && !fromSearch)
                    model.Page = PageType.DetailContent;

                return PartialView("Index", model);
            }

            return View("Index", model);
        }

        private async Task<DetailPageViewModel<TmkActionDueDetailViewModel>> PrepareAddScreen(int parentId, int actionTypeId = 0)
        {
            var viewModel = new DetailPageViewModel<TmkActionDueDetailViewModel>();

            viewModel.Detail = await _actionDueViewModelService.CreateViewModelForDetailScreen(0);
            if (parentId > 0)
            {
                var detail = await _actionDueViewModelService.TmkInfo.Where(t => t.TmkId == parentId).ProjectTo<TmkActionDueDetailViewModel>().SingleOrDefaultAsync();
                if (detail != null)
                {
                    viewModel.Detail = detail;
                }
            }

            if (actionTypeId > 0)
            {
                var actionType = await _actionTypeService.QueryableList.Where(at => at.ActionTypeID == actionTypeId).FirstOrDefaultAsync();
                if (actionType != null)
                {
                    viewModel.Detail.ActionType = actionType.ActionType;
                    viewModel.Detail.ActionTypeID = actionType.ActionTypeID;
                }
            }

            viewModel.AddTrademarkSecurityPolicies(false);
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Action Due Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] TmkActionDuePrintViewModel tmkActionDuePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(tmkActionDuePrintModel, ReportType.TmkActionDuePrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add(bool fromSearch = false, int parentId = 0, int actionTypeId = 0)
        {
            var page = await PrepareAddScreen(parentId, actionTypeId);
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
                Title = _localizer["New Action Due"].ToString(),
                RecordId = detail.ActId,
                //SingleRecord = singleRecord || !Request.IsAjax(),
                //ActiveTab = tab,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch,
                AfterInsert = "tmkActionDuePage.afterInsert"
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);

        }

        public async Task<IActionResult> Email(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var actionDue = await _actionDueViewModelService.CreateViewModelForDetailScreen(id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, actionDue.RespOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = "Act-QEmail",
                ParentScreenName = ScreenName.TmkActionDue,
                ParentKey = "ActId",
                ParentId = id,
                ParentTable = "TMAct",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"TM,{actionDue.TmkId}|TMAct,{id}",
                SharePointDocLibrary = SharePointDocLibrary.Trademark,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Action,
                SharePointRecKey = actionDue.CaseNumber + "`" + actionDue.Country + (string.IsNullOrEmpty(actionDue.SubCase) ? "" : "~" + actionDue.SubCase) + "~" + actionDue.ActionType + "~" + ((DateTime?)actionDue.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Trademark, screenCode = "Act-QEmail", parentScreenName = ScreenName.TmkActionDue, parentKey = "ActId", parentId = id, parentTable = "TMAct", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"TM,{actionDue.TmkId}|TMAct,{id}" });
        }

        public async Task<IActionResult> EmailSaveWorkflow(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var actionDue = await _actionDueViewModelService.CreateViewModelForDetailScreen(id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, actionDue.RespOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();
            
            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = "Act-QEmail",
                ParentScreenName = ScreenName.TmkActionDue,
                ParentKey = "ActId",
                ParentId = id,
                ParentTable = "TMAct",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"TM,{actionDue.TmkId}|TMAct,{id}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Trademark,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Action,
                SharePointRecKey = actionDue.CaseNumber + "`" + actionDue.Country + (string.IsNullOrEmpty(actionDue.SubCase) ? "" : "~" + actionDue.SubCase) + "~" + actionDue.ActionType + "~" + ((DateTime?)actionDue.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Trademark, screenCode = "Act-QEmail", parentScreenName = ScreenName.TmkActionDue, parentKey = "ActId", parentId = id, parentTable = "TMAct", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"TM,{actionDue.TmkId}|TMAct,{id}", quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });
        }

        public async Task<IActionResult> EmailDeleted(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var deleted = await _deleteLogService.TmkActionsDueDeleted.FirstOrDefaultAsync(d => d.ActId == id);

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = "Act-Deleted-QEmail",
                ParentScreenName = ScreenName.TmkActionDueDeleted,
                ParentKey = "ActId",
                ParentId = id,
                ParentTable = "TMAct",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"TM,{deleted.TmkId}|TMAct,{id}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Trademark,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Action,
                SharePointRecKey = deleted.CaseNumber + "`" + deleted.Country + (string.IsNullOrEmpty(deleted.SubCase) ? "" : "~" + deleted.SubCase) + "~" + deleted.ActionType + "~" + ((DateTime?)deleted.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Trademark, screenCode = "Act-Deleted-QEmail", parentScreenName = ScreenName.TmkActionDueDeleted, parentKey = "ActId", parentId = id, parentTable = "TMAct", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"TM,{deleted.TmkId}|TMAct,{id}", quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });
        }

        public async Task<IActionResult> EmailDueDate(int id)
        {
            var action = await _actionDueService.QueryableList.Include(a => a.TmkTrademark).FirstOrDefaultAsync(a => a.DueDates.Any(dd => dd.DDId == id));
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, action.TmkTrademark.RespOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = "Act-DueDate-QEmail",
                ParentScreenName = ScreenName.TmkActionDueDate,
                ParentKey = "DDId",
                ParentId = id,
                ParentTable = "TMActDueDate",
                IncludeImages = true,
                RoleLink = $"TM,{action.TmkTrademark.TmkId}|TMAct,{action.ActId}|TmkActDueDate,{id}",
                SharePointDocLibrary = SharePointDocLibrary.Trademark,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Action,
                SharePointRecKey = action.CaseNumber + "`" + action.Country + (string.IsNullOrEmpty(action.SubCase) ? "" : "~" + action.SubCase) + "~" + action.ActionType + "~" + ((DateTime?)action.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Trademark, screenCode = "Act-DueDate-QEmail", parentScreenName = ScreenName.TmkActionDueDate, parentKey = "DDId", parentId = id, parentTable = "TMActDueDate", includeImages = true, roleLink = $"TM,{action.TmkTrademark.TmkId}|TMAct,{action.ActId}|TmkActDueDate,{id}" });
        }

        public async Task<IActionResult> EmailDueDateDedocket(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var action = await _actionDueService.QueryableList.Include(a => a.TmkTrademark).FirstOrDefaultAsync(a => a.DueDates.Any(dd => dd.DeDocketOutstanding.DeDocketId == id));
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, action.TmkTrademark.RespOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = "Act-DeDocket-QEmail",
                ParentScreenName = ScreenName.TmkActionDueDateDedocket,
                ParentKey = "DedocketId",
                ParentId = id,
                ParentTable = "TmkActDueDate",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"TM,{action.TmkTrademark.TmkId}|TMAct,{action.ActId}|TmkActDueDate,{id}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Trademark,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Action,
                SharePointRecKey = action.CaseNumber + "`" + action.Country + (string.IsNullOrEmpty(action.SubCase) ? "" : "~" + action.SubCase) + "~" + action.ActionType + "~" + ((DateTime?)action.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Trademark, screenCode = "Act-DeDocket-QEmail", parentScreenName = ScreenName.TmkActionDueDateDedocket, parentKey = "DedocketId", parentId = id, parentTable = "TmkActDueDate", sendImmediately = sendImmediately, qeSetupId = qeSetupId, includeImages = true, roleLink = $"TM,{action.TmkTrademark.TmkId}|TMAct,{action.ActId}|TmkActDueDate,{id}", quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });
        }

        public async Task<IActionResult> DelegateDueDate(int actId, int? ddId, int? caseId)
        {
            if (caseId == null)
                caseId = _actionDueService.QueryableList.FirstOrDefault(c => c.ActId == actId)?.TmkId;
            var delegationOpts = _delegationService.GetAvaliableGroupAndUser(SystemType.Trademark, caseId);

            var viewModel = _dueDateService.QueryableList.Where(c => c.DDId == ddId).ProjectTo<DueDateDelegationViewModel>().FirstOrDefault(c => c.DDId == ddId);
            if (viewModel == null)
            {
                viewModel = _actionDueService.QueryableList.Where(c => c.ActId == actId).ProjectTo<DueDateDelegationViewModel>().FirstOrDefault(c => c.ActId == actId);
            }
            else
            {
                viewModel.ActId = null;
            }

            if (viewModel != null)
                viewModel.DelegationOptions = delegationOpts;
            //var caseId = _actionDueService.QueryableList.FirstOrDefault(c => c.ActId == actId).TmkId;

            var groups = _delegationService.GetGroups();
            var users = _delegationService.GetUsers();

            var delegations = _dueDateDelegationEntityService.QueryableList.ProjectTo<DueDateDelegationViewModelDetail>().Where(c => ddId == null ? (c.ActId == actId) : (c.DDId == ddId)).ToList();
            var currentGroups = delegations.Where(c => c.GroupId != null).ToList();
            currentGroups.ForEach(c => c.Name = groups.FirstOrDefault(d => d.Id == c.GroupId)?.Name);
            currentGroups.ForEach(c => c.Id = c.GroupId.ToString());
            var currentUsers = delegations.Where(c => c.UserId != null).ToList();
            currentUsers.ForEach(c => c.Name = users.FirstOrDefault(d => d.Id == c.UserId)?.FirstName + " " + users.FirstOrDefault(d => d.Id == c.UserId)?.LastName + "(" + users.FirstOrDefault(d => d.Id == c.UserId)?.Email + ")");
            currentUsers.ForEach(c => c.Id = c.UserId);
            currentGroups.AddRange(currentUsers);

            if (viewModel != null)
                viewModel.CurrentDelegations = currentGroups;

            //viewModel.DelegationOptions = _delegationService.GetAvaliableGroupAndUser(SystemType.Trademark, caseId);

            return PartialView("_DueDateDelegation", viewModel);
        }

        [HttpPost]
        public async Task<JsonResult> SaveDelegation(int? actId, int? ddId, string id, bool added)
        {
            int? groupId = null;
            int parseInt;
            string? userId = null;
            if (int.TryParse(id, out parseInt))
            {
                groupId = parseInt;
            }
            else
            {
                userId = id;
            }
            var delegation = _dueDateDelegationEntityService.QueryableList.FirstOrDefault(c => ((c.ActId == null && actId == null) || c.ActId == actId) && ((c.DDId == null && ddId == null) || c.DDId == ddId) && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId));
            if (actId == null)
            {
                if (added && delegation == null)
                {
                    //add 
                    await _dueDateDelegationEntityService.Add(new TmkDueDateDelegation { ActId = actId, DDId = ddId, GroupId = groupId, UserId = userId, NotificationSent = 0, CreatedBy = User.GetUserName(), DateCreated = DateTime.Now, UpdatedBy = User.GetUserName(), LastUpdate = DateTime.Now });
                    return Json(new { success = true, message = "Delegation added successfully." });
                }
                else if (!added && delegation != null)
                {
                    //delete
                    await _dueDateDelegationEntityService.Delete(delegation);
                    return Json(new { success = true, message = "Delegation deleted successfully." });
                }
                else
                {
                    return Json(new { success = true, message = "No Update Needed." });
                }
            }
            else
            {
                var delegations = _dueDateDelegationEntityService.QueryableList;
                if (added && delegation == null)
                {
                    //add
                    List<TmkDueDateDelegation> addedDelegations = new List<TmkDueDateDelegation>();
                    addedDelegations.Add(new TmkDueDateDelegation { ActId = actId, DDId = ddId, GroupId = groupId, UserId = userId, NotificationSent = 0, CreatedBy = User.GetUserName(), DateCreated = DateTime.Now, UpdatedBy = User.GetUserName(), LastUpdate = DateTime.Now });

                    var duedates = _dueDateService.QueryableList.Where(c => c.ActId == actId && c.DateTaken == null);
                    foreach (var duedate in duedates)
                    {
                        if (!delegations.Any(c => (c.DDId == duedate.DDId && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId))))
                        {
                            addedDelegations.Add(new TmkDueDateDelegation { ActId = null, DDId = duedate.DDId, GroupId = groupId, UserId = userId, NotificationSent = 0, CreatedBy = User.GetUserName(), DateCreated = DateTime.Now, UpdatedBy = User.GetUserName(), LastUpdate = DateTime.Now });
                        }
                    }

                    await _dueDateDelegationEntityService.Add(addedDelegations);
                    return Json(new { success = true, message = "Delegations added successfully." });
                }
                else if (!added && delegation != null)
                {
                    //delete
                    List<TmkDueDateDelegation> deletedDelegations = new List<TmkDueDateDelegation>();
                    deletedDelegations.Add(delegation);

                    var duedates = _dueDateService.QueryableList.Where(c => c.ActId == actId && c.DateTaken == null);
                    foreach (var duedate in duedates)
                    {
                        if (delegations.Any(c => (c.DDId == duedate.DDId && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId))))
                        {
                            deletedDelegations.Add(delegations.First(c => (c.DDId == duedate.DDId && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId))));
                        }
                    }

                    await _dueDateDelegationEntityService.Delete(deletedDelegations);
                    return Json(new { success = true, message = "Delegations deleted successfully." });
                }
                else
                {
                    return Json(new { success = true, message = "No Update Needed." });
                }
            }

            return Json(new { success = false, message = "Error updating widget." });
        }

        public async Task<IActionResult> Letter(int id)
        {
            // todo: (fsn) - add check permission
            var actdue = await _actionDueService.GetByIdAsync(id); //make sure that user has permission to this record
            var recordInfo = $"{actdue.CaseNumber} {actdue.Country} {actdue.SubCase} - {actdue.ActionType} {actdue.BaseDate.ToString("dd-MMM-yyyy")}";
            return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "T", screenCode = "Act-Letter", recordInfo = recordInfo, recordKey = "ActId", recordId = id });
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var settings = await _settings.GetSetting();

            var existingRecord = await _actionDueService.QueryableList.Where(a => a.ActId == id).Include(a => a.TmkTrademark).FirstOrDefaultAsync();
            if (settings.IsDocumentVerificationOn || settings.IsWorkflowOn)
            {
                if (settings.IsDocumentVerificationOn && existingRecord != null)
                {
                    //Update ActId to ActionTypeID in tblDocVerification before removing tblPatActionDue record
                    var actionTypeId = await _actionTypeService.QueryableList.Where(a => EF.Functions.Like(a.ActionType, existingRecord.ActionType)).Select(a => a.ActionTypeID).FirstOrDefaultAsync();
                    if (actionTypeId > 0)
                    {
                        await _docService.UpdateVerificationActionTypeId(SystemTypeCode.Trademark, existingRecord.TmkId, id, actionTypeId);
                    }
                }
                
                if (settings.IsWorkflowOn && existingRecord != null)
                {
                    var openDelegatedDdIds = await _trademarkService.GetDelegatedDdIds(2, new int[] { id });

                    //delete after above query
                    await _actionDueService.Delete(new TmkActionDue { ActId = id, UpdatedBy = User.GetUserName(), tStamp = System.Convert.FromBase64String(tStamp) });

                    var emailUrl = Url.Action("EmailDeleted");
                    var delegatedEmailUrl = Url.Action("EmailDeletedDelegation", "ActionDue");
                    var emailWorkflows = await _actionDueViewModelService.DeletedActionDueWorkflow(existingRecord, emailUrl, delegatedEmailUrl, openDelegatedDdIds);
                    if (emailWorkflows.Any())
                        return Json(new { id = id, sendEmail = true, emailUrl, emailWorkflows });
                }
            }
            else
                await _actionDueService.Delete(new TmkActionDue { ActId = id, UpdatedBy = User.GetUserName(), tStamp = System.Convert.FromBase64String(tStamp) });

            return Ok();
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] TmkActionDueDetailViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                var openDelegatedDdIds = new List<LookupIntDTO>();
                var actionDue = _actionDueViewModelService.ConvertViewModelToActionDue(viewModel);
                UpdateEntityStamps(actionDue, actionDue.ActId);

                var newAction = false;
                var settings = await _settings.GetSetting();
                DateTime? oldResponseDate = null;
                var isDateVerifiedChanged = false;

                if (actionDue.ActId > 0)
                {
                    if (settings.IsWorkflowOn)
                    {
                        oldResponseDate = (await _actionDueService.GetByIdAsync(actionDue.ActId)).ResponseDate;
                        if (actionDue.ResponseDate != null)
                            openDelegatedDdIds = await _trademarkService.GetDelegatedDdIds(2, new int[] { actionDue.ActId });
                    }

                    var oldActionDue = await _actionDueService.GetByIdAsync(actionDue.ActId);
                    if (settings.IsDocumentVerificationOn)
                    {
                        var oldDateVerified = oldActionDue.DateVerified;
                        var oldActionType = oldActionDue.ActionType;
                        //If action type changed, clear verified fields
                        if (viewModel.ActionType != oldActionType)
                        {
                            actionDue.DateVerified = null;
                            actionDue.VerifiedBy = null;
                            actionDue.VerifierId = null;
                        }
                        //Update Verified Date if changed                        
                        if (oldDateVerified != actionDue.DateVerified && actionDue.DateVerified != null)
                        {
                            actionDue.VerifiedBy = actionDue.UpdatedBy;
                            actionDue.VerifierId = User.GetUserIdentifier();
                            isDateVerifiedChanged = true;
                        }
                    }

                    await _actionDueService.Update(actionDue);

                    if (settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User) &&
                        (oldActionDue.CaseNumber.ToLower() != actionDue.CaseNumber.ToLower() || oldActionDue.Country.ToLower() != actionDue.Country.ToLower() || oldActionDue.SubCase.ToLower() != actionDue.SubCase.ToLower() ||
                         oldActionDue.ActionType.ToLower() != actionDue.ActionType.ToLower() || oldActionDue.BaseDate != actionDue.BaseDate))
                    {
                        var oldRecordKey = SharePointViewModelService.BuildActionRecKey(oldActionDue.CaseNumber, oldActionDue.Country, oldActionDue.SubCase, oldActionDue.ActionType, oldActionDue.BaseDate);
                        var newRecordKey = SharePointViewModelService.BuildActionRecKey(actionDue.CaseNumber, actionDue.Country, actionDue.SubCase, actionDue.ActionType, actionDue.BaseDate);
                        await _sharePointViewModelService.RenameRecordKey(SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Action, oldRecordKey, newRecordKey);
                    }

                    //Set IsVerified to true if user entered DateVerified
                    if (isDateVerifiedChanged)
                    {
                        var docList = await _docService.DocDocuments
                                                        .Where(d => d.DocVerifications.Any(v => v.ActId == actionDue.ActId)
                                                            && d.DocFolder.SystemType.ToLower() == SystemTypeCode.Trademark.ToLower()
                                                            && d.DocFolder.DataKey.ToLower() == "tmkid"
                                                            && d.DocFolder.ScreenCode.ToLower() == ScreenCode.Trademark.ToLower())
                                                        .Include(d => d.DocFolder).Include(d => d.DocFile).Distinct().ToListAsync();
                        if (docList != null && docList.Count > 0)
                        {
                            var graphClient = _sharePointService.GetGraphClient();
                            var site = graphClient.GetSiteWithLists(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName).Result;
                            foreach (var doc in docList)
                            {
                                if (!doc.IsVerified)
                                {
                                    doc.IsVerified = true;
                                    await _docService.UpdateDocuments(actionDue.UpdatedBy, new List<DocDocument>() { doc }, new List<DocDocument>(), new List<DocDocument>(), doc.DocFolder);

                                    if (settings.IsSharePointIntegrationOn)
                                    {
                                        var driveItemId = doc.DocFile.DriveItemId;
                                        var docLibrary = _sharePointViewModelService.GetDocLibraryFromSystemTypeCode(doc.DocFolder.SystemType);
                                        var list = site.Lists.Where(l => l.Name == docLibrary).FirstOrDefault();

                                        if (list != null)
                                        {
                                            await graphClient.MarkVerified(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, docLibrary, driveItemId, site.Id, list.Id);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                else
                {
                    var copySharePointFiles = false;
                    var copySourceId = 0;
                    if (!string.IsNullOrEmpty(viewModel.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<ActionCopyViewModel>(viewModel.CopyOptions);
                        if (copyOptions.CopyDueDates)
                        {
                            var dueDates = await _dueDateService.QueryableList.AsNoTracking().Where(p => p.ActId == copyOptions.ActId).ToListAsync();
                            dueDates.Each(p => {
                                p.ActId = 0;
                                p.DDId = 0;
                                p.CreatedBy = actionDue.CreatedBy;
                                p.UpdatedBy = actionDue.UpdatedBy;
                                p.DateCreated = actionDue.DateCreated;
                                p.LastUpdate = actionDue.LastUpdate;
                            });
                            actionDue.DueDates = new List<TmkDueDate>();
                            actionDue.DueDates.AddRange(dueDates);
                        }
                        if (copyOptions.CopyDocuments)
                        {
                            copySharePointFiles = settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User);
                            copySourceId = copyOptions.ActId;

                            if (!settings.IsSharePointIntegrationOn)
                            {
                                var documents = await _docService.DocFolders.Where(f => f.SystemType == SystemTypeCode.Trademark && f.DataKey == "ActId" && f.DataKeyValue == copyOptions.ActId).Include(f => f.DocDocuments).ToListAsync();
                                if (documents.Count > 0)
                                {
                                    actionDue.DocFolders = new List<DocFolder>();
                                    actionDue.DocFolders.AddRange(documents);
                                }
                            }
                        }
                    }
                    await _actionDueService.Add(actionDue);
                    
                    //only when add is a success
                    if (copySharePointFiles)
                    {
                        var sourceRecord = await _actionDueService.GetByIdAsync(copySourceId);
                        var sourceRecKey = SharePointViewModelService.BuildActionRecKey(sourceRecord.CaseNumber, sourceRecord.Country, sourceRecord.SubCase, sourceRecord.ActionType, sourceRecord.BaseDate);

                        var graphClient = _sharePointService.GetGraphClient();
                        var sourceList = new List<SharePointGraphDriveItemViewModel>();

                        //make sure that source is in the doc tables
                        if (settings.IsSharePointIntegrationByMetadataOn)
                        {
                            sourceList = await graphClient.GetSiteDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Action, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                        }
                        else
                        {
                            sourceList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Action, sourceRecKey));
                        }
                        if (sourceList.Any()) {
                            var sourceSyncs = new List<SharePointSyncDTO>();
                            foreach (var item in sourceList)
                            {
                                var sync = new SharePointSyncDTO
                                {
                                    Id = item.DriveItem.Id,
                                    Name = item.DriveItem.Name,
                                    ParentId = sourceRecord.ActId.ToString(),
                                    DocLibrary = SharePointDocLibrary.Trademark,
                                    DocLibraryFolder = SharePointDocLibraryFolder.Action,
                                    IsImage = item.DriveItem.Image != null,
                                    Author = item.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                                };
                                _sharePointViewModelService.GetListItemValues(sync, item.DriveItem.ListItem);
                                sourceSyncs.Add(sync);
                            }
                            await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), sourceSyncs);

                            if (settings.IsSharePointIntegrationByMetadataOn)
                            {
                                var dtnRecKey = SharePointViewModelService.BuildActionRecKey(actionDue.CaseNumber, actionDue.Country, actionDue.SubCase, actionDue.ActionType, actionDue.BaseDate);
                                var docs = await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Action, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field), dtnRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                                if (docs.Any())
                                {
                                    docs.Each(d => { d.DataKey = DataKey.Action; d.ParentId = sourceRecord.ActId; d.RecordId = actionDue.ActId; });
                                    await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetEmail(), docs);
                                };
                            }
                            else
                            {
                                var dtnParentKey = sourceRecord.CaseNumber.ToLower() == actionDue.CaseNumber.ToLower() ? "" : actionDue.CaseNumber;
                                var dtnRecKey = SharePointViewModelService.BuildActionCopyRecKey(actionDue.Country, actionDue.SubCase, actionDue.ActionType, actionDue.BaseDate);
                                await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Action, sourceRecKey, dtnRecKey, dtnParentKey);
                                var dtnList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Action, SharePointViewModelService.BuildActionRecKey(actionDue.CaseNumber, actionDue.Country, actionDue.SubCase, actionDue.ActionType, actionDue.BaseDate)));
                                var dtnSyncs = new List<SharePointSyncDTO>();
                                foreach (var item in dtnList)
                                {
                                    var sync = new SharePointSyncDTO
                                    {
                                        Id = item.DriveItem.Id,
                                        Name = item.DriveItem.Name,
                                        ParentId = actionDue.ActId.ToString(),
                                        DocLibrary = SharePointDocLibrary.Trademark,
                                        DocLibraryFolder = SharePointDocLibraryFolder.Action,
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
                    newAction = true;

                    if (viewModel.ActionTypeID > 0 && actionDue.ActId > 0 && settings.IsDocumentVerificationOn)
                    {
                        //Update ActionTypeID to ActId in tblDocVerification after creating tblPatActionDue record
                        await _docService.UpdateVerificationActId(SystemTypeCode.Trademark, actionDue.TmkId, actionDue.ActId, (int)viewModel.ActionTypeID);
                    }
                }

                if (settings.IsWorkflowOn)
                {
                    if (newAction || (oldResponseDate == null && actionDue.ResponseDate != null))
                    {
                        var emailUrl = Url.Action("EmailSaveWorkflow");
                        var emailWorkflows = await _actionDueViewModelService.NewOrCompletedActionWorkflow(actionDue, emailUrl, newAction);

                        if (openDelegatedDdIds.Any())
                        {
                            emailUrl = Url.Action("EmailDueDateDelegation", "ActionDue");
                            var delegatedTaskEmailWorkflow = await _actionDueViewModelService.CompletedDelegatedTaskWorkflow(actionDue.ActId, emailUrl, openDelegatedDdIds);
                            if (delegatedTaskEmailWorkflow.Any())
                            {
                                emailWorkflows.AddRange(delegatedTaskEmailWorkflow);
                            }
                        }

                        if (emailWorkflows.Any())
                        {
                            return Json(new { id = actionDue.ActId, sendEmail = true, emailUrl = "", emailWorkflows });
                        }
                    }
                }
                return Json(actionDue.ActId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.RemarksOnlyModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] TmkActionDue actionDue)
        {
            UpdateEntityStamps(actionDue, actionDue.ActId);
            await _actionDueService.UpdateRemarks(actionDue);
            return Json(actionDue.ActId);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveDeDocket([FromBody] TmkActionDueDetailViewModel viewModel)
        {
            var settings = await _settings.GetSetting();
            var isDeDocketer = settings.IsDeDocketOn && User.IsDeDocketer(SystemType.Trademark, viewModel.RespOffice ?? "");

            if (!isDeDocketer)
                return Forbid();

            var actionDue = _actionDueViewModelService.ConvertViewModelToActionDue(viewModel);

            UpdateEntityStamps(actionDue, actionDue.ActId);

            await _actionDueService.UpdateDeDocket(actionDue);

            //if (settings.IsWorkflowOn)
            //{

            //}

            return Json(actionDue.ActId);
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var actionDue = await _actionDueService.GetByIdAsync(id);
            if (actionDue == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = actionDue.CreatedBy, dateCreated = actionDue.DateCreated, updatedBy = actionDue.UpdatedBy, lastUpdate = actionDue.LastUpdate, tStamp = actionDue.tStamp });
        }

        public async Task<IActionResult> UpdateRecordStamps(int id)
        {
            var actionDue = await _actionDueService.GetByIdAsync(id);
            if (actionDue != null)
            {
                actionDue.UpdatedBy = User.GetUserName();
                actionDue.LastUpdate = DateTime.Now;
                await _actionDueService.Update(actionDue);
            }

            return Ok();
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> CaseNumberSearchValueMapper(string value)
        {
            var result = await _actionDueViewModelService.CaseNumberSearchValueMapper(ActionsDue, value);
            return Json(result);
        }

        public async Task<IActionResult> GetTmkInfo(string caseNumber, string country, string subCase)
        {
            if (string.IsNullOrEmpty(subCase))
                subCase = "";

            var tmks = await _actionDueViewModelService.GetTmkInfoList(caseNumber, country, subCase);
            return Json(tmks);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var list = await QueryHelper.BuildQueryableStringPicklist(ActionsDue, property, text, filterType, requiredRelation).ToListAsync();
            var result = list.Select(d => new Dictionary<string, string> { { property, d } });
            return Json(result);
        }

        public async Task<IActionResult> GetCaseTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(ad => new { CaseType = ad.TmkTrademark.CaseType }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetStatusList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(ad => new { TrademarkStatus = ad.TmkTrademark.TrademarkStatus }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAppNumberList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(ad => new { AppNumber = ad.TmkTrademark.AppNumber }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetRespOfficeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(ad => new { RespOffice = ad.TmkTrademark.RespOffice }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(s => new AttorneyListViewModel { AttorneyCode = s.Responsible.AttorneyCode, AttorneyName = s.Responsible.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAttorneyNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(s => new AttorneyListViewModel { AttorneyName = s.Responsible.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(c => new { Country = c.Country, CountryName = c.TmkCountry.CountryName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetTmkCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", string caseNumber = "")
        {
            return await GetPicklistData(_actionDueViewModelService.TmkInfo.Where(t => t.CaseNumber == caseNumber).ProjectTo<CountryLookupViewModel>(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetTmkSubCaseList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", string caseNumber = "", string country = "")
        {
            return await GetPicklistData(_actionDueViewModelService.TmkInfo.Where(t => t.CaseNumber == caseNumber && t.Country == country), request, property, text, filterType, requiredRelation, true);
        }

        public async Task<IActionResult> GetTrademarkNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(ad => new { TrademarkName = ad.TmkTrademark.TrademarkName }), request, property, text, filterType, requiredRelation, false);
        }

        public IActionResult GetVerifyDisplayList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var list = new List<LookupDTO>();
            list.Add(new LookupDTO { Text = _localizer["All"], Value = "A" });
            list.Add(new LookupDTO { Text = _localizer["For Verify"], Value = "1" });
            list.Add(new LookupDTO { Text = _localizer["Not For Verify"], Value = "0" });
            list.Add(new LookupDTO { Text = _localizer["Verified"], Value = "2" });
            return Json(list);
        }

        //zoom from country trademark
        [HttpGet()]
        public async Task<IActionResult> DetailFromMain(int id)
        {
            if (id > 0)
            {
                var actionDue = await _actionDueService.GetByIdAsync(id);
                if (actionDue == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = actionDue.ActId, singleRecord = false, fromSearch = true });
            }
            return new RecordDoesNotExistResult();
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id, int parentId, int actionTypeId = 0)
        {
            if (id > 0)
            {
                Guard.Against.NoRecordPermission(await _actionDueService.QueryableList.AnyAsync(d => d.ActId == id));
                return RedirectToAction(nameof(Detail), new { id = id, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true, parentId = parentId, actionTypeId = actionTypeId });
        }

        public async Task<IActionResult> EmailDueDateDelegation(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string? emailTo = null)
        {
            var action = await _actionDueService.QueryableList.Include(a => a.TmkTrademark).FirstOrDefaultAsync(a => a.Delegations.Any(ad => ad.ActId > 0 && ad.DelegationId == id) || a.DueDates.Any(dd => dd.Delegations.Any(ddd => ddd.DelegationId == id && ddd.DDId > 0))); 
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, action.TmkTrademark.RespOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = "Act-Delegation",
                ParentScreenName = ScreenName.TmkActionDelegation,
                ParentKey = "DelegationId",
                ParentId = id,
                ParentTable = "TMActDueDate",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"TM,{action.TmkTrademark.TmkId}|TMAct,{action.ActId}|TmkActDueDate,{id}",
                EmailTo = emailTo,
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Trademark,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Action,
                SharePointRecKey = action.CaseNumber + "`" + action.Country + (string.IsNullOrEmpty(action.SubCase) ? "" : "~" + action.SubCase) + "~" + action.ActionType + "~" + ((DateTime?)action.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Trademark, screenCode = "Act-Delegation", parentScreenName = ScreenName.TmkActionDelegation, parentKey = "DelegationId", parentId = id, parentTable = "TMActDueDate", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"TM,{action.TmkTrademark.TmkId}|TMAct,{action.ActId}|TmkActDueDate,{id}", emailTo = emailTo });
        }

        public async Task<IActionResult> EmailReassignedDelegation(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string? emailTo = null)
        {
            var deletedDelegation = await _trademarkService.GetDeletedDelegation(id);
            if (deletedDelegation != null)
            {
                var action = await _actionDueService.QueryableList.Include(a => a.TmkTrademark).FirstOrDefaultAsync(a => a.ActId == deletedDelegation.ActId || a.DueDates.Any(dd => dd.DDId == deletedDelegation.DDId));
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
                var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, action.TmkTrademark.RespOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);

                if (!canEmail)
                    throw new NoRecordPermissionException();

                var qeParam = new QuickEmailScreenParameterViewModel
                {
                    SystemType = SystemTypeCode.Trademark,
                    ScreenCode = "Act-Delegation-Reas",
                    ParentScreenName = ScreenName.TmkActionReassignedDelegation,
                    ParentKey = "DelegationId",
                    ParentId = id,
                    ParentTable = "TMActDueDate",
                    IncludeImages = false,
                    SendImmediately = sendImmediately,
                    QESetupId = qeSetupId,
                    AutoAttachImages = autoAttachImages,
                    RoleLink = $"TM,{action.TmkTrademark.TmkId}|TMAct,{action.ActId}|TmkActDueDate,{id}",
                    EmailTo = emailTo,
                    QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                    SharePointDocLibrary = SharePointDocLibrary.Trademark,
                    SharePointDocLibraryFolder = SharePointDocLibraryFolder.Action,
                    SharePointRecKey = action.CaseNumber + "`" + action.Country + (string.IsNullOrEmpty(action.SubCase) ? "" : "~" + action.SubCase) + "~" + action.ActionType + "~" + ((DateTime?)action.BaseDate).FormatToDisplay()
                };
                var jsonQEParam = JsonConvert.SerializeObject(qeParam);
                return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
                //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Trademark, screenCode = "Act-Delegation-Reas", parentScreenName = ScreenName.TmkActionReassignedDelegation, parentKey = "DelegationId", parentId = id, parentTable = "TMActDueDate", includeImages = false, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"TM,{action.TmkTrademark.TmkId}|TMAct,{action.ActId}|TmkActDueDate,{id}", emailTo = emailTo });
            }
            return BadRequest();

            
        }

        public async Task<IActionResult> EmailDeletedDelegation(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string? emailTo = null)
        {
            var deletedDelegation = await _trademarkService.GetDeletedDelegation(id);
            if (deletedDelegation != null)
            {
                //deleting a one duedate action will delete the actdue also
                var parent = await _trademarkService.TmkTrademarks.FirstOrDefaultAsync(t => t.TmkId == deletedDelegation.ParentId);
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
                var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, parent.RespOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);

                if (!canEmail)
                    throw new NoRecordPermissionException();

                var qeParam = new QuickEmailScreenParameterViewModel
                {
                    SystemType = SystemTypeCode.Trademark,
                    ScreenCode = "Act-Delegation-Del",
                    ParentScreenName = ScreenName.TmkActionDeletedDelegation,
                    ParentKey = "DelegationId",
                    ParentId = id,
                    ParentTable = "TMActDueDate",
                    IncludeImages = false,
                    SendImmediately = sendImmediately,
                    QESetupId = qeSetupId,
                    AutoAttachImages = autoAttachImages,
                    RoleLink = $"TM,{parent.TmkId}",
                    EmailTo = emailTo,
                    QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                    SharePointDocLibrary = SharePointDocLibrary.Trademark,
                    SharePointDocLibraryFolder = SharePointDocLibraryFolder.Action,
                    SharePointRecKey = parent.CaseNumber + "`" + parent.Country + (string.IsNullOrEmpty(parent.SubCase) ? "" : "~" + parent.SubCase) 
                };
                var jsonQEParam = JsonConvert.SerializeObject(qeParam);
                return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
                //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Trademark, screenCode = "Act-Delegation-Del", parentScreenName = ScreenName.TmkActionDeletedDelegation, parentKey = "DelegationId", parentId = id, parentTable = "TMActDueDate", includeImages = false, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"TM,{parent.TmkId}", emailTo = emailTo });
            }
            return BadRequest();

        }


        [HttpPost]
        public async Task<JsonResult> ProcessDelegationWorkflow(List<TmkDueDateDelegationDetail> newDelegations, List<TmkDueDateDelegationDetail> deletedDelegations)
        {
            var emailUrl = Url.Action("EmailDueDateDelegation", "ActionDue");
            var emailWorkflows = await _actionDueViewModelService.NewDelegatedTaskWorkflow(emailUrl, newDelegations);

            emailUrl = Url.Action("EmailReassignedDelegation", "ActionDue");
            var deletedEmailWorkflows = await _actionDueViewModelService.ReassignedDelegatedTaskWorkflow(emailUrl, deletedDelegations);
            emailWorkflows.AddRange(deletedEmailWorkflows);

            return Json(new { id = 0, sendEmail = true, emailWorkflows });
        }

        private async Task ExtractCopyParams(DetailPageViewModel<TmkActionDueDetailViewModel> page)
        {
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<ActionCopyViewModel>(copyOptionsString);
            if (copyOptions != null)
            {

                var source = await _actionDueService.QueryableList.Where(a => a.ActId == copyOptions.ActId).ProjectTo<TmkActionDueDetailViewModel>().FirstOrDefaultAsync();
                page.Detail = source;

                page.Detail.ActId = 0;
                page.Detail.ComputerGenerated = false;
                page.Detail.Remarks = copyOptions.CopyRemarks ? source.Remarks : "";
            }
        }
    }
}