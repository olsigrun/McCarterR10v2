using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.DTOs;
using R10.Core.Identity;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;
using AutoMapper;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.Entities;
using R10.Core.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core;
using AutoMapper.QueryableExtensions;
using System.Linq.Expressions;
using ExpressionHelper = R10.Web.Helpers.ExpressionHelper;
using DocumentFormat.OpenXml.Office2010.Drawing.ChartDrawing;
using DocumentFormat.OpenXml.Bibliography;
using Kendo.Mvc;
using System.IO;
using DocumentFormat.OpenXml.Wordprocessing;
using MsgKit;
using ActiveQueryBuilder.View.DatabaseSchemaView;
using R10.Core.Interfaces.Shared;
using R10.Web.Filters;
using R10.Core.Entities.Shared;
using R10.Web.Areas.Patent.Services;
using R10.Web.Services;
using System.Reflection;
using Microsoft.Extensions.Options;
using R10.Web.Services.SharePoint;
using Microsoft.EntityFrameworkCore.Metadata.Conventions;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using SmartFormat.Core.Extensions;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class CountryApplicationController : CountryApplicationBaseController
    {

        private readonly IAuthorizationService _authService;
        private readonly ICountryApplicationViewModelService _applicationViewModelService;
        private readonly IPatIDSService _idsService;
        private readonly IStringLocalizer<CountryApplicationResource> _localizer;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly ISystemSettings<Core.Entities.AMS.AMSSetting> _amssettings;
        private readonly IReportService _reportService;
        private readonly IPatInventorAppAwardUpdateService _appAwardService;
        private readonly IStringLocalizer<CountryApplicationSearchResultViewModel> _searchResultLocalizer;
        private readonly ExportHelper _exportHelper;
        private readonly IMapper _mapper;
        private readonly IDocumentsViewModelService _docViewModelService;
        private readonly ICPiUserSettingManager _userSettingManager;
        private readonly IDeleteLogService _deleteLogService;
        private readonly IDelegationService _delegationService;
        private readonly IEntityService<TimeTrack> _timeTrackEntityService;
        private readonly ICPiUserEntityFilterRepository _userEntityFilterStore;
        private readonly IMyFavoriteService _myFavoriteService;
        private readonly IWorkflowViewModelService _workflowViewModelService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly ISharePointViewModelService _sharePointViewModelService;

        private readonly string _dataContainer = "countryApplicationDetailsView";
        private readonly string _exportSettingName = "ExportToExcelSettings_App";

        public CountryApplicationController(IAuthorizationService authService, ICountryApplicationViewModelService appViewModelService,
                                            ICountryApplicationService applicationService, IInventionService inventionService,
                                            IPatIDSService idsService, IStringLocalizer<CountryApplicationResource> localizer,
                                            IReportService reportService,
                                            ISystemSettings<PatSetting> settings,
                                            IPatInventorAppAwardUpdateService appAwardService,
                                            IStringLocalizer<CountryApplicationSearchResultViewModel> searchResultLocalizer,
                                            ExportHelper exportHelper,
                                            IDocumentsViewModelService docViewModelService,
                                            ICPiUserSettingManager userSettingManager,
                                            IMapper mapper, IDeleteLogService deleteLogService,
                                            IDelegationService delegationService,
                                            IEntityService<TimeTrack> timeTrackEntityService,
                                            ISystemSettings<Core.Entities.AMS.AMSSetting> amssettings,
                                            ICPiUserEntityFilterRepository userEntityFilterStore,
                                            IMyFavoriteService myFavoriteService, IWorkflowViewModelService workflowViewModelService,
                                            ISharePointService sharePointService, IOptions<GraphSettings> graphSettings, ISharePointViewModelService sharePointViewModelService)
            : base(inventionService, applicationService)
        {
            _authService = authService;
            _applicationViewModelService = appViewModelService;
            _idsService = idsService;
            _localizer = localizer;
            _reportService = reportService;
            _settings = settings;
            _appAwardService = appAwardService;
            _searchResultLocalizer = searchResultLocalizer;
            _exportHelper = exportHelper;
            _docViewModelService = docViewModelService;
            _userSettingManager = userSettingManager;
            _mapper = mapper;
            _deleteLogService = deleteLogService;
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
                PageId = "patCountryApplicationSearch",
                Title = _localizer["Country Application Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            var settings = await _settings.GetSetting();
            if (settings.IsShowCustomFieldOn)
            {
                ViewBag.SysCustomFieldSettings = await _applicationViewModelService.GetCustomFields();
            }

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpGet]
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
                PageId = "patCountryApplicationSearchResults",
                Title = _localizer["Country Application Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var applications = _applicationViewModelService.AddCriteria(this.CountryApplications, mainSearchFilters);
            var result = await _applicationViewModelService.CreateViewModelForGrid(request, applications);
            return Json(result);
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                if (Request.IsAjax())
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction("Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Country Application Detail"].ToString(),
                RecordId = id,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail
            };
            ViewBag.CanHaveDesignatedCountry = await CanHaveDesignatedCountry(page.Detail.Country, page.Detail.CaseType);
            ViewBag.HasLicensees = await _applicationService.HasLicensees(id);
            ViewBag.HasProducts = await _applicationService.HasProducts(id);
            ViewBag.HasRelatedCases = await _applicationService.HasRelatedCases(id);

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
            ViewBag.DownloadName = "Country Application Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PatCountryApplicationPrintViewModel patApplicationPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patApplicationPrintModel, ReportType.PatCountryApplicationPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add(bool fromSearch = false, string caseNumber = "", string country = "", string subCase = "")
        {
            var page = await PrepareAddScreen(caseNumber, country, subCase);
            if (page.Detail == null)
                return RedirectToAction("Index");

            if (TempData["CopyOptions"] != null)
            {
                var customFieldSettings = page.Detail.SysCustomFieldSettings;
                await ExtractCopyParams(page);
                page.Detail.SysCustomFieldSettings = customFieldSettings;

                /*Unitary Patent start */
                page.Detail.ShowUnitaryEffectFields = await _applicationService.ShouldShowUnitaryPatentFields((int)UnitaryPatent.ShowUnitaryEffect, page.Detail.Country, page.Detail.CaseType, page.Detail.AppId);
                page.Detail.ShowUPCStatusFields = await _applicationService.ShouldShowUnitaryPatentFields((int)UnitaryPatent.ShowUPCStatus, page.Detail.Country, page.Detail.CaseType, page.Detail.AppId);
                /*Unitary Patent end */
            }
            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,    //container name
                Title = _localizer["New Country Application"].ToString(),
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };
            ModelState.Clear();

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);

        }

        public async Task<IActionResult> Email(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var application = await _applicationService.CountryApplications.FirstOrDefaultAsync(ca => ca.AppId == id);
            //now, verify if user is really allowed to send email, may vary per record because of resp office 
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, application.RespOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "CA-QEmail",
                ParentScreenName = ScreenName.PatCountryApplication,
                ParentKey = "AppId",
                ParentId = id,
                ParentTable = "PC",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"PI,{application.InvId}|PC,{id}",
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Application,
                SharePointRecKey = application.CaseNumber + "`" + application.Country + (string.IsNullOrEmpty(application.SubCase) ? "" : "~" + application.SubCase) 
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Patent, screenCode = "CA-QEmail", parentScreenName = ScreenName.PatCountryApplication, parentKey = "AppId", parentId = id, parentTable = "PC", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"PI,{application.InvId}|PC,{id}" });
        }

        public async Task<IActionResult> EmailDeleted(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var deleted = await _deleteLogService.PatCountryAppsDeleted.FirstOrDefaultAsync(d => d.AppId == id);
            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "CA-Deleted-QEmail",
                ParentScreenName = ScreenName.PatCountryAppDeleted,
                ParentKey = "AppId",
                ParentId = id,
                ParentTable = "PC",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"PI,{deleted.InvId}|PC,{id}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Application,
                SharePointRecKey = deleted.CaseNumber + "`" + deleted.Country + (string.IsNullOrEmpty(deleted.SubCase) ? "" : "~" + deleted.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Patent, screenCode = "CA-Deleted-QEmail", parentScreenName = ScreenName.PatCountryAppDeleted, parentKey = "AppId", parentId = id, parentTable = "PC", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"PI,{deleted.InvId}|PC,{id}", quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });
        }

        public async Task<IActionResult> EmailSaveWorkflow(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string? emailTo = null)
        {
            var application = await _applicationService.CountryApplications.FirstOrDefaultAsync(ca => ca.AppId == id);
            //now, verify if user is really allowed to send email, may vary per record because of resp office 
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, application.RespOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "CA-QEmail",
                ParentScreenName = ScreenName.PatCountryApplication,
                ParentKey = "AppId",
                ParentId = id,
                ParentTable = "PC",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"PI,{application.InvId}|PC,{id}",
                EmailTo = emailTo,
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Application,
                SharePointRecKey = application.CaseNumber + "`" + application.Country + (string.IsNullOrEmpty(application.SubCase) ? "" : "~" + application.SubCase)
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = SystemTypeCode.Patent, screenCode = "CA-QEmail", parentScreenName = ScreenName.PatCountryApplication, parentKey = "AppId", parentId = id, parentTable = "PC", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"PI,{application.InvId}|PC,{id}", quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow, emailTo= emailTo });
        }

        public async Task<IActionResult> Letter(int id)
        {
            // todo: (fsn) - add permission check
            var application = await _applicationService.GetById(id); //make sure that user has permission to this record
            var recordInfo = $"{application.CaseNumber} {application.Country} {application.SubCase}";
            return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "P", screenCode = "CA-Letter", recordInfo = recordInfo, recordKey = "AppId", recordId = id });
        }

        public async Task<IActionResult> DOCX(int id, string screenCode = "CA-DOCX")
        {
            // todo: (fsn) - add permission check
            var application = await _applicationService.GetById(id); //make sure that user has permission to this record
            var recordInfo = $"{application.CaseNumber} {application.Country} {application.SubCase}";
            return RedirectToAction("OpenDOCXPopup", "DOCX", new { area = "Shared", systemType = "P", screenCode = screenCode, recordInfo = recordInfo, recordKey = "AppId", recordId = id });
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            CountryApplication? existingRecord = null;
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            var canDelete = false;
            var validateRecordFilter = true;
            if (!hasRespOfficeFilter)
                canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanDelete)).Succeeded;
            else
            {
                //make sure that user has permission to this record
                //existingRecord = await _applicationService.GetById(id);
                existingRecord = await _applicationService.CountryApplications.Where(c => c.AppId == id).Include(c => c.Invention).FirstOrDefaultAsync();
                canDelete = (await _authService.AuthorizeAsync(User, existingRecord.RespOffice, PatentAuthorizationPolicy.CanDeleteByRespOffice)).Succeeded;
                validateRecordFilter = false;
            }

            if (!canDelete) throw new NoRecordPermissionException();

            var settings = await _settings.GetSetting();
            if (settings.IsWorkflowOn && existingRecord == null)
            {
                existingRecord = await _applicationService.CountryApplications.Where(c => c.AppId == id).Include(c => c.Invention).FirstOrDefaultAsync();
            }

            var application = new CountryApplication { AppId = id, tStamp = Convert.FromBase64String(tStamp) };
            await _applicationService.DeleteCountryApplication(application, validateRecordFilter);

            if (settings.IsWorkflowOn)
            {
                var workFlows = new List<WorkflowViewModel>();
                var workflowActions = await _workflowViewModelService.GetCountryApplicationWorkflowActions(existingRecord, PatWorkflowTriggerType.RecordDeleted, false);
                workflowActions = workflowActions.Where(a => (a.Workflow.SystemScreen == null || a.Workflow.SystemScreen.ScreenCode.ToLower() == "ca-workflow")).ToList();
                workflowActions = _workflowViewModelService.ClearPatBaseWorkflowActions(workflowActions);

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

                    var emailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.SendEmail).ToList();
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
            return Json(new { id = application.AppId });
        }


        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] CountryApplicationDetailViewModel appRecord)
        {
            if (ModelState.IsValid)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
                var canModify = hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, appRecord.RespOffice, PatentAuthorizationPolicy.FullModifyByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;
                if (!canModify) throw new NoRecordPermissionException();

                var application = _mapper.Map<CountryApplicationDetailViewModel, CountryApplication>(appRecord);
                
                PatIDSRelatedCasesInfo idsInfo;
                ApplicationModifiedFields applicationModifieds = null;
                var dateCreated = DateTime.Now;

                var settings = await _settings.GetSetting();
                var oldApplicationStatus = "Unfiled";
                var oldDisclosureStatus = "Open";
                var checkTD = false;
                var recordKeyModified = false;
                var oldRecordKey = "";
                var oldCaseNumber = "";

                if (appRecord.AppId > 0)
                {
                    var oldCountryApp = await CountryApplications.Where(c => c.AppId == appRecord.AppId).Include(c => c.Invention).FirstOrDefaultAsync();
                    if (settings.IsExportControlOn && User.RestrictExportControl())
                        application.ExportControl = oldCountryApp.ExportControl; //just in case html form was edited

                    oldCaseNumber = oldCountryApp.CaseNumber;
                    if (settings.IsWorkflowOn)
                    {
                        oldApplicationStatus = oldCountryApp.ApplicationStatus;
                        oldDisclosureStatus = oldCountryApp.Invention.DisclosureStatus;
                    }

                    if (settings.IsTerminalDisclaimerOn && oldCountryApp.ApplicationStatus != application.ApplicationStatus)
                    {
                        var hasTDChild = await _applicationService.QueryableChildList<PatTerminalDisclaimer>().AnyAsync(td => td.TerminalDisclaimerAppId == appRecord.AppId);
                        if (hasTDChild)
                        {
                            var oldStatus = await _applicationService.QueryableChildList<PatApplicationStatus>().FirstOrDefaultAsync(st => st.ApplicationStatus == oldCountryApp.ApplicationStatus);
                            var newStatus = await _applicationService.QueryableChildList<PatApplicationStatus>().FirstOrDefaultAsync(st => st.ApplicationStatus == application.ApplicationStatus);

                            if (oldStatus.ActiveSwitch != newStatus.ActiveSwitch)
                            {
                                 oldStatus = await _applicationService.ApplicationStatuses.AsNoTracking().FirstOrDefaultAsync(st => st.ApplicationStatus == oldCountryApp.ApplicationStatus);
                                 newStatus = await _applicationService.ApplicationStatuses.AsNoTracking().FirstOrDefaultAsync(st => st.ApplicationStatus == application.ApplicationStatus);
                                if (oldStatus != null && newStatus != null && oldStatus.ActiveSwitch != newStatus.ActiveSwitch)
                                {
                                    checkTD = true;
                                }
                            }
                        }
                    }
                    if (oldCountryApp.CaseNumber.ToLower() != appRecord.CaseNumber.ToLower() || oldCountryApp.Country.ToLower() != appRecord.Country.ToLower() ||
                        (oldCountryApp.SubCase ?? "").ToLower() != (appRecord.SubCase ?? "").ToLower()) {
                        recordKeyModified = true;
                        if (settings.IsSharePointIntegrationOn)
                            oldRecordKey = SharePointViewModelService.BuildRecKey(oldCountryApp.CaseNumber, oldCountryApp.Country, oldCountryApp.SubCase);
                    }

                }
                else
                {
                    if (settings.IsWorkflowOn)
                    {
                        var invention = await _inventionService.QueryableList.Where(i => i.CaseNumber == application.CaseNumber).FirstOrDefaultAsync();
                        oldDisclosureStatus = invention.DisclosureStatus;
                    }
                }

                UpdateEntityStamps(application, application.AppId);
                var isIDSModify = (await _authService.AuthorizeAsync(User, IDSAuthorizationPolicy.FullModify)).Succeeded;
                if (isIDSModify)
                {
                    idsInfo = _mapper.Map<CountryApplicationDetailViewModel, PatIDSRelatedCasesInfo>(appRecord);
                    UpdateEntityStamps(idsInfo, idsInfo.RelatedCasesId);
                }
                else
                {
                    idsInfo = null;
                }

                var checkStatusChangeWorkFlow = true;
                var checkDisclosureStatusChangeWorkFlow = false;
                if (application.AppId > 0)
                {
                    applicationModifieds = await _applicationService.GetModifiedFields(application);

                    //only if casenumber is modified (new family)
                    var hasRelatedCasesMassCopy = settings.IsRelatedCasesMassCopyOn && appRecord.CaseNumber.ToLower() != oldCaseNumber.ToLower();
                    var hasIDSMassCopy = settings.IsIDSMassCopyOn && hasRelatedCasesMassCopy; 
                    await _applicationService.UpdateCountryApplication(application, idsInfo, dateCreated, hasRelatedCasesMassCopy, hasIDSMassCopy);

                    if (recordKeyModified && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                    {
                        var newRecordKey = SharePointViewModelService.BuildRecKey(application.CaseNumber, application.Country, application.SubCase);
                        await _sharePointViewModelService.RenameRecordKey(SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Application, oldRecordKey, newRecordKey);
                    }
                }
                else
                {
                    CountryApplicationCopyViewModel copyOptions = null;
                    if (!string.IsNullOrEmpty(appRecord.CopyOptions))
                    {
                        copyOptions = JsonConvert.DeserializeObject<CountryApplicationCopyViewModel>(appRecord.CopyOptions);
                        application.ParentAppId = copyOptions.Relationship == "C" ? copyOptions.AppId : copyOptions.ParentAppId;
                        application.ApplicationStatus = copyOptions.Relationship == "C" ? "" : application.ApplicationStatus;
                    }
                    application.ExportControl = application.ExportControl ?? false;

                    var hasRelatedCasesMassCopy = settings.IsRelatedCasesMassCopyOn;
                    if (copyOptions != null)
                        hasRelatedCasesMassCopy = hasRelatedCasesMassCopy && copyOptions.CopyRelatedCases;

                    var hasIDSMassCopy = settings.IsIDSMassCopyOn && hasRelatedCasesMassCopy; //IDS mass copy is based on related cases
                    if (copyOptions != null)
                        hasIDSMassCopy = hasIDSMassCopy && copyOptions.CopyIDS;

                    await _applicationService.AddCountryApplication(application, idsInfo, dateCreated, hasRelatedCasesMassCopy, hasIDSMassCopy);
                    if (copyOptions != null)
                    {
                        var userName = User.GetUserName();
                        await _applicationService.CopyCountryApplication(copyOptions.AppId, application.AppId,
                            copyOptions.CopyImages, copyOptions.CopyAssignments, copyOptions.CopyInventors,
                            copyOptions.CopyLicenses, copyOptions.CopyOwners, copyOptions.CopyCosts, copyOptions.CopyIDS, copyOptions.CopyRelatedCases,
                            copyOptions.CopyRelatedTrademarks, copyOptions.CopyInventorAward, copyOptions.CopyProducts, copyOptions.CopyTerminalDisclaimer, userName);

                        if (copyOptions.CopyImages && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                        {
                            var sourceApplication = await _applicationService.GetById(copyOptions.AppId);
                            var sourceRecKey = SharePointViewModelService.BuildRecKey(sourceApplication.CaseNumber, sourceApplication.Country, sourceApplication.SubCase);

                            var graphClient = _sharePointService.GetGraphClient();
                            var sourceList = new List<SharePointGraphDriveItemViewModel>();

                            //make sure that source is in the doc tables
                            if (settings.IsSharePointIntegrationByMetadataOn)
                            {
                                sourceList = await graphClient.GetSiteDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Application, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                            }
                            else
                            {
                                sourceList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Application, sourceRecKey));
                            }
                            if (sourceList.Any()) {
                                var sourceSyncs = new List<SharePointSyncDTO>();
                                foreach (var item in sourceList)
                                {
                                    var sync = new SharePointSyncDTO
                                    {
                                        Id = item.DriveItem.Id,
                                        Name = item.DriveItem.Name,
                                        ParentId = copyOptions.AppId.ToString(),
                                        DocLibrary = SharePointDocLibrary.Patent,
                                        DocLibraryFolder = SharePointDocLibraryFolder.Application,
                                        IsImage = item.DriveItem.Image != null,
                                        Author = item.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                                    };
                                    _sharePointViewModelService.GetListItemValues(sync, item.DriveItem.ListItem);
                                    sourceSyncs.Add(sync);
                                }
                                await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), sourceSyncs);

                                if (settings.IsSharePointIntegrationByMetadataOn)
                                {
                                    var dtnRecKey = SharePointViewModelService.BuildRecKey(application.CaseNumber, application.Country, application.SubCase);
                                    var docs = await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Application, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field), dtnRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                                    if (docs.Any())
                                    {
                                        docs.Each(d => { d.DataKey = DataKey.Application; d.ParentId = copyOptions.AppId; d.RecordId = application.AppId; });
                                        await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetEmail(), docs);
                                    };
                                }
                                else
                                {
                                    var dtnParentKey = sourceApplication.CaseNumber.ToLower() == appRecord.CaseNumber.ToLower() ? "" : appRecord.CaseNumber;
                                    var dtnRecKey = SharePointViewModelService.BuildDesignationRecKey(appRecord.CaseNumber, appRecord.Country, appRecord.SubCase);
                                    await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Application, sourceRecKey, dtnRecKey, dtnParentKey);
                                    var dtnList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Application, SharePointViewModelService.BuildRecKey(application.CaseNumber, application.Country, application.SubCase)));
                                    var dtnSyncs = new List<SharePointSyncDTO>();
                                    foreach (var item in dtnList)
                                    {
                                        var sync = new SharePointSyncDTO
                                        {
                                            Id = item.DriveItem.Id,
                                            Name = item.DriveItem.Name,
                                            ParentId = application.AppId.ToString(),
                                            DocLibrary = SharePointDocLibrary.Patent,
                                            DocLibraryFolder = SharePointDocLibraryFolder.Application,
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

                var isInventorAwardOn = settings.IsInventorAwardOn;
                if (isInventorAwardOn)
                {
                    await _appAwardService.UpdateInventorAppAwards(application.AppId, applicationModifieds, false, User.GetUserName());
                }

                if (settings.IsWorkflowOn)
                {
                    var savedApplication = await CountryApplications.Where(c => c.AppId == application.AppId).Include(c => c.Invention).Include(c => c.PatApplicationStatus).FirstOrDefaultAsync();

                    //export control can make this null
                    if (savedApplication != null)
                    {
                        var emailUrl = Url.Action("EmailSaveWorkflow");
                        var actionEmailUrl = Url.Action("Email", "ActionDue");
                        var disclosureStatusChangeEmailUrl = Url.Action("Email", "Invention");

                        checkDisclosureStatusChangeWorkFlow = savedApplication.Invention.DisclosureStatus.ToLower() != oldDisclosureStatus.ToLower();
                        var emailWorkflows = await _applicationViewModelService.ProcessSaveWorkflow(savedApplication, checkStatusChangeWorkFlow, oldApplicationStatus, emailUrl, User.GetUserName(), actionEmailUrl, checkDisclosureStatusChangeWorkFlow,oldDisclosureStatus, disclosureStatusChangeEmailUrl);
                        if (emailWorkflows.Any())
                        {
                            return Json(new { id = application.AppId, sendEmail = true, emailWorkflows, checkTD });
                        }
                    }
                    return Json(new { id = application.AppId, checkTD });
                }
                else
                    return Json(new { id = application.AppId, checkTD });
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] CountryApplicationDetailViewModel appRecord)
        {
            if (ModelState.IsValid)
            {
                var application = await _applicationService.GetById(appRecord.AppId); //also validates the record permission
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
                var canModifyRemarks = hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, appRecord.RespOffice, PatentAuthorizationPolicy.RemarksOnlyModifyByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.RemarksOnlyModify)).Succeeded;
                if (!canModifyRemarks) throw new NoRecordPermissionException();

                application.Remarks = appRecord.Remarks;
                application.tStamp = appRecord.tStamp;
                UpdateEntityStamps(application, application.AppId);

                PatIDSRelatedCasesInfo idsInfo;
                var isIDSModify = User.HasRespOfficeFilter(SystemType.IDS) ? (await _authService.AuthorizeAsync(User, appRecord.RespOffice, IDSAuthorizationPolicy.FullModifyByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, IDSAuthorizationPolicy.FullModify)).Succeeded;
                if (isIDSModify)
                {
                    idsInfo = _mapper.Map<CountryApplicationDetailViewModel, PatIDSRelatedCasesInfo>(appRecord);
                    UpdateEntityStamps(idsInfo, idsInfo.RelatedCasesId);
                }
                else
                {
                    idsInfo = null;
                }

                var dateCreated = DateTime.Now;
                await _applicationService.UpdateCountryApplication(application, idsInfo, dateCreated);
                return Json(application.AppId);

            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveDeDocket([FromBody] CountryApplicationDetailViewModel viewModel)
        {
            var settings = await _settings.GetSetting();
            var isDeDocketer = settings.IsDeDocketOn && User.IsDeDocketer(SystemType.Patent, viewModel.RespOffice ?? "");

            if (!isDeDocketer)
                return Forbid();

            var application = _mapper.Map<CountryApplicationDetailViewModel, CountryApplication>(viewModel);

            UpdateEntityStamps(application, application.AppId);

            await _applicationService.UpdateDeDocket(application);

            return Json(application.AppId);
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveIDSInfo([FromBody] PatIDSRelatedCasesInfo idsInfo)
        {
            if (ModelState.IsValid)
            {
                var application = await _applicationService.GetById(idsInfo.AppId); //validates the record permission

                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.IDS);

                var isIDSModify = hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, application.RespOffice, IDSAuthorizationPolicy.FullModifyByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, IDSAuthorizationPolicy.FullModify)).Succeeded;
                if (isIDSModify)
                {
                    UpdateEntityStamps(idsInfo, idsInfo.RelatedCasesId);
                    await _idsService.SaveIDSInfo(idsInfo);
                    return Json(idsInfo.AppId);
                }
                else
                {
                    throw new NoRecordPermissionException();
                }
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpGet()]
        public async Task<IActionResult> Copy(int id)
        {
            var application = await _applicationService.CountryApplications.Where(c => c.AppId == id).FirstOrDefaultAsync();
            if (application != null)
            {
                var viewModel = new CountryApplicationCopyViewModel();

                var userCopySettings = await _applicationService.GetMainCopySettings(User.GetUserIdentifier());
                if (userCopySettings != null)
                {
                    viewModel = JsonConvert.DeserializeObject<CountryApplicationCopyViewModel>(userCopySettings.Settings);
                }
                viewModel.AppId = id;
                viewModel.ParentAppId = application.ParentAppId;
                viewModel.CaseNumber = application.CaseNumber;
                viewModel.Country = application.Country;
                viewModel.CaseType = application.CaseType;

                viewModel.CanCopyIDS = User.IsInSystem(SystemType.IDS);
                if (viewModel.CanCopyIDS)
                {
                    viewModel.CanCopyIDS = (await _authService.AuthorizeAsync(User, IDSAuthorizationPolicy.FullModify)).Succeeded;
                }
                return PartialView("_Copy", viewModel);
            }
            return BadRequest();            
        }

        [HttpGet()]
        public async Task<IActionResult> GetCopySettings()
        {
            var setting = await _settings.GetSetting();
            var isBillingNoOn = setting.IsBillingNoOn;
            var isStorageOn = setting.IsStorageOn;
            var isTerminalDisclaimerOn = setting.IsTerminalDisclaimerOn;
            var userName = User.GetUserName();

            var list = await _applicationService.CountryApplicationCopySettings.Where(s => s.UserName == userName).OrderBy(s => s.FieldDesc).ToListAsync();
            if (list.Count == 0)
            {
                var defaults = await _applicationService.CountryApplicationCopySettings.Where(s => string.IsNullOrEmpty(s.UserName)).OrderBy(s => s.FieldDesc).ToListAsync();
                defaults.Each(s => { s.UserName = userName; s.CopySettingId = 0; });
                await _applicationService.AddCopySettings(defaults);
                list = await _applicationService.CountryApplicationCopySettings.Where(s => s.UserName == userName).AsNoTracking().OrderBy(s => s.FieldDesc).ToListAsync();
            }

            var billingNo = list.FirstOrDefault(f => f.FieldName == "BillingNumber");
            var storage = list.FirstOrDefault(f => f.FieldName == "Storage");
            var terminalDisclaimer = list.FirstOrDefault(f => f.FieldName == "TerminalDisclaimer");

            var newFields = new List<CountryApplicationCopySetting>();
            var deleteFields = new List<CountryApplicationCopySetting>();

            if (isBillingNoOn && billingNo == null)
                newFields.Add(new CountryApplicationCopySetting { FieldName = "BillingNumber", FieldDesc = "Billing Number", Copy = true,UserName= userName });

            if (isStorageOn && storage == null)
                newFields.Add(new CountryApplicationCopySetting { FieldName = "Storage", FieldDesc = "Storage", Copy = true, UserName = userName });

            if (isTerminalDisclaimerOn && terminalDisclaimer == null)
                newFields.Add(new CountryApplicationCopySetting { FieldName = "TerminalDisclaimer", FieldDesc = "Terminal Disclaimer", Copy = true, UserName = userName });

            if (!isBillingNoOn && billingNo != null)
                deleteFields.Add(billingNo);

            if (!isStorageOn && storage != null)
                deleteFields.Add(storage);

            if (!isTerminalDisclaimerOn && terminalDisclaimer != null)
                deleteFields.Add(terminalDisclaimer);

            if (newFields.Count > 0 || deleteFields.Count > 0)
            {
                await _applicationService.RefreshCopySetting(newFields, deleteFields);
                list = await _applicationService.CountryApplicationCopySettings.Where(s => s.UserName == userName).AsNoTracking().OrderBy(s => s.FieldDesc).ToListAsync();
            }
            return PartialView("_CopySettings", list);
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopySetting(CountryApplicationCopySetting setting)
        {
            if (ModelState.IsValid)
            {
                setting.UserName = User.GetUserName();
                await _applicationService.UpdateCopySetting(setting);
                return Ok();
            }
            return BadRequest();
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopyMainSetting(string name, bool copy)
        {
            if (ModelState.IsValid)
            {
                var userCopySettings = await _applicationService.GetMainCopySettings(User.GetUserIdentifier());
                if (userCopySettings != null)
                {
                    var previousCopySetting = JsonConvert.DeserializeObject<CountryApplicationCopyViewModel>(userCopySettings.Settings);
                    PropertyInfo info = previousCopySetting.GetType().GetProperty(name);
                    if (info != null)
                        info.SetValue(previousCopySetting, copy, null);

                    var appCopySetting = JsonConvert.SerializeObject(previousCopySetting);
                    userCopySettings.Settings = appCopySetting;
                    await _applicationService.UpdateMainCopySettings(userCopySettings);
                }
                else
                {
                    var settings = new CountryApplicationCopyViewModel();
                    PropertyInfo info = settings.GetType().GetProperty(name);
                    if (info != null)
                        info.SetValue(settings, copy, null);

                    userCopySettings = new CPiUserSetting();
                    userCopySettings.UserId = User.GetUserIdentifier();
                    userCopySettings.SettingId = await _applicationService.GetMainCopySettingId();
                    userCopySettings.Settings = JsonConvert.SerializeObject(settings);
                    await _applicationService.UpdateMainCopySettings(userCopySettings);
                }
                return Ok();
            }
            return BadRequest();
        }


        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditCopied([FromBody] CountryApplicationCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var application = await _applicationService.GetById(copy.AppId); //validate permission
            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");

        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var application = await _applicationService.GetById(id);
            return ViewComponent("RecordStamps", new { createdBy = application.CreatedBy, dateCreated = application.DateCreated, updatedBy = application.UpdatedBy, lastUpdate = application.LastUpdate, application.tStamp });
        }

        public async Task<IActionResult> UpdateRecordStamps(int id)
        {
            var application = await _applicationService.GetById(id);
            if (application != null)
            {
                application.UpdatedBy = User.GetUserName();
                application.LastUpdate = DateTime.Now;
                await _applicationService.UpdateCountryApplication(application, null, (DateTime)application.LastUpdate);
            }

            return Ok();
        }

        public IActionResult GetCountryApplicationsList(string textProperty, string text, FilterType filterType, string requiredRelation = "")
        {
            var applications = CountryApplications;
            applications = QueryHelper.BuildCriteria(applications, textProperty, text, filterType, requiredRelation);
            var list = applications.Select(c => new { c.AppId, c.CaseNumber, c.Country, c.SubCase }).OrderBy(c => new { c.CaseNumber, c.Country, c.SubCase }).ToList();
            return Json(list);
        }

        public async Task<IActionResult> InventionCountryApplicationRead([DataSourceRequest] DataSourceRequest request, int invId)
        {
            var result = (await _applicationViewModelService.GetInventionCountryApplications(invId)).ToDataSourceResult(request);
            return Json(result);
        }

        public async Task<IActionResult> InventionCountryApplicationGridRead([DataSourceRequest] DataSourceRequest request, InventionCountryApplicationSearchViewModel search)
        {
            var result = (await _applicationViewModelService.GetInventionCountryApplications(search.CountryApplicationInvId))
                    .Where(c =>

                    (string.IsNullOrEmpty(search.CountryApplicationCaseNumber) || search.CountryApplicationCaseNumber.Equals(c.CaseNumber)) &&
                    (string.IsNullOrEmpty(search.CountryApplicationCountry) || search.CountryApplicationCountry.Equals(c.Country)) &&
                    (string.IsNullOrEmpty(search.CountryApplicationSubCase) || search.CountryApplicationSubCase.Equals(c.SubCase)) &&
                    (string.IsNullOrEmpty(search.CountryApplicationCaseType) || search.CountryApplicationCaseType.Equals(c.CaseType)) &&
                    (string.IsNullOrEmpty(search.CountryApplicationStatus) || search.CountryApplicationStatus.Equals(c.ApplicationStatus)) &&
                    (string.IsNullOrEmpty(search.CountryApplicationAppNumber) || search.CountryApplicationAppNumber.Equals(c.AppNumber)) &&
                    (search.FilDateFrom == null || c.FilDate >= search.FilDateFrom) &&
                    (search.FilDateTo == null || c.FilDate <= search.FilDateTo) &&
                    (string.IsNullOrEmpty(search.CountryApplicationPatNumber) || search.CountryApplicationPatNumber.Equals(c.PatNumber)) &&
                    (search.IssDateFrom == null || c.IssDate >= search.IssDateFrom) &&
                    (search.IssDateTo == null || c.IssDate <= search.IssDateTo)
                    ).ToDataSourceResult(request);
            return Json(result);
        }

        public async Task<IActionResult> GetInventionCountryApplicationGridSearchData(string property, string text, FilterType filterType, int invId, string requiredRelation = "")
        {
            var applications = (await _applicationViewModelService.GetInventionCountryApplications(invId)).AsQueryable().ProjectTo<CountryApplicationSearchResultViewModel>().ToList();
            var list = QueryHelper.BuildCriteria(applications.AsQueryable(), property, text, filterType, requiredRelation);
            var propertyExpression = ExpressionHelper.GetStringPropertyExpression<CountryApplicationSearchResultViewModel>(property);
            var result = list.GroupBy(propertyExpression).Select(x => x.First()).OrderBy(property).ToList(); //distinct not working
            return Json(result);
        }

        public async Task<IActionResult> GetRelatedApplications([DataSourceRequest] DataSourceRequest request, int appId, string relatedBy,bool activeOnly)
        {
            var application = await _applicationService.GetById(appId);
            var result = (await _applicationViewModelService.GetRelatedApplications(application.InvId, appId, relatedBy, activeOnly)).ToDataSourceResult(request);
            return Json(result);
        }

        public async Task<IActionResult> GetRespOfficeList()
        {
            var data = await _applicationService.GetAllowedRespOffices();
            return Json(data);
        }

        public IActionResult GetModifyRespOfficeList()
        {
            return RedirectToAction(nameof(GetModifyRespOfficeList), "Invention");
        }

        public async Task<IActionResult> GetOptionalFieldsSetting(string? country, string? caseType)
        {

            if (country.HasValue())
            {
                var setting = await _settings.GetSetting();
                var taxScheduleLabel = "Tax Schedule";
                var showTaxSheduleAndClaim = setting.CountriesWithTaxSchedAndClaimField.Contains(country);
                
                return Json(new
                {
                    taxScheduleLabel = _localizer[taxScheduleLabel].ToString(),
                    showClaimField = showTaxSheduleAndClaim || taxScheduleLabel.ToLower().StartsWith("claim"),
                    showTaxScheduleField = showTaxSheduleAndClaim || !taxScheduleLabel.ToLower().StartsWith("claim"),
                    showNationalField = setting.CountriesWithNationalField.Contains(country),
                    showConfirmationField = setting.CountriesWithConfirmationField.Contains(country),
                    showTrackOne = country == "US",
                    /* Unitary Patent Start */
                    showUnitaryEffectFields = await _applicationService.ShouldShowUnitaryPatentFields((int)UnitaryPatent.ShowUnitaryEffect, country, caseType ?? "", 0),
                    showUPCStatusFields = await _applicationService.ShouldShowUnitaryPatentFields((int)UnitaryPatent.ShowUPCStatus, country, caseType ?? "", 0)
                    /* Unitary Patent end */
                });
            }
            return Ok();
        }

        public async Task<IActionResult> GetUSDefaultTaxSchedule(string caseNumber)
        {
            string taxSchedule = "";
            var client = await _inventionService.QueryableList.Where(i => i.CaseNumber == caseNumber).Select(i => i.Client).FirstOrDefaultAsync();
            if (client != null)
            {
                taxSchedule = client.TaxSchedule;
            }
            if (string.IsNullOrEmpty(taxSchedule))
            {
                var setting = await _settings.GetSetting();
                taxSchedule = setting.DefaultUSTaxSchedule;
            }
            return Json(new { taxSchedule });
        }

        public async Task<IActionResult> GetRespOffice(string caseNumber)
        {
            string respOffice = await GetDefaultRespOffice(caseNumber);
            return Json(new { respOffice });
        }

        public async Task<IActionResult> TerminalDisclaimerFromMultipleConfirm(int appId)
        {
            var terminalDisclaimer = await _applicationService.QueryableChildList<PatTerminalDisclaimer>().Where(a => a.AppId == appId && (a.TerminalDiscCountryApplication.ExpDate != null || a.ExpDate !=null))
            .Select(td => new TerminalDisclaimerViewModel
            {
                TerminalDisclaimerId = td.TerminalDisclaimerId,
                AppId = td.AppId,
                TerminalDisclaimerAppId = td.TerminalDisclaimerAppId,
                PatNumber = td.TerminalDiscCountryApplication !=null ? td.TerminalDiscCountryApplication.PatNumber : td.PatNumber ?? "",
                ExpDate = td.TerminalDiscCountryApplication !=null ?  td.TerminalDiscCountryApplication.ExpDate : td.ExpDate,
                RelatedCaseNumber= td.TerminalDiscCountryApplication != null ? td.TerminalDiscCountryApplication.CaseNumber : "",
                Country = td.TerminalDiscCountryApplication != null ? td.TerminalDiscCountryApplication.Country : td.Country,
                SubCase = td.TerminalDiscCountryApplication != null ? td.TerminalDiscCountryApplication.SubCase : "",
                AppTitle = td.TerminalDiscCountryApplication != null ? td.TerminalDiscCountryApplication.AppTitle : "",
                IssDate = td.TerminalDiscCountryApplication != null ? td.TerminalDiscCountryApplication.IssDate : null,
            }).OrderBy(td => td.ExpDate).FirstOrDefaultAsync();

            if (terminalDisclaimer !=null) {
                return PartialView("_TerminalDisclaimerConfirm", terminalDisclaimer);
            }
            return Ok();
        }
        

        public async Task<IActionResult> CheckTerminalDisclaimerChildConfirm(int appId)
        {
            //var hasChild = await _applicationService.CountryApplications.AnyAsync(c => c.TerminalDisclaimerAppId == appId);
            var hasChild = await _applicationService.QueryableChildList<PatTerminalDisclaimer>().AnyAsync(td => td.TerminalDisclaimerAppId == appId);
            if (hasChild)
            {
                return PartialView("_TerminalDisclaimerChildConfirm", appId);
            }
            return Ok();
        }

        public async Task<IActionResult> GetTerminalDisclaimerChildren([DataSourceRequest] DataSourceRequest request, int appId)
        {
            var children = await _applicationService.GetTerminalDisclaimerChildren(appId);
            var result = await children.ToDataSourceResultAsync(request);
            return Json(result);
        }

        //[HttpPost]
        //public async Task<IActionResult> TerminalDisclaimerUpdateExpiration([FromBody] CountryApplicationDetailViewModel app)
        //{
        //    var source = await _applicationService.CountryApplications.FirstOrDefaultAsync(c => c.AppId == (int)app.TerminalDisclaimerAppId);
        //    if (source != null)
        //    {
        //        var application = await _applicationService.GetById(app.AppId);
        //        application.ExpDate = source.ExpDate;
        //        UpdateEntityStamps(application, application.AppId);
        //        await _applicationService.UpdateCountryApplication(application, null, DateTime.Now);
        //        var result = new { application.ExpDate, tStamp = Convert.ToBase64String(application.tStamp) };
        //        return Json(result);
        //    }
        //    return Ok();
        //}

        [HttpPost]
        public async Task<IActionResult> TerminalDisclaimerUpdateExpiration([FromBody] TerminalDisclaimerViewModel app)
        {
            var application = await _applicationService.GetById(app.AppId);
            if (application != null)
            {
                application.ExpDate = app.ExpDate;
                UpdateEntityStamps(application, application.AppId);
                await _applicationService.UpdateCountryApplication(application, null, DateTime.Now);
                var result = new { application.ExpDate, tStamp = Convert.ToBase64String(application.tStamp) };
                return Json(result);
            }
            return Ok();
        }

        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> TerminalDisclaimerUpdateChildExpiration(int appId, List<PatTerminalDisclaimerChildDTO> destination)
        {
            var updatedBy = User.GetUserName();
            var application = await _applicationService.GetById(appId);
            if (application != null)
            {
                var newExpirationDate = application.ExpDate;
                destination.ForEach(d => d.NewExpDate = newExpirationDate);
                await _applicationService.UpdateExpirationDate(destination, updatedBy);
            }
            return Ok();
        }

        //[HttpPost]
        //public async Task<IActionResult> TerminalDisclaimerAddAction(int appId, int relatedAppId)
        //{
        //    var source = await _applicationService.GetById(relatedAppId);
        //    if (source.ExpDate != null)
        //    {
        //        if (! await _applicationService.HasTerminalDisclaimerAction(appId)) {
        //            var application = await _applicationService.GetById(appId);
        //            var actionDue = new PatActionDue
        //            {
        //                AppId = application.AppId,
        //                CaseNumber = application.CaseNumber,
        //                Country = application.Country,
        //                SubCase = application.SubCase,
        //                BaseDate = DateTime.Today
        //            };
        //            UpdateEntityStamps(actionDue, 0);
        //            await _applicationService.TerminalDisclaimerAddAction(actionDue, (DateTime)source.ExpDate);
        //        }

        //    }
        //    return Ok();
        //}

        private async Task<DetailPageViewModel<CountryApplicationDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<CountryApplicationDetailViewModel>();
            await _delegationService.DelegationSetUp();

            viewModel.Detail = await _applicationViewModelService.CreateViewModelForDetailScreen(id);
            if (viewModel.Detail == null) return viewModel;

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
            //viewModel.Detail.DefaultImage = await GetDefaultImage(id);

            ////check default image permission
            //var userAccountSettings = await _userSettingManager.GetUserSetting<UserAccountSettings>(User.GetUserIdentifier());
            //if (viewModel.Detail.DefaultImage != null && !viewModel.Detail.DefaultImage.IsPublic && userAccountSettings.RestrictPrivateDocuments)
            //    viewModel.Detail.DefaultImage = null;

            viewModel.PageActions = await GetMorePageActions(viewModel);
            viewModel.CanGenerateLetter = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessLetters)).Succeeded;

            AddDefaultNavigationUrls(viewModel);

            viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
            viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
            viewModel.LetterScreenUrl = $"{viewModel.LetterScreenUrl}/{id}";
            viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{id}";

            viewModel.Container = _dataContainer;

            //search screen and delete confirmation urls
            viewModel.SearchScreenUrl = Url.Action("Index");
            viewModel.DeleteConfirmationUrl = Url.Action("ConfirmationCode", "DeleteConfirmation", new { Area = "" });

            var setting = await _settings.GetSetting();
            if (setting.IsMapOn)
            {
                viewModel.CanViewMap = true;
                viewModel.MapScreenUrl = Url.Action("Application", "Map", new { area = "Shared", id = $"{id}" });
            }

            if (setting.IsShowCustomFieldOn)
            {
                viewModel.Detail.SysCustomFieldSettings = await _applicationViewModelService.GetCustomFields();
            }

            //products permission
            var productPermission = new DetailPagePermission();
            var settings = await _settings.GetSetting();
            var isProductsOn = settings.IsProductsOn && (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessProducts)).Succeeded;
            if (isProductsOn)
            {
                var canModifyProducts = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.ProductsModify)).Succeeded;

                productPermission.CanAddRecord = canModifyProducts;
                productPermission.CanEditRecord = canModifyProducts;
                productPermission.CanDeleteRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.ProductsCanDelete)).Succeeded; ;
            }
            ViewBag.ProductPermission = productPermission;
            ViewBag.IsProductsOn = isProductsOn;

            /*Unitary Patent start */
            viewModel.Detail.ShowUnitaryEffectFields = await _applicationService.ShouldShowUnitaryPatentFields((int)UnitaryPatent.ShowUnitaryEffect, viewModel.Detail.Country, viewModel.Detail.CaseType, viewModel.Detail.AppId);
            viewModel.Detail.ShowUPCStatusFields = await _applicationService.ShouldShowUnitaryPatentFields((int)UnitaryPatent.ShowUPCStatus, viewModel.Detail.Country, viewModel.Detail.CaseType, viewModel.Detail.AppId);
            viewModel.Detail.DesignatedCount = await _applicationService.GetUnitaryPatentDesignatedCount((int)UnitaryPatent.GetDesignatedCount, viewModel.Detail.Country, viewModel.Detail.CaseType, viewModel.Detail.AppId);
            /*Unitary Patent end */

            if (settings.IsMyFavoriteOn)
            {
                viewModel.Detail.FavoriteCount = _myFavoriteService.GetFavoriteCount(SystemTypeCode.Patent, "AppId", id);
                viewModel.Detail.IsFavorite = _myFavoriteService.IsFavorite(SystemTypeCode.Patent, "AppId", id, User.GetEmail());
            }
            
            return viewModel;
        }

        public async Task<IActionResult> GetExpDate(int appId)
        {
            var result = await this.CountryApplications.Where(ca => ca.AppId == appId).Select(ca => new { ca.ExpDate, tStamp = Convert.ToBase64String(ca.tStamp) }).FirstOrDefaultAsync();
            return Json(result);
        }

        private async Task<DetailPageViewModel<CountryApplicationDetailViewModel>> PrepareAddScreen(string caseNumber, string country, string subCase)
        {
            var viewModel = new DetailPageViewModel<CountryApplicationDetailViewModel>();

            viewModel.Detail = await _applicationViewModelService.CreateViewModelForDetailScreen(0);
            viewModel.Detail.CaseNumber = caseNumber;
            viewModel.Detail.Country = country;
            viewModel.Detail.SubCase = subCase;

            viewModel.AddPatentSecurityPolicies(false);
            await viewModel.ApplyDetailPagePermission(User, _authService);

            AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            var setting = await _settings.GetSetting();
            if (setting.IsShowCustomFieldOn)
            {
                viewModel.Detail.SysCustomFieldSettings = await _applicationViewModelService.GetCustomFields();
            }

            if (User.IsRespOfficeOn(SystemType.Patent) && !string.IsNullOrEmpty(caseNumber))
            {
                viewModel.Detail.RespOffice = await GetDefaultRespOffice(caseNumber);
            }

            return viewModel;
        }

        private async Task<string> GetDefaultRespOffice(string caseNumber)
        {
            var parent = await _inventionService.QueryableList.Where(i => i.CaseNumber == caseNumber).FirstOrDefaultAsync();
            var allowed = await _inventionService.GetRespOffices(SystemType.Patent, CPiPermissions.FullModify);
            var hasAccess = allowed.Any(a => a.RespOffice == parent.RespOffice);
            if (hasAccess)
                return parent.RespOffice;

            else
            {
                return allowed.First().RespOffice;
            }
        }

        //private async Task<DefaultImageViewModel> GetDefaultImage(int appId)
        //{
        //    var setting = await _settings.GetSetting();
        //    if (setting.IsSharePointIntegrationOn)
        //    {
        //        var ca = _applicationService.CountryApplications.First(c => c.AppId == appId);
        //        var folder = "Patent/" + ca.CaseNumber + "-" + ca.Country + (string.IsNullOrEmpty(ca.SubCase) ? "" : ("-" + ca.SubCase));
        //        var sqImage = _sharePointService.GetDefaultImage(folder);
        //        return sqImage;
        //    }

        //    var image = await _docViewModelService.GetDefaultImage(SystemType.Patent, ScreenCode.Application, SystemTypeCode.Patent, "AppId", appId);

        //    //use invention default
        //    if (image == null)
        //    {
        //        var invId = (await _applicationService.GetById(appId)).InvId;
        //        image = await _docViewModelService.GetDefaultImage(SystemType.Patent, ScreenCode.Invention, SystemTypeCode.Patent, "InvId", invId);
        //    }
        //    return image;
        //}

        //[AllowAnonymous(), AllowedIPOnly()]
        //public IActionResult GetSPDefaultImage(int id)
        //{
        //    var ca = _applicationService.CountryApplications.First(c => c.AppId == id);
        //    var folder = "Patent/" + ca.CaseNumber + "-" + ca.Country + (string.IsNullOrEmpty(ca.SubCase) ? "" : ("-" + ca.SubCase));
        //    var spImage = _sharePointService.GetDefaultImageFile(folder);
        //    return new FileStreamResult(spImage.Stream, spImage.ContentType) { FileDownloadName = spImage.DownloadName };
        //}

        private async Task<bool> CanHaveDesignatedCountry(string country, string caseType)
        {
            return await _applicationService.CanHaveDesignatedCountry(country, caseType);
        }

        private async System.Threading.Tasks.Task ExtractCopyParams(DetailPageViewModel<CountryApplicationDetailViewModel> page)
        {
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<CountryApplicationCopyViewModel>(copyOptionsString);

            CountryApplicationDetailViewModel source = null;
            if (copyOptions.CopyCaseInfo || copyOptions.Relationship == "C")
                source = await _applicationViewModelService.CreateViewModelForDetailScreen(copyOptions.AppId);

            page.Detail = new CountryApplicationDetailViewModel();
            page.Detail.AppId = 0;
            page.Detail.CaseNumber = copyOptions.CaseNumber;
            page.Detail.Country = copyOptions.Country;
            page.Detail.SubCase = copyOptions.SubCase;
            page.Detail.CaseType = copyOptions.CaseType;

            if (source != null)
            {
                var userName = User.GetUserName();
                var copySetting = await _applicationService.CountryApplicationCopySettings.Where(s => s.UserName == userName).FirstOrDefaultAsync();
                if (copySetting == null) {
                    var defaults = await _applicationService.CountryApplicationCopySettings.Where(s => string.IsNullOrEmpty(s.UserName)).ToListAsync();
                    defaults.Each(s => { s.UserName = userName; s.CopySettingId = 0; });
                    await _applicationService.AddCopySettings(defaults);
                }
                var copySettings = await _applicationService.CountryApplicationCopySettings.Where(s => s.UserName == userName && s.Copy).AsNoTracking().ToListAsync();
                var copySettingsChild = _applicationService.CountryApplicationCopySettingsChild;

                //only copy the parent info
                if (copyOptions.Relationship == "C")
                {
                    foreach (var item in copySettingsChild) {
                        var value = source.GetType().GetProperty(item.FromField).GetValue(source, null);
                        page.Detail.GetType().GetProperty(item.ToField).SetValue(page.Detail, value);
                    }
                }
                else {
                    foreach (var item in copySettings)
                    {
                        var fieldNames = item.FieldName.Split(";").ToList();
                        foreach (var name in fieldNames)
                        {
                            var value = source.GetType().GetProperty(name).GetValue(source, null);
                            //child 
                            //if (copyOptions.Relationship == "C")
                            //{
                            //    var childSettings = copySettingsChild.Where(c => c.FromField.Trim().ToLower() == name.Trim().ToLower()).ToList();
                            //    if (childSettings.Any())
                            //    {
                            //        foreach (var childSetting in childSettings)
                            //        {
                            //            page.Detail.GetType().GetProperty(childSetting.ToField).SetValue(page.Detail, value);
                            //        }
                            //    }
                            //    else
                            //    {
                            //        if (!copySettingsChild.Any(c => c.ToField.Trim().ToLower() == name.Trim().ToLower()))
                            //            page.Detail.GetType().GetProperty(name).SetValue(page.Detail, value);
                            //    }
                            //}
                            //else
                            //{
                            //    page.Detail.GetType().GetProperty(name).SetValue(page.Detail, value);
                            //}
                            page.Detail.GetType().GetProperty(name).SetValue(page.Detail, value);
                        }
                    }

                    //not selected, copy as parent
                    //if (copyOptions.Relationship == "C")
                    //{
                    //    var notSelected = copySettingsChild.Where(c => !copySettings.Any(s => c.FromField.Trim().ToLower() == s.FieldName.Trim().ToLower())).ToList();
                    //    foreach (var item in notSelected)
                    //    {
                    //        var value = source.GetType().GetProperty(item.FromField).GetValue(source, null);
                    //        page.Detail.GetType().GetProperty(item.ToField).SetValue(page.Detail, value);
                    //    }
                    //}
                }
                page.Detail.ParentAppId = source.AppId;
            }

        }

        private async Task<List<DetailPageAction>> GetMorePageActions(DetailPageViewModel<CountryApplicationDetailViewModel> pagePermission)
        {
            var settings = await _settings.GetSetting();
            var pageActions = new List<DetailPageAction>();
            var countries = new string[] { "US", "EP","WO" };
            var hasEFS = settings.IsEFSOn &&
                         (countries.Any(c => c == pagePermission.Detail.Country)) && !pagePermission.HasLimitedRead;

            if (hasEFS) {
                var sharePointRecKey = SharePointViewModelService.BuildRecKey(pagePermission.Detail.CaseNumber, pagePermission.Detail.Country, pagePermission.Detail.SubCase);
                pageActions.Add(new DetailPageAction { Url = Url.Action("GenerateUSForms", "EFS", new { area = "Shared", appid = pagePermission.Detail.AppId, country = pagePermission.Detail.Country, sharePointRecKey }), Label = _localizer[$"Generate IP Forms"], IsPopup = true, IconClass = "fa-file", ControlId = "genUSForms", IsPageNav = true  });
            }
                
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
                else if(pagePermission.Detail.Attorney1 != null)
                    showStartTimeTrack = true;
                else if (pagePermission.Detail.Attorney2 != null)
                    showStartTimeTrack = true;
                else if (pagePermission.Detail.Attorney3 != null)
                    showStartTimeTrack = true;
                else if (pagePermission.Detail.Attorney4 != null)
                    showStartTimeTrack = true;
                else if (pagePermission.Detail.Attorney5 != null)
                    showStartTimeTrack = true;
                if(showStartTimeTrack)
                    pageActions.Add(new DetailPageAction { Url = Url.Action("StartTimeTrack", "TimeTracker", new { area = "Shared", id = pagePermission.Detail.AppId, systemType = "P" }), Label = _localizer[$"Start Timer"], IsPopup = true, IconClass = "fa-clock", ControlId = "StartTimeTrack", IsPageNav = false });
            }
            return pageActions;
        }

        private async Task<double> GetPatentScore(int appId)
        {
            return await _applicationViewModelService.GetPatentScore(appId);
        }

        //zoom from invention
        [HttpGet()]
        public async Task<IActionResult> DetailFromInv(int id)
        {
            if (id > 0)
            {
                var countryApplication = await _applicationService.GetById(id);
                if (countryApplication == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = countryApplication.AppId, singleRecord = false, fromSearch = true });
            }
            return new RecordDoesNotExistResult();
        }


        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id, string caseNumber, string country, string subCase)
        {
            subCase = subCase ?? "";

            if (id > 0)
            {
                var countryApplication = await _applicationService.GetById(id);
                if (countryApplication == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = countryApplication.AppId, singleRecord = true, fromSearch = true });
            }
            else if (!string.IsNullOrEmpty(caseNumber) && !string.IsNullOrEmpty(country))
            {
                var countryApplication = await _applicationService.CountryApplications.FirstOrDefaultAsync(ca => ca.CaseNumber == caseNumber && ca.Country == country && ca.SubCase == subCase);
                if (countryApplication != null)
                    return RedirectToAction(nameof(Detail), new { id = countryApplication.AppId, singleRecord = true, fromSearch = true });
            }

            if ((await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded)
                return RedirectToAction(nameof(Add), new { fromSearch = true, caseNumber = caseNumber, country = country, subCase = subCase });
            else
                return new RecordDoesNotExistResult();
        }

        //temporary redirect to Foreign Filing
        public IActionResult ForeignFiling()
        {
            return RedirectToAction("Index", "PortfolioReview", new { Area = "ForeignFiling" });
        }

        #region Family Tree View
        public IActionResult FamilyLink(int id)
        {
            ViewBag.RecordId = id;
            ViewBag.RecordType = "C";
            Invention currentRecord = _inventionService.QueryableList.FirstOrDefault(c => c.InvId == (_applicationService.CountryApplications.FirstOrDefault(a => a.AppId == id).InvId));
            ViewBag.FamilyNumber = (currentRecord.FamilyNumber == null || currentRecord.FamilyNumber == "") ? currentRecord.CaseNumber : currentRecord.FamilyNumber;
            //ViewBag.ExpandPath = _applicationViewModelService.GetExpandedNodes("C", id.ToString());

            ViewBag.Url = Url.Action("FamilyLinkPrint");

            return PartialView("_FamilyTree");
        }

        [HttpPost]
        public IActionResult FamilyLinkPrint([FromBody] PatFamilyTreePrintViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                if (Int32.Parse(viewModel.ID) < 0)
                {
                    viewModel.ID = viewModel.ID.Substring(1);
                }

                try
                {
                    return _reportService.GetReport(viewModel, ReportType.PatFamilyTreePrintScreen).Result;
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
            tree = await _applicationViewModelService.GetFamilyTreeDiagram(paramType, paramValue);
            subTree.Add(tree);
            return Json(subTree);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> GetFamilyTree(string paramType, string paramValue, string id)
        {
            IEnumerable<FamilyTreeDTO> subTree;
            subTree = await _applicationViewModelService.GetFamilyTree(paramType, paramValue, id);
            return Json(subTree);
        }

        public ActionResult GetNodeDetail(string paramType, string paramValue)
        {
            FamilyTreePatDTO nodeDetail;
            if (paramType == "F")
            {
                nodeDetail = new FamilyTreePatDTO();
                nodeDetail.FamilyNumber = paramValue;
            }
            else
                nodeDetail = _applicationViewModelService.GetNodeDetails(paramType, paramValue);

            if (nodeDetail != null)
            {
                nodeDetail.NodeType = paramType;
                return PartialView("_FamilyTreeDetail", nodeDetail);
            }
            return Ok();
        }

        public void UpdateNodeParent(int childId, int newParentId, string parentInfo)
        {
            _applicationViewModelService.UpdateParent(childId, newParentId, parentInfo, User.GetUserName());
        }

        //public ActionResult GetExpandPath(string paramType, string paramValue)
        //{
        //    var expandedNodes = _applicationViewModelService.GetExpandedNodes(paramType, paramValue);
        //    return Json(expandedNodes);
        //}

        #endregion

        [HttpGet]
        public async Task<IActionResult> TerminalDisclaimerLink(int terminalDisclaimerAppId)
        {
            return PartialView("_TerminalDisclaimerTree", terminalDisclaimerAppId);
        }

        public async Task<IActionResult> GetTerminalDisclaimerDiagram([DataSourceRequest] DataSourceRequest request, int terminalDisclaimerAppId)
        {
            var data = await _applicationService.CountryApplications.Where(d => d.AppId == terminalDisclaimerAppId)
                    .Select(d => new TerminalDisclaimerTreeViewModel()
                    {
                        CaseNumberCtrySub = $"{d.CaseNumber}/{d.Country}/{d.SubCase}/{d.CaseType}",
                        AppId = d.AppId,
                        AppTitle = d.AppTitle
                    }).FirstOrDefaultAsync();

            data.RelatedRecords = await _applicationService.CountryApplications.Where(ca => ca.PatTerminalDisclaimers.Any(td=> td.TerminalDisclaimerAppId== terminalDisclaimerAppId))
                    .Select(d => new TerminalDisclaimerRelated()
                    {
                        AppId = d.AppId,
                        CaseNumberCtrySub = $"{d.CaseNumber}/{d.Country}/{d.SubCase}/{d.CaseType}",
                        AppTitle = d.AppTitle
                    }).ToListAsync();

            var result = new List<TerminalDisclaimerTreeViewModel>();
            result.Add(data);

            return Json(result);
        }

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
            var properties = await _exportHelper.GetExportPropertyNames(typeof(CountryApplicationSearchResultExportOutputViewModel), _searchResultLocalizer);
            var isSettingDefault = await _exportHelper.ExportScreenHasUserDefault(ScreenCode.Application, userId);

            properties.ForEach(p =>
            {
                if (defaults.Any(d => d == p.PropertyName))
                    p.Include = true;
            });
            ViewBag.ShowExport = showExport;
            ViewBag.DefaultSetting = isSettingDefault;
            ViewBag.ScreenCode = ScreenCode.Application;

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
            var hasExportSetting = await _exportHelper.ExportScreenHasUserDefault(ScreenCode.Application, userId);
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
            var applications = _applicationViewModelService.AddCriteria(this.CountryApplications, mainSearchFilters).ProjectTo<CountryApplicationSearchResultExportViewModel>();

            if (!string.IsNullOrEmpty(sortField))
            {
                var sort = new SortDescriptor { Member = sortField, SortDirection = sortDirection == "asc" ? ListSortDirection.Ascending : ListSortDirection.Descending };
                applications = applications.ApplySorting(new List<SortDescriptor> { sort });
            }
            var data = applications.ToList();

            data.ForEach(a =>
            {
                var ownerNames = "";
                var inventorNames = "";
                var priorityInfo = "";
                var nextActionDues = "";

                if (a.Owners != null && a.Owners.Count > 0)
                {
                    a.Owners.ForEach(o => ownerNames += o + "; ");
                }
                a.OwnerNames = ownerNames;

                if (a.Inventors != null && a.Inventors.Count > 0)
                {
                    a.Inventors.ForEach(iv => inventorNames += iv + "; ");
                }
                a.InventorNames = inventorNames;

                if (a.Priority != null)
                {
                    priorityInfo = $"{a.Priority.Country}/{a.Priority.AppNumber}/{a.Priority.FilDate.FormatToDisplay()}/{a.Priority.CaseType}";
                }
                a.PriorityInfo = priorityInfo;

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

            var exportData = data.AsQueryable().ProjectTo<CountryApplicationSearchResultExportOutputViewModel>().ToList();
            var userId = User.GetUserIdentifier();
            var defaults = GetFirstDefaults();

            var exportFields = await _exportHelper.GetUserExportDefaultProperties(_exportSettingName, defaults, userId);
            var properties = await _exportHelper.GetExportPropertyNames(typeof(CountryApplicationSearchResultExportOutputViewModel), _searchResultLocalizer);
            var excludeColumns = new List<string>();

            properties.ForEach(p =>
            {
                if (!exportFields.Any(d => d == p.PropertyName))
                    excludeColumns.Add(p.PropertyName);
            });

            var fileStream = await _exportHelper.ListToExcelMemoryStream(exportData, "List", _searchResultLocalizer, true, "", "", 0, false, excludeColumns);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), "ApplicationList.xlsx");
        }

        private List<string> GetFirstDefaults()
        {
            var defaults = new List<string>();
            defaults.Add("CaseNumber"); defaults.Add("Country"); defaults.Add("SubCase");
            defaults.Add("CaseType"); defaults.Add("ApplicationStatus"); defaults.Add("AppNumber"); defaults.Add("FilDate"); defaults.Add("PatNumber"); defaults.Add("IssDate");
            return defaults;
        }
        #endregion


        public async Task<IActionResult> ShowAward(int id, int inventorid, string module, string? inventor = "")
        {
            var model = new ShowAwardViewModel()
            {
                ParentId = id,
                InventorID = inventorid,
                Module = module,
                CanEdit = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded,
                Inventor = inventor,
        };
            return View(model);
        }

    }
}