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
using R10.Core.Entities.Clearance;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Clearance.ViewModels;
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
using R10.Core.Entities.Shared;
using R10.Core.Entities.Patent;
using R10.Web.Services.SharePoint;
using R10.Web.Services;
using R10.Core.DTOs;
using R10.Web.Areas.Shared.ViewModels.SharePoint;

namespace R10.Web.Areas.Clearance.Controllers
{
    [Area("SearchRequest"), Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
    public class TmcClearanceController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly ITmcClearanceViewModelService _clearanceViewModelService;
        private readonly ITmcClearanceService _clearanceService;
        private readonly IParentEntityService<TmkCountry, TmkAreaCountry> _tmkCountryService;
        private readonly IStringLocalizer<TrademarkResource> _localizer;
        private readonly ISystemSettings<TmcSetting> _settings;
        private readonly ICPiUserSettingManager _userSettingManager;
        private readonly IReportService _reportService;
        private readonly IStringLocalizer<TmcClearanceSearchResultViewModel> _searchResultLocalizer;
        private readonly ExportHelper _exportHelper;
        private readonly IEntityService<TmcClearanceStatus> _auxService;
        private readonly IOuickEmailViewModelService _quickEmailviewModelService;
        private IOptions<RequestLocalizationOptions> _locOptions;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly ISharePointViewModelService _sharePointViewModelService;

        private readonly string _dataContainer = "tmcClearanceDetail";

        private IQueryable<TmcClearance> TmcClearances => _clearanceService.QueryableList;

        public TmcClearanceController(
                IAuthorizationService authService,
                ITmcClearanceViewModelService clearanceViewModelService,
                ITmcClearanceService clearanceService,
                IParentEntityService<TmkCountry, TmkAreaCountry> tmkCountryService,
                IStringLocalizer<TrademarkResource> localizer,
                ISystemSettings<TmcSetting> settings,
                IReportService reportService,
                ICPiUserSettingManager userSettingManager,
                IStringLocalizer<TmcClearanceSearchResultViewModel> searchResultLocalizer,
                ExportHelper exportHelper,
                IOuickEmailViewModelService quickEmailviewModelService,
                IOptions<RequestLocalizationOptions> locOptions,
                IEntityService<TmcClearanceStatus> auxService, ISharePointService sharePointService, 
                IOptions<GraphSettings> graphSettings, ISharePointViewModelService sharePointViewModelService
            )
        {
            _authService = authService;
            _settings = settings;
            _clearanceViewModelService = clearanceViewModelService;
            _clearanceService = clearanceService;
            _tmkCountryService = tmkCountryService;
            _localizer = localizer;
            _reportService = reportService;
            _userSettingManager = userSettingManager;
            _searchResultLocalizer = searchResultLocalizer;
            _exportHelper = exportHelper;

            _quickEmailviewModelService = quickEmailviewModelService;
            _locOptions = locOptions;

            _auxService = auxService;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
            _sharePointViewModelService = sharePointViewModelService;
        }

        public async Task<IActionResult> Index()
        {
            var canAddRecord = (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.CanAddClearance)).Succeeded;

            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "tmcClearanceSearch",
                Title = _localizer["Search Request Search"].ToString(),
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
            var canAddRecord = (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.CanAddClearance)).Succeeded;

            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "tmcClearanceSearchResults",
                Title = _localizer["Search Request Results"].ToString(),
                CanAddRecord = canAddRecord,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var clearances = _clearanceViewModelService.AddCriteria(mainSearchFilters, TmcClearances);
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

