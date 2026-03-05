using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json.Linq;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.PatClearance;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.PatClearance.ViewModels;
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
using Microsoft.AspNetCore.Builder;
using Microsoft.Extensions.Options;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces.DMS;
using R10.Core.Entities.DMS;
using WorkflowActionType = R10.Core.Entities.PatClearance.WorkflowActionType;
using R10.Core.Entities.Shared;
using DocumentFormat.OpenXml.Wordprocessing;
using R10.Web.Services;
using R10.Web.Services.SharePoint;
using R10.Core.Entities.Patent;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using R10.Core.DTOs;

namespace R10.Web.Areas.PatClearance.Controllers
{
    [Area("PatClearance"), Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
    public class ClearanceController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IPacClearanceViewModelService _clearanceViewModelService;
        private readonly IPacClearanceService _clearanceService;       
        private readonly IStringLocalizer<PatentResource> _localizer;
        private readonly ISystemSettings<PacSetting> _settings;
        private readonly ICPiUserSettingManager _userSettingManager;
        private readonly IReportService _reportService;
        private readonly IStringLocalizer<PacClearanceSearchResultViewModel> _searchResultLocalizer;
        private readonly ExportHelper _exportHelper;
        private readonly IEntityService<PacClearanceStatus> _auxService;
        private readonly IOuickEmailViewModelService _quickEmailviewModelService;
        private IOptions<RequestLocalizationOptions> _locOptions;
        private readonly IDisclosureService _disclosureService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly ISharePointViewModelService _sharePointViewModelService;

        private readonly string _dataContainer = "pacClearanceDetail";

        private IQueryable<PacClearance> PacClearances => _clearanceService.QueryableList;

        public ClearanceController(
                IAuthorizationService authService,
                IPacClearanceViewModelService clearanceViewModelService,
                IPacClearanceService clearanceService,               
                IStringLocalizer<PatentResource> localizer,
                ISystemSettings<PacSetting> settings,
                IReportService reportService,
                ICPiUserSettingManager userSettingManager,
                IStringLocalizer<PacClearanceSearchResultViewModel> searchResultLocalizer,
                ExportHelper exportHelper,
                IOuickEmailViewModelService quickEmailviewModelService,
                IOptions<RequestLocalizationOptions> locOptions,
                IEntityService<PacClearanceStatus> auxService,
                IDisclosureService disclosureService,
                ISharePointService sharePointService, IOptions<GraphSettings> graphSettings, ISharePointViewModelService sharePointViewModelService
            )
        {
            _authService = authService;
            _settings = settings;
            _clearanceViewModelService = clearanceViewModelService;
            _clearanceService = clearanceService;            
            _localizer = localizer;
            _reportService = reportService;
            _userSettingManager = userSettingManager;
            _searchResultLocalizer = searchResultLocalizer;
            _exportHelper = exportHelper;

            _quickEmailviewModelService = quickEmailviewModelService;
            _locOptions = locOptions;

            _auxService = auxService;

            _disclosureService = disclosureService;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
            _sharePointViewModelService = sharePointViewModelService;
        }

        public async Task<IActionResult> Index()
        {
            var canAddRecord = (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.CanAddClearance)).Succeeded;

            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "pacClearanceSearch",
                Title = _localizer["Clearance Search"].ToString(),
                CanAddRecord = canAddRecord,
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
            var canAddRecord = (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.CanAddClearance)).Succeeded ;

            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "pacClearanceSearchResults",
                Title = _localizer["Clearance Search Results"].ToString(),
                CanAddRecord = canAddRecord,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var clearances = _clearanceViewModelService.AddCriteria(mainSearchFilters, PacClearances);
                var result = await _clearanceViewModelService.CreateViewModelForGrid(request, clearances);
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

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> ExportToExcel(string mainSearchFiltersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            var arrayFilters = JsonConvert.DeserializeObject<JArray>(mainSearchFiltersJSON);
            foreach (dynamic obj in arrayFilters)
            {
                mainSearchFilters.Add(new QueryFilterViewModel
                {
                    Property = obj.property,
                    Operator = (string)obj["operator"],
                    Value = obj.value
                });
            }

            var clearances = _clearanceViewModelService.AddCriteria(mainSearchFilters, PacClearances);
            var data = clearances.ProjectTo<PacClearanceSearchResultViewModel>().ToList();

            var settings = await _settings.GetSetting();
            //var imageFolder = settings.ImageFolder;

            //var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "List", _searchResultLocalizer,true,"ImageFile", imageFolder);
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "List", _searchResultLocalizer, true);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), "ClearanceSearchList.xlsx");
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
                Title = _localizer["Clearance Search Detail"].ToString(),
                RecordId = detail.PacId,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail
                //BeforeSubmit = "PacTrademarkPage.calculateRenewal"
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
            ViewBag.DownloadName = "Clearance Search Print Screen";
            ViewBag.Questionnaire = await _clearanceViewModelService.GetQuestionTabList(0);
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PacClearancePrintViewModel pacClearancePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(pacClearancePrintModel, ReportType.PacClearancePrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        //[Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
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
                Title = _localizer["New Clearance Search"].ToString(),
                RecordId = detail.PacId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
                //BeforeSubmit = "PacTrademarkPage.calculateRenewal"
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        public async Task<IActionResult> Email(int id)
        {
            var clearance = await _clearanceService.GetByIdAsync(id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.PatClearance);
            
            var canEmail = User.IsAdmin() || (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.FullModify)).Succeeded || (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.CanAccessSystem)).Succeeded;

            if (!canEmail)
                throw new NoRecordPermissionException();


            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.PatClearance,
                ScreenCode = "Pac-QEmail",
                ParentScreenName = ScreenName.PatClearance,
                ParentKey = "PacId",
                ParentId = id,
                ParentTable = "PAC",
                IncludeImages = true,
                RoleLink = $"PAC,{id}",
                SharePointDocLibrary = SharePointDocLibrary.PatClearance,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.PatClearance,
                SharePointRecKey = clearance.CaseNumber
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "E", screenCode = "Pac-QEmail", parentScreenName = ScreenName.PatClearance, parentKey = "PacId", parentId = id, parentTable = "PAC", includeImages = true, roleLink = $"PAC,{id}" });
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var canDelete = (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.CanAddClearance)).Succeeded;

            if (!canDelete) throw new NoRecordPermissionException();

            var clearance = new PacClearance { PacId = id, tStamp = System.Convert.FromBase64String(tStamp) };
            await _clearanceService.Delete(clearance);
            return Ok();

        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PacClearance viewModel)
        {
            if (ModelState.IsValid)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.PatClearance);
                var settings = await _settings.GetSetting();

                var canModify = hasRespOfficeFilter || (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.CanAddClearance)).Succeeded;
                if (!canModify) throw new NoRecordPermissionException();
              
                UpdateEntityStamps(viewModel, viewModel.PacId);

                if (viewModel.PacId > 0)
                {
                    var oldClearance = new PacClearance();
                    if (settings.IsSharePointIntegrationOn)
                        oldClearance = await _clearanceService.GetByIdAsync(viewModel.PacId);

                    await _clearanceService.Update(viewModel);
                    if (settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User) && oldClearance.CaseNumber.ToLower() != viewModel.CaseNumber.ToLower())
                    {
                        await _sharePointViewModelService.RenameRecordKey(SharePointDocLibrary.PatClearance, SharePointDocLibraryFolder.PatClearance, oldClearance.CaseNumber, viewModel.CaseNumber);
                    }
                }
                else
                {
                    await _clearanceService.Add(viewModel);
                    if (!string.IsNullOrEmpty(viewModel.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<PacClearanceCopyViewModel>(viewModel.CopyOptions);
                        var userName = User.GetUserName();
                        await _clearanceService.CopyClearance(copyOptions.CopyPacId, viewModel.PacId, userName,
                            copyOptions.CopyCaseInfo, copyOptions.CopyKeywords, copyOptions.CopyImages, copyOptions.CopiedQuestions);

                        if (copyOptions.CopyImages && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                        {
                            var sourceClearance = await _clearanceService.GetByIdAsync(copyOptions.CopyPacId);
                            var graphClient = _sharePointService.GetGraphClient();
                            var sourceList = new List<SharePointGraphDriveItemViewModel>();

                            //make sure that source is in the doc tables
                            if (settings.IsSharePointIntegrationByMetadataOn)
                            {
                                sourceList = await graphClient.GetSiteDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.PatClearance, SharePointDocLibraryFolder.PatClearance, sourceClearance.CaseNumber);
                            }
                            else
                            {
                                sourceList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.PatClearance, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.PatClearance, sourceClearance.CaseNumber));
                            }
                            if (sourceList.Any()) {
                                var sourceSyncs = new List<SharePointSyncDTO>();
                                foreach (var item in sourceList)
                                {
                                    var sync = new SharePointSyncDTO
                                    {
                                        Id = item.DriveItem.Id,
                                        Name = item.DriveItem.Name,
                                        ParentId = copyOptions.CopyPacId.ToString(),
                                        DocLibrary = SharePointDocLibrary.PatClearance,
                                        DocLibraryFolder = SharePointDocLibraryFolder.PatClearance,
                                        IsImage = item.DriveItem.Image != null,
                                        Author = item.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                                    };
                                    _sharePointViewModelService.GetListItemValues(sync, item.DriveItem.ListItem);
                                    sourceSyncs.Add(sync);
                                }
                                await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), sourceSyncs);

                                if (settings.IsSharePointIntegrationByMetadataOn)
                                {
                                    var docs = await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.PatClearance, SharePointDocLibraryFolder.PatClearance, sourceClearance.CaseNumber, viewModel.CaseNumber);
                                    if (docs.Any())
                                    {
                                        docs.Each(d => { d.DataKey = DataKey.PatClearance; d.ParentId = copyOptions.CopyPacId; d.RecordId = viewModel.PacId; });
                                        await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetEmail(), docs);
                                    };
                                }
                                else
                                {
                                    await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.PatClearance, SharePointDocLibraryFolder.PatClearance, sourceClearance.CaseNumber, viewModel.CaseNumber);
                                    var dtnList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.PatClearance, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.PatClearance, viewModel.CaseNumber));
                                    var dtnSyncs = new List<SharePointSyncDTO>();
                                    foreach (var item in dtnList)
                                    {
                                        var sync = new SharePointSyncDTO
                                        {
                                            Id = item.DriveItem.Id,
                                            Name = item.DriveItem.Name,
                                            ParentId = viewModel.PacId.ToString(),
                                            DocLibrary = SharePointDocLibrary.PatClearance,
                                            DocLibraryFolder = SharePointDocLibraryFolder.PatClearance,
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

                return Json(viewModel.PacId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] PacClearanceDetailViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                var clearance = await _clearanceService.GetByIdAsync(viewModel.PacId);
                if (clearance != null)
                {
                    //var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
                    var canModifyRemarks = (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.RemarksOnlyModify)).Succeeded;
                    if (!canModifyRemarks) throw new NoRecordPermissionException();

                    clearance.Remarks = viewModel.Remarks;
                    clearance.tStamp = viewModel.tStamp;
                    UpdateEntityStamps(clearance, clearance.PacId);

                    await _clearanceService.Update(clearance);
                    return Json(clearance.PacId);
                }
                return new NoRecordFoundResult();
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> CaseNumberSearchValueMapper(string value)
        {
            var result = await _clearanceService.QueryableList.Where(i => i.CaseNumber == value)
                .Select(i => new CaseNumberLookupViewModel { Id = i.PacId, CaseNumber = i.CaseNumber }).FirstOrDefaultAsync();
            return Json(result);
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var clearance = await _clearanceService.GetByIdAsync(id);
            if (clearance == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = clearance.CreatedBy, dateCreated = clearance.DateCreated, updatedBy = clearance.UpdatedBy, lastUpdate = clearance.LastUpdate, tStamp = clearance.tStamp });
        }

        public async Task<IActionResult> UpdateRecordStamps(int id)
        {
            var clearance = await _clearanceService.GetByIdAsync(id);
            if (clearance != null)
            {
                clearance.UpdatedBy = User.GetUserName();
                clearance.LastUpdate = DateTime.Now;
                await _clearanceService.Update(clearance);
            }
            return Ok();
        }

        private async Task<DetailPageViewModel<PacClearanceDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PacClearanceDetailViewModel>();
            if (User.HasRespOfficeFilter(SystemType.PatClearance) || User.HasEntityFilter())
            {
                if (!PacClearances.Any(t => t.PacId == id))
                {
                    return viewModel;
                }
            }

            viewModel.Detail = await _clearanceViewModelService.CreateViewModelForDetailScreen(id);
            if (viewModel.Detail == null) return viewModel;

            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.PatClearance);
            viewModel.AddPACClearanceSecurityPolicies(hasRespOfficeFilter);

            if (!(await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.Reviewer)).Succeeded)
            {
                viewModel.AddPatentClearanceSecurityPolicies();
            }

            if ((await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.FullModify)).Succeeded) viewModel.FullModifyPolicy = PatentClearanceAuthorizationPolicy.FullModify;

            await viewModel.ApplyDetailPagePermission(User, _authService);

            //check default image permission
            //var userAccountSettings = await _userSettingManager.GetUserSetting<UserAccountSettings>(User.GetUserIdentifier());
            //if (viewModel.Detail.DefaultImage != null && !viewModel.Detail.DefaultImage.IsPublic && userAccountSettings.RestrictPrivateDocuments)
            //    viewModel.Detail.DefaultImage = null;

            //viewModel.CanGenerateLetter = (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.CanAccessLetters)).Succeeded;                         

            this.AddDefaultNavigationUrls(viewModel);

            viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
            viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
            //viewModel.LetterScreenUrl = $"{viewModel.LetterScreenUrl}/{id}";
            viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{id}";
            viewModel.Container = _dataContainer;

            //viewModel.CanCopyRecord = false;
            viewModel.CanPrintRecord = true;
            viewModel.PageActions = await GetMorePageActions(viewModel);

            //search screen and delete confirmation urls
            viewModel.SearchScreenUrl = Url.Action("Index");
            viewModel.DeleteConfirmationUrl = Url.DeleteConfirmWithCodeLink();

            var setting = await _settings.GetSetting();

            viewModel.Detail.PacQuestionTabList = await _clearanceViewModelService.GetQuestionTabList(id);

            viewModel.Detail.StatusStepperList = await GetStatusStepper(id);

            return viewModel;
        }

        private async Task<List<DetailPageAction>> GetMorePageActions(DetailPageViewModel<PacClearanceDetailViewModel> pagePermission)
        {
            var pageActions = new List<DetailPageAction>();
            bool canSubmitRecord = await _clearanceService.CanSubmitClearance(pagePermission.Detail.PacId);
            if (canSubmitRecord && ((await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.FullModify)).Succeeded || (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.Reviewer)).Succeeded))
                pageActions.Add(new DetailPageAction
                {
                    Url = Url.Action("Submit", "Clearance", new { area = "PatClearance" }),
                    Label = _localizer[$"Submit Clearance"],
                    IconClass = "fa-check",
                    ControlId = "submitClearance"
                });

            //Copy to Disclosure            
            if (User.IsInSystem(SystemType.DMS) && (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.CanAddDisclosure)).Succeeded && await _auxService.QueryableList.AnyAsync(d => d.ClearanceStatus == pagePermission.Detail.ClearanceStatus && d.CanCopyToDisclosure))
            {
                pageActions.Add(new DetailPageAction
                {
                    Url = Url.Action("CopyToDisclosure", "Clearance", new { area = "PatClearance", id = pagePermission.Detail.PacId }),
                    Label = _localizer[$"Copy to Invention Disclosure"],
                    IconClass = "fa-sync-alt",
                    ControlId = "copyToDisclosureClearance"
                });
            }

            return pageActions;
        }

        private async Task<DetailPageViewModel<PacClearanceDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PacClearanceDetailViewModel>();

            viewModel.Detail = await _clearanceViewModelService.CreateViewModelForDetailScreen(0);
            viewModel.Detail.CaseNumber = "{auto}";            
            viewModel.Detail.UserId = User.GetUserIdentifier();

            viewModel.AddPACClearanceSecurityPolicies();

            if (!User.HasEntityFilter())
            {
                viewModel.AddPatentClearanceSecurityPolicies();
            }

            if ((await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.FullModify)).Succeeded) viewModel.FullModifyPolicy = PatentClearanceAuthorizationPolicy.FullModify;

            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            viewModel.Detail.PacQuestionTabList = await _clearanceViewModelService.GetQuestionTabList(0);

            return viewModel;
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id, string caseNumber)
        {

            if (id > 0)
            {
                var clearance = await _clearanceService.GetByIdAsync(id);
                if (clearance == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = clearance.PacId, singleRecord = true, fromSearch = true });
            }
            else if (!string.IsNullOrEmpty(caseNumber))
            {
                var clearance = await _clearanceService.QueryableList.FirstOrDefaultAsync(ca => ca.CaseNumber == caseNumber);
                if (clearance != null)
                    return RedirectToAction(nameof(Detail), new { id = clearance.PacId, singleRecord = true, fromSearch = true });
            }

            if ((await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.FullModify)).Succeeded)
                return RedirectToAction(nameof(Add), new { fromSearch = true });
            else
                return new RecordDoesNotExistResult();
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

            //Only getting questions where it's still active
            var oldQuestionList = await _clearanceViewModelService.GetQuestionTabList(id);

            var viewModel = await _clearanceService.QueryableList.Where(t => t.PacId == id)
                            .Select(c => new PacClearanceCopyViewModel
                            {
                                CopyPacId = id,
                                CaseNumber = "{auto}",
                                CopyCaseInfo = true, 
                                CopyImages = true,
                                CopyKeywords = true,
                                PacQuestionCopyList = oldQuestionList
                            }).FirstOrDefaultAsync();

            return PartialView("_CopyClearance", viewModel);
        }

        [HttpGet()]
        public async Task<IActionResult> GetCopySettings(int copyPacId)
        {
            var list = await _clearanceService.PacClearanceCopySettings.OrderBy(s => s.FieldDesc).ToListAsync();
            //var newFields = new List<InventionCopySetting>();
            //var deleteFields = new List<InventionCopySetting>();           

            //if (newFields.Count > 0 || deleteFields.Count > 0)
            //{
            //    await _clearanceService.RefreshCopySetting(newFields, deleteFields);
            //    list = await _clearanceService.InventionCopySettings.OrderBy(s => s.FieldDesc).ToListAsync();
            //}
            return PartialView("_CopySettings", list);
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopySetting(PacClearanceCopySetting setting)
        {
            if (ModelState.IsValid)
            {
                await _clearanceService.UpdateCopySetting(setting);
                return Ok();
            }
            return BadRequest();
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EditCopied([FromBody] PacClearanceCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");
        }

        private async Task ExtractCopyParams(DetailPageViewModel<PacClearanceDetailViewModel> page)
        {
            var settings = await _settings.GetSetting();
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<PacClearanceCopyViewModel>(copyOptionsString);

            var source = await _clearanceViewModelService.CreateViewModelForDetailScreen(copyOptions.CopyPacId);
            var copySettings = await _clearanceService.PacClearanceCopySettings.Where(s => s.Copy).ToListAsync();

            if (copyOptions.CopyCaseInfo)
            {
                //page.Detail = new PacClearanceDetailViewModel();
                page.Detail.PacId = 0;
                page.Detail.CaseNumber = "{auto}";
                page.Detail.ClearanceTitle = source.ClearanceTitle;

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
        #endregion

        #region Copy to Disclosure
        public IActionResult CopyToDisclosure()
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            throw new NotImplementedException();
        }

        [HttpGet()]
        public async Task<IActionResult> CopyToDisclosure(int id)
        {
            var settings = await _settings.GetSetting();

            //Only getting questions where it's still active
            var oldQuestionList = await _clearanceViewModelService.GetQuestionTabList(id);

            var clearance = await _clearanceService.GetByIdAsync(id);

            var viewModel = await _clearanceService.QueryableList.Where(t => t.PacId == id)
                            .Select(c => new PacClearanceCopyDisclosureViewModel
                            {
                                CopyPacId = id,                                
                                CopyCaseInfo = true,          
                                CopyKeywords = true,
                                PacQuestionCopyList = oldQuestionList
                            }).FirstOrDefaultAsync();

            return PartialView("_CopyDisclosure", viewModel);
        }

        [HttpGet()]
        public async Task<IActionResult> GetCopyDisclosureSettings(int copyPacId)
        {
            var list = await _clearanceService.PacClearanceCopyDisclosureSettings.OrderBy(s => s.FieldDesc).ToListAsync();
            //var newFields = new List<InventionCopySetting>();
            //var deleteFields = new List<InventionCopySetting>();           

            //if (newFields.Count > 0 || deleteFields.Count > 0)
            //{
            //    await _clearanceService.RefreshCopySetting(newFields, deleteFields);
            //    list = await _clearanceService.InventionCopySettings.OrderBy(s => s.FieldDesc).ToListAsync();
            //}
            return PartialView("_CopyDisclosureSettings", list);
        }

        [HttpPost()]
        public async Task<IActionResult> UpdateCopyDisclosureSetting(PacClearanceCopyDisclosureSetting setting)
        {
            if (ModelState.IsValid)
            {
                await _clearanceService.UpdateCopyDisclosureSetting(setting);
                return Ok();
            }
            return BadRequest();
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditCopiedDisclosure([FromBody] PacClearanceCopyDisclosureViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
                        
            var clearance = await _clearanceService.GetByIdAsync(copy.CopyPacId);
            if (clearance == null)
                return BadRequest();
            
            DateTime? dateCreated = DateTime.Now;
            var copyDisclosure = new Disclosure()
            {
                DMSId = 0,
                DisclosureNumber = "{auto}",
                DisclosureStatus = "Draft",
                DisclosureDate = dateCreated,
                DisclosureTitle = clearance.ClearanceTitle,
                Remarks = string.Format(_localizer["Record created from the Patent Clearance on {0} by {1}"], dateCreated.FormatToDisplay(), User.GetUserName()),
                CreatedBy = _localizer["Clearance"],
                UpdatedBy = _localizer["Clearance"],
                DateCreated = dateCreated,
                LastUpdate = dateCreated,
                PacId = clearance.PacId
            };

            var copyDisclosureSettings = await _clearanceService.PacClearanceCopyDisclosureSettings.Where(s => s.Copy).ToListAsync();

            foreach (var item in copyDisclosureSettings)
            {
                var value = clearance.GetType().GetProperty(item.FieldName).GetValue(clearance, null);
                copyDisclosure.GetType().GetProperty(item.FieldName).SetValue(copyDisclosure, value);
            }               

            await _disclosureService.Add(copyDisclosure);

            if (copyDisclosure.DMSId > 0)
            {
                await _clearanceService.CopyToDisclosure(copy.CopyPacId, copyDisclosure.DMSId, copy.CopyKeywords);

                return Ok(new { success = _localizer["Successfully copied to Invention Disclosure"] });
            }
                        
            return BadRequest();
        }
        #endregion


        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Submit(int id, string tStamp)
        {
            if (ModelState.IsValid)
            {
                //Check if there are any required before submitting
                await _clearanceService.CheckRequiredOnSubmission(id);

                var clearance = new PacClearance { PacId = id, tStamp = System.Convert.FromBase64String(tStamp) };
                UpdateEntityStamps(clearance, clearance.PacId);
                await _clearanceService.Submit(clearance);

                var settings = await _settings.GetSetting();
                //if (settings.IsAutoGenReviewAction)
                //{
                //    await GenReviewAction(id, settings.ReviewActionDueDate);
                //}

                // check if need to send email, and if it is auto-email
                //bool sendEmail = await _clearanceService.QueryableList.Where(t => t.PacId == id).Select(t => t.DMSDisclosureStatus.IsSendEmail).FirstOrDefaultAsync();
                //bool sendEmail = await _disclosureService.IsSendEmailOnSubmission(disclosure.DisclosureStatus);
                var success = _localizer["Clearance Search has been submitted successfully."].ToString();
                //return Ok(new { success = success, sendEmail = sendEmail, isAutoEmail = await IsSubmitAutoEmailOn() });
                return Ok(new { success = success, sendEmail = true, isAutoEmail = false });
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        public async Task<IActionResult> EmailSubmit(int pacId)
        {
            var clearance = await _clearanceService.GetByIdAsync(pacId);

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.PatClearance,
                ScreenCode = "Pac-QEmail-Submit",
                ParentScreenName = ScreenName.PatClearance,
                ParentKey = "PacId",
                ParentId = pacId,
                ParentTable = "PAC",
                IncludeImages = true,
                SendImmediately = true,
                LogParentKey = "PacId",
                LogParentId = pacId,
                RoleLink = $"PAC,{pacId}",
                SharePointDocLibrary = SharePointDocLibrary.PatClearance,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.PatClearance,
                SharePointRecKey = clearance.CaseNumber
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new {
            //    area = "Shared", systemType = "E", screenCode = "Pac-QEmail-Submit", parentScreenName = ScreenName.PatClearance,
            //    parentKey = "PacId", parentId = pacId, parentTable = "PAC", includeImages = true, sendImmediately = true, logParentKey = "PacId", logParentId = pacId, roleLink = $"PAC,{pacId}"
            //});
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CheckWorkflow(int pacId, string triggerType)
        {
            if (ModelState.IsValid)
            {
                var settings = await _settings.GetSetting();
                if (!settings.IsWorkflowOn) return Ok();

                var workFlowActions = await _clearanceService.CheckWorkflowAction(pacId, triggerType);
                var qeSetupIds = new List<(int qeSetupId, bool canPreview)>();
                if (workFlowActions.Count > 0)
                {
                    foreach (var act in workFlowActions)
                    {
                        if (act.ActionTypeId == (int)WorkflowActionType.SendEmail)
                        {
                            qeSetupIds.Add((act.ActionValueId, act.Preview));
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

        public async Task<IActionResult> SendAutoEmail(int pacId, int qeSetupId, bool sendImmediately)
        {
            var clearance = await _clearanceService.GetByIdAsync(pacId);
            var qeParam = new QuickEmailScreenParameterViewModel
            {
                QESetupId = qeSetupId,
                SystemType = SystemTypeCode.PatClearance,
                ScreenCode = "Pac-QEmail",
                ParentScreenName = ScreenName.PatClearance,
                ParentKey = "PacId",
                ParentId = pacId,
                ParentTable = "PAC",
                IncludeImages = true,
                RoleLink = $"PAC,{pacId}",
                SharePointDocLibrary = SharePointDocLibrary.PatClearance,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.PatClearance,
                SharePointRecKey = clearance.CaseNumber,
                SendImmediately = sendImmediately
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });

            //return RedirectToAction("SendQuickEmail", "QuickEmail", new {
            //    area = "Shared", qeSetupId = qeSetupId, systemType = "E", parentKey = "PacId", parentId = pacId,
            //    parentTable = "PAC", screenName = "PatClearance", roleLink = $"PAC,{pacId}", sendImmediately = sendImmediately
            //});
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CheckStatusHistoryRemark(int pacId)
        {
            if (ModelState.IsValid)
            {
                var logId = await _clearanceService.CheckStatusHistoryRemark(pacId);

                //var settings = await _settings.GetSetting();

                var success = _localizer[""].ToString();
                return Ok(new { success = success, logId = logId });
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpGet()]
        public IActionResult StatusRemark(int pacId, int logId)
        {
            var viewModel = new PacClearanceStatusRemarkViewModel()
            {
                PacId = pacId,
                LogId = logId
            };
            return PartialView("_InputStatusRemark", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveStatusRemark(PacClearanceStatusRemarkViewModel remark)
        {
            await _clearanceService.UpdateStatusRemark(remark.PacId, remark.LogId, remark.Remarks);
            return Json(remark.PacId);
        }       

        #region Status Timeline/History
        public async Task<IActionResult> StatusHistoryGridRead([DataSourceRequest] DataSourceRequest request, int pacId)
        {
            var result = await _clearanceService.GetStatusHistory(pacId).Where(t => t.OldStatus != "").ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        private async Task<List<StepperStatusViewModel>> GetStatusStepper(int pacId)
        {
            //Get defined workflow order
            var statuses = await _auxService.QueryableList.Where(s => s.WorkflowOrder != null)
                                            .OrderBy(s => s.WorkflowOrder).ThenBy(s => s.ClearanceStatus)
                                            .Select(s => new StepperStatusViewModel
                                            {
                                                Label = s.ClearanceStatus,
                                                Icon = "",
                                                Enabled = false,
                                                Selected = false,
                                                GroupName = s.GroupName,
                                                WorkflowOrder = s.WorkflowOrder
                                            })
                                            .ToListAsync();
            //Get status history log
            var statusLog = await _clearanceService.GetStatusHistory(pacId).OrderBy(s => s.DateChanged).ToListAsync();

            //Set last status as selected step in stepper
            var lastStatus = statusLog.OrderByDescending(s => s.DateChanged).Select(s => s.NewStatus).FirstOrDefault();
            var selectedStatus = statuses.FirstOrDefault(s => s.Label == lastStatus);
            if (selectedStatus != null) selectedStatus.Selected = true;


            //Get date changed           
            foreach (var status in statusLog)
            {
                var temp = statuses.FirstOrDefault(s => s.Label == status.NewStatus);
                if (temp != null) temp.DateChanged = status.DateChanged;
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
        #endregion
    }
}
