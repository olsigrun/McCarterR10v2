using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using R10.Core.Interfaces;
using Microsoft.EntityFrameworkCore;
using Newtonsoft.Json;
using R10.Core.Interfaces.DMS;
using R10.Core.Entities.DMS;
using R10.Core.Entities;
using R10.Core.Entities.Shared;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessAuxiliary)]
    public class InventorController : BaseController
    {
        private readonly IAuthorizationService _authService;
        //private readonly IEntityService<PatInventor> _inventorService;
        private readonly IPatInventorService _inventorService;
        private readonly IViewModelService<PatInventor> _viewModelService;
        private readonly IEntityService<PatInventorAppAward> _awardService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ICountryLookupViewModelService _countryLookupService;
        private readonly IReportService _reportService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IDMSEntityReviewerService _dmsReviewerService;
        private readonly ISystemSettings<DMSSetting> _dmsSettings;
        private readonly ICPiUserSettingManager _userSettingManager;

        private readonly string _dataContainer = "patInventorDetails";

        public InventorController(IAuthorizationService authService, IPatInventorService inventorService, IViewModelService<PatInventor> viewModelService, IStringLocalizer<SharedResource> localizer, ICountryLookupViewModelService countryLookupService,
            IReportService reportService, IEntityService<PatInventorAppAward> awardService, ISystemSettings<PatSetting> settings,
            IDMSEntityReviewerService dmsReviewerService,
            ISystemSettings<DMSSetting> dmsSettings,
            ICPiUserSettingManager userSettingManager)
        {
            _authService = authService;
            _inventorService = inventorService;
            _viewModelService = viewModelService;
            _localizer = localizer;
            _countryLookupService = countryLookupService;
            _reportService = reportService;
            _awardService = awardService;
            _settings = settings;
            _dmsReviewerService = dmsReviewerService;
            _dmsSettings = dmsSettings;
            _userSettingManager = userSettingManager;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patInventorSearch",
                Title = _localizer["Inventor Search"].ToString(),
                CanAddRecord = await CanAddRecord()
            };

            var settings = await _settings.GetSetting();
            if (settings.IsShowCustomFieldOn)
            {
                ViewBag.SysCustomFieldSettings = await _inventorService.GetCustomFields();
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
                Page = PageType.SearchResults,
                PageId = "patInventorSearchResults",
                Title = _localizer["Inventor Search Results"].ToString(),
                CanAddRecord = await CanAddRecord()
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
                var patInventors = this.Inventors;

                var hasUserAccount = mainSearchFilters.FirstOrDefault(f => f.Property == "HasUserAccount");
                if (hasUserAccount != null)
                {
                    patInventors = patInventors.Where(i => i.EntityFilters.Any(ef => ef.EntityId == i.InventorID && ef.CPiUser.UserType == CPiUserType.Inventor));
                    mainSearchFilters.Remove(hasUserAccount);
                }

                var isDMSReviewer = mainSearchFilters.FirstOrDefault(f => f.Property == "IsDMSReviewer");
                if (isDMSReviewer != null)
                {
                    patInventors = patInventors.Where(i => i.EntityFilters.Any(ef => ef.EntityId == i.InventorID && ef.CPiUser.UserType == CPiUserType.Inventor && ef.CPiUser.CPiUserSystemRoles.Any(usr => usr.CPiSystem.IsEnabled && usr.SystemId == SystemType.DMS && usr.RoleId == "Reviewer")));
                    mainSearchFilters.Remove(isDMSReviewer);
                }

                var isPatentUser = mainSearchFilters.FirstOrDefault(f => f.Property == "IsPatentUser");
                if (isPatentUser != null)
                {
                    patInventors = patInventors.Where(i => i.EntityFilters.Any(ef => ef.EntityId == i.InventorID && ef.CPiUser.UserType == CPiUserType.Inventor && ef.CPiUser.CPiUserSystemRoles.Any(usr => usr.CPiSystem.IsEnabled && usr.SystemId == SystemType.Patent)));
                    mainSearchFilters.Remove(isPatentUser);
                }

                var isPatClearanceUser = mainSearchFilters.FirstOrDefault(f => f.Property == "IsPatClearanceUser");
                if (isPatClearanceUser != null)
                {
                    patInventors = patInventors.Where(i => i.EntityFilters.Any(ef => ef.EntityId == i.InventorID && ef.CPiUser.UserType == CPiUserType.Inventor && ef.CPiUser.CPiUserSystemRoles.Any(usr => usr.CPiSystem.IsEnabled && usr.SystemId == SystemType.PatClearance)));
                    mainSearchFilters.Remove(isPatClearanceUser);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("InventorAward.")) != null)
                {
                    var country = mainSearchFilters.FirstOrDefault(f => f.Property == "InventorAward.Country");
                    var countries = new List<string>();
                    if (country != null)
                    {
                        countries = country.GetValueList();
                        if (countries.Count == 0) countries.Add(country.Value);
                    }

                    var awardType = mainSearchFilters.FirstOrDefault(f => f.Property == "InventorAward.AwardType");
                    var awardDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "InventorAward.AwardDateFrom");
                    var awardDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "InventorAward.AwardDateTo");
                    var paymentDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "InventorAward.PaymentDateFrom");
                    var paymentDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "InventorAward.PaymentDateTo");
                    patInventors = patInventors.Where(i => i.InventorAppAwards.Any(a => (country == null || countries.Contains(a.PatCountryApplication.Country)) &&
                                                                                        (awardType == null || EF.Functions.Like(a.AwardType, awardType.Value)) &&
                                                                                        (awardDateFrom == null || a.AwardDate >= Convert.ToDateTime(awardDateFrom.Value)) &&
                                                                                        (awardDateTo == null || a.AwardDate <= Convert.ToDateTime(awardDateTo.Value)) &&
                                                                                        (paymentDateFrom == null || a.PaymentDate >= Convert.ToDateTime(paymentDateFrom.Value)) &&
                                                                                        (paymentDateTo == null || a.PaymentDate <= Convert.ToDateTime(paymentDateTo.Value))
                                                      ));
                    mainSearchFilters.Remove(country);
                    mainSearchFilters.Remove(awardType);
                    mainSearchFilters.Remove(awardDateFrom);
                    mainSearchFilters.Remove(awardDateTo);
                    mainSearchFilters.Remove(paymentDateFrom);
                    mainSearchFilters.Remove(paymentDateTo);
                }

                patInventors = _viewModelService.AddCriteria(patInventors, mainSearchFilters);
                //var result = await _viewModelService.CreateViewModelForGrid<PatInventorSearchResultViewModel>(request, patInventors, "Inventor", "InventorID");
                var result = await CreateViewModelForGrid(request, patInventors);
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
        public IActionResult DetailLink(int? id)
        {
            if (id > 0)
            {
                return RedirectToAction(nameof(Detail), new { id = id, singleRecord = true, fromSearch = true });
            }
            else
            {
                return RedirectToAction(nameof(Add), new { fromSearch = true });
            }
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
                Title = _localizer["Inventor Detail"].ToString(),
                RecordId = detail.InventorID,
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
            ViewBag.DownloadName = "Inventor Print Screen";
            ViewBag.IsAwardOn = (await _settings.GetSetting()).IsInventorAwardOn;
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PatInventorPrintViewModel patInventorPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patInventorPrintModel, ReportType.PatInventorPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> Add(bool fromSearch = false)
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");


            //do not allow add if user entity filter type is inventor
            //user won't be able to access new record
            Guard.Against.UnAuthorizedAccess(await CanAddRecord());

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
                PageId = page.Container,
                Title = _localizer["New Inventor"].ToString(),
                RecordId = detail.InventorID,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            await _inventorService.Delete(new PatInventor { InventorID = id, tStamp = Convert.FromBase64String(tStamp) });
            return Ok();
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatInventor inventor)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(inventor, inventor.InventorID);

                if (inventor.InventorID > 0)
                    await _inventorService.Update(inventor);
                else
                    await _inventorService.Add(inventor);

                var dmsSettings = await _dmsSettings.GetSetting();
                if (dmsSettings.IsDefaultReviewerOn)
                {
                    await _dmsReviewerService.UpdateDefaultReviewer(CPiEntityType.Inventor, inventor.InventorID, User.GetUserName(), inventor.IsReviewer);
                }

                return Json(inventor.InventorID);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryRemarksOnly)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] PatInventor inventor)
        {
            UpdateEntityStamps(inventor, inventor.InventorID);
            await _inventorService.UpdateRemarks(inventor);
            return Json(inventor.InventorID);
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var inventor = await _inventorService.GetByIdAsync(id);
            if (inventor == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = inventor.CreatedBy, dateCreated = inventor.DateCreated, updatedBy = inventor.UpdatedBy, lastUpdate = inventor.LastUpdate, tStamp = inventor.tStamp });
        }

        [HttpGet()]
        public async Task<IActionResult> Copy(int id)
        {
            var viewModel = await _inventorService.QueryableList.Where(i => i.InventorID==id)
                            .Select(c => new InventorCopyViewModel
                            {
                                InventorId = id,
                                //LastName = c.LastName,
                                //FirstName = c.FirstName,
                                CopyInventorInfo = true,
                                CopyAddress = true,
                                CopyPOBox = true,
                                CopyRemarks = true
                            }).FirstOrDefaultAsync();

            return PartialView("_Copy", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EditCopied([FromBody] InventorCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");
        }

        private async Task ExtractCopyParams(DetailPageViewModel<PatInventorDetailViewModel> page)
        {
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<InventorCopyViewModel>(copyOptionsString);
            if (copyOptions != null)
            {

                var source = await _inventorService.QueryableList.Where(a => a.InventorID == copyOptions.InventorId).ProjectTo<PatInventorDetailViewModel>().FirstOrDefaultAsync();
                page.Detail = source;

                page.Detail.InventorID = 0;
                page.Detail.LastName = copyOptions.LastName;
                page.Detail.FirstName = copyOptions.FirstName;
                page.Detail.MiddleInitial = copyOptions.MiddleName;
                page.Detail.Remarks = copyOptions.CopyRemarks ? source.Remarks : "";

                if (!copyOptions.CopyInventorInfo)
                {
                    page.Detail.Greeting = "";
                    page.Detail.Language = "";
                    page.Detail.Citizenship = "";
                    page.Detail.PhoneNumber = "";
                    page.Detail.FaxNumber = "";
                    page.Detail.MobileNumber = "";
                    page.Detail.EMail = "";
                    page.Detail.WebSite = "";
                }
                if (!copyOptions.CopyAddress)
                {
                    page.Detail.Address1 = "";
                    page.Detail.Address2 = "";
                    page.Detail.Address3 = "";
                    page.Detail.Address4 = "";
                    page.Detail.City = "";
                    page.Detail.State = "";
                    page.Detail.ZipCode = "";
                    page.Detail.Country = "";
                }
                if (!copyOptions.CopyPOBox)
                {
                    page.Detail.POAddress1 = "";
                    page.Detail.POAddress2 = "";
                    page.Detail.POAddress3 = "";
                    page.Detail.POAddress4 = "";
                    page.Detail.POCity = "";
                    page.Detail.POState = "";
                    page.Detail.POZipCode = "";
                    page.Detail.POCountry = "";
                }
            }
        }

        private async Task<DetailPageViewModel<PatInventorDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatInventorDetailViewModel>();
            viewModel.Detail = await Inventors.ProjectTo<PatInventorDetailViewModel>().FirstOrDefaultAsync(a => a.InventorID == id);

            viewModel.Detail.IsReviewer = await _dmsReviewerService.IsDefaultReviewer(CPiEntityType.Inventor, id);

            if (viewModel.Detail != null)
            {
                //readonly if user is restricted to view inventor info
                //hidden fields will be saved as empty if allowed to modify
                var restrictInventorInfo =  await RestrictInventorInfo();

                viewModel.AddPatentAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //do not allow add if user entity filter type is inventor
                //user won't be able to access new record
                viewModel.CanAddRecord = await CanAddRecord();
                viewModel.CanEditRecord = viewModel.CanEditRecord && !restrictInventorInfo;
                viewModel.CanDeleteRecord = viewModel.CanDeleteRecord && !restrictInventorInfo;
                viewModel.CanEditRemarksOnly = viewModel.CanEditRemarksOnly && !restrictInventorInfo;

                //hide copy and email buttons
                viewModel.CanCopyRecord = !restrictInventorInfo;
                viewModel.CanEmail = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;

                if (User.IsAdmin())
                {
                    var pageActions = new List<DetailPageAction>();

                    if (string.IsNullOrEmpty(viewModel.Detail.UserId))
                    {
                        pageActions.Add(new DetailPageAction()
                        {
                            Label = _localizer["Create User Account"].ToString(),
                            Class = "cpiButtonLink",
                            IconClass = "fal fa-user-plus",
                            Url = Url.Action("AddInventor", "User", new { area = "Admin", id = viewModel.Detail.InventorID }),
                        });
                    }
                    else
                    {
                        pageActions.Add(new DetailPageAction()
                        {
                            Label = _localizer["View User Account"].ToString(),
                            Class = "cpiButtonLink",
                            IconClass = "fal fa-user",
                            Url = Url.Action("DetailLink", "User", new { area = "Admin", id = viewModel.Detail.UserId, show = 3 }),
                        });

                    }

                    viewModel.PageActions = pageActions;
                }

                var setting = await _settings.GetSetting();
                if (setting.IsShowCustomFieldOn)
                {
                    viewModel.Detail.SysCustomFieldSettings = await _inventorService.GetCustomFields();
                }
            }
            return viewModel;
        }

        private async Task<DetailPageViewModel<PatInventorDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatInventorDetailViewModel>();
            viewModel.Detail = new PatInventorDetailViewModel();

            viewModel.AddPatentAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            var setting = await _settings.GetSetting();
            if (setting.IsShowCustomFieldOn)
            {
                viewModel.Detail.SysCustomFieldSettings = await _inventorService.GetCustomFields();
            }

            return viewModel;
        }

        private async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<PatInventor> list)
        {
            var listVM = list.Select(i => new PatInventorSearchResultViewModel
            {
                InventorID = i.InventorID,
                Inventor = i.Inventor,
                LastName = i.LastName ?? "",
                FirstName = i.FirstName ?? "",
                MiddleInitial = i.MiddleInitial ?? "",
                CreatedBy = i.CreatedBy ?? "",
                UpdatedBy = i.UpdatedBy ?? "",
                DateCreated = i.DateCreated,
                LastUpdate = i.LastUpdate,
            });

            if (request.Sorts != null && request.Sorts.Any())
                listVM = listVM.ApplySorting(request.Sorts);
            else
                listVM = listVM.OrderBy(i=> i.Inventor);

            var zz = await listVM.ToListAsync();

            var ids = await listVM.Select(i=> i.InventorID).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await listVM.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        protected IQueryable<PatInventor> Inventors => _inventorService.QueryableList;

        private async Task<bool> CanAddRecord()
        {
            //do not allow add if user entity filter type is inventor
            //user won't be able to access new record
            return (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryModify)).Succeeded &&
                User.GetEntityFilterType() != CPiEntityType.Inventor && !(await RestrictInventorInfo());
        }

        private async Task<bool> RestrictInventorInfo()
        {
            var userAccountSettings = await _userSettingManager.GetUserSetting<UserAccountSettings>(User.GetUserIdentifier());
            return userAccountSettings.RestrictInventorInfo;
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventors, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetInventorList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var inventors = Inventors.Where(c => (bool)c.IsActive);
            return await GetPicklistData(inventors.ProjectTo<PatInventorListViewModel>(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var countries = _countryLookupService.Countries
                                    .Where(w => Inventors.Any(a => a.Country == w.Country))
                                    .Distinct().OrderBy(property)
                                    .BuildCriteria(property, text, filterType);
            return await GetPicklistData(countries, request);
        }

        public async Task<IActionResult> GetPOCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var countries = _countryLookupService.Countries
                                    .Where(w => Inventors.Any(a => a.POCountry == w.Country))
                                    .Distinct().OrderBy(property)
                                    .BuildCriteria(property, text, filterType);
            return await GetPicklistData(countries, request);
        }

        public async Task<IActionResult> GetAllInventorList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventors, request, property, text, filterType, new string[] { "InventorID", "Inventor" }, requiredRelation);
        }        

        public IActionResult EmailAward(int id)
        {
            var application = _awardService.QueryableList.FirstOrDefault(a => a.AwardId == id);

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "Award-QEmail",
                ParentScreenName = ScreenName.PatInventor,
                ParentKey = "AwardId",
                ParentId = id,
                ParentTable = "GM",
                IncludeImages = false,
                //SharePointDocLibrary = SharePointDocLibrary.Patent,
                //SharePointDocLibraryFolder = SharePointDocLibraryFolder.Application,
                //SharePointRecKey = ""
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "P", screenCode = "Award-QEmail", parentScreenName = "PatInventor", parentKey = "AwardId", parentId = id, parentTable = "PC", includeImages = true });
        }

    }
}