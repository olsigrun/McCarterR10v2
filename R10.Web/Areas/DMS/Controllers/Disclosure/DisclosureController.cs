using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core;
using R10.Core.Entities.DMS;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Entities;
using R10.Core.Entities.PatClearance;
using WorkflowActionType = R10.Core.Entities.DMS.WorkflowActionType;
using R10.Core.Entities.Shared;
using System.Reflection;
using ActiveQueryBuilder.View.DatabaseSchemaView;
using DocumentFormat.OpenXml.Wordprocessing;
using R10.Web.Services;
using R10.Web.Services.SharePoint;
using Microsoft.Extensions.Options;
using R10.Core.Entities.Documents;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using Microsoft.Graph;
using DocuSign.eSign.Client;
using R10.Web.Services.DocumentStorage;
using R10.Core.Entities.Patent;
using R10.Core.DTOs;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DisclosureController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IDisclosureService _disclosureService;
        private readonly IDisclosureViewModelService _disclosureViewModelService;
        private readonly IDMSInventorService _dmsInventorService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<DMSSetting> _settings;
        private readonly IReportService _reportService;
        private readonly IActionDueService<DMSActionDue, DMSDueDate> _actionDueService;
        private readonly IParentEntityService<DMSActionType, DMSActionParameter> _actionTypeService;
        private readonly IEntityService<DMSDisclosureStatus> _dmsStatusService;
        private readonly IPatInventorAppAwardUpdateService _appAwardService;
        private readonly ISystemSettings<Core.Entities.Patent.PatSetting> _patSettings;
        private readonly IDelegationService _delegationService;
        private readonly IPacClearanceService _pacClearanceService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly ISharePointViewModelService _sharePointViewModelService;
        private readonly IDocumentsViewModelService _docViewModelService;
        protected readonly IQuickEmailSetupService _quickEmailSetupService;
        private readonly IDocumentService _docService;

        private readonly IDocuSignService _docuSignService;
        private readonly DocuSignSettings _docuSignSettings;
        private readonly Microsoft.AspNetCore.Hosting.IHostingEnvironment _hostingEnvironment;
        protected readonly IDocumentStorage _documentStorage;
        private readonly IApplicationDbContext _repository;

        private static readonly string DocuSignFolder = @"Resources\DocuSign";

        private readonly string _dataContainer = "dmsDiclosureDetail";

        public DisclosureController(
            IAuthorizationService authService,
            IDisclosureService disclosureService,
            IDisclosureViewModelService disclosureViewModelService,
            IDMSInventorService dmsInventorService,
            IStringLocalizer<SharedResource> localizer,
            ISystemSettings<DMSSetting> settings,
            IReportService reportService,
            IActionDueService<DMSActionDue, DMSDueDate> actionDueService,
            IParentEntityService<DMSActionType, DMSActionParameter> actionTypeService,
            IEntityService<DMSDisclosureStatus> dmsStatusService,
            IPatInventorAppAwardUpdateService appAwardService,
            ISystemSettings<Core.Entities.Patent.PatSetting> patSettings,
            IPacClearanceService pacClearanceService,
            IDelegationService delegationService,
            ISharePointService sharePointService, 
            IOptions<GraphSettings> graphSettings,
            ISharePointViewModelService sharePointViewModelService,
            IDocumentsViewModelService docViewModelService,
            IQuickEmailSetupService quickEmailSetupService,
            IDocumentService docService,
            IDocuSignService docuSignService, 
            IOptions<DocuSignSettings> docuSignSettings,
            Microsoft.AspNetCore.Hosting.IHostingEnvironment hostingEnvironment,
            IDocumentStorage documentStorage,
            IApplicationDbContext repository
            )
        {
            _authService = authService;
            _disclosureService = disclosureService;
            _disclosureViewModelService = disclosureViewModelService;
            _dmsInventorService = dmsInventorService;
            _localizer = localizer;
            _settings = settings;
            _reportService = reportService;

            _actionDueService = actionDueService;
            _actionTypeService = actionTypeService;

            _dmsStatusService = dmsStatusService;
            _appAwardService = appAwardService;
            _patSettings = patSettings;

            _pacClearanceService = pacClearanceService;
            _delegationService = delegationService;

            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
            _sharePointViewModelService = sharePointViewModelService;

            _docViewModelService = docViewModelService;

            _quickEmailSetupService = quickEmailSetupService;

            _docService = docService;

            _docuSignService = docuSignService;
            _docuSignSettings = docuSignSettings.Value;
            _hostingEnvironment = hostingEnvironment;
            _documentStorage = documentStorage;
            _repository = repository;
        }

        private IQueryable<Disclosure> Disclosures => _disclosureService.QueryableList;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "dmsDisclosureSearch",
                Title = _localizer["Disclosure Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.CanAddDisclosure)).Succeeded,
                HasSavedCriteria = true
            };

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
                PageId = "dmsDisclosureSearchResults",
                Title = _localizer["Disclosure Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.CanAddDisclosure)).Succeeded,
                HasSavedCriteria = true
            };
            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var disclosures = _disclosureViewModelService.AddCriteria(this.Disclosures, mainSearchFilters);
                var result = await _disclosureViewModelService.CreateViewModelForGrid(request, disclosures);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }
        
        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id, string caseNumber)
        {
            if (id > 0)
            {
                var disc = await _disclosureService.GetByIdAsync(id);
                if (disc == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = id, singleRecord = true, fromSearch = true });
            }
            else if (!string.IsNullOrEmpty(caseNumber))
            {
                var disc = await _disclosureService.QueryableList.FirstOrDefaultAsync(i => i.DisclosureNumber == caseNumber);
                if (disc != null)
                    return RedirectToAction(nameof(Detail), new { id = disc.DMSId, singleRecord = true, fromSearch = true });
            }
           
            return RedirectToAction(nameof(Add), new { fromSearch = true });
            
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                return RedirectToAction("Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,    //container name
                Title = _localizer["Disclosure Detail"].ToString(),
                RecordId = detail.DMSId,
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
        public async Task<IActionResult> Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Disclosure Print Screen";
            ViewBag.Questionnaire = await _disclosureViewModelService.GetQuestionTabList(0);
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] DMSDisclosurePrintViewModel dmsDisclosurePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(dmsDisclosurePrintModel, ReportType.DMSDisclosurePrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        //[Authorize(Policy = DMSAuthorizationPolicy.Inventor)]
        public async Task<IActionResult> Add(bool fromSearch = false)
        {
            if (!Request.IsAjax())
                fromSearch = true;

            var page = await PrepareAddScreen();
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
                Title = _localizer["New Disclosure"].ToString(),
                RecordId = detail.DMSId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch,
                AfterInsert = "disclosurePage.afterInsert"
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        //[Authorize(Policy = DMSAuthorizationPolicy.Inventor)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var disclosure = new Disclosure { DMSId = id, tStamp = System.Convert.FromBase64String(tStamp) };
            await _disclosureService.Delete(disclosure);
            return Ok();
        }

        //[HttpPost, Authorize(Policy = DMSAuthorizationPolicy.Inventor)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] Disclosure disclosure)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(disclosure, disclosure.DMSId);
                if (disclosure.DMSId > 0)
                {
                    await _disclosureService.Update(disclosure);
                }
                else
                {
                    await _disclosureService.Add(disclosure);

                    if (!string.IsNullOrEmpty(disclosure.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<DisclosureCopyViewModel>(disclosure.CopyOptions);
                        var userName = User.GetUserName();
                        await _disclosureService.CopyDisclosure(copyOptions.CopyDMSId, disclosure.DMSId, userName,
                            copyOptions.CopyCaseInfo, copyOptions.CopyInventors, copyOptions.CopyAbstract, copyOptions.CopyRemarks, copyOptions.CopyKeywords, copyOptions.CopyImages, copyOptions.CopiedQuestions);

                        var settings = await _settings.GetSetting();
                        if (copyOptions.CopyImages && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                        {
                            var source = await _disclosureService.GetByIdAsync(copyOptions.CopyDMSId);
                            var graphClient = _sharePointService.GetGraphClient();
                            var sourceList = new List<SharePointGraphDriveItemViewModel>();

                            //make sure that source is in the doc tables
                            if (settings.IsSharePointIntegrationByMetadataOn)
                            {
                                sourceList = await graphClient.GetSiteDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.DMS, SharePointDocLibraryFolder.DMS, source.DisclosureNumber);
                            }
                            else
                            {
                                sourceList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.DMS, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.DMS, source.DisclosureNumber));
                            }
                            if (sourceList.Any()) {
                                var sourceSyncs = new List<SharePointSyncDTO>();
                                foreach (var item in sourceList)
                                {
                                    var sync = new SharePointSyncDTO
                                    {
                                        Id = item.DriveItem.Id,
                                        Name = item.DriveItem.Name,
                                        ParentId = copyOptions.CopyDMSId.ToString(),
                                        DocLibrary = SharePointDocLibrary.DMS,
                                        DocLibraryFolder = SharePointDocLibraryFolder.DMS,
                                        IsImage = item.DriveItem.Image != null,
                                        Author = item.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                                    };
                                    _sharePointViewModelService.GetListItemValues(sync, item.DriveItem.ListItem);
                                    sourceSyncs.Add(sync);
                                }
                                await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), sourceSyncs);

                                if (settings.IsSharePointIntegrationByMetadataOn)
                                {
                                    var docs = await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.DMS, SharePointDocLibraryFolder.DMS, source.DisclosureNumber, disclosure.DisclosureNumber);
                                    if (docs.Any())
                                    {
                                        docs.Each(d => { d.DataKey = DataKey.DMS; d.ParentId = copyOptions.CopyDMSId; d.RecordId = disclosure.DMSId; });
                                        await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetEmail(), docs);
                                    };
                                }
                                else
                                {
                                    await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.DMS, SharePointDocLibraryFolder.DMS, source.DisclosureNumber, disclosure.DisclosureNumber);
                                    var dtnList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.DMS, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.DMS, disclosure.DisclosureNumber));
                                    var dtnSyncs = new List<SharePointSyncDTO>();
                                    foreach (var item in dtnList)
                                    {
                                        var sync = new SharePointSyncDTO
                                        {
                                            Id = item.DriveItem.Id,
                                            Name = item.DriveItem.Name,
                                            ParentId = disclosure.DMSId.ToString(),
                                            DocLibrary = SharePointDocLibrary.DMS,
                                            DocLibraryFolder = SharePointDocLibraryFolder.DMS,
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

                var isInventorAwardOn = (await _patSettings.GetSetting()).IsInventorAwardOn;
                if (isInventorAwardOn && disclosure.DisclosureStatus.Equals("Submitted") && disclosure.SubmittedDate != null)
                {
                    await _appAwardService.UpdateInventorDMSAwards(disclosure.DMSId, false, User.GetUserName());
                }

                return Json(disclosure.DMSId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveStatus([FromBody] Disclosure disclosure)
        {
            UpdateEntityStamps(disclosure, disclosure.DMSId);
            await _disclosureService.UpdateStatus(disclosure);
            return Json(disclosure.DMSId);
        }

        //DMS HAS NO REMARKS ONLY USER
        //DISCLOSURE REMARKS CAN BE EDITED BY REVIEWERS AND MODIFY USERS AFTER DISCLOSURE IS SUBMITTED BUT ONLY THROUGH REVIEW SCREEN
        //[HttpPost, Authorize(Policy = DMSAuthorizationPolicy.RemarksOnlyModify)]
        //[ValidateAntiForgeryToken]
        //public async Task<IActionResult> SaveRemarks([FromBody] Disclosure disclosure)
        //{
        //    if (ModelState.IsValid)
        //    {
        //            UpdateEntityStamps(disclosure, disclosure.DMSId);
        //            await _disclosureService.UpdateRemarks(disclosure);
        //            return Json(disclosure.DMSId);
        //    }
        //    else
        //    {
        //        return new JsonBadRequest(new { errors = ModelState.Errors() });
        //    }
        //}

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Submit(int id, string tStamp)
        {
            if (ModelState.IsValid)
            {
                //Check if there are any required before submitting
                await _disclosureService.CheckRequiredOnSubmission(id);

                var disclosure = new Disclosure { DMSId = id, tStamp = System.Convert.FromBase64String(tStamp) };
                UpdateEntityStamps(disclosure, disclosure.DMSId);
                await _disclosureService.Submit(disclosure);

                var isInventorAwardOn = (await _patSettings.GetSetting()).IsInventorAwardOn;
                if (isInventorAwardOn)
                {
                    await _appAwardService.UpdateInventorDMSAwards(id, false, User.GetUserName());
                }                
                var success = _localizer["Disclosure has been submitted successfully."].ToString();                
                return Ok(new { success = success });
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        private async Task<DetailPageViewModel<DisclosureDetailViewModel>> PrepareAddScreen()
        {
            //TODO: USE DISCLOSURE STATUS SERVICE
            var defaultStatus = await _disclosureService.GetDraftStatus();
            var viewModel = new DetailPageViewModel<DisclosureDetailViewModel>
            {
                Detail = new DisclosureDetailViewModel { DisclosureStatus = defaultStatus, DisclosureNumber = "{auto}", Status = new DisclosureStatusViewModel() }
            };

            viewModel.AddDMSDisclosureSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            viewModel.Detail.DMSQuestionTabList = await _disclosureViewModelService.GetQuestionTabList(0);

            return viewModel;
        }

        private async Task<DetailPageViewModel<DisclosureDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<DisclosureDetailViewModel>
            {
                Detail = await _disclosureService.QueryableList.ProjectTo<DisclosureDetailViewModel>().SingleOrDefaultAsync(d => d.DMSId == id)
            };
            await _delegationService.DelegationSetUp();

            if (viewModel.Detail != null)
            {
                var settings = await _settings.GetSetting();

                //DISCLOSURE DETAIL PERMISSIONS
                viewModel.AddDMSDisclosureSecurityPolicies();
                //ALLOW MODIFY USERS TO EDIT
                if ((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded) {
                    viewModel.FullModifyPolicy = DMSAuthorizationPolicy.FullModify;                    
                    viewModel.CanUploadDocumentsPolicy = DMSAuthorizationPolicy.FullModify;
                }

                await viewModel.ApplyDetailPagePermission(User, _authService);

                //ACTIONS DUE PERMISSIONS
                //ACTION IS ONLY VISIBILE FOR REGULAR USERS
                var actionsPagePermission = new DetailPagePermission();
                actionsPagePermission.AddDMSSecurityPolicies();
                await actionsPagePermission.ApplyDetailPagePermission(User, _authService);
                //Allow Reviewer to complete Actions
                if ((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.Reviewer)).Succeeded) actionsPagePermission.CanEditRecord = true;
                viewModel.Detail.DMSActionPagePermission = actionsPagePermission;

                //IS USER INVENTOR?                
                if ((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.Inventor)).Succeeded)
                {
                    viewModel.Detail.UserInventorId = await _disclosureService.GetUserInventorId();
                    viewModel.Detail.IsUserDefaultInventor = await _disclosureService.IsUserDefaultInventor(viewModel.Detail.DMSId);
                }

                viewModel.CanEditRecord = !viewModel.Detail.Status.LockRecord && (viewModel.Detail.IsUserDefaultInventor || (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded);

                viewModel.CanDeleteRecord = viewModel.CanEditRecord;
                viewModel.CanAddRecord = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.CanAddDisclosure)).Succeeded;
                viewModel.CanCopyRecord = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.CanAddDisclosure)).Succeeded;                              

                AddDefaultNavigationUrls(viewModel);               

                viewModel.PageActions = await GetMorePageActions(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{id}";
                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
                viewModel.DeleteConfirmationUrl = Url.DeleteConfirmWithCodeLink();
                viewModel.Container = _dataContainer;

                //Add empty space for Remarks Plus if empty
                if (viewModel.Detail.RemarksPlus == null) viewModel.Detail.RemarksPlus = "&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;p&gt;&amp;nbsp;&lt;/p&gt;";

                viewModel.Detail.DMSQuestionTabList = await _disclosureViewModelService.GetQuestionTabList(id);

                viewModel.Detail.StatusStepperList = await GetStatusStepper(id);                
            }          

            return viewModel;
        }
                
        private async Task<List<DetailPageAction>> GetMorePageActions(DetailPageViewModel<DisclosureDetailViewModel> pagePermission)
        {
            var settings = await _settings.GetSetting();

            var pageActions = new List<DetailPageAction>();
            bool canSubmitRecord = await _disclosureService.CanSubmitDiclosure(pagePermission.Detail.DMSId);
            if (canSubmitRecord)
                pageActions.Add(new DetailPageAction { Url = Url.Action("Submit", "Disclosure", new { area = "DMS" }),
                                Label = _localizer[$"Submit Disclosure"], IconClass = "fa-check", ControlId = "submitDisclosure" });

            //Copy to Patent Clearance
            if (User.IsInSystem(SystemType.PatClearance) && ((await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.FullModify)).Succeeded || (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.Reviewer)).Succeeded) && await _dmsStatusService.QueryableList.AnyAsync(d => d.DisclosureStatus == pagePermission.Detail.DisclosureStatus && d.CanCopyToClearance))
            {
                pageActions.Add(new DetailPageAction
                {
                    Url = Url.Action("CopyToClearance", "Disclosure", new { area = "DMS", id = pagePermission.Detail.DMSId }),
                    Label = _localizer["Copy to Patent Clearance"].ToString(),
                    IconClass = "fa-sync-alt",
                    ControlId = "copyToClearanceDisclosure"
                });
            }

            //Option to unlock record from pending signature status back to draft for inventor to update record
            if (settings.IsESignatureOn)
            {
                var signatureStatus = await _disclosureService.DisclosureStatuses.AsNoTracking().Where(d => d.DisclosureStatus.ToLower() == settings.SignatureStatus.ToLower()).FirstOrDefaultAsync();
                var isDefaultInventor = await _disclosureService.IsUserDefaultInventor(pagePermission.Detail.DMSId);
                if ((isDefaultInventor || (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded) && pagePermission.Detail.SignatureFileId > 0 && pagePermission.Detail.DisclosureStatus.ToLower() == signatureStatus.DisclosureStatus.ToLower())
                {
                    //Only need void message when signature is not completed
                    //Cannot void completed/draft envelope
                    var needVoidEnvelope = !(await _disclosureService.IsESignatureCompleted(pagePermission.Detail.DMSId));

                    pageActions.Add(new DetailPageAction
                    {
                        Url = Url.Action("RevertPendingSignatureStatus", "Disclosure", new { area = "DMS", id = pagePermission.Detail.DMSId }),
                        Label = _localizer["Revert status"].ToString(),
                        IconClass = "fa-backward",
                        ControlId = "revertPendingSignatureStatus",
                        Data = new Dictionary<string, string>() { 
                            { "confirm-title", _localizer["Revert Status"] }, 
                            { "confirm-msg", _localizer["Revert record status back to beginning? This will void the current signature request."] }, 
                            { "need-void", needVoidEnvelope.ToString().ToLower() },
                            { "void-msg", _localizer["Void Reason"] },
                            { "void-error", _localizer["Reason is required"] }
                        }
                    });
                }
            }

            return pageActions;
        }

        public async Task<IActionResult> Email(int id)
        {
            var disclosure = await _disclosureService.GetByIdAsync(id);

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.DMS,
                ScreenCode = "Dms-QEmail",
                ParentScreenName = ScreenName.DmsDisclosure,
                ParentKey = "DMSId",
                ParentId = id,
                ParentTable = "D",
                IncludeImages = true,
                RoleLink = $"D,{id}",
                SharePointDocLibrary = SharePointDocLibrary.DMS,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.DMS,
                SharePointRecKey = disclosure.DisclosureNumber
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });            
        }

        //public async Task<IActionResult> EmailDueDate(int id)
        //{
        //    var action = await _actionDueService.QueryableList.Include(a => a.Disclosure).FirstOrDefaultAsync(a => a.DueDates.Any(dd => dd.DDId == id));
        //    var canEmail = User.IsAdmin() || (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.CanAccessSystem)).Succeeded;
        //    if (!canEmail)
        //        throw new NoRecordPermissionException();
            
        //    return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "D", screenCode = "Act-DueDate-QEmail", parentScreenName = ScreenName.DmsActionDueDate, parentKey = "DDId", parentId = id, parentTable = "DActDueDate", includeImages = true, roleLink = $"D,{action.DMSId}|DAct,{action.ActId}|DActDueDate,{id}" });
        //}

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var disclosure = await _disclosureService.GetByIdAsync(id);
            if (disclosure == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = disclosure.CreatedBy, dateCreated = disclosure.DateCreated, updatedBy = disclosure.UpdatedBy, lastUpdate = disclosure.LastUpdate, tStamp = disclosure.tStamp });
        }

        //DISCLOSURE DETAIL REVIEWS GRID
        public async Task<IActionResult> ReviewsGridRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = await _disclosureService.GetReviews(dmsId).ProjectTo<DMSReviewViewModel>().ToListAsync();
            if (result.Count > 0)
            {
                foreach (var review in result)
                {
                    if (review.ReviewerType == CPiEntityType.None && review.ReviewerId == 0)
                    {
                        review.ReviewerName = await _disclosureService.GetCPiUserName(review.UserId);
                    }
                }
            }
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> PreviewsGridRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = await _disclosureService.GetPreviews(dmsId).ProjectTo<DMSPreviewViewModel>().ToListAsync();
            if (result.Count > 0)
            {
                foreach (var preview in result)
                {
                    if (preview.PreviewerType == CPiEntityType.None && preview.PreviewerId == 0)
                    {
                        preview.PreviewerName = await _disclosureService.GetCPiUserName(preview.UserId);
                    }
                }
            }
            return Json(result.ToDataSourceResult(request));
        }

        #region Workflow
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CheckWorkflow(int dmsId, string triggerType)
        {
            if (ModelState.IsValid)
            {
                var settings = await _settings.GetSetting();
                if (!settings.IsWorkflowOn) return Ok();                               

                var workFlowActions = new List<(int ActionTypeId, int ActionValueId, bool Preview, bool IncludeAttachments)>();

                if (triggerType.Contains('|'))
                {
                    var triggerTypeList = triggerType.Split('|').ToList();
                    foreach (var trigger in triggerTypeList)
                    {
                        workFlowActions.AddRange(await _disclosureService.CheckWorkflowAction(dmsId, trigger));
                    }
                }
                else
                {
                    workFlowActions.AddRange(await _disclosureService.CheckWorkflowAction(dmsId, triggerType));
                }                

                var qeSetupIds = new List<(int qeSetupId, bool canPreview, bool IncludeAttachments, QuickEmailOptOutSetting qeSetting)>();

                if (workFlowActions.Count > 0)
                {                   
                    foreach (var act in workFlowActions)
                    {
                        if (act.ActionTypeId == (int)WorkflowActionType.SendEmail)
                        {                                                        
                            var qeOptOutSetting = QuickEmailOptOutSetting.None;

                            switch(triggerType)
                            {
                                case "statuschanged":
                                    var disclosure = await _disclosureService.GetByIdAsync(dmsId);
                                    if (!string.IsNullOrEmpty(disclosure.DisclosureStatus) && disclosure.DisclosureStatus == "Draft")
                                        qeOptOutSetting = QuickEmailOptOutSetting.DMSNewDisclosure;
                                    break;
                                case "newdiscussion":
                                    qeOptOutSetting = QuickEmailOptOutSetting.DMSNewDiscussion;
                                    break;
                                case "discussionreply":
                                    qeOptOutSetting = QuickEmailOptOutSetting.DMSDiscussionReply;
                                    break;
                                case "inventorchanged":
                                    qeOptOutSetting = QuickEmailOptOutSetting.DMSInventorChange;
                                    break;
                                default:
                                    break;
                            }

                            qeSetupIds.Add((act.ActionValueId, act.Preview, act.IncludeAttachments, qeOptOutSetting));
                        }                                            
                    }
                }
                
                var success = _localizer[""].ToString();
                return Ok(new { success = success, sendEmail = true, isAutoEmail = true, qeSetupIds = JsonConvert.SerializeObject(qeSetupIds) });
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        public async Task<IActionResult> SendAutoEmail(int dmsId, int qeSetupId, bool sendImmediately, bool includeAttachments = false, QuickEmailOptOutSetting quickEmailOptOutSetting = QuickEmailOptOutSetting.None)
        {
            var disclosure = await _disclosureService.GetByIdAsync(dmsId);
            var qeParam = new QuickEmailScreenParameterViewModel
            {
                QESetupId = qeSetupId,
                SystemType = SystemTypeCode.DMS,
                ScreenCode = "Dms-QEmail",
                ParentScreenName = ScreenName.DmsDisclosure,
                ParentKey = "DMSId",
                ParentId = dmsId,
                ParentTable = "D",
                IncludeImages = true,
                RoleLink = $"D,{dmsId}",
                SharePointDocLibrary = SharePointDocLibrary.DMS,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.DMS,
                SharePointRecKey = disclosure.DisclosureNumber,
                SendImmediately = sendImmediately,
                AutoAttachImages = includeAttachments,
                QuickEmailOptOutSetting = quickEmailOptOutSetting
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
        }
        #endregion

        private async Task<List<StepperStatusViewModel>> GetStatusStepper(int dmsId)
        {
            var settings = await _settings.GetSetting();
            var isEsignatureOn = settings.IsESignatureOn;

            //Get defined workflow order
            var statuses = await _disclosureService.DisclosureStatuses.AsNoTracking().Where(s => s.WorkflowOrder != null)
                                           .OrderBy(s => s.WorkflowOrder).ThenBy(s => s.DisclosureStatus)
                                           .Select(s => new StepperStatusViewModel
                                           {
                                               Label = s.DisclosureStatus,
                                               Icon = "",
                                               Enabled = false,
                                               Selected = false,
                                               GroupName = s.GroupName,
                                               WorkflowOrder = s.WorkflowOrder
                                           })
                                           .ToListAsync();

            //Get status history log
            var statusLog = await _disclosureService.GetStatusHistory(dmsId).OrderBy(s => s.DateChanged).ToListAsync();

            //Set last status as selected step in stepper
            var lastStatus = statusLog.OrderByDescending(s => s.DateChanged).Select(s => s.DisclosureStatus).FirstOrDefault();
            var selectedStatus = statuses.FirstOrDefault(s => s.Label == lastStatus);
            if (selectedStatus != null) selectedStatus.Selected = true;

            //Get date changed           
            foreach (var status in statusLog)
            {
                var temp = statuses.FirstOrDefault(s => s.Label == status.DisclosureStatus);
                if (temp != null) temp.DateChanged = status.DisclosureStatusDate;
            }

            //Prepare stepper labels
            foreach (var step in statuses)
            {
                if (step.DateChanged != null)
                {
                    step.Label = step.DateChanged.FormatToDisplay() + "\n" + step.Label;
                }
            }

            //Handle grouping in workflow
            var groupNames = statuses.Where(d => !string.IsNullOrEmpty(d.GroupName))
                                        .GroupBy(grp => new { grp.GroupName, grp.WorkflowOrder })
                                        .Select(d => new { d.Key.GroupName, d.Key.WorkflowOrder })
                                        .Distinct();
            if (groupNames.Count() > 0)
            {
                foreach (var group in groupNames)
                {
                    //Remove all status in the same group without DateChanged
                    statuses.RemoveAll(d => d.GroupName == group.GroupName && d.DateChanged == null);
                    //If there is no status in the same group after removing, add a new status for GroupName
                    if (!statuses.Any(d => d.GroupName == group.GroupName))
                    {
                        var temp = new StepperStatusViewModel()
                        {
                            Label = group.GroupName,
                            Icon = "",
                            Enabled = false,
                            Selected = false,
                            WorkflowOrder = group.WorkflowOrder
                        };
                        statuses.Add(temp);
                    }
                }
            }
            statuses = statuses.OrderBy(o => o.WorkflowOrder).ThenBy(o => o.DateChanged).ToList();

            return statuses;
        }

        #region Copy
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

            var dms = await _disclosureService.QueryableList.Where(t => t.DMSId == id).FirstOrDefaultAsync();
            if (dms != null)
            {
                var viewModel = new DisclosureCopyViewModel();

                var userCopySettings = await _disclosureService.GetMainCopySettings(User.GetUserIdentifier());
                if (userCopySettings != null)
                {
                    viewModel = JsonConvert.DeserializeObject<DisclosureCopyViewModel>(userCopySettings.Settings);
                }

                //Only getting questions where it's still active
                var oldQuestionList = await _disclosureViewModelService.GetQuestionTabList(id);

                viewModel.CopyDMSId = id;
                viewModel.CaseNumber = dms.DisclosureNumber;
                viewModel.DMSQuestionCopyList = oldQuestionList;
                return PartialView("_CopyDisclosure", viewModel);
            }
            return BadRequest();
        }

        [HttpGet()]
        public async Task<IActionResult> GetCopySettings(int copyDMSId)
        {
            var userName = User.GetUserName();
            var list = await _disclosureService.DisclosureCopySettings.Where(s => s.UserName == userName).OrderBy(s => s.FieldDesc).ToListAsync();
            if (list.Count == 0)
            {
                var defaults = await _disclosureService.DisclosureCopySettings.Where(s => string.IsNullOrEmpty(s.UserName)).OrderBy(s => s.FieldDesc).ToListAsync();
                defaults.Each(s => { s.UserName = userName; s.CopySettingId = 0; });
                await _disclosureService.AddCopySettings(defaults);
                list = await _disclosureService.DisclosureCopySettings.Where(s => s.UserName == userName).OrderBy(s => s.FieldDesc).ToListAsync();
            }
            return PartialView("_CopySettings", list);
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopySetting(DisclosureCopySetting setting)
        {
            if (ModelState.IsValid)
            {
                await _disclosureService.UpdateCopySetting(setting);
                return Ok();
            }
            return BadRequest();
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopyMainSetting(string name, bool copy)
        {
            if (ModelState.IsValid)
            {
                var userCopySettings = await _disclosureService.GetMainCopySettings(User.GetUserIdentifier());
                if (userCopySettings != null)
                {
                    var previousCopySetting = JsonConvert.DeserializeObject<DisclosureCopyViewModel>(userCopySettings.Settings);
                    PropertyInfo info = previousCopySetting.GetType().GetProperty(name);
                    if (info != null)
                        info.SetValue(previousCopySetting, copy, null);

                    var inventionCopySetting = JsonConvert.SerializeObject(previousCopySetting);
                    userCopySettings.Settings = inventionCopySetting;
                    await _disclosureService.UpdateMainCopySettings(userCopySettings);


                }
                else
                {
                    var settings = new DisclosureCopyViewModel();
                    PropertyInfo info = settings.GetType().GetProperty(name);
                    if (info != null)
                        info.SetValue(settings, copy, null);

                    userCopySettings = new CPiUserSetting();
                    userCopySettings.UserId = User.GetUserIdentifier();
                    userCopySettings.SettingId = await _disclosureService.GetMainCopySettingId();
                    userCopySettings.Settings = JsonConvert.SerializeObject(settings);
                    await _disclosureService.UpdateMainCopySettings(userCopySettings);
                }
                return Ok();
            }
            return BadRequest();
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditCopied([FromBody] DisclosureCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var disclosure = await _disclosureService.GetByIdAsync(copy.CopyDMSId);
            if (disclosure == null)
                return BadRequest();

            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");
        }

        private async Task ExtractCopyParams(DetailPageViewModel<DisclosureDetailViewModel> page)
        {
            var settings = await _settings.GetSetting();
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<DisclosureCopyViewModel>(copyOptionsString);
            var source = await _disclosureViewModelService.CreateViewModelForDetailScreen(copyOptions.CopyDMSId);
            
            if (copyOptions.CopyCaseInfo)
            {
                var userName = User.GetUserName();
                var copySetting = await _disclosureService.DisclosureCopySettings.Where(s => s.UserName == userName).FirstOrDefaultAsync();
                if (copySetting == null)
                {
                    var defaults = await _disclosureService.DisclosureCopySettings.Where(s => string.IsNullOrEmpty(s.UserName)).ToListAsync();
                    defaults.Each(s => { s.UserName = userName; s.CopySettingId = 0; });
                    await _disclosureService.AddCopySettings(defaults);
                }
                var copySettings = await _disclosureService.DisclosureCopySettings.Where(s => s.UserName == userName && s.Copy).ToListAsync();               

                page.Detail = new DisclosureDetailViewModel();
                page.Detail.DMSId = 0;               
                page.Detail.DisclosureTitle = source.DisclosureTitle;

                var defaultStatus = await _disclosureService.GetDraftStatus();
                page.Detail.DisclosureStatus = defaultStatus;
                page.Detail.Status = new DisclosureStatusViewModel();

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
            
            if(copyOptions.CopyRemarks)
            {
                page.Detail.Remarks = source.Remarks;
            }
            
            if (copyOptions.CopyAbstract)
            {
                page.Detail.Abstract = source.Abstract;
            }     
            
            page.Detail.DisclosureNumber = "{auto}";            
            page.Detail.DMSQuestionTabList = await _disclosureViewModelService.GetQuestionTabList(0);
        }
        #endregion

        #region Copy to Patent Clearance 
        public IActionResult CopyToClearance()
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            throw new NotImplementedException();
        }

        [HttpGet()]
        public async Task<IActionResult> CopyToClearance(int id)
        {
            var settings = await _settings.GetSetting();

            //Only getting questions where it's still active
            var oldQuestionList = await _disclosureViewModelService.GetQuestionTabList(id);

            var viewModel = await _disclosureService.QueryableList.Where(t => t.DMSId == id)
                            .Select(c => new DisclosureCopyClearanceViewModel
                            {
                                CopyDMSId = id,
                                //CaseNumber = c.DisclosureNumber,
                                CopyCaseInfo = true,               
                                CopyKeywords = true,
                                DMSQuestionCopyList = oldQuestionList
                            }).FirstOrDefaultAsync();

            return PartialView("_CopyClearance", viewModel);
        }

        [HttpGet()]
        public async Task<IActionResult> GetCopyClearanceSettings(int copyDMSId)
        {
            var list = await _disclosureService.DisclosureCopyClearanceSettings.OrderBy(s => s.FieldDesc).ToListAsync();
            return PartialView("_CopyClearanceSettings", list);
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopyClearanceSetting(DisclosureCopyClearanceSetting setting)
        {
            if (ModelState.IsValid)
            {
                await _disclosureService.UpdateCopyClearanceSetting(setting);
                return Ok();
            }
            return BadRequest();
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditCopiedClearance([FromBody] DisclosureCopyClearanceViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
                    
            var disclosure = await _disclosureService.GetByIdAsync(copy.CopyDMSId);
            if (disclosure == null)
                return BadRequest();

            //if (await _pacClearanceService.QueryableList.AnyAsync(d => d.CaseNumber == copy.CaseNumber))
            //    throw new Exception(_localizer["There is already a Patent Clearance with this case number: "] + copy.CaseNumber);
                
            DateTime? dateCreated = DateTime.Now;
            var copyClearance = new PacClearance()
            {
                PacId = 0,
                CaseNumber = "{auto}",
                ClearanceStatus = "Draft",
                ClearanceStatusDate = dateCreated,
                ClearanceTitle = disclosure.DisclosureTitle,
                Remarks = string.Format(_localizer["Record created from the Invention Disclosure on {0} by {1}"], dateCreated.FormatToDisplay(), User.GetUserName()),
                CreatedBy = _localizer["Disclosure"],
                UpdatedBy = _localizer["Disclosure"],
                DateCreated = dateCreated,
                LastUpdate = dateCreated,
                DMSId = disclosure.DMSId
            };

            var copyClearanceSettings = await _disclosureService.DisclosureCopyClearanceSettings.Where(s => s.Copy).ToListAsync();

            foreach (var item in copyClearanceSettings)
            {
                var value = disclosure.GetType().GetProperty(item.FieldName).GetValue(disclosure, null);
                copyClearance.GetType().GetProperty(item.FieldName).SetValue(copyClearance, value);
            }                

            await _pacClearanceService.Add(copyClearance);

            if (copyClearance.PacId > 0)
            {
                await _disclosureService.CopyToClearance(copy.CopyDMSId, copyClearance.PacId, copy.CopyKeywords);

                return Ok(new { success = _localizer["Successfully copied to Patent Clearance"] });
            }                
            
            return BadRequest();
        }
        #endregion

        #region E-Signature DocuSign
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> RevertPendingSignatureStatus(int id, string? voidReason)
        {   
            var settings = await _settings.GetSetting();
            var disclosure = await _disclosureService.QueryableList.AsNoTracking().Where(d => d.DMSId == id).FirstOrDefaultAsync();

            if (disclosure != null)
            {
                //Void sent requests for signature from DocuSign
                //Only need to void if signature is not completed yet
                var accessToken = _docuSignService.GetDocuSignAccessToken();
                if (accessToken.ContainsKey("AccessToken") && !(await _disclosureService.IsESignatureCompleted(disclosure.DMSId)))
                {
                    var envelopeParam = new DocuSignEnvelopeGetParam()
                    {
                        AuthServer = _docuSignSettings.AuthServer,
                        AccessToken = accessToken.GetValueOrDefault("AccessToken")
                    };           
                    
                    if (settings.IsSharePointIntegrationOn)
                    {
                        var sharePointFileSignature = await _docService.SharePointFileSignatures
                                                        .Where(d => d.SignatureFileId == disclosure.SignatureFileId)
                                                        .FirstOrDefaultAsync();
                        if (sharePointFileSignature != null)
                        {
                            envelopeParam.EnvelopeId = sharePointFileSignature.EnvelopeId; 
                        }
                    }
                    else
                    {
                        var docFileSignature = await _docService.DocFileSignatures
                                                        .Where(d => d.SignatureFileId == disclosure.SignatureFileId)
                                                        .FirstOrDefaultAsync();
                        if (docFileSignature != null)
                        {
                            envelopeParam.EnvelopeId = docFileSignature.EnvelopeId;                           
                        }
                    }

                    var envelope = await _docuSignService.GetEnvelopeData(envelopeParam);
                    if (envelope.Status.ToLower() == "created" || envelope.Status.ToLower() == "sent" || envelope.Status.ToLower() == "delivered" )
                    {
                        var voidMessage = _localizer["This enveloped was voided by: "].ToString() + User.GetUserName() + _localizer["; Reason: "] + voidReason;
                        var updateResult = await _docuSignService.VoidEnvelope(envelopeParam, voidMessage);                          
                    }
                }

                var signatureStatus = await _disclosureService.DisclosureStatuses.AsNoTracking().Where(d => d.DisclosureStatus.ToLower() == settings.SignatureStatus.ToLower()).FirstOrDefaultAsync();
                var draftStatus = await _disclosureService.GetDraftStatus();

                if (signatureStatus != null && !string.IsNullOrEmpty(draftStatus) && disclosure.DisclosureStatus == signatureStatus.DisclosureStatus)
                {
                    disclosure.DisclosureStatus = draftStatus;
                    UpdateEntityStamps(disclosure, disclosure.DMSId);
                    await _disclosureService.UpdateStatus(disclosure, true);

                    return Ok(new { success = _localizer["Status reverted successfully."].ToString() });
                }
            }           
            
            return BadRequest(_localizer["Reverting disclosure status failed."].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> SendDocuSignEnvelop(int dmsId)
        {   
            //Record will be locked after sending signature request, so check if record has all required fields
            await _disclosureService.CheckRequiredOnSubmission(dmsId);

            var settings = await _settings.GetSetting();
            var userName = User.GetUserName();
            var today = DateTime.Now;

            var documentLink = "D|DMS|DMSId|" + dmsId.ToString();
            var roleLink = "D," + dmsId.ToString();

            var disclosure = await _disclosureService.QueryableList.AsNoTracking().Where(d => d.DMSId == dmsId).FirstOrDefaultAsync();
            var qeSetup = await _quickEmailSetupService.GetQEMainBySystemType(SystemTypeCode.DMS).Where(d => d.DataSource.DataKey.ToLower() == "dmsid" && d.TemplateName.ToLower() == "esignature generic template" && d.SystemScreen.eSignature == true).FirstOrDefaultAsync();            

            if (qeSetup == null)
            {
                return BadRequest(_localizer["Email template not found."].ToString());
            }

            var fileName = $"DMSDisclosurePrintScreenSignature.pdf".AppendTimeStamp();
            var workflow = new WorkflowSignatureViewModel()
            {
                QESetupId = qeSetup.QESetupID,
                ParentId = dmsId,
                UserFile = new WorkflowSignatureDocViewModel() { Name = fileName, FileName = fileName },
                ScreenCode = "DMS",
                SystemTypeCode = "D",
                RoleLink = roleLink                
            };

            //If SignatureFileId is not null, resending request
            //Else sending request for the first time
            if (disclosure.SignatureFileId > 0)
            {
                if (settings.IsSharePointIntegrationOn)
                {
                    var signatureFile = await _docService.SharePointFileSignatures.Where(d => d.SignatureFileId == disclosure.SignatureFileId).FirstOrDefaultAsync();
                    if (signatureFile != null)
                    {
                        workflow.UserFile.StrId = signatureFile.DriveItemId;
                        workflow.SharePointDocLibrary = SharePointDocLibrary.DMS;
                    }
                }
                else
                {
                    var signatureFile = await _docService.DocFileSignatures.Where(d => d.SignatureFileId == disclosure.SignatureFileId).FirstOrDefaultAsync();
                    if (signatureFile != null)
                    {
                        workflow.UserFile.FileId = signatureFile.FileId;
                        workflow.UserFile.FileName = await _docService.DocFiles.Where(d => d.FileId == signatureFile.FileId).Select(d => d.DocFileName).FirstOrDefaultAsync();
                    }
                }                
            }
            else
            {
                //Generate new fileStream-document for requesting signatures           
                var printVM = new DMSDisclosurePrintViewModel()
                {
                    IDs = "|" + dmsId.ToString() + "|",                
                    PrintRemarks = true,
                    PrintInventors = true,
                    ShowNonEmployeeInDifferentRow = true,
                    PrintAbstract = true,
                    PrintImage = true,
                    PrintImageDetail = true,
                    PrintKeywords = true,
                    PrintGenDocs = true,
                    PrintReviewers = true,
                    PrintRelatedInv = true,
                    PrintRelatedApp = true,
                    PrintRelatedDisclosures = true,
                    PrintActions = true,
                    PrintActionsAll = true,
                    PrintDueDateRemarks = true,
                    PrintDiscussions = true
                };

                var questionnaireList = await _disclosureViewModelService.GetQuestionTabList(dmsId);
                if (questionnaireList.Count > 0)
                {
                    printVM.PrintQuestionnaire = "|" + string.Join("|", questionnaireList.Select(d => d.GroupId).ToList()) + "|";
                }
            
                FileStreamResult fsr = (FileStreamResult)(await _reportService.GetReport(printVM, ReportType.DMSDisclosurePrintScreen));
                
                //Save document to Azure/SharePoint
                if (settings.IsSharePointIntegrationOn)
                {                
                    var folders = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.DMS, disclosure.DisclosureNumber);
                    var graphClient = _sharePointService.GetGraphClient();                                                                        

                    using (var stream = new MemoryStream())
                    {
                        fsr.FileStream.CopyTo(stream);
                        stream.Position = 0;
                        var result = new SharePointGraphDriveItemKeyViewModel();

                        if (settings.IsSharePointIntegrationByMetadataOn)
                        {
                            result = await graphClient.UploadSiteFile(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.DMS, new List<string>(), stream, fileName);
                        }
                        else {                        
                            result = await graphClient.UploadSiteFile(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.DMS, folders, stream, fileName);
                        }

                        if (!string.IsNullOrEmpty(result.DriveItemId))
                        {            
                            var driveItem = await graphClient.Drives[result.DriveId].Items[result.DriveItemId].Request().Expand("listItem").GetAsync();
                            var site = graphClient.GetSiteWithLists(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName).Result;
                            var list = site.Lists.Where(l => l.Name == SharePointDocLibrary.DMS).FirstOrDefault();
                            if (list != null)
                            {
                                var requestBody = new FieldValueSet
                                {
                                    AdditionalData = new Dictionary<string, object>
                                            {                                            
                                                {
                                                    "Source", DocumentSourceType.Manual
                                                }                                           
                                            }
                                };
                                if (settings.IsSharePointIntegrationByMetadataOn)
                                {
                                    requestBody.AdditionalData.Add("Screen", SharePointDocLibraryFolder.DMS);
                                    requestBody.AdditionalData.Add("RecordKey", disclosure.DisclosureNumber.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                                }

                                var sync = new SharePointSyncToDocViewModel
                                {
                                    DocLibrary = SharePointDocLibrary.DMS,
                                    DocLibraryFolder = SharePointDocLibraryFolder.DMS,
                                    DriveItemId = result.DriveItemId,
                                    ParentId = dmsId,
                                    FileName = fileName,
                                    CreatedBy = userName.Left(20),
                                    Remarks = "",
                                    Tags = "",
                                    IsImage = driveItem.Image != null,
                                    IsPrivate = false,
                                    IsDefault = false,
                                    IsPrintOnReport = false,
                                    IsVerified = false,
                                    IncludeInWorkflow = false,
                                    IsActRequired = false,
                                    Source = DocumentSourceType.Manual
                                };
                                await _sharePointViewModelService.SyncToDocumentTables(sync);

                                var updateResult = await graphClient.Sites[site.Id].Lists[list.Id].Items[driveItem.ListItem.Id].Fields.Request().UpdateAsync(requestBody);
                            }

                            if (qeSetup != null) {
                                await _docService.MarkSharePointFileForSignature(result.DriveItemId, SharePointDocLibrary.DMS, SharePointDocLibraryFolder.DMS, disclosure.DisclosureNumber, "DMS", qeSetup.QESetupID, fileName, today, dmsId, SystemTypeCode.DMS, roleLink, true);
                            }

                            workflow.UserFile.StrId = result.DriveItemId;
                            workflow.SharePointDocLibrary = SharePointDocLibrary.DMS;


                        }
                    }
                }
                else
                {   
                    using (var ms = new MemoryStream())
                    {
                        fsr.FileStream.CopyTo(ms);
                        var formFile =  new FormFile(ms, 0, ms.Length, fileName, fileName) { 
                            Headers = new HeaderDictionary(),
                            ContentType = "application/pdf", 
                            ContentDisposition = $"form-data; name=\"file\"; filename=\"{fileName}\""
                        };

                        var docFolder = await _docViewModelService.GetOrAddDefaultFolder(documentLink);

                        var docDocumentVMs = new List<DocDocumentViewModel>()
                        {
                            new DocDocumentViewModel()
                            {
                                ParentId = docFolder.DataKeyValue,
                                UploadedFile = formFile,
                                Author = User.GetEmail(),
                                CreatedBy = userName,
                                UpdatedBy = userName,
                                DateCreated = DateTime.Now,
                                LastUpdate = DateTime.Now,
                                UserFileName = fileName,
                                FolderId = docFolder.FolderId,
                                IsDefault = false,
                                Source = DocumentSourceType.Manual,
                                DocFolder = docFolder
                            }
                        };
                        await _docViewModelService.SaveUploadedDocuments(docDocumentVMs);
                
                        var docVM = docDocumentVMs.FirstOrDefault();
                        if (docVM != null)
                        {                    
                            await _docService.MarkForSignature(docVM.FileId ?? 0, documentLink, qeSetup.QESetupID, roleLink, true);
                            var newDocFileName = await _docService.DocFiles.Where(d => d.FileId == docVM.FileId).Select(d => d.DocFileName).FirstOrDefaultAsync();
                            if (!string.IsNullOrEmpty(newDocFileName))
                            {
                                workflow.UserFile.FileId = docVM.FileId ?? 0;                       
                                workflow.UserFile.FileName = newDocFileName;
                            }
                        }    
                
                    } 
                }
            } 

            //Prepare envelop for DocuSign
            var accessToken = _docuSignService.GetDocuSignAccessToken();
            if (accessToken.ContainsKey("AuthFailed")) {
                return BadRequest(accessToken.GetValueOrDefault("AuthFailed"));
            }
            if (accessToken.ContainsKey("ConsentRequired"))
            {
                return BadRequest(new {consentRequired=true,url= accessToken.GetValueOrDefault("ConsentRequired"), errorMessage = _localizer["DocuSign consent is required first, you can resend this to DocuSign after."].ToString() });
            }
                       
            var success = true;
            var ok = false;
            if (!string.IsNullOrEmpty(workflow.SharePointDocLibrary))
                ok = await SendEnvelopeFromSharePointFileUpload(workflow,accessToken);
            else
                ok = await SendEnvelopeFromFileUpload(workflow, accessToken);

            if (!ok)
                success = false;

            if (success)
            {
                //Update disclosure status to pending signature
                var signatureStatus = await _disclosureService.DisclosureStatuses.AsNoTracking().Where(d => d.DisclosureStatus.ToLower() == settings.SignatureStatus.ToLower()).FirstOrDefaultAsync();
                var draftStatus = await _disclosureService.GetDraftStatus();
                if (signatureStatus != null && !string.IsNullOrEmpty(draftStatus) && disclosure.DisclosureStatus.ToLower() == draftStatus.ToLower())
                {
                    disclosure.DisclosureStatus = signatureStatus.DisclosureStatus;
                    UpdateEntityStamps(disclosure, disclosure.DMSId);
                    await _disclosureService.UpdateStatus(disclosure);
                }

                return Ok(new { success = _localizer["Document has been submitted for signature successfully."].ToString() });
            }               

            //Send docusign envelop
            return BadRequest(_localizer["eSignature failed, please make sure that recipient is properly setup and email subject is not empty."].ToString());
        }

        private async Task<bool> SendEnvelopeFromFileUpload(WorkflowSignatureViewModel workflow, Dictionary<string, string> accessToken)
        {
            var path = _documentStorage.BuildPath(_documentStorage.ImageRootFolder, "", workflow.UserFile.FileName);
            var file = await _documentStorage.GetFileStream(path);
            var fileInBase64String = Convert.ToBase64String(file.ToArray());
            var fileName = workflow.UserFile.Name;
            var extension = "";
            if (workflow.UserFile.FileName.Contains("."))
            {
                extension = Path.GetExtension(workflow.UserFile.FileName).Substring(1);
                fileName = workflow.UserFile.FileName.Split(".")[0];
            }

            var buildDataParam = new DocuSignEnvelopeBuildDataParam
            {
                QESetupId = workflow.QESetupId,
                ParentId = workflow.ParentId,
                ScreenCode = workflow.ScreenCode,
                SystemTypeCode=workflow.SystemTypeCode,
                RoleLink = workflow.RoleLink,
                DocToSignInBase64String = fileInBase64String,
                FileName = fileName,
                FileExtension = extension,
                ClaimsPrincipal = User
            };
            var envelopeParam = await _docuSignService.BuildEnvelopeData(buildDataParam);
            if (envelopeParam != null && envelopeParam.Signers.Any())
            {
                var signHereTabs = new List<DocuSignAnchorTab>();
                var initialHereTabs = new List<DocuSignAnchorTab>();
                var dateSignedTabs = new List<DocuSignAnchorTab>();

                foreach (var signer in envelopeParam.Signers)
                {
                    var anchorCode = signer.AnchorCode;
                    if (string.IsNullOrEmpty(anchorCode))
                    {
                        anchorCode = "Default";
                    }
                    var tabs = await _repository.DocuSignAnchorTabs.Where(t => t.DocuSignAnchor.AnchorCode == anchorCode).Include(t=> t.DocuSignAnchor).ToListAsync();
                    if (tabs.Count > 0)
                    {
                        signHereTabs.AddRange(tabs.Where(t => t.AnchorType == "Sign").ToList());
                        initialHereTabs.AddRange(tabs.Where(t => t.AnchorType == "Initial").ToList());
                        dateSignedTabs.AddRange(tabs.Where(t => t.AnchorType == "DateSigned").ToList());
                    }
                }

                envelopeParam.AccessToken = accessToken.GetValueOrDefault("AccessToken");
                envelopeParam.SignHereTabs = signHereTabs;
                envelopeParam.InitialHereTabs = initialHereTabs;
                envelopeParam.DateSignedTabs = dateSignedTabs;
                
                var envelopeId = _docuSignService.SendEnvelopeViaEmail(envelopeParam);
                await _docuSignService.AddRecipients(envelopeParam, envelopeId);
                if (workflow.UserFile.FileId > 0) {                    
                    await _docService.SetEnvelopeId((int)workflow.UserFile.FileId, envelopeId);
                    return true;
                }
            }
            return false;
        }

        private async Task<bool> SendEnvelopeFromSharePointFileUpload(WorkflowSignatureViewModel workflow, Dictionary<string, string> accessToken)
        {
            var graphClient = _sharePointService.GetGraphClient();
            var file = await graphClient.DownloadSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, workflow.SharePointDocLibrary, workflow.UserFile.StrId);
            
            using (var stream = new MemoryStream())
            {
                file.CopyTo(stream);
                var fileInBase64String = Convert.ToBase64String(stream.ToArray());
                var fileName = workflow.UserFile.Name;
                var extension = "";
                if (workflow.UserFile.FileName.Contains("."))
                {
                    extension = Path.GetExtension(workflow.UserFile.FileName).Substring(1);
                }

                var buildDataParam = new DocuSignEnvelopeBuildDataParam
                {
                    QESetupId = workflow.QESetupId,
                    ParentId = workflow.ParentId,
                    ScreenCode = workflow.ScreenCode,
                    SystemTypeCode = workflow.SystemTypeCode,
                    RoleLink = workflow.RoleLink,
                    DocToSignInBase64String = fileInBase64String,
                    FileName = fileName,
                    FileExtension = extension,
                    ClaimsPrincipal = User
                };
                var envelopeParam = await _docuSignService.BuildEnvelopeData(buildDataParam);
                if (envelopeParam != null && envelopeParam.Signers.Any())
                {
                    var signHereTabs = new List<DocuSignAnchorTab>();
                    var initialHereTabs = new List<DocuSignAnchorTab>();
                    var dateSignedTabs = new List<DocuSignAnchorTab>();

                    foreach (var signer in envelopeParam.Signers)
                    {
                        var anchorCode = signer.AnchorCode;
                        if (string.IsNullOrEmpty(anchorCode))
                        {
                            anchorCode = "Default";
                        }
                        var tabs = await _repository.DocuSignAnchorTabs.Where(t => t.DocuSignAnchor.AnchorCode == anchorCode).Include(t => t.DocuSignAnchor).ToListAsync();
                        if (tabs.Count > 0)
                        {
                            signHereTabs.AddRange(tabs.Where(t => t.AnchorType == "Sign").ToList());
                            initialHereTabs.AddRange(tabs.Where(t => t.AnchorType == "Initial").ToList());
                            dateSignedTabs.AddRange(tabs.Where(t => t.AnchorType == "DateSigned").ToList());
                        }
                    }

                    envelopeParam.AccessToken = accessToken.GetValueOrDefault("AccessToken");
                    envelopeParam.SignHereTabs = signHereTabs;
                    envelopeParam.InitialHereTabs = initialHereTabs;
                    envelopeParam.DateSignedTabs = dateSignedTabs;

                    var envelopeId = _docuSignService.SendEnvelopeViaEmail(envelopeParam);
                    await _docuSignService.AddRecipients(envelopeParam, envelopeId);
                    if (workflow.UserFile.FileId > 0)
                    {
                        await _docService.SetEnvelopeId((int)workflow.UserFile.FileId, envelopeId);
                        return true;
                    }
                    else if (!string.IsNullOrEmpty(workflow.UserFile.StrId))
                    {
                        await _docService.SetEnvelopeIdForSharePointFile(workflow.UserFile.StrId, envelopeId);
                        return true;
                    }
                }
            }
            
            return false;
        }                
        #endregion
    }
}