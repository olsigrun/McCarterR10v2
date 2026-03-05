using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Microsoft.Extensions.Options;
using Microsoft.Extensions.WebEncoders.Testing;
using Newtonsoft.Json;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Shared;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Core.Interfaces.Shared;
using R10.Core.Services;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services;
using R10.Web.Services.SharePoint;
using R10.Web.ViewComponents;
using System.Reflection;
using ExpressionHelper = R10.Web.Helpers.ExpressionHelper;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class InventionController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IInventionViewModelService _inventionViewModelService;
        private readonly IInventionService _inventionService;
        private readonly IAttorneyService _attorneyService;
        private readonly IClientService _clientService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IStringLocalizer<InventionResource> _localizer; //for setting page titles
        private readonly ICPiUserSettingManager _userSettingManager;
        private readonly IReportService _reportService;
        private readonly ICountryApplicationService _applicationService;
        private readonly IDocumentService _docService;
        private readonly IDocumentsViewModelService _docViewModelService;
        private readonly IPatInventorRemunerationService _patInventorRemunerationService;
        private readonly IPatInventorFRRemunerationService _patInventorFRRemunerationService;
        private readonly IStringLocalizer<InventionSearchResultViewModel> _searchResultLocalizer;
        private readonly ExportHelper _exportHelper;
        private readonly IEntityService<PatDisclosureStatus> _disclosureStatusService;
        private readonly IWorkflowViewModelService _workflowViewModelService;
        private readonly IMyFavoriteService _myFavoriteService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly ISharePointViewModelService _sharePointViewModelService;
        private readonly IPatInventorAppAwardUpdateService _appAwardService;

        private readonly string _dataContainer = "patInventionDetail"; //detail and add page container
        private readonly string _exportSettingName = "ExportToExcelSettings_Invention";

        public InventionController(
            IAuthorizationService authService,
            ISystemSettings<PatSetting> settings,
            IInventionViewModelService inventionViewModelService,
            IInventionService inventionService,
            IAttorneyService attorneyService,
            IClientService clientService,
            IStringLocalizer<InventionResource> localizer,
            IReportService reportService,
            ICPiUserSettingManager userSettingManager,
            ICountryApplicationService applicationService,
            IDocumentService docService,
            IDocumentsViewModelService docViewModelService,
            IPatInventorRemunerationService patInventorRemunerationService,
            IPatInventorFRRemunerationService patInventorFRRemunerationService,
            IStringLocalizer<InventionSearchResultViewModel> searchResultLocalizer,
            ExportHelper exportHelper,
            IEntityService<PatDisclosureStatus> disclosureStatusService,
            IWorkflowViewModelService workflowViewModelService,
            IMyFavoriteService myFavoriteService, ISharePointService sharePointService, IOptions<GraphSettings> graphSettings, ISharePointViewModelService sharePointViewModelService, IPatInventorAppAwardUpdateService appAwardService)
        {
            _authService = authService;
            _settings = settings;
            _inventionViewModelService = inventionViewModelService;
            _inventionService = inventionService;
            _attorneyService = attorneyService;
            _clientService = clientService;
            _localizer = localizer;
            _reportService = reportService;
            _userSettingManager = userSettingManager;
            _applicationService = applicationService;
            _docService = docService;
            _docViewModelService = docViewModelService;
            _patInventorRemunerationService = patInventorRemunerationService;
            _patInventorFRRemunerationService = patInventorFRRemunerationService;
            _searchResultLocalizer = searchResultLocalizer;
            _exportHelper = exportHelper;
            _disclosureStatusService = disclosureStatusService;
            _workflowViewModelService = workflowViewModelService;
            _myFavoriteService = myFavoriteService;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
            _sharePointViewModelService = sharePointViewModelService;
            _appAwardService = appAwardService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patInventionSearch",  //container name
                Title = _localizer["Invention Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            var settings = await _settings.GetSetting();
            if (settings.IsShowCustomFieldOn)
            {
                ViewBag.SysCustomFieldSettings = await _inventionService.GetCustomFields();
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
                PageId = "patInventionSearchResults",   //container name
                Title = _localizer["Invention Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var inventions = _inventionViewModelService.AddCriteria(mainSearchFilters, Inventions);
                var result = await _inventionViewModelService.CreateViewModelForGrid(request, inventions);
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
                PageId = page.Container,    //container name
                Title = _localizer["Invention Detail"].ToString(),
                RecordId = detail.InvId,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail
            };

            ViewBag.InventorRemunerationCost = _patInventorRemunerationService.GetInventorRemunerationTotalCost(id);
            ViewBag.HavingInventorRemunerationApplications = _applicationService.CountryApplications.Any(c => c.InvId == id && c.IssDate != null && c.PatApplicationStatus != null && c.PatApplicationStatus.ActiveSwitch && c.Products != null && c.Products.Any());
            ViewBag.IsRemunerationModify = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.GermanRemunerationModify)).Succeeded;
            ViewBag.HasProducts = await _inventionService.HasProducts(id);
            ViewBag.CanAccessRemuneration = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessGermanRemuneration)).Succeeded;

            if (Request.IsAjax())
            {
                if (!singleRecord && !fromSearch)
                    model.Page = PageType.DetailContent;

                return PartialView("Index", model);
            }

            return View("Index", model);
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id, string caseNumber)
        {

            if (id > 0)
            {
                var invention = await _inventionService.GetByIdAsync(id);
                if (invention == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = invention.InvId, singleRecord = true, fromSearch = true });
            }
            else if (!string.IsNullOrEmpty(caseNumber))
            {
                var invention = await _inventionService.QueryableList.FirstOrDefaultAsync(i => i.CaseNumber == caseNumber);
                if (invention != null)
                    return RedirectToAction(nameof(Detail), new { id = invention.InvId, singleRecord = true, fromSearch = true });
            }

            if ((await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded)
                return RedirectToAction(nameof(Add), new { fromSearch = true, caseNumber = caseNumber });
            else
                return new RecordDoesNotExistResult();
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Invention Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PatInventionPrintViewModel patInventionPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patInventionPrintModel, ReportType.PatInventionPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add(bool fromSearch = false, string caseNumber = "")
        {
            if (!Request.IsAjax())
                fromSearch = true;

            ViewBag.InventorRemunerationCost = _patInventorRemunerationService.GetInventorRemunerationTotalCost(0);
            ViewBag.HavingInventorRemunerationApplications = false;
            ViewBag.IsRemunerationModify = false;
            ViewBag.CanAccessRemuneration = false;
            ViewBag.HasProducts = false;

            var page = await PrepareAddScreen(caseNumber);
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
                Title = _localizer["New Invention"].ToString(),
                RecordId = detail.InvId,
                //SingleRecord = singleRecord || !Request.IsAjax(),
                //ActiveTab = tab,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch,
                BeforeSubmit = _inventionService.IsOwnerRequired || _inventionService.IsInventorRequired ? "inventionPage.requiredEntityFilter" : ""
            };

            ModelState.Clear();

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        public async Task<IActionResult> Email(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var invention = await _inventionService.GetByIdAsync(id); //make sure that user has permission to this record

            //now, verify if user is really allowed to send email, may vary per record because of resp office 
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, invention.RespOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "Inv-QEmail",
                ParentScreenName = ScreenName.PatInvention,
                ParentKey = "InvId",
                ParentId = id,
                ParentTable = "PI",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"PI,{id}",
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Invention,
                SharePointRecKey = invention.CaseNumber
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
        }

        public async Task<IActionResult> EmailAttyChanged(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var invention = await _inventionService.GetByIdAsync(id); //make sure that user has permission to this record

            //now, verify if user is really allowed to send email, may vary per record because of resp office 
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, invention.RespOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "Atty-Modified",
                ParentScreenName = ScreenName.PatInventionAttyChanged,
                ParentKey = "InvId",
                ParentId = id,
                ParentTable = "PI",
                IncludeImages = true,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"PI,{id}",
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow,
                SharePointDocLibrary = SharePointDocLibrary.Patent,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.Invention,
                SharePointRecKey = invention.CaseNumber
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "P", screenCode = "Atty-Modified", parentScreenName = ScreenName.PatInventionAttyChanged, parentKey = "InvId", parentId = id, parentTable = "PI", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"PI,{id}", quickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow });

        }

        public async Task<IActionResult> Letter(int id)
        {
            // todo: (fsn) - add check permission
            var invention = await _inventionService.GetByIdAsync(id); //make sure that user has permission to this record
            var recordInfo = $"{invention.CaseNumber}";
            return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "P", screenCode = "Inv-Letter", recordInfo = recordInfo, recordKey = "InvId", recordId = id });
        }

        //standardize method signature to simplify ajax call
        [Authorize(Policy = PatentAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            await _inventionService.Delete(new Invention { InvId = id, tStamp = System.Convert.FromBase64String(tStamp) });
            return Ok();
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] InventionDetailViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                viewModel.CaseNumber = viewModel.CaseNumber.Trim();
                viewModel.CaseNumber = await BuildCaseNumber(viewModel);
                var invention = _inventionViewModelService.ConvertViewModelToInvention(viewModel);
                UpdateEntityStamps(invention, invention.InvId);


                var checkStatusChangeWorkflow = false;
                var checkStatusDateChange = false;
                var settings = await _settings.GetSetting();

                if (settings.IsInventorFRRemunerationOn && settings.IsInventorRemunerationOn)
                {
                    if (viewModel.Remuneration == "N/A" || viewModel.Remuneration is null)
                    {
                        viewModel.Remuneration = "N/A";
                        invention.UseInventorRemuneration = false;
                        invention.UseInventorFRRemuneration = false;
                    }
                    if (viewModel.Remuneration == "German")
                    {
                        invention.UseInventorRemuneration = true;
                        invention.UseInventorFRRemuneration = false;
                    }
                    if (viewModel.Remuneration == "French")
                    {
                        invention.UseInventorRemuneration = false;
                        invention.UseInventorFRRemuneration = true;
                    }
                }

                if (invention.InvId > 0)
                {
                    var oldInvention = await _inventionService.GetByIdAsync(viewModel.InvId);
                    if (settings.IsWorkflowOn)
                    {
                        var oldDisclosureStatus = oldInvention.DisclosureStatus;
                        checkStatusChangeWorkflow = oldDisclosureStatus != viewModel.DisclosureStatus;
                    }

                    checkStatusDateChange = oldInvention.DisclosureDate != viewModel.DisclosureDate;

                    var hasRelatedCasesMassCopy = settings.IsRelatedCasesMassCopyOn;
                    var hasIDSMassCopy = settings.IsIDSMassCopyOn;

                    if (oldInvention.CaseNumber == viewModel.CaseNumber && oldInvention.FamilyNumber == viewModel.FamilyNumber)
                    {
                        hasRelatedCasesMassCopy = false;
                        hasIDSMassCopy = false;
                    }

                    await _inventionService.Update(invention, hasRelatedCasesMassCopy, hasIDSMassCopy);
                    if (invention.UseInventorRemuneration)
                    {
                        await _patInventorRemunerationService.InitRemuneration(invention);
                    }
                    if (invention.UseInventorFRRemuneration)
                    {
                        await _patInventorFRRemunerationService.InitRemuneration(invention);
                    }
                    if (oldInvention.CaseNumber.ToLower() != viewModel.CaseNumber.ToLower() && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User)) {
                        await _sharePointViewModelService.RenameRecordKey(SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Invention, oldInvention.CaseNumber, viewModel.CaseNumber);
                    }
                }
                else
                {
                    await _inventionService.Add(
                        invention,
                        string.IsNullOrEmpty(viewModel.RequiredEntities) ? new List<int>() : viewModel.RequiredEntities.Split(',').Select(int.Parse).ToList()
                        );
                    if (!string.IsNullOrEmpty(viewModel.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<InventionCopyViewModel>(viewModel.CopyOptions);
                        var userName = User.GetUserName();
                        await _inventionService.CopyInvention(copyOptions.CopyInvId, invention.InvId, userName,
                            copyOptions.CopyCaseInfo, copyOptions.CopyOwners, copyOptions.CopyInventors, copyOptions.CopyPriorities, copyOptions.CopyAbstract,
                            copyOptions.CopyKeywords, copyOptions.CopyImages, copyOptions.CopyRelatedInventions, copyOptions.CopyProducts, copyOptions.CopyCosts);

                        if (copyOptions.CopyImages && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                        {
                            var sourceInvention = await _inventionService.GetByIdAsync(copyOptions.CopyInvId);

                            var graphClient = _sharePointService.GetGraphClient();
                            var sourceList = new List<SharePointGraphDriveItemViewModel>();

                            //make sure that source is in the doc tables
                            if (settings.IsSharePointIntegrationByMetadataOn)
                            {
                                sourceList = await graphClient.GetSiteDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Invention, sourceInvention.CaseNumber);
                            }
                            else
                            {
                                sourceList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Invention, sourceInvention.CaseNumber));
                            }
                            if (sourceList.Any())
                            {
                                var sourceSyncs = new List<SharePointSyncDTO>();
                                foreach (var item in sourceList) {
                                    var sync = new SharePointSyncDTO
                                    {
                                        Id = item.DriveItem.Id,
                                        Name = item.DriveItem.Name,
                                        ParentId = copyOptions.CopyInvId.ToString(),
                                        DocLibrary = SharePointDocLibrary.Patent,
                                        DocLibraryFolder = SharePointDocLibraryFolder.Invention,
                                        IsImage = item.DriveItem.Image != null,
                                        Author = item.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                                    };
                                    _sharePointViewModelService.GetListItemValues(sync, item.DriveItem.ListItem);
                                    sourceSyncs.Add(sync);
                                }
                                await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), sourceSyncs);

                                if (settings.IsSharePointIntegrationByMetadataOn)
                                {
                                    var docs = await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Invention, sourceInvention.CaseNumber, viewModel.CaseNumber);
                                    if (docs.Any())
                                    {
                                        docs.Each(d => { d.DataKey = DataKey.Invention; d.ParentId = copyOptions.CopyInvId; d.RecordId = invention.InvId; });
                                        await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetEmail(), docs);
                                    };
                                }
                                else
                                {
                                    await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Invention, sourceInvention.CaseNumber, viewModel.CaseNumber);
                                    var dtnList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Invention, viewModel.CaseNumber));
                                    var dtnSyncs = new List<SharePointSyncDTO>();
                                    foreach (var item in dtnList)
                                    {
                                        var sync = new SharePointSyncDTO
                                        {
                                            Id = item.DriveItem.Id,
                                            Name = item.DriveItem.Name,
                                            ParentId = invention.InvId.ToString(),
                                            DocLibrary = SharePointDocLibrary.Patent,
                                            DocLibraryFolder = SharePointDocLibraryFolder.Invention,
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
                if (isInventorAwardOn && checkStatusDateChange && invention.DisclosureDate != null && _applicationService.CountryApplications.Any(c => c.InvId == invention.InvId && c.PatApplicationStatus.ActiveSwitch == true))
                {
                    await _appAwardService.UpdateInventorInvAwards(invention.InvId, User.GetUserName());
                }

                if (settings.IsWorkflowOn)
                {
                    var emailWorkflows = await GetEmailWorkflows(invention, viewModel, checkStatusChangeWorkflow);

                    if (emailWorkflows != null && emailWorkflows.Any())
                        return Json(new { id = invention.InvId, sendEmail = true, emailWorkflows });
                }

                return Json(invention.InvId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        private async Task<List<WorkflowEmailViewModel>?> GetEmailWorkflows(Invention invention, InventionDetailViewModel viewModel, bool checkStatusChangeWorkflow)
        {
            var workFlows = new List<WorkflowViewModel>();
            var workflowActions = new List<PatWorkflowAction>();

            if (viewModel.OldAttorney1ID != viewModel.Attorney1ID || viewModel.OldAttorney2ID != viewModel.Attorney2ID || viewModel.OldAttorney3ID != viewModel.Attorney3ID || viewModel.OldAttorney4ID != viewModel.Attorney4ID || viewModel.OldAttorney5ID != viewModel.Attorney5ID)
            {
                workflowActions = await _workflowViewModelService.GetInventionWorkflowActions(invention, PatWorkflowTriggerType.AttorneyModified, true);
            }

            if (checkStatusChangeWorkflow)
            {
                var statusChangeWorkflowActions = await _workflowViewModelService.GetInventionWorkflowActions(invention, PatWorkflowTriggerType.DisclosureStatusChanged, false);
                if (statusChangeWorkflowActions.Any())
                {
                    var newDisclosureStatus = await _disclosureStatusService.QueryableList.Where(st => st.DisclosureStatus == invention.DisclosureStatus).FirstOrDefaultAsync();
                    var newDisclosureStatusId = newDisclosureStatus.DisclosureStatusID;
                    statusChangeWorkflowActions = statusChangeWorkflowActions.Where(a => a.Workflow.TriggerValueId == newDisclosureStatusId || a.Workflow.TriggerValueId == 0).ToList();
                    statusChangeWorkflowActions = _workflowViewModelService.ClearPatBaseWorkflowActions(statusChangeWorkflowActions);
                    workflowActions.AddRange(statusChangeWorkflowActions);
                }
            }

            if (workflowActions.Any())
            {
                //client specific will override the base
                foreach (var item in workflowActions.Where(wf => !string.IsNullOrEmpty(wf.Workflow.ClientFilter)).ToList())
                {
                    workflowActions.RemoveAll(bf => string.IsNullOrEmpty(bf.Workflow.ClientFilter) && bf.ActionTypeId == item.ActionTypeId);
                }

                var emailUrl = Url.Action("EmailAttyChanged", "Invention");
                var statusChangeUrl = Url.Action("Email", "Invention");

                foreach (var item in workflowActions)
                {
                    var workFlow = new WorkflowViewModel
                    {
                        ActionTypeId = item.ActionTypeId,
                        ActionValueId = item.ActionValueId,
                        Preview = item.Preview,
                        AutoAttachImages = item.IncludeAttachments,
                        EmailUrl = (item.Workflow.TriggerTypeId == (int)PatWorkflowTriggerType.AttorneyModified ? emailUrl : statusChangeUrl)
                    };
                    workFlows.Add(workFlow);
                }

                var emailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.SendEmail)
                .Select(wf => new WorkflowEmailViewModel
                {
                    isAutoEmail = !wf.Preview,
                    qeSetupId = wf.ActionValueId,
                    autoAttachImages = wf.AutoAttachImages,
                    id = invention.InvId,
                    fileNames = new string[] { },
                    emailUrl = wf.EmailUrl,
                }).Distinct().ToList();

                return emailWorkflows;
            }

            return null;
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.RemarksOnlyModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] Invention invention)
        {
            UpdateEntityStamps(invention, invention.InvId);
            await _inventionService.UpdateRemarks(invention);
            return Json(invention.InvId);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveDeDocket([FromBody] InventionDetailViewModel viewModel)
        {
            var settings = await _settings.GetSetting();
            var isDeDocketer = settings.IsDeDocketOn && User.IsDeDocketer(SystemType.Patent, viewModel.RespOffice ?? "");

            if (!isDeDocketer)
                return Forbid();

            var invention = _inventionViewModelService.ConvertViewModelToInvention(viewModel);

            UpdateEntityStamps(invention, invention.InvId);

            await _inventionService.UpdateDeDocket(invention);

            if (settings.IsWorkflowOn)
            {
                var emailWorkflows = await GetEmailWorkflows(invention, viewModel, false);

                if (emailWorkflows != null && emailWorkflows.Any())
                    return Json(new { id = invention.InvId, sendEmail = true, emailWorkflows });
            }

            return Json(invention.InvId);
        }

        [HttpGet()]
        public async Task<IActionResult> Copy(int id)
        {
            var settings = await _settings.GetSetting();

            var invention = await _inventionService.QueryableList.Where(t => t.InvId == id).FirstOrDefaultAsync();
            if (invention != null)
            {
                var viewModel = new InventionCopyViewModel();

                var userCopySettings = await _inventionService.GetMainCopySettings(User.GetUserIdentifier());
                if (userCopySettings != null)
                {
                    viewModel = JsonConvert.DeserializeObject<InventionCopyViewModel>(userCopySettings.Settings);
                }
                else
                {
                    viewModel = new InventionCopyViewModel
                    {
                        CopyCaseInfo = true,
                        CopyOwners = true,
                        CopyInventors = true,
                        CopyPriorities = true,
                        CopyAbstract = true,
                        CopyImages = true,
                        CopyKeywords = true,
                        CopyRelatedInventions = true,
                        CopyProducts = true,
                        CopyCosts = true
                    };
                }

                viewModel.CopyInvId = id;
                viewModel.CaseNumber = settings.IsClientMatterOn ? "copy" + invention.InvMatterNumber : invention.CaseNumber;
                return PartialView("_CopyInvention", viewModel);
            }
            return BadRequest();
        }

        [HttpGet()]
        public async Task<IActionResult> GetCopySettings(int copyInvId)
        {
            var userName = User.GetUserName();
            var list = await _inventionService.InventionCopySettings.Where(s => s.UserName == userName).OrderBy(s => s.FieldDesc).ToListAsync();
            if (list.Count == 0)
            {
                var defaults = await _inventionService.InventionCopySettings.Where(s => string.IsNullOrEmpty(s.UserName)).OrderBy(s => s.FieldDesc).ToListAsync();
                defaults.Each(s => { s.UserName = userName; s.CopySettingId = 0; });
                await _inventionService.AddCopySettings(defaults);
                list = await _inventionService.InventionCopySettings.Where(s => s.UserName == userName).OrderBy(s => s.FieldDesc).ToListAsync();
            }
            return PartialView("_CopySettings", list);
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopySetting(InventionCopySetting setting)
        {
            if (ModelState.IsValid)
            {
                setting.UserName = User.GetUserName();
                await _inventionService.UpdateCopySetting(setting);
                return Ok();
            }
            return BadRequest();
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopyMainSetting(string name, bool copy)
        {
            if (ModelState.IsValid)
            {
                var userCopySettings = await _inventionService.GetMainCopySettings(User.GetUserIdentifier());
                if (userCopySettings != null)
                {
                    var previousCopySetting = JsonConvert.DeserializeObject<InventionCopyViewModel>(userCopySettings.Settings);
                    PropertyInfo info = previousCopySetting.GetType().GetProperty(name);
                    if (info != null)
                        info.SetValue(previousCopySetting, copy, null);

                    var inventionCopySetting = JsonConvert.SerializeObject(previousCopySetting);
                    userCopySettings.Settings = inventionCopySetting;
                    await _inventionService.UpdateMainCopySettings(userCopySettings);


                }
                else
                {
                    var settings = new InventionCopyViewModel
                    {
                        CopyCaseInfo = true,
                        CopyOwners = true,
                        CopyInventors = true,
                        CopyPriorities = true,
                        CopyAbstract = true,
                        CopyImages = true,
                        CopyKeywords = true,
                        CopyRelatedInventions = true,
                        CopyProducts = true,
                        CopyCosts = true
                    };
                    PropertyInfo info = settings.GetType().GetProperty(name);
                    if (info != null)
                        info.SetValue(settings, copy, null);

                    userCopySettings = new CPiUserSetting();
                    userCopySettings.UserId = User.GetUserIdentifier();
                    userCopySettings.SettingId = await _inventionService.GetMainCopySettingId();
                    userCopySettings.Settings = JsonConvert.SerializeObject(settings);
                    await _inventionService.UpdateMainCopySettings(userCopySettings);
                }
                return Ok();
            }
            return BadRequest();
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditCopied([FromBody] InventionCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var invention = await _inventionService.GetByIdAsync(copy.CopyInvId); //make sure that user has permission to this record
            if (invention == null)
                return BadRequest();

            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");

        }

        private async Task ExtractCopyParams(DetailPageViewModel<InventionDetailViewModel> page)
        {
            var settings = await _settings.GetSetting();
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<InventionCopyViewModel>(copyOptionsString);

            if (copyOptions.CopyCaseInfo)
            {
                var source = await _inventionViewModelService.CreateViewModelForDetailScreen(copyOptions.CopyInvId);

                var userName = User.GetUserName();
                var copySetting = await _inventionService.InventionCopySettings.Where(s => s.UserName == userName).FirstOrDefaultAsync();
                if (copySetting == null)
                {
                    var defaults = await _inventionService.InventionCopySettings.Where(s => string.IsNullOrEmpty(s.UserName)).ToListAsync();
                    defaults.Each(s => { s.UserName = userName; s.CopySettingId = 0; });
                    await _inventionService.AddCopySettings(defaults);
                }
                var copySettings = await _inventionService.InventionCopySettings.Where(s => s.UserName == userName && s.Copy).ToListAsync();

                page.Detail = new InventionDetailViewModel();
                page.Detail.InvId = 0;

                if (settings.IsClientMatterOn)
                {
                    page.Detail.InvMatterNumber = copyOptions.CaseNumber;
                }
                else
                {
                    page.Detail.CaseNumber = copyOptions.CaseNumber;
                }

                page.Detail.RespOffice = source.RespOffice;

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

        public async Task<IActionResult> GetDetails(int id)
        {
            var invention = await _inventionService.GetByIdAsync(id);
            if (invention == null)
                return new NoRecordFoundResult();
            return Json(invention);
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var invention = await _inventionService.GetByIdAsync(id);
            if (invention == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = invention.CreatedBy, dateCreated = invention.DateCreated, updatedBy = invention.UpdatedBy, lastUpdate = invention.LastUpdate, tStamp = invention.tStamp });
        }

        public async Task<IActionResult> UpdateRecordStamps(int id)
        {
            var invention = await _inventionService.GetByIdAsync(id);
            if (invention != null)
            {
                invention.UpdatedBy = User.GetUserName();
                invention.LastUpdate = DateTime.Now;
                await _inventionService.Update(invention);
            }

            return Ok();
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> CaseNumberSearchValueMapper(string value)
        {
            var result = await _inventionViewModelService.CaseNumberSearchValueMapper(Inventions, value);
            return Json(result);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> TitleSearchValueMapper(string value)
        {
            var result = await _inventionViewModelService.TitleSearchValueMapper(Inventions, value);
            return Json(result);
        }

        #region ExportToExcel
        public async Task<IActionResult> GetExportSettings(bool showExport)
        {
            var userId = User.GetUserIdentifier();
            var defaults = GetFirstDefaults();

            defaults = await _exportHelper.GetUserExportDefaultProperties(_exportSettingName, defaults, userId);
            var properties = await _exportHelper.GetExportPropertyNames(typeof(InventionSearchResultExportOutputViewModel), _searchResultLocalizer);
            var isSettingDefault = await _exportHelper.ExportScreenHasUserDefault(ScreenCode.Invention, userId);

            properties.ForEach(p =>
            {
                if (defaults.Any(d => d == p.PropertyName))
                    p.Include = true;
            });
            ViewBag.ShowExport = showExport;
            ViewBag.DefaultSetting = isSettingDefault;
            ViewBag.ScreenCode = ScreenCode.Invention;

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
            var hasExportSetting = await _exportHelper.ExportScreenHasUserDefault(ScreenCode.Invention, userId);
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
            var inventions = _inventionViewModelService.AddCriteria(mainSearchFilters, Inventions).ProjectTo<InventionSearchResultExportViewModel>();

            if (!string.IsNullOrEmpty(sortField))
            {
                var sort = new SortDescriptor { Member = sortField, SortDirection = sortDirection == "asc" ? ListSortDirection.Ascending : ListSortDirection.Descending };
                inventions = inventions.ApplySorting(new List<SortDescriptor> { sort });
            }
            var data = inventions.ToList();

            data.ForEach(i =>
            {
                var ownerNames = "";
                var inventorNames = "";
                var priorityInfo = "";
                if (i.Owners != null && i.Owners.Count > 0)
                {
                    i.Owners.ForEach(o => ownerNames += o + "; ");
                }
                i.OwnerNames = ownerNames;

                if (i.Inventors != null && i.Inventors.Count > 0)
                {
                    i.Inventors.ForEach(iv => inventorNames += iv + "; ");
                }
                i.InventorNames = inventorNames;

                if (i.Priority != null)
                {
                    priorityInfo = $"{i.Priority.Country}/{i.Priority.AppNumber}/{i.Priority.FilDate.FormatToDisplay()}/{i.Priority.CaseType}";
                }
                i.PriorityInfo = priorityInfo;
            });

            var exportData = data.AsQueryable().ProjectTo<InventionSearchResultExportOutputViewModel>().ToList();
            var userId = User.GetUserIdentifier();
            var defaults = GetFirstDefaults();

            var exportFields = await _exportHelper.GetUserExportDefaultProperties(_exportSettingName, defaults, userId);
            var properties = await _exportHelper.GetExportPropertyNames(typeof(InventionSearchResultExportOutputViewModel), _searchResultLocalizer);
            var excludeColumns = new List<string>();

            properties.ForEach(p =>
            {
                if (!exportFields.Any(d => d == p.PropertyName))
                    excludeColumns.Add(p.PropertyName);
            });

            var fileStream = await _exportHelper.ListToExcelMemoryStream(exportData, "List", _searchResultLocalizer, true, "", "", 0, false, excludeColumns);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), "InventionList.xlsx");
        }

        private List<string> GetFirstDefaults()
        {
            var defaults = new List<string>();
            defaults.Add("CaseNumber"); defaults.Add("FamilyNumber"); defaults.Add("DisclosureStatus");
            defaults.Add("InvTitle"); defaults.Add("ClientCode");
            return defaults;
        }
        #endregion

        private IQueryable<Invention> Inventions => _inventionService.QueryableList;

        private async Task<DetailPageViewModel<InventionDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<InventionDetailViewModel>();
            viewModel.Detail = await _inventionViewModelService.CreateViewModelForDetailScreen(id);

            var settings = await _settings.GetSetting();

            if (viewModel.Detail != null)
            {
                //var hasRespOfficeFilter = User.HasRespOfficeFilter();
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

                //if (!settings.IsSharePointIntegrationOn)
                //{
                //    viewModel.Detail.DefaultImage = await _docViewModelService.GetDefaultImage(SystemType.Patent, ScreenCode.Invention, SystemTypeCode.Patent, "InvId", id);
                //}

                ////check default image permission
                //var userAccountSettings = await _userSettingManager.GetUserSetting<UserAccountSettings>(User.GetUserIdentifier());
                //if (viewModel.Detail.DefaultImage != null && !viewModel.Detail.DefaultImage.IsPublic && userAccountSettings.RestrictPrivateDocuments)
                //    viewModel.Detail.DefaultImage = null;

                ////hide copy button
                //viewModel.CanCopyRecord = false;
                viewModel.CanGenerateLetter = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessLetters)).Succeeded;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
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
                    viewModel.MapScreenUrl = Url.Action("Invention", "Map", new { area = "Shared", id = $"{id}" });
                }
                if (setting.IsShowCustomFieldOn)
                {
                    viewModel.Detail.SysCustomFieldSettings = await _inventionService.GetCustomFields();
                }

                //if (!settings.IsSharePointIntegrationOn) {
                //    var docFolder = await _docService.GetFolder(SystemTypeCode.Patent, "InvId", id, "Documents", 0);
                //    if (docFolder != null)
                //        viewModel.Detail.FolderId = docFolder.FolderId;
                //}

                //products permission
                var productPermission = new DetailPagePermission();
                var isProductsOn = settings.IsProductsOn && settings.IsInventionProductOn && (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessProducts)).Succeeded;
                if (isProductsOn)
                {
                    var canModifyProducts = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.ProductsModify)).Succeeded;

                    productPermission.CanAddRecord = canModifyProducts;
                    productPermission.CanEditRecord = canModifyProducts;
                    productPermission.CanDeleteRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.ProductsCanDelete)).Succeeded; ;
                }
                ViewBag.ProductPermission = productPermission;
                ViewBag.IsProductsOn = isProductsOn;

                if (settings.IsMyFavoriteOn)
                {
                    viewModel.Detail.FavoriteCount = _myFavoriteService.GetFavoriteCount(SystemTypeCode.Patent, "InvId", id);
                    viewModel.Detail.IsFavorite = _myFavoriteService.IsFavorite(SystemTypeCode.Patent, "InvId", id, User.GetEmail());
                }
            }
            return viewModel;
        }

        private async Task<DetailPageViewModel<InventionDetailViewModel>> PrepareAddScreen(string caseNumber)
        {
            var viewModel = new DetailPageViewModel<InventionDetailViewModel>();

            viewModel.Detail = await _inventionViewModelService.CreateViewModelForDetailScreen(0);
            viewModel.Detail.CaseNumber = caseNumber;

            viewModel.AddPatentSecurityPolicies(false);
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            var setting = await _settings.GetSetting();
            if (setting.IsShowCustomFieldOn)
            {
                viewModel.Detail.SysCustomFieldSettings = await _inventionService.GetCustomFields();
            }
            return viewModel;
        }

        private async Task<string> BuildCaseNumber(InventionDetailViewModel viewModel)
        {
            var settings = await _settings.GetSetting();

            if (settings.IsClientMatterOn && viewModel.CaseNumber == "-1")
            {
                Guard.Against.NullOrEmpty(viewModel.InvMatterNumber, "Matter Number");

                var client = await _clientService.QueryableList.FirstOrDefaultAsync(c => c.ClientID == viewModel.ClientID);
                if (client != null)
                {
                    string divider = settings.ClientMatterDivider;
                    return client.ClientCode + divider + viewModel.InvMatterNumber;
                }
                throw new NoRecordPermissionException(_localizer[$"{settings.LabelClient} is not on file or you don't have permission to this record."].ToString());

            }
            else
            {
                return viewModel.CaseNumber;
            }
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventions, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventions.Select(s => new ClientListViewModel { ClientID = s.Client.ClientID, ClientCode = s.Client.ClientCode, ClientName = s.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetClientNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventions.Select(s => new ClientListViewModel { ClientName = s.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        //Use PatOwnerInvController for multiple owners
        public async Task<IActionResult> GetOwnerList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventions.Select(s => new OwnerListViewModel { OwnerID = s.Owners.FirstOrDefault().Owner.OwnerID, OwnerCode = s.Owners.FirstOrDefault().Owner.OwnerCode, OwnerName = s.Owners.FirstOrDefault().Owner.OwnerName }), request, property, text, filterType, requiredRelation, false);
        }

        //Use PatOwnerInvController for multiple owners
        public async Task<IActionResult> GetOwnerNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventions.Select(s => new OwnerListViewModel { OwnerName = s.Owners.FirstOrDefault().Owner.OwnerName }), request, property, text, filterType, requiredRelation, false);
        }

        public IQueryable<Attorney> Attorneys => _attorneyService.QueryableList.Where(a => Inventions.Any(i => (i.Attorney1ID == a.AttorneyID && i.Attorney1ID != null) || (i.Attorney2ID == a.AttorneyID && i.Attorney2ID != null) || (i.Attorney3ID == a.AttorneyID && i.Attorney3ID != null) || (i.Attorney4ID == a.AttorneyID && i.Attorney4ID != null) || (i.Attorney5ID == a.AttorneyID && i.Attorney5ID != null)));

        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Attorneys.Select(s => new AttorneyListViewModel { AttorneyID = s.AttorneyID, AttorneyCode = s.AttorneyCode, AttorneyName = s.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAttorneyNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Attorneys.Select(s => new AttorneyListViewModel { AttorneyName = s.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetRespOfficeList()
        {
            var data = await _inventionService.GetRespOffices(SystemType.Patent, new List<string>());
            return Json(data);
        }

        public async Task<IActionResult> GetModifyRespOfficeList()
        {
            var data = await _inventionService.GetRespOffices(SystemType.Patent, CPiPermissions.FullModify);
            return Json(data);
        }

        public async Task<IActionResult> GetCaseNumbersList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var result = _inventionViewModelService.GetCaseNumbersList(Inventions, request, property, text, filterType);
            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetRemunerationList()
        {
            var data = new List<InventionInventorRemunerationListViewModel>();
            data.Add(new InventionInventorRemunerationListViewModel { Remuneration = "N/A" });
            data.Add(new InventionInventorRemunerationListViewModel { Remuneration = "German" });
            data.Add(new InventionInventorRemunerationListViewModel { Remuneration = "French" });
            return Json(data);
        }

        #region Family Tree View
        public IActionResult FamilyLink(int id)
        {
            if (!(id > 0))
                return BadRequest();

            ViewBag.RecordId = id;
            ViewBag.RecordType = "I";
            Invention currentRecord = _inventionService.QueryableList.FirstOrDefault(c => c.InvId == id);
            ViewBag.FamilyNumber = (currentRecord.FamilyNumber == null || currentRecord.FamilyNumber == "") ? currentRecord.CaseNumber : currentRecord.FamilyNumber;

            ViewBag.Url = Url.Action("FamilyLinkPrint");

            return PartialView("../CountryApplication/_FamilyTree");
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
        #endregion

    }
}