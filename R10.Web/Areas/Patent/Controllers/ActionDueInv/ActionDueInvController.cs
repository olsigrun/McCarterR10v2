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
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services;
using R10.Core.Services.GeneralMatter;
using R10.Core.Entities.Shared;
using R10.Core.Identity;
using OpenIddict.Validation.AspNetCore;
using R10.Web.Services.SharePoint;
using Microsoft.Extensions.Options;
using R10.Web.Areas.Shared.ViewModels.SharePoint;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class ActionDueInvController : BaseController
    {
        private readonly IActionDueDeDocketService<PatActionDueInv, PatDueDateInv> _actionDueService;
        private readonly IDueDateService<PatActionDueInv, PatDueDateInv> _dueDateService;
        private readonly IAuthorizationService _authService;
        private readonly IPatActionDueInvViewModelService _actionDueViewModelService;
        private readonly IStringLocalizer<ActionDueResource> _localizer;
        private readonly IReportService _reportService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IInventionService _inventionService;
        private readonly IDeleteLogService _deleteLogService;
        private readonly IEntityService<PatDueDateInvDelegation> _dueDateDelegationEntityService;
        private readonly IDelegationService _delegationService;
        private readonly INotificationSettingManager _userSettingManager;
        private readonly IDocumentService _docService;
        private readonly IParentEntityService<PatActionType, PatActionParameter> _actionTypeService;
        private readonly ISharePointViewModelService _sharePointViewModelService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        

        private readonly string _dataContainer = "actionDueDetail";
        //private const string AuthSchemes = "Identity.Invention" + "," + OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme;

        public ActionDueInvController(
            IActionDueDeDocketService<PatActionDueInv, PatDueDateInv> actionDueService,
            IDueDateService<PatActionDueInv, PatDueDateInv> dueDateService,
            IAuthorizationService authService,
            IPatActionDueInvViewModelService actionDueViewModelService,
            IReportService reportService,
            IStringLocalizer<ActionDueResource> localizer,
            ISystemSettings<PatSetting> settings,
            IInventionService inventionService,
            IDeleteLogService deleteLogService,
            IEntityService<PatDueDateInvDelegation> dueDateDelegationEntityService,
            IDelegationService delegationService,
            INotificationSettingManager userSettingManager,
            IDocumentService docService,
            IParentEntityService<PatActionType, PatActionParameter> actionTypeService,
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
            _inventionService = inventionService;
            _deleteLogService = deleteLogService;
            _dueDateDelegationEntityService = dueDateDelegationEntityService;
            _delegationService = delegationService;
            _userSettingManager = userSettingManager;
            _docService = docService;
            _actionTypeService = actionTypeService;
            _sharePointViewModelService = sharePointViewModelService;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
        }

        protected IQueryable<PatActionDueInv> ActionsDue => _actionDueService.QueryableList;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "actionDueSearch",
                Title = _localizer["Action Due Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded,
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
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded,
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

        private async Task<DetailPageViewModel<PatActionDueInvDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatActionDueInvDetailViewModel>();
            viewModel.Detail = await _actionDueViewModelService.CreateViewModelForDetailScreen(id);
            await _delegationService.DelegationSetUp();

            if (viewModel.Detail != null)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
                viewModel.AddPatentSecurityPolicies(hasRespOfficeFilter);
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
                    var docVerification = await _docService.GetDocVerification(SystemTypeCode.Patent, viewModel.Detail.ActId, viewModel.Detail.InvId);
                    hasDocVerification = docVerification != null;

                    if (hasDocVerification && !viewModel.Detail.ComputerGenerated)
                    {
                        viewModel.Detail.ShowVerifyAction = true;
                    }

                    if ((viewModel.Detail.CreatedBy != User.GetUserName() && (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.DocumentVerificationModify)).Succeeded) || User.IsAdmin()) { viewModel.Detail.CanVerifyAction = true; }
                }

            }
            return viewModel;
        }

        private async Task<List<DetailPageAction>> GetMorePageActions(DetailPageViewModel<PatActionDueInvDetailViewModel> pagePermission)
        {
            var settings = await _settings.GetSetting();
            var pageActions = new List<DetailPageAction>();
            var isDelegationOn = settings.IsDelegationOn;
            if (isDelegationOn && ((pagePermission.CanEditRecord && !pagePermission.CanEditRemarksOnly) || User.GetUserType() == CPiUserType.Attorney || (settings.IsDeDocketOn && User.IsDeDocketer(SystemType.Patent, pagePermission.Detail.RespOffice))))
                pageActions.Add(new DetailPageAction
                {
                    Url = Url.Action("DelegateDueDate", "ActionDueInv", new { area = "Patent", actId = pagePermission.Detail.ActId, caseId = pagePermission.Detail.InvId }),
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
                Title = _localizer["Invention Action Due Detail"].ToString(),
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

        //zoom from country app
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


        private async Task<DetailPageViewModel<PatActionDueInvDetailViewModel>> PrepareAddScreen(int parentId, int actionTypeId = 0)
        {
            var viewModel = new DetailPageViewModel<PatActionDueInvDetailViewModel>();

            viewModel.Detail = await _actionDueViewModelService.CreateViewModelForDetailScreen(0);
            if (parentId > 0)
            {
                var detail = await _actionDueViewModelService.InvInfo.Where(ca => ca.InvId == parentId).ProjectTo<PatActionDueInvDetailViewModel>().SingleOrDefaultAsync();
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

            viewModel.AddPatentSecurityPolicies(false);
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
        public IActionResult Print([FromBody] PatActionDueInvPrintViewModel patActionDueInvPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patActionDueInvPrintModel, ReportType.PatActionDueInvPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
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
                AfterInsert = "patActionDueInvPage.afterInsert"
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);

        }

        public async Task<IActionResult> Email(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var action = await _actionDueService.QueryableList.Include(a => a.Invention).FirstOrDefaultAsync(a => a.ActId == id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, action.Invention.RespOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "ActInv-QE",
                ParentScreenName = ScreenName.PatActionDueInv,
                ParentKey = "ActId",
                LogParentKey = "ActInvId",
                ParentId = id,
                ParentTable = "PatActInv",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"PI,{action.Invention.InvId}|PatActInv,{action.ActId}",
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.InventionAction,
                SharePointRecKey = action.CaseNumber + "~" + action.ActionType + "~" + ((DateTime?)action.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
        }

        public async Task<IActionResult> EmailSaveWorkflow(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var action = await _actionDueService.QueryableList.Include(a => a.Invention).FirstOrDefaultAsync(a => a.ActId == id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, action.Invention.RespOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "ActInv-QE",
                ParentScreenName = ScreenName.PatActionDueInv,
                ParentKey = "ActId",
                LogParentKey = "ActInvId",
                ParentId = id,
                ParentTable = "PatActInv",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"PI,{action.Invention.InvId}|PatActInv,{action.ActId}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.InventionAction,
                SharePointRecKey = action.CaseNumber + "~" + action.ActionType + "~" + ((DateTime?)action.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
        }

        public async Task<IActionResult> EmailDueDate(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var action = await _actionDueService.QueryableList.Include(a => a.Invention).FirstOrDefaultAsync(a => a.DueDateInvs.Any(dd => dd.DDId == id));
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, action.Invention.RespOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();
            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "ActInv-DueDate-QE",
                ParentScreenName = ScreenName.PatActionDueDateInv,
                ParentKey = "DDId",
                LogParentKey = "DDInvId",
                ParentId = id,
                ParentTable = "PatActDueDateInv",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"PI,{action.Invention.InvId}|PatActInv,{action.ActId}|PatActDueDateInv,{id}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.InventionAction,
                SharePointRecKey = action.CaseNumber + "~" + action.ActionType + "~" + ((DateTime?)action.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Patent, screenCode = "Act-DueDate-QEmail", parentScreenName = ScreenName.PatActionDueDate, parentKey = "DDId", parentId = id, parentTable = "PatActDueDate", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"PI,{action.Invention.InvId}|PC,{action.Invention.InvId}|PatAct,{action.ActId}|PatActDueDate,{id}"});
        }

        public async Task<IActionResult> EmailDueDateDelegation(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string? emailTo = null)
        {
            var action = await _actionDueService.QueryableList.Include(a => a.Invention).FirstOrDefaultAsync(a => a.Delegations.Any(ad => ad.ActId > 0 && ad.DelegationId == id) || a.DueDateInvs.Any(dd => dd.Delegations.Any(ddd => ddd.DelegationId == id && ddd.DDId > 0))); ;
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, action.Invention.RespOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "ActInv-Delegation",
                ParentScreenName = ScreenName.PatActionInvDelegation,
                ParentKey = "DelegationId",
                LogParentKey = "DelegationInvId",
                ParentId = id,
                ParentTable = "PatActDueDateInv",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"PI,{action.Invention.InvId}|PatActInv,{action.ActId}|PatActDueDate,{id}",
                EmailTo = emailTo,
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.InventionAction,
                SharePointRecKey = action.CaseNumber + "~" + action.ActionType + "~" + ((DateTime?)action.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Patent, screenCode = "Act-Delegation", parentScreenName = ScreenName.PatActionDelegation, parentKey = "DelegationId", parentId = id, parentTable = "PatActDueDateInv", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"PI,{action.Invention.InvId}|PC,{action.Invention.InvId}|PatAct,{action.ActId}|PatActDueDate,{id}", emailTo = emailTo });
        }

        public async Task<IActionResult> EmailReassignedDelegation(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string? emailTo = null)
        {
            var deletedDelegation = await _inventionService.GetDeletedDelegation(id);
            if (deletedDelegation != null)
            {
                var action = await _actionDueService.QueryableList.Include(a => a.Invention).FirstOrDefaultAsync(a => a.ActId == deletedDelegation.ActId || a.DueDateInvs.Any(dd => dd.DDId == deletedDelegation.DDId));
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
                var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, action.Invention.RespOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);

                if (!canEmail)
                    throw new NoRecordPermissionException();

                var qeParam = new QuickEmailScreenParameterViewModel
                {
                    SystemType = SystemTypeCode.Patent,
                    ScreenCode = "ActInv-Delegat-Reas",
                    ParentScreenName = ScreenName.PatActionInvReassignedDelegation,
                    ParentKey = "DelegationId",
                    LogParentKey = "DelegationInvId",
                    ParentId = id,
                    ParentTable = "PatActDueDateInv",
                    IncludeImages = false,
                    SendImmediately = sendImmediately,
                    QESetupId = qeSetupId,
                    AutoAttachImages = autoAttachImages,
                    RoleLink = $"PI,{action.Invention.InvId}|PatActInv,{action.ActId}|PatActDueDateInv,{id}",
                    EmailTo = emailTo,
                    QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                    SharePointDocLibrary = SharePointDocLibrary.Patent,
                    SharePointDocLibraryFolder = SharePointDocLibraryFolder.InventionAction,
                    SharePointRecKey = action.CaseNumber + "~" + action.ActionType + "~" + ((DateTime?)action.BaseDate).FormatToDisplay()
                };
                var jsonQEParam = JsonConvert.SerializeObject(qeParam);
                return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
                //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Patent, screenCode = "Act-Delegation-Reas", parentScreenName = ScreenName.PatActionReassignedDelegation, parentKey = "DelegationId", parentId = id, parentTable = "PatActDueDate", includeImages = false, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"PI,{action.Invention.InvId}|PC,{action.Invention.InvId}|PatAct,{action.ActId}|PatActDueDate,{id}", emailTo = emailTo });
            }
            return BadRequest();
        }

        public async Task<IActionResult> EmailDeletedDelegation(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string? emailTo = null)
        {
            var deletedDelegation = await _inventionService.GetDeletedDelegation(id);
            if (deletedDelegation != null)
            {
                //deleting a one duedate action will delete the actdue also
                var parent = await _inventionService.Inventions.FirstOrDefaultAsync(a => a.InvId == deletedDelegation.ParentId);
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
                var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, parent.RespOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);

                if (!canEmail)
                    throw new NoRecordPermissionException();

                var qeParam = new QuickEmailScreenParameterViewModel
                {
                    SystemType = SystemTypeCode.Patent,
                    ScreenCode = "ActInv-Delegat-Del",
                    ParentScreenName = ScreenName.PatActionDeletedDelegation,
                    ParentKey = "DelegationId",
                    LogParentKey = "DelegationInvId",
                    ParentId = id,
                    ParentTable = "PatActDueDateInv",
                    IncludeImages = false,
                    SendImmediately = sendImmediately,
                    QESetupId = qeSetupId,
                    AutoAttachImages = autoAttachImages,
                    RoleLink = $"PI,{parent.InvId}",
                    EmailTo = emailTo,
                    QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                    SharePointDocLibrary = SharePointDocLibrary.Patent,
                    SharePointDocLibraryFolder = SharePointDocLibraryFolder.InventionAction,
                    SharePointRecKey = parent.CaseNumber
                };
                var jsonQEParam = JsonConvert.SerializeObject(qeParam);
                return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
                //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Patent, screenCode = "Act-Delegation-Del", parentScreenName = ScreenName.PatActionDeletedDelegation, parentKey = "DelegationId", parentId = id, parentTable = "PatActDueDate", includeImages = false, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"PI,{parent.InvId}|PC,{parent.InvId}", emailTo = emailTo });
            }
            return BadRequest();
        }

        public async Task<IActionResult> EmailDueDateDedocket(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var action = await _actionDueService.QueryableList.Include(a => a.Invention).FirstOrDefaultAsync(a => a.DueDateInvs.Any(dd => dd.DeDocketOutstanding.DeDocketId == id));
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, action.Invention.RespOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "ActInv-DeDocket-QE",
                ParentScreenName = ScreenName.PatActionDueDateInvDedocket,
                ParentKey = "DedocketId",
                LogParentKey = "DedocketInvId",
                ParentId = id,
                ParentTable = "PatActDueDateInv",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"PI,{action.Invention.InvId}|PatAct,{action.ActId}|PatActDueDateInv,{id}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.InventionAction,
                SharePointRecKey = action.CaseNumber + "~" + action.ActionType + "~" + ((DateTime?)action.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });

        }

        public async Task<IActionResult> DelegateDueDate(int actId, int? ddId, int? caseId)
        {
            if (caseId == null)
                caseId = _actionDueService.QueryableList.FirstOrDefault(c => c.ActId == actId).InvId;
            var delegationOpts = _delegationService.GetAvaliableGroupAndUser(SystemType.Patent, caseId);

            var viewModel = _dueDateService.QueryableList.Where(c => c.DDId == ddId).ProjectTo<DueDateDelegationViewModel>().FirstOrDefault(c => c.DDId == ddId);
            if (viewModel == null)
            {
                viewModel = _actionDueService.QueryableList.Where(c => c.ActId == actId).ProjectTo<DueDateDelegationViewModel>().FirstOrDefault(c => c.ActId == actId);
            }
            else
            {
                viewModel.ActId = null;
            }

            viewModel.DelegationOptions = delegationOpts;
            //var caseId = _actionDueService.QueryableList.FirstOrDefault(c => c.ActId == actId).InvId;

            var groups = _delegationService.GetGroups();
            var users = _delegationService.GetUsers();

            var delegations = _dueDateDelegationEntityService.QueryableList.ProjectTo<DueDateDelegationViewModelDetail>().Where(c => ddId == null ? (c.ActId == actId) : (c.DDId == ddId)).ToList();
            var currentGroups = delegations.Where(c => c.GroupId != null).ToList();
            currentGroups.ForEach(c => c.Name = groups.FirstOrDefault(d => d.Id == c.GroupId).Name);
            currentGroups.ForEach(c => c.Id = c.GroupId.ToString());
            var currentUsers = delegations.Where(c => c.UserId != null).ToList();
            currentUsers.ForEach(c => c.Name = users.FirstOrDefault(d => d.Id == c.UserId).FirstName + " " + users.FirstOrDefault(d => d.Id == c.UserId).LastName + "(" + users.FirstOrDefault(d => d.Id == c.UserId).Email + ")");
            currentUsers.ForEach(c => c.Id = c.UserId);
            currentGroups.AddRange(currentUsers);
            viewModel.CurrentDelegations = currentGroups;

            //viewModel.DelegationOptions = _delegationService.GetAvaliableGroupAndUser(SystemType.Patent, caseId);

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
                    await _dueDateDelegationEntityService.Add(new PatDueDateInvDelegation { ActId = actId, DDId = ddId, GroupId = groupId, UserId = userId, NotificationSent = 0, CreatedBy = User.GetUserName(), DateCreated = DateTime.Now, UpdatedBy = User.GetUserName(), LastUpdate = DateTime.Now });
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
                    List<PatDueDateInvDelegation> addedDelegations = new List<PatDueDateInvDelegation>();
                    addedDelegations.Add(new PatDueDateInvDelegation { ActId = actId, DDId = ddId, GroupId = groupId, UserId = userId, NotificationSent = 0, CreatedBy = User.GetUserName(), DateCreated = DateTime.Now, UpdatedBy = User.GetUserName(), LastUpdate = DateTime.Now });

                    var duedates = _dueDateService.QueryableList.Where(c => c.ActId == actId && c.DateTaken == null);
                    foreach (var duedate in duedates)
                    {
                        if (!delegations.Any(c => (c.DDId == duedate.DDId && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId))))
                        {
                            addedDelegations.Add(new PatDueDateInvDelegation { ActId = null, DDId = duedate.DDId, GroupId = groupId, UserId = userId, NotificationSent = 0, CreatedBy = User.GetUserName(), DateCreated = DateTime.Now, UpdatedBy = User.GetUserName(), LastUpdate = DateTime.Now });
                        }
                    }

                    await _dueDateDelegationEntityService.Add(addedDelegations);
                    return Json(new { success = true, message = "Delegations added successfully." });
                }
                else if (!added && delegation != null)
                {
                    //delete
                    List<PatDueDateInvDelegation> deletedDelegations = new List<PatDueDateInvDelegation>();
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

        public async Task<IActionResult> EmailDeleted(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var deleted = await _deleteLogService.PatActionsDueDeleted.FirstOrDefaultAsync(d => d.ActId == id);

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "Act-Deleted-QEmail",
                ParentScreenName = ScreenName.PatActionDueInvDeleted,
                ParentKey = "ActId",
                LogParentKey = "ActInvId",
                ParentId = id,
                ParentTable = "PatActInv",
                IncludeImages = false,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"PI,{deleted.InvId}|PatActInv,{deleted.ActId}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Invention,
                SharePointRecKey = deleted.CaseNumber + "~" + deleted.ActionType + "~" + ((DateTime?)deleted.BaseDate).FormatToDisplay()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });

        }

        public async Task<IActionResult> Letter(int id)
        {
            var actdue = await _actionDueService.GetByIdAsync(id); //make sure that user has permission to this record
            var recordInfo = $"{actdue.CaseNumber} - {actdue.ActionType} {actdue.BaseDate.ToString("dd-MMM-yyyy")}";
            return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = SystemTypeCode.Patent, screenCode = "ActInv-Letter", recordInfo = recordInfo, recordKey = "ActInvId", recordId = id });
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var settings = await _settings.GetSetting();

            var existingRecord = await _actionDueService.QueryableList.Where(a => a.ActId == id).Include(a => a.Invention).FirstOrDefaultAsync();
            if (settings.IsDocumentVerificationOn || settings.IsWorkflowOn)
            {
                if (settings.IsDocumentVerificationOn && existingRecord != null)
                {
                    //Update ActId to ActionTypeID in tblDocVerification before removing tblPatActionDue record                
                    var actionTypeId = await _actionTypeService.QueryableList.Where(a => EF.Functions.Like(a.ActionType, existingRecord.ActionType)).Select(a => a.ActionTypeID).FirstOrDefaultAsync();
                    if (actionTypeId > 0)
                    {
                        await _docService.UpdateVerificationActionTypeId(SystemTypeCode.Patent, existingRecord.InvId, id, actionTypeId);
                    }
                }

                //if (settings.IsWorkflowOn && existingRecord != null)
                //{
                //    var openDelegatedDdIds = await _inventionService.GetDelegatedDdIds(2, new int[] { id });

                //    //delete after above query
                await _actionDueService.Delete(new PatActionDueInv { ActId = id, UpdatedBy = User.GetUserName(), tStamp = System.Convert.FromBase64String(tStamp) });

                //    var emailUrl = Url.Action("EmailDeleted");
                //    var delegatedEmailUrl = Url.Action("EmailDeletedDelegation", "ActionDueInv");
                //    //var emailWorkflows = await _actionDueViewModelService.DeletedActionDueWorkflow(existingRecord, emailUrl, delegatedEmailUrl, openDelegatedDdIds);
                //    if (emailWorkflows.Any())
                //        return Json(new { id = id, sendEmail = true, emailUrl, emailWorkflows });
                //}

            }
            else
            {
                await _actionDueService.Delete(new PatActionDueInv { ActId = id, UpdatedBy = User.GetUserName(), tStamp = System.Convert.FromBase64String(tStamp) });
            }

            return Ok();
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatActionDueInvDetailViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                var openDelegatedDdIds = new List<LookupIntDTO>();
                var actionDue = _actionDueViewModelService.ConvertViewModelToActionDue(viewModel);
                UpdateEntityStamps(actionDue, actionDue.ActId);

                var newAction = false;
                var settings = await _settings.GetSetting();
                DateTime? oldResponseDate = null;

                if (actionDue.ActId > 0)
                {
                    //if (settings.IsWorkflowOn)
                    //{
                    //    oldResponseDate = (await _actionDueService.GetByIdAsync(actionDue.ActId)).ResponseDate;
                    //    if (actionDue.ResponseDate !=null)
                    //       openDelegatedDdIds = await _inventionService.GetDelegatedDdIds(2, new int[] {actionDue.ActId});
                    //}                    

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
                        }
                    }

                    await _actionDueService.Update(actionDue);

                    if (settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User) &&
                       (oldActionDue.CaseNumber.ToLower() != actionDue.CaseNumber.ToLower() ||
                        oldActionDue.ActionType.ToLower() != actionDue.ActionType.ToLower() || oldActionDue.BaseDate != actionDue.BaseDate))
                    {
                        var oldRecordKey = SharePointViewModelService.BuildInventionActionRecKey(oldActionDue.CaseNumber, oldActionDue.ActionType, oldActionDue.BaseDate);
                        var newRecordKey = SharePointViewModelService.BuildInventionActionRecKey(actionDue.CaseNumber, actionDue.ActionType, actionDue.BaseDate);
                        await _sharePointViewModelService.RenameRecordKey(SharePointDocLibrary.Patent, SharePointDocLibraryFolder.InventionAction, oldRecordKey, newRecordKey);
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
                            dueDates.Each(p =>
                            {
                                p.ActId = 0;
                                p.DDId = 0;
                                p.CreatedBy = actionDue.CreatedBy;
                                p.UpdatedBy = actionDue.UpdatedBy;
                                p.DateCreated = actionDue.DateCreated;
                                p.LastUpdate = actionDue.LastUpdate;
                            });
                            actionDue.DueDateInvs = new List<PatDueDateInv>();
                            actionDue.DueDateInvs.AddRange(dueDates);
                        }
                        if (copyOptions.CopyDocuments)
                        {
                            copySharePointFiles = settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User);
                            copySourceId = copyOptions.ActId;

                            if (!settings.IsSharePointIntegrationOn)
                            {
                                var documents = await _docService.DocFolders.Where(f => f.SystemType == SystemTypeCode.Patent && f.DataKey == "ActInvId" && f.DataKeyValue == copyOptions.ActId).Include(f => f.DocDocuments).ToListAsync();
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
                        var sourceRecKey = SharePointViewModelService.BuildInventionActionRecKey(sourceRecord.CaseNumber, sourceRecord.ActionType, sourceRecord.BaseDate);

                        var graphClient = _sharePointService.GetGraphClient();
                        var sourceList = new List<SharePointGraphDriveItemViewModel>();

                        //make sure that source is in the doc tables
                        if (settings.IsSharePointIntegrationByMetadataOn)
                        {
                            sourceList = await graphClient.GetSiteDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.InventionAction, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                        }
                        else
                        {
                            sourceList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.InventionAction, sourceRecKey));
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
                                    DocLibrary = SharePointDocLibrary.Patent,
                                    DocLibraryFolder = SharePointDocLibraryFolder.InventionAction,
                                    IsImage = item.DriveItem.Image != null,
                                    Author = item.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                                };
                                _sharePointViewModelService.GetListItemValues(sync, item.DriveItem.ListItem);
                                sourceSyncs.Add(sync);
                            }
                            await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), sourceSyncs);

                            if (settings.IsSharePointIntegrationByMetadataOn)
                            {
                                var dtnRecKey = SharePointViewModelService.BuildInventionActionRecKey(actionDue.CaseNumber, actionDue.ActionType, actionDue.BaseDate);
                                var docs = await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.InventionAction, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field), dtnRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                                if (docs.Any())
                                {
                                    docs.Each(d => { d.DataKey = DataKey.ActionInv; d.ParentId = sourceRecord.ActId; d.RecordId = actionDue.ActId; });
                                    await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetEmail(), docs);
                                };
                            }
                            else
                            {
                                var dtnParentKey = sourceRecord.CaseNumber.ToLower() == actionDue.CaseNumber.ToLower() ? "" : actionDue.CaseNumber;
                                var dtnRecKey = SharePointViewModelService.BuildFieldsRecKey(actionDue.ActionType, actionDue.BaseDate.FormatToDisplay());
                                await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.InventionAction, sourceRecKey, dtnRecKey, dtnParentKey);
                                var dtnList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.InventionAction, SharePointViewModelService.BuildInventionActionRecKey(actionDue.CaseNumber, actionDue.ActionType, actionDue.BaseDate)));
                                var dtnSyncs = new List<SharePointSyncDTO>();
                                foreach (var item in dtnList)
                                {
                                    var sync = new SharePointSyncDTO
                                    {
                                        Id = item.DriveItem.Id,
                                        Name = item.DriveItem.Name,
                                        ParentId = actionDue.ActId.ToString(),
                                        DocLibrary = SharePointDocLibrary.Patent,
                                        DocLibraryFolder = SharePointDocLibraryFolder.InventionAction,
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
                        await _docService.UpdateVerificationActId(SystemTypeCode.Patent, actionDue.InvId, actionDue.ActId, (int)viewModel.ActionTypeID);
                    }
                }

                //if (settings.IsWorkflowOn)
                //{
                //    if (newAction || (oldResponseDate == null && actionDue.ResponseDate != null)) {
                //        var emailUrl = Url.Action("EmailSaveWorkflow");
                //        var emailWorkflows = await _actionDueViewModelService.NewOrCompletedActionWorkflow(actionDue, emailUrl, newAction);

                //        if (openDelegatedDdIds.Any()) {
                //            emailUrl = Url.Action("EmailDueDateInvDelegation", "ActionDueInv");
                //            var delegatedTaskEmailWorkflow = await _actionDueViewModelService.CompletedDelegatedTaskWorkflow(actionDue.ActId, emailUrl, openDelegatedDdIds);
                //            if (delegatedTaskEmailWorkflow.Any()) {
                //                emailWorkflows.AddRange(delegatedTaskEmailWorkflow);
                //            }
                //        }

                //        if (emailWorkflows.Any())
                //        {
                //            return Json(new { id = actionDue.ActId, sendEmail = true, emailUrl="", emailWorkflows });
                //        }
                //    }
                //}
                return Json(actionDue.ActId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.RemarksOnlyModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] PatActionDueInv actionDue)
        {
            UpdateEntityStamps(actionDue, actionDue.ActId);
            await _actionDueService.UpdateRemarks(actionDue);
            return Json(actionDue.ActId);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveDeDocket([FromBody] PatActionDueInvDetailViewModel viewModel)
        {
            var settings = await _settings.GetSetting();
            var isDeDocketer = settings.IsDeDocketOn && User.IsDeDocketer(SystemType.Patent, viewModel.RespOffice ?? "");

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

        public async Task<ActionResult> CaseNumberSearchValueMapper(string value)
        {
            var result = await _actionDueViewModelService.CaseNumberSearchValueMapper(ActionsDue, value);
            return Json(result);
        }

        public async Task<IActionResult> GetInvInfo(string caseNumber)
        {
            var invs = await _actionDueViewModelService.GetInvInfoList(caseNumber);
            return Json(invs);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var list = await QueryHelper.BuildQueryableStringPicklist(ActionsDue, property, text, filterType, requiredRelation).ToListAsync();
            var result = list.Select(d => new Dictionary<string, string> { { property, d } });
            return Json(result);
        }

        public async Task<IActionResult> GetStatusList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(ad => new { DisclosureStatus = ad.Invention.DisclosureStatus }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetRespOfficeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(ad => new { RespOffice = ad.Invention.RespOffice }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(s => new AttorneyListViewModel { AttorneyCode = s.Responsible.AttorneyCode, AttorneyName = s.Responsible.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAttorneyNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(s => new AttorneyListViewModel { AttorneyName = s.Responsible.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetActionTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(ad => new { ActionType = ad.ActionType }), request, property, text, filterType, requiredRelation, false);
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

        //zoom from invention
        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id, int parentId, int actionTypeId = 0)
        {
            if (id > 0)
            {
                var actionDue = await _actionDueService.GetByIdAsync(id);
                if (actionDue == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = actionDue.ActId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true, parentId = parentId, actionTypeId = actionTypeId });
        }

        [HttpPost]
        public async Task<JsonResult> ProcessDelegationWorkflow(List<PatDueDateDelegationDetail> newDelegations, List<PatDueDateDelegationDetail> deletedDelegations)
        {
            var emailUrl = Url.Action("EmailDueDateInvDelegation", "ActionDueInv");
            var emailWorkflows = await _actionDueViewModelService.NewDelegatedTaskWorkflow(emailUrl, newDelegations);

            emailUrl = Url.Action("EmailReassignedDelegation", "ActionDueInv");
            var deletedEmailWorkflows = await _actionDueViewModelService.ReassignedDelegatedTaskWorkflow(emailUrl, deletedDelegations);
            emailWorkflows.AddRange(deletedEmailWorkflows);

            return Json(new { id = 0, sendEmail = true, emailWorkflows });
        }

        private async Task ExtractCopyParams(DetailPageViewModel<PatActionDueInvDetailViewModel> page)
        {
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<ActionCopyViewModel>(copyOptionsString);
            if (copyOptions != null)
            {

                var source = await _actionDueService.QueryableList.Where(a => a.ActId == copyOptions.ActId).ProjectTo<PatActionDueInvDetailViewModel>().FirstOrDefaultAsync();
                page.Detail = source;

                page.Detail.ActId = 0;
                page.Detail.ComputerGenerated = false;
                page.Detail.Remarks = copyOptions.CopyRemarks ? source.Remarks : "";
            }
        }


    }
}