            var clearances = _clearanceViewModelService.AddCriteria(mainSearchFilters, TmcClearances);
            var data = clearances.ProjectTo<TmcClearanceSearchResultViewModel>().ToList();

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
                Title = _localizer["Search Request Detail"].ToString(),
                RecordId = detail.TmcId,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail
                //BeforeSubmit = "TmcTrademarkPage.calculateRenewal"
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
            ViewBag.DownloadName = "Search Request Print Screen";
            ViewBag.Questionnaire = await _clearanceViewModelService.GetQuestionTabList(0);
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] SRSearchRequestPrintViewModel tmcClearancePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(tmcClearancePrintModel, ReportType.SRSearchRequestPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        //[Authorize(Policy = ClearanceAuthorizationPolicy.FullModify)]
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
                Title = _localizer["New Search Request"].ToString(),
                RecordId = detail.TmcId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
                //BeforeSubmit = "TmcTrademarkPage.calculateRenewal"
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        public async Task<IActionResult> Email(int id)
        {
            var clearance = await _clearanceService.GetByIdAsync(id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.SearchRequest);
            //var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, ClearanceAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, ClearanceAuthorizationPolicy.LimitedRead)).Succeeded);
            var canEmail = User.IsAdmin() || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.FullModify)).Succeeded || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.CanAccessSystem)).Succeeded;

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Clearance,
                ScreenCode = "Tmc-QEmail",
                ParentScreenName = ScreenName.TmcClearance,
                ParentKey = "TmcId",
                ParentId = id,
                ParentTable = "TMC",
                IncludeImages = true,
                RoleLink = $"TMC,{id}",
                SharePointDocLibrary = SharePointDocLibrary.TmkRequest,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.TmkRequest,
                SharePointRecKey = clearance.CaseNumber
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "C", screenCode = "Tmc-QEmail", parentScreenName = ScreenName.TmcClearance, parentKey = "TmcId", parentId = id, parentTable = "TMC", includeImages = true, roleLink = $"TMC,{id}" });
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var canDelete = (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.CanDelete)).Succeeded;

            if (!canDelete) throw new NoRecordPermissionException();

            var clearance = new TmcClearance { TmcId = id, tStamp = System.Convert.FromBase64String(tStamp) };
            await _clearanceService.Delete(clearance);
            return Ok();

        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] TmcClearance viewModel)
        {
            if (ModelState.IsValid)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.SearchRequest);
                var settings = await _settings.GetSetting();

                var canModify = hasRespOfficeFilter || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.CanAddClearance)).Succeeded;
                if (!canModify) throw new NoRecordPermissionException();

                if (viewModel.CaseNumber == "{auto}") viewModel.CaseNumber = await _clearanceService.BuildCaseNumber(viewModel.CaseNumber);
                //var clearance = _clearanceViewModelService.ConvertViewModelToTmcClearance(viewModel);
                UpdateEntityStamps(viewModel, viewModel.TmcId);

                if (viewModel.TmcId > 0)
                {
                    var oldClearance = new TmcClearance();
                    if (settings.IsSharePointIntegrationOn)
                        oldClearance = await _clearanceService.GetByIdAsync(viewModel.TmcId);
                    
                    await _clearanceService.Update(viewModel);

                    if (settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User) && oldClearance.CaseNumber.ToLower() != viewModel.CaseNumber.ToLower())
                    {
                        await _sharePointViewModelService.RenameRecordKey(SharePointDocLibrary.TmkRequest, SharePointDocLibraryFolder.TmkRequest, oldClearance.CaseNumber, viewModel.CaseNumber);
                    }
                }
                else
                {
                    await _clearanceService.Add(viewModel);
                    if (!string.IsNullOrEmpty(viewModel.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<TmcClearanceCopyViewModel>(viewModel.CopyOptions);
                        var userName = User.GetUserName();
                        await _clearanceService.CopyClearance(copyOptions.CopyTmcId, viewModel.TmcId, userName,
                            copyOptions.CopyCaseInfo, copyOptions.CopyCountries, copyOptions.CopyRequestedTerm,
                            copyOptions.CopyKeywords, copyOptions.CopyImages, copyOptions.CopiedQuestions);

                        if (copyOptions.CopyImages && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                        {
                            var sourceClearance = await _clearanceService.GetByIdAsync(copyOptions.CopyTmcId);
                            var graphClient = _sharePointService.GetGraphClient();

                            var sourceList = new List<SharePointGraphDriveItemViewModel>();

                            //make sure that source is in the doc tables
                            if (settings.IsSharePointIntegrationByMetadataOn)
                            {
                                sourceList = await graphClient.GetSiteDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.TmkRequest, SharePointDocLibraryFolder.TmkRequest, sourceClearance.CaseNumber);
                            }
                            else
                            {
                                sourceList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.TmkRequest, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.TmkRequest, sourceClearance.CaseNumber));
                            }
                            if (sourceList.Any()) {
                                var sourceSyncs = new List<SharePointSyncDTO>();
                                foreach (var item in sourceList)
                                {
                                    var sync = new SharePointSyncDTO
                                    {
                                        Id = item.DriveItem.Id,
                                        Name = item.DriveItem.Name,
                                        ParentId = copyOptions.CopyTmcId.ToString(),
                                        DocLibrary = SharePointDocLibrary.TmkRequest,
                                        DocLibraryFolder = SharePointDocLibraryFolder.TmkRequest,
                                        IsImage = item.DriveItem.Image != null,
                                        Author = item.DriveItem.CreatedBy.User.AdditionalData["email"].ToString()
                                    };
                                    _sharePointViewModelService.GetListItemValues(sync, item.DriveItem.ListItem);
                                    sourceSyncs.Add(sync);
                                }
                                await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetUserName(), sourceSyncs);

                                if (settings.IsSharePointIntegrationByMetadataOn)
                                {
                                    var docs = await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.TmkRequest, SharePointDocLibraryFolder.TmkRequest, sourceClearance.CaseNumber, viewModel.CaseNumber);
                                    if (docs.Any())
                                    {
                                        docs.Each(d => { d.DataKey = DataKey.Clearance; d.ParentId = copyOptions.CopyTmcId; d.RecordId = viewModel.TmcId; });
                                        await _sharePointViewModelService.SyncToDocumentTablesCopy(User.GetEmail(), docs);
                                    };
                                }
                                else
                                {
                                    await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.TmkRequest, SharePointDocLibraryFolder.TmkRequest, sourceClearance.CaseNumber, viewModel.CaseNumber);
                                    var dtnList = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.TmkRequest, SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.TmkRequest, viewModel.CaseNumber));
                                    var dtnSyncs = new List<SharePointSyncDTO>();
                                    foreach (var item in dtnList)
                                    {
                                        var sync = new SharePointSyncDTO
                                        {
                                            Id = item.DriveItem.Id,
                                            Name = item.DriveItem.Name,
                                            ParentId = viewModel.TmcId.ToString(),
                                            DocLibrary = SharePointDocLibrary.TmkRequest,
                                            DocLibraryFolder = SharePointDocLibraryFolder.TmkRequest,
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

                return Json(viewModel.TmcId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] TmcClearanceDetailViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                var tmcClearance = await _clearanceService.GetByIdAsync(viewModel.TmcId);
                if (tmcClearance != null)
                {
                    //var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
                    var canModifyRemarks = (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.RemarksOnlyModify)).Succeeded;
                    if (!canModifyRemarks) throw new NoRecordPermissionException();

                    tmcClearance.Remarks = viewModel.Remarks;
                    tmcClearance.tStamp = viewModel.tStamp;
                    UpdateEntityStamps(tmcClearance, tmcClearance.TmcId);

                    await _clearanceService.Update(tmcClearance);
                    return Json(tmcClearance.TmcId);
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
                .Select(i => new CaseNumberLookupViewModel { Id = i.TmcId, CaseNumber = i.CaseNumber }).FirstOrDefaultAsync();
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

        private async Task<DetailPageViewModel<TmcClearanceDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<TmcClearanceDetailViewModel>();
            if (User.HasRespOfficeFilter(SystemType.SearchRequest) || User.HasEntityFilter())
            {
                if (!TmcClearances.Any(t => t.TmcId == id))
                {
                    return viewModel;
                }
            }

            viewModel.Detail = await _clearanceViewModelService.CreateViewModelForDetailScreen(id);
            if (viewModel.Detail == null) return viewModel;

            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.SearchRequest);
            viewModel.AddTMCClearanceSecurityPolicies(hasRespOfficeFilter);

            if (!(await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.Reviewer)).Succeeded)
            {
                viewModel.AddClearanceSecurityPolicies();
            }

            if ((await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.FullModify)).Succeeded) viewModel.FullModifyPolicy = SearchRequestAuthorizationPolicy.FullModify;

            await viewModel.ApplyDetailPagePermission(User, _authService);

            //check default image permission
            //var userAccountSettings = await _userSettingManager.GetUserSetting<UserAccountSettings>(User.GetUserIdentifier());
            //if (viewModel.Detail.DefaultImage != null && !viewModel.Detail.DefaultImage.IsPublic && userAccountSettings.RestrictPrivateDocuments)
            //    viewModel.Detail.DefaultImage = null;

            //viewModel.CanGenerateLetter = (await _authService.AuthorizeAsync(User, ClearanceAuthorizationPolicy.CanAccessLetters)).Succeeded;                         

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

            viewModel.Detail.TmcQuestionTabList = await _clearanceViewModelService.GetQuestionTabList(id);

            viewModel.Detail.StatusStepperList = await GetStatusStepper(id);

            return viewModel;
        }

        private async Task<List<DetailPageAction>> GetMorePageActions(DetailPageViewModel<TmcClearanceDetailViewModel> pagePermission)
        {
            var pageActions = new List<DetailPageAction>();
            bool canSubmitRecord = await _clearanceService.CanSubmitClearance(pagePermission.Detail.TmcId);
            if (canSubmitRecord && ((await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.FullModify)).Succeeded || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.Reviewer)).Succeeded))
                pageActions.Add(new DetailPageAction
                {
                    Url = Url.Action("Submit", "TmcClearance", new { area = "SearchRequest" }),
                    Label = _localizer[$"Submit Search Request"],
                    IconClass = "fa-check",
                    ControlId = "submitClearance"
                });

            return pageActions;
        }

        private async Task<DetailPageViewModel<TmcClearanceDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<TmcClearanceDetailViewModel>();

            viewModel.Detail = await _clearanceViewModelService.CreateViewModelForDetailScreen(0);
            viewModel.Detail.CaseNumber = "{auto}";
            viewModel.Detail.Requestor = User.GetFullName();
            viewModel.Detail.UserId = User.GetUserIdentifier();

            viewModel.AddTMCClearanceSecurityPolicies();

            if (!User.HasEntityFilter())
            {
                viewModel.AddClearanceSecurityPolicies();
            }

            if ((await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.FullModify)).Succeeded) viewModel.FullModifyPolicy = SearchRequestAuthorizationPolicy.FullModify;

            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            viewModel.Detail.TmcQuestionTabList = await _clearanceViewModelService.GetQuestionTabList(0);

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
                    return RedirectToAction(nameof(Detail), new { id = clearance.TmcId, singleRecord = true, fromSearch = true });
            }
            else if (!string.IsNullOrEmpty(caseNumber))
            {
                var clearance = await _clearanceService.QueryableList.FirstOrDefaultAsync(ca => ca.CaseNumber == caseNumber);
                if (clearance != null)
                    return RedirectToAction(nameof(Detail), new { id = clearance.TmcId, singleRecord = true, fromSearch = true });
            }

            if ((await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.FullModify)).Succeeded)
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

            var viewModel = await _clearanceService.QueryableList.Where(t => t.TmcId == id)
                            .Select(c => new TmcClearanceCopyViewModel
                            {
                                CopyTmcId = id,
                                CaseNumber = "{auto}",
                                CopyCaseInfo = true,                                
                                CopyCountries = true,
                                CopyRequestedTerm = true,
                                CopyKeywords = true,
                                CopyImages = true,
                                TmcQuestionCopyList = oldQuestionList
                            }).FirstOrDefaultAsync();

            return PartialView("_CopyClearance", viewModel);
        }

        [HttpGet()]
        public async Task<IActionResult> GetCopySettings(int copyTmcId)
        {
            var list = await _clearanceService.TmcClearanceCopySettings.OrderBy(s => s.FieldDesc).ToListAsync();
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
        public async Task<IActionResult> UpdateCopySetting(TmcClearanceCopySetting setting)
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
        public IActionResult EditCopied([FromBody] TmcClearanceCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");
        }

        private async Task ExtractCopyParams(DetailPageViewModel<TmcClearanceDetailViewModel> page)
        {
            var settings = await _settings.GetSetting();
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<TmcClearanceCopyViewModel>(copyOptionsString);

            var source = await _clearanceViewModelService.CreateViewModelForDetailScreen(copyOptions.CopyTmcId);
            var copySettings = await _clearanceService.TmcClearanceCopySettings.Where(s => s.Copy).ToListAsync();

            if (copyOptions.CopyCaseInfo)
            {
                //page.Detail = new TmcClearanceDetailViewModel();
                page.Detail.TmcId = 0;
                page.Detail.CaseNumber = "{auto}";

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
            if (copyOptions.CopyRequestedTerm)
            {
                page.Detail.MarkName = source.MarkName;
                page.Detail.ProposedUse = source.ProposedUse;
            }
            if (copyOptions.CopyCountries)
            {
                page.Detail.NAmerica = source.NAmerica;
                page.Detail.CSAmerica = source.CSAmerica;
                page.Detail.Europe = source.Europe;
                page.Detail.MiddleEast = source.MiddleEast;
                page.Detail.Africa = source.Africa;
                page.Detail.Asia = source.Asia;
                page.Detail.Oceana = source.Oceana;
            }
        }
        #endregion

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Submit(int id, string tStamp)
        {
            if (ModelState.IsValid)
            {
                //Check if there are any required before submitting
                await _clearanceService.CheckRequiredOnSubmission(id);

                var clearance = new TmcClearance { TmcId = id, tStamp = System.Convert.FromBase64String(tStamp) };
                UpdateEntityStamps(clearance, clearance.TmcId);
                await _clearanceService.Submit(clearance);

                var settings = await _settings.GetSetting();                
                var success = _localizer["Search Request has been submitted successfully."].ToString();                
                return Ok(new { success = success, sendEmail = true, isAutoEmail = false });
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        public async Task<IActionResult> EmailSubmit(int tmcId)
        {
            //bool canEmail = await _clearanceService.CanEmailSubmission(tmcId);
            //if (!canEmail)
            //{
            //    Guard.Against.NoRecordPermission(canEmail);
            //    return RedirectToAction("Index");
            //}

            //return RedirectToAction("Email", "QuickEmail", new {
            //    area = "Shared", systemType = "T", screenCode = "Tmc-QEmail-Submit", parentScreenName = ScreenName.TmcClearanceSubmit,
            //    parentKey = "TmcId", parentId = tmcId, parentTable = "TM", includeImages = true, sendImmediately = await IsSubmitAutoEmailOn()
            //});

            var clearance = await _clearanceService.GetByIdAsync(tmcId);

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Clearance,
                ScreenCode = "Tmc-QEmail-Submit",
                ParentScreenName = ScreenName.TmcClearance,
                ParentKey = "TmcId",
                ParentId = tmcId,
                ParentTable = "TMC",
                IncludeImages = true,
                SendImmediately = true,
                LogParentKey = "TmcId",
                LogParentId = tmcId,
                RoleLink = $"TMC,{tmcId}",
                SharePointDocLibrary = SharePointDocLibrary.TmkRequest,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.TmkRequest,
                SharePointRecKey = clearance.CaseNumber
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new {
            //    area = "Shared", systemType = "C", screenCode = "Tmc-QEmail-Submit", parentScreenName = ScreenName.TmcClearance,
            //    parentKey = "TmcId", parentId = tmcId, parentTable = "TMC", includeImages = true, sendImmediately = true, logParentKey = "TmcId", logParentId = tmcId, roleLink = $"TMC,{tmcId}"
            //});
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CheckWorkflow(int tmcId, string triggerType)
        {
            if (ModelState.IsValid)
            {
                var settings = await _settings.GetSetting();
                if (!settings.IsWorkflowOn) return Ok();

                var workFlowActions = await _clearanceService.CheckWorkflowAction(tmcId, triggerType);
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

        public async Task<IActionResult> SendAutoEmail(int tmcId, int qeSetupId, bool sendImmediately)
        {
            var clearance = await _clearanceService.GetByIdAsync(tmcId);
            var qeParam = new QuickEmailScreenParameterViewModel
            {
                QESetupId = qeSetupId,
                SystemType = SystemTypeCode.DMS,
                ScreenCode = "Tmc-QEmail",
                ParentScreenName = ScreenName.TmcClearance,
                ParentKey = "TmcId",
                ParentId = tmcId,
                ParentTable = "C",
                IncludeImages = true,
                RoleLink = $"C,{tmcId}",
                SharePointDocLibrary = SharePointDocLibrary.TmkRequest,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.TmkRequest,
                SharePointRecKey = clearance.CaseNumber,
                SendImmediately = sendImmediately
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("SendQuickEmail", "QuickEmail", new {
            //    area = "Shared", qeSetupId = qeSetupId, systemType = "C", parentKey = "TmcId", parentId = tmcId,
            //    parentTable = "TMC", screenName = "Clearance", roleLink = $"TMC,{tmcId}", sendImmediately = sendImmediately
            //});
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CheckStatusHistoryRemark(int tmcId)
        {
            if (ModelState.IsValid)
            {
                var logId = await _clearanceService.CheckStatusHistoryRemark(tmcId);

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
        public IActionResult StatusRemark(int tmcId, int logId)
        {
            var viewModel = new TmcClearanceStatusRemarkViewModel()
            {
                TmcId = tmcId,
                LogId = logId
            };
            return PartialView("_InputStatusRemark", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveStatusRemark(TmcClearanceStatusRemarkViewModel remark)
        {
            await _clearanceService.UpdateStatusRemark(remark.TmcId, remark.LogId, remark.Remarks);
            return Json(remark.TmcId);
        }


        #region Country selection
        [HttpGet()]
        public async Task<IActionResult> SelectCountry(int tmcId, string areaCode, string areaFieldName)
        {
            var viewModel = new TmcClearanceCountryViewModel()
            {
                TmcId = tmcId,
                AreaFieldName = areaFieldName
            };

            viewModel.CountryList = await _tmkCountryService.QueryableList.Where(a => a.TmkCountryAreas.Any(ca => ca.Area.Area == areaCode)).OrderBy(c => c.Country)
                                        .Select(c => new TmcClearanceCountry { Country = c.Country, CountryName = c.CountryName }).ToListAsync();

            //viewModel.CountryRangeList = await GetCountryRanges();

            return PartialView("_SelectCountries", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveCountry(TmcClearanceCountryParameters copy)
        {
            var ctryList = await _tmkCountryService.QueryableList.Where(c => copy.SelectedCountries.Contains("|" + c.Country + "|"))
                            .Select(c => c.CountryName).ToListAsync();

            string message = String.Join(", ", ctryList.ToArray());

            await _clearanceService.UpdateCountryInfo(copy.TmcId, copy.AreaFieldName, message);

            if (message != "") message = _localizer.GetString("Update results:\n") + message;

            return Json(new { Message = message });
        }

        //private async Task<List<TmcClearanceCountryRange>> GetCountryRanges()
        //{
        //    var settings = await _settings.GetSetting();
        //    var rangeSetting = settings.CountryCopyRanges.Split("~|~");                                                       //      A|A|AZZZZ~|~B|B|BZZZZ~|~C|C|CZZZZZ
        //    var countryRanges = new List<TmcClearanceCountryRange>();

        //    foreach (var settingItem in rangeSetting)
        //    {
        //        string[] values = settingItem.Split("|");
        //        if (values.Count() == 3)
        //        {
        //            countryRanges.Add(new TmcClearanceCountryRange { RangeLabel = values[0], CountryStart = values[1], CountryEnd = values[2] });
        //        }
        //    }
        //    return countryRanges;
        //}
        #endregion

        #region Status Timeline/History
        public async Task<IActionResult> StatusHistoryGridRead([DataSourceRequest] DataSourceRequest request, int tmcId)
        {
            var result = await _clearanceService.GetStatusHistory(tmcId).Where(t => t.OldStatus != "").ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        private async Task<List<StepperStatusViewModel>> GetStatusStepper(int tmcId)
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
            var statusLog = await _clearanceService.GetStatusHistory(tmcId).OrderBy(s => s.DateChanged).ToListAsync();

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
