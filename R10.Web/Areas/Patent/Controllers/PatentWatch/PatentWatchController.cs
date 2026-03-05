using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Threading.Tasks;
using System.Web;
using AutoMapper;
using DocumentFormat.OpenXml.Math;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Kendo.Mvc.UI.Fluent;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.DTOs;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Core.Services;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services;
using Newtonsoft.Json;
using OpenIddict.Validation.AspNetCore;

namespace R10.Web.Areas.Patent.Controllers
{
    //[Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
    [Area("Patent"), Authorize(AuthenticationSchemes = AuthSchemes, Policy = PatentAuthorizationPolicy.InternalRTS)]
    public class PatentWatchController : BaseController
    {
        private readonly IRTSService _rtsService;
        private readonly IAuthorizationService _authService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IStringLocalizer<PatentWatchExportViewModel> _patentWatchLocalizer;
        private readonly IStringLocalizer<PatentWatchListExportViewModel> _patentWatchListLocalizer;
        private readonly ExportHelper _exportHelper;
        private readonly IParentEntityService<PatCountry, PatAreaCountry> _countryService;
        private readonly IMapper _mapper;

        private const string AuthSchemes = "Identity.Application" + "," + OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme;
        public PatentWatchController(IRTSService rtsService, IAuthorizationService authService, ISystemSettings<PatSetting> settings, 
                                     IStringLocalizer<PatentWatchExportViewModel> patentWatchLocalizer,
                                     IStringLocalizer<PatentWatchListExportViewModel> patentWatchListLocalizer,
                                     IStringLocalizer<SharedResource> localizer,ExportHelper exportHelper,
                                     IParentEntityService<PatCountry, PatAreaCountry> countryService,
                                     IMapper mapper)
                                     
        {
            _rtsService = rtsService;
            _localizer = localizer;
            _exportHelper = exportHelper;
            _patentWatchLocalizer = patentWatchLocalizer;
            _patentWatchListLocalizer = patentWatchListLocalizer;
            _settings = settings;
            _authService = authService;
            _countryService = countryService;
            _mapper = mapper;
        }

        public async Task<IActionResult> Index(string tab)
        {
            var viewModel = new DetailPageViewModel<RTSPFSPatentWatchOutput>();
            //viewModel.AddPatentSecurityPolicies(false);
            //await viewModel.ApplyDetailPagePermission(User, _authService);
            viewModel.CanDeleteRecord = true; //allow readonly users to delete but verify if owner
            viewModel.CanEditRecord = true; 

            var model = new PageViewModel()
            {
                Page = PageType.CompactSearchPage,
                PageId = "patentWatchSearch",
                PagePermission = viewModel,
                Title = _localizer["Patent Watch Search Results"].ToString(),
                HasSavedCriteria = true
            };

            if (!string.IsNullOrEmpty(tab))
                ViewBag.DefaultTab = tab;

            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            ViewBag.SearchLimit = (await _rtsService.PatentWatchGetLimit(cpiClientCode)).ToString("N0"); 
            
            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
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
                var watch = mainSearchFilters.FirstOrDefault(f => f.Property == "Watch");
                if (watch != null) {

                    //check if not over the limit
                    var numbers = mainSearchFilters.FirstOrDefault(f => f.Property == "Numbers").Value.Split(";");
                    var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
                    var remaining = await _rtsService.PatentWatchGetRemaining(cpiClientCode);

                    if (numbers.Length > remaining) {
                        return BadRequest(_localizer["This new search will exceed the allowed limit."].ToString());
                    }
                }

                var searchResult = await SearchInpadoc(mainSearchFilters);
                var result = CreateViewModelForGrid(request, searchResult.AsQueryable());

                var settings = await _settings.GetSetting();
                var linkUrl = settings.PatentSearchLinkUrl;

                foreach (RTSPFSPatentWatchOutput item in result.Data)
                {
                    if (item.Title.StartsWith("&#"))
                        item.Title = HttpUtility.HtmlDecode(item.Title);

                    var titleSearch = BuildLinkUrl(item);
                    var searchUrl = linkUrl.Replace("<<AppNo>>", item.SearchNo.Left(2)) + WebUtility.UrlEncode(titleSearch);
                    item.LinkUrl = searchUrl;
                }
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        public async Task<IActionResult> PatentWatchListRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> criteria)
        {
            var settings = await _settings.GetSetting();
            var linkUrl = settings.PatentSearchLinkUrl;

            var queryable = (await GetPatentWatchList()).AsQueryable();
            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            var list = await ApplyPatentWatchListCriteria(queryable, criteria, cpiClientCode);

            list.ForEach(w=> {
                if (w.NumberType == "A")
                    w.NumberType = _localizer["Application Number"].ToString();
                else if (w.NumberType == "U")
                    w.NumberType = _localizer["Publication Number"].ToString();
                else 
                    w.NumberType = _localizer["Patent Number"].ToString();

                if (!string.IsNullOrEmpty(w.Title) && !w.Title.StartsWith("??")) {
                    var pubDate = "";
                    var titleSearch = "";
                    if (w.PubDate != null)
                    {
                        DateTime docDate = (DateTime)w.PubDate;
                        pubDate = docDate.Year.ToString() + "-" + docDate.Month.ToString("00") + "-" + docDate.Day.ToString("00");
                        titleSearch = $" and ti=\"{w.Title}\" and pd=\"{pubDate}\"";
                    }
                    else {
                        titleSearch = $" and ti=\"{w.Title}\"";
                    }
                    var searchUrl = linkUrl.Replace("<<AppNo>>", w.Number.Left(2)) + WebUtility.UrlEncode(titleSearch);
                    w.LinkUrl = searchUrl;
                }

            });
            var result=  list.ToDataSourceResult(request);
            return Json(result);
        }

        //[Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> PatentWatchListDelete([Bind(Prefix = "deleted")] RTSPatentWatch deleted)
        {
            if (deleted.WatchId > 0)
            {
                var userName = User.GetUserName();
                var authorized = deleted.CreatedBy.ToLower() == userName.ToLower();
                
                if (!authorized) {
                    var canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanDelete)).Succeeded;
                    if (canDelete) {
                        var users = (await _rtsService.GetUsers()).Select(u => u.Email.Split('@')[0].ToLower()).ToList();
                        var existing = users.FirstOrDefault(u => u == deleted.CreatedBy.ToLower());
                        if (existing == null && User.IsAdmin()) {
                            authorized = true; //only when the user has no longer access to the system
                        }
                            
                    }
                }
                if (authorized)
                {
                    var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
                    var result = await _rtsService.PatentWatchDelete(cpiClientCode, deleted.WatchId);

                    if (result)
                        return Ok(new { success = _localizer["Patent Watch entry has been deleted successfully."].ToString() });
                }
                else {
                    throw new Core.Exceptions.NoRecordPermissionException();
                }
            }
            return BadRequest();
        }

        public async Task<IActionResult> UpdatesPageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> criteria)
        {
            var queryable = (await GetPatentWatchUpdates()).AsQueryable();

            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            var list = await ApplyPatentWatchUpdatesCriteria(queryable, criteria, cpiClientCode);
            var result = list.ToDataSourceResult(request);

            var settings = await _settings.GetSetting();
            var linkUrl = settings.PatentSearchLinkUrl;

            foreach (RTSPFSPatentWatchOutput item in result.Data)
            {
                if (item.Title.StartsWith("&#"))
                    item.Title = HttpUtility.HtmlDecode(item.Title);

                var titleSearch = BuildLinkUrl(item);
                var searchUrl = linkUrl.Replace("<<AppNo>>", item.Country) + WebUtility.UrlEncode(titleSearch);
                item.LinkUrl = searchUrl;
            }
            return Json(result);
        }

        [HttpGet()]
        public async Task<IActionResult> GetLSDEvents(string header)
        {
            var result = (await _rtsService.SearchInpadocLSD(header)).OrderByDescending(e => e.EventDate).ToList();
            return PartialView("_LSDEvents", result);
        }

        public async Task<IActionResult> UpdatesForEmail(string email)
        {
            var list = await GetPatentWatchUpdatesForEmail(email);

            var settings = await _settings.GetSetting();
            var linkUrl = settings.PatentSearchLinkUrl;

            foreach (RTSPFSPatentWatchOutput item in list)
            {
                if (item.Title.StartsWith("&#"))
                    item.Title = HttpUtility.HtmlDecode(item.Title);

                var titleSearch = BuildLinkUrl(item);
                var searchUrl = linkUrl.Replace("<<AppNo>>", item.Country) + WebUtility.UrlEncode(titleSearch);
                item.LinkUrl = searchUrl;
            }
            return PartialView("_UpdatesForEmail", list);
        }

        public async Task<IActionResult> GetUsersToNotify(int watchId, string createdBy)
        {
            var viewModel = new DetailPageViewModel<RTSPFSPatentWatchNotify>();
            viewModel.AddPatentSecurityPolicies(false);
            await viewModel.ApplyDetailPagePermission(User, _authService);

            var userName = User.GetUserName();
            if (!viewModel.CanDeleteRecord) 
                viewModel.CanDeleteRecord = createdBy == userName;

            if (!viewModel.CanAddRecord) {
                viewModel.CanAddRecord = createdBy == userName;
                viewModel.CanEditRecord = viewModel.CanAddRecord;
            }

            var model = new GridOptions { Permission = viewModel};
            ViewBag.WatchId = watchId;
            ViewBag.CreatedBy = createdBy;
            return PartialView("_Notify",model);
        }

        public async Task<IActionResult> UsersToNotifyRead([DataSourceRequest] DataSourceRequest request, int watchId)
        {
            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            var users = await _rtsService.PatentWatchGetUsersToNotify(cpiClientCode, watchId);
            var result = users.ToDataSourceResult(request);
            return Json(result);
        }

        //[Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> UsersToNotifyUpdate(int watchId,string createdBy,
           [Bind(Prefix = "updated")]IEnumerable<RTSPFSPatentWatchNotify> updated,
           [Bind(Prefix = "new")]IEnumerable<RTSPFSPatentWatchNotify> added,
           [Bind(Prefix = "deleted")]IEnumerable<RTSPFSPatentWatchNotify> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var authorized = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;
                if (!authorized)
                {
                    var userName = User.GetUserName();
                    authorized = createdBy == userName;
                }

                if (!authorized)
                    throw new Core.Exceptions.NoRecordPermissionException();

                var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
                var users = await _rtsService.PatentWatchGetUsersToNotify(cpiClientCode, watchId);

                var dupe = users.FirstOrDefault(e => added.Any(a => a.Email == e.Email) || updated.Any(u => u.Email == e.Email && u.NotifyId != e.NotifyId));
                if (dupe != null) {
                    var result = new Microsoft.AspNetCore.Mvc.ContentResult();
                    result.Content = _localizer["Unable to save record as this will create duplicate entries in the database."].ToString();
                    result.StatusCode = 500;
                    return result;
                }

                foreach (var item in added) {
                    item.WatchId = watchId;
                    await _rtsService.PatentWatchUpdateUserToNotify(cpiClientCode,item);
                }

                foreach (var item in updated)
                {
                    await _rtsService.PatentWatchUpdateUserToNotify(cpiClientCode, item);
                }
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Record has been saved successfully."].ToString() :
                    _localizer["Records have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        //[Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> UsersToNotifyDelete(int watchId, string createdBy, [Bind(Prefix = "deleted")] RTSPFSPatentWatchNotify deleted)
        {
            if (deleted.NotifyId > 0)
            {
                var authorized = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanDelete)).Succeeded;
                if (!authorized)
                {
                    var userName = User.GetUserName();
                    authorized = createdBy == userName;
                }
                if (!authorized)
                    throw new Core.Exceptions.NoRecordPermissionException();

                var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
                await _rtsService.PatentWatchDeleteUserToNotify(cpiClientCode, deleted);
                return Ok(new { success = _localizer["Record has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> UsersToNotifyList()
        {
            var result = await _rtsService.GetUsers();
            return Json(result);
        }

        public async Task<IActionResult> MarkUpdateAsViewed(int watchId)
        {
            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            await _rtsService.PatentWatchMarkUpdateAsViewed(cpiClientCode, watchId);
            return Ok();
        }

        public async Task<IActionResult> GetUpdateRemarks(int watchId, string remarks,string createdBy)
        {
            if (watchId > 0)
            {
                var userName = User.GetUserName();
                var authorized = createdBy.ToLower() == userName.ToLower();

                if (!authorized)
                {
                    var canEdit = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;
                    if (!canEdit)
                        canEdit = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.RemarksOnlyModify)).Succeeded;
                    if (canEdit)
                        authorized = true;
                }
                if (authorized)
                {
                    ViewBag.WatchId = watchId;
                    return PartialView("_Remarks", remarks);
                }
                else
                {
                    throw new Core.Exceptions.NoRecordPermissionException();
                }
            }
            return BadRequest();
        }

        
        [HttpPost]
        public async Task<IActionResult> UpdateRemarks([FromBody] PatentWatchUpdateViewModel criteria)
        {
            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            var userName = User.GetUserName();
            await _rtsService.PatentWatchUpdateRemarks(cpiClientCode, criteria.WatchId, criteria.Remarks, userName);
            return Json(new { remarks= criteria.Remarks });
        }

        public async Task<IActionResult> GetUpdateKeywords(int watchId, string keywords, string createdBy)
        {
            if (watchId > 0)
            {
                var userName = User.GetUserName();
                var authorized = createdBy.ToLower() == userName.ToLower();

                if (!authorized)
                {
                    var canEdit = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;
                    if (canEdit)
                        authorized = true;
                }
                if (authorized)
                {
                    ViewBag.WatchId = watchId;
                    return PartialView("_Keywords", keywords);
                }
                else
                {
                    throw new Core.Exceptions.NoRecordPermissionException();
                }
            }
            return BadRequest();
        }

        [HttpPost]
        public async Task<IActionResult> UpdateKeywords([FromBody] PatentWatchUpdateViewModel criteria)
        {
            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            var userName = User.GetUserName();
            await _rtsService.PatentWatchUpdateKeywords(cpiClientCode, criteria.WatchId, criteria.Keywords, userName);
            return Json(new { keywords = criteria.Keywords });
        }

        [HttpPost]
        public async Task<IActionResult> ExportToExcel(string numberType, string numbers)
        {
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            if (!string.IsNullOrEmpty(numberType))
                mainSearchFilters.Add(new QueryFilterViewModel {Property="NumberType",Value=numberType});

            if (!string.IsNullOrEmpty(numbers))
                mainSearchFilters.Add(new QueryFilterViewModel { Property = "Numbers", Value = numbers });

            var searchResult = (await SearchInpadoc(mainSearchFilters)).AsQueryable();
            var result =  searchResult.ToList();

            foreach (RTSPFSPatentWatchOutput item in result)
            {
                if (item.Title.StartsWith("&#"))
                    item.Title = HttpUtility.HtmlDecode(item.Title);
            }
            var viewModel = _mapper.Map<List<RTSPFSPatentWatchOutput>, List<PatentWatchExportViewModel>>(result);
            var fileStream = await _exportHelper.ListToExcelMemoryStream(viewModel, "List", _patentWatchLocalizer);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), $"patentwatch.xlsx");
        }

        [HttpPost()]
        public async Task<IActionResult> ExportListToExcel(string mainSearchFiltersJSON)
        {
            var criteria = JsonConvert.DeserializeObject<List<QueryFilterViewModel>>(mainSearchFiltersJSON);
            
            var queryable = (await GetPatentWatchList()).AsQueryable();
            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            var list = await ApplyPatentWatchListCriteria(queryable, criteria, cpiClientCode);

            foreach (var item in list)
            {
                if (item.NumberType == "A")
                    item.NumberType = _localizer["Application Number"].ToString();
                else if (item.NumberType == "U")
                    item.NumberType = _localizer["Publication Number"].ToString();
                else
                    item.NumberType = _localizer["Patent Number"].ToString();

                if (item.Title.StartsWith("&#"))
                    item.Title = HttpUtility.HtmlDecode(item.Title);
            }
            var viewModel = _mapper.Map<List<RTSPatentWatch>, List<PatentWatchListExportViewModel>>(list);
            var fileStream = await _exportHelper.ListToExcelMemoryStream(viewModel, "List", _patentWatchListLocalizer);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), $"patentwatchlist.xlsx");
        }

            public async Task<IActionResult> ExportUpdatesToExcel(string mainSearchFiltersJSON)
        {

            var criteria = JsonConvert.DeserializeObject<List<QueryFilterViewModel>>(mainSearchFiltersJSON);
            var queryable = (await GetPatentWatchUpdates()).AsQueryable();
            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            var list = await ApplyPatentWatchUpdatesCriteria(queryable, criteria, cpiClientCode);

            foreach (RTSPFSPatentWatchOutput item in list)
            {
                if (item.Title.StartsWith("&#"))
                    item.Title = HttpUtility.HtmlDecode(item.Title);
            }
            var viewModel = _mapper.Map<List<RTSPFSPatentWatchOutput>, List<PatentWatchExportViewModel>>(list);
            var fileStream = await _exportHelper.ListToExcelMemoryStream(viewModel, "List", _patentWatchLocalizer);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), $"patentwatch.xlsx");
        }


        public async Task<IActionResult> GetSearchCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var watchList = await GetPatentWatchList();
            var watchCountries = watchList.Select(r=> r.Number.Left(2));
            var countries = _countryService.QueryableList;
            countries = countries.Where(c => watchCountries.Any(w => w == c.Country));

            return await GetPicklistData(countries, request, property, text, filterType, new string[] { "Country", "CountryName" });
        }

        public async Task<IActionResult> GetSearchNotifyList(string property, string text, FilterType filterType)
        {
            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            var list = (await _rtsService.PatentWatchGetUsersToNotify(cpiClientCode, 0)).OrderBy(u => u.Email).Select(u => u.Email).Distinct().ToList();
            var emails = list.Select(e => new LookupDTO {Text=e,Value=e}).ToList();
            return Json(emails);
        }

        public async Task<IActionResult> GetUpdatesCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var watchList = await GetPatentWatchUpdates();
            var watchCountries = watchList.Select(r => r.Country);
            var countries = _countryService.QueryableList;
            countries = countries.Where(c => watchCountries.Any(w => w == c.Country));

            return await GetPicklistData(countries, request, property, text, filterType, new string[] { "Country", "CountryName" });
        }

        public async Task<IActionResult> GetUpdatesStatusList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var watchList = (await GetPatentWatchUpdates()).AsQueryable();
            var result = watchList.OrderBy(w => w.CurrentStatus).Select(w => w.CurrentStatus).Distinct().ToList();
            return Json(result.Select(e=> new LookupDTO { Text = e, Value = e }).ToList());
        }

        public async Task<IActionResult> GetUpdatesCreatedByList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var watchList = (await GetPatentWatchUpdates()).AsQueryable();
            var result = watchList.OrderBy(w => w.CreatedBy).Select(w => w.CreatedBy).Distinct().ToList();
            return Json(result.Select(e => new LookupDTO { Text = e, Value = e }).ToList());
        }


        private async Task<List<RTSPFSPatentWatchOutput>> SearchInpadoc(List<QueryFilterViewModel> mainSearchFilters)
        {
            if (mainSearchFilters.FirstOrDefault(f => f.Property == "Numbers") != null) {
                var numberType = mainSearchFilters.FirstOrDefault(f => f.Property == "NumberType");
                var numbers = mainSearchFilters.FirstOrDefault(f => f.Property == "Numbers").Value.Split(";");
                var watch = mainSearchFilters.FirstOrDefault(f => f.Property == "Watch");

                var notify = "";
                var keywords = "";
                var remarks = "";

                if (mainSearchFilters.FirstOrDefault(f => f.Property == "Users") != null)
                    notify = mainSearchFilters.FirstOrDefault(f => f.Property == "Users").Value;

                if (mainSearchFilters.FirstOrDefault(f => f.Property == "Keywords") != null)
                    keywords = mainSearchFilters.FirstOrDefault(f => f.Property == "Keywords").Value;

                if (mainSearchFilters.FirstOrDefault(f => f.Property == "Remarks") != null)
                    remarks = mainSearchFilters.FirstOrDefault(f => f.Property == "Remarks").Value;

                var searchInput = new RTSPFSPatentWatchSearchInput
                {
                    NumberType = numberType == null ? "AppNo" : numberType.Value,
                    Numbers = numbers.Select(n => n.Trim()).ToArray(),
                    Notify = notify ?? "",
                    Keywords = keywords ?? "",
                     Remarks = remarks ?? ""
                };

                if (watch != null)
                {
                    searchInput.CPIClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
                    searchInput.UserName = User.GetUserName();
                }
                var result = await _rtsService.PatentWatchSearchInpadoc(searchInput);
                return result;
            }
            return new List<RTSPFSPatentWatchOutput>();
            
        }

        private async Task<List<RTSPatentWatch>> GetPatentWatchList()
        {
            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            var result = await _rtsService.PatentWatchGetlist(cpiClientCode);
            return result;
        }

        private async Task<List<RTSPatentWatch>> ApplyPatentWatchListCriteria(IQueryable<RTSPatentWatch> queryable, List<QueryFilterViewModel> criteria,string cpiClientCode)
        {
            var country = criteria.FirstOrDefault(f => f.Property == "Country");
            if (country != null)
            {
                queryable = queryable.Where(r => r.Number.StartsWith(country.Value));
                criteria.Remove(country);
            }

            var filDateFrom = criteria.FirstOrDefault(f => f.Property == "FilDateFrom");
            if (filDateFrom != null)
            {
                queryable = queryable.Where(r => r.FilDate >= Convert.ToDateTime(filDateFrom.Value));
                criteria.Remove(filDateFrom);
            }

            var filDateTo = criteria.FirstOrDefault(f => f.Property == "FilDateTo");
            if (filDateTo != null)
            {
                queryable = queryable.Where(r => r.FilDate <= Convert.ToDateTime(filDateTo.Value));
                criteria.Remove(filDateTo);
            }

            var email = criteria.FirstOrDefault(f => f.Property == "Email");
            if (email != null)
            {
                var notifyEmails = (await _rtsService.PatentWatchGetUsersToNotify(cpiClientCode, 0)).Where(e => e.Email.StartsWith(email.Value)).ToList();
                queryable = queryable.Where(r => notifyEmails.Any(e => e.WatchId == r.WatchId));
                criteria.Remove(email);
            }

            var remarks = criteria.FirstOrDefault(f => f.Property == "Remarks");
            if (remarks != null)
            {
                if (remarks.Value.Contains("%"))
                {
                    var toFind = remarks.Value.ToLower();
                    queryable = queryable.Where(r => r.Remarks.ToLower().Like(toFind));
                }
                else {
                    queryable = queryable.Where(r => r.Remarks.ToLower()== remarks.Value.ToLower());
                }
                criteria.Remove(remarks);
            }

            var keywords = criteria.FirstOrDefault(f => f.Property == "Keywords");
            if (keywords != null)
            {
                if (keywords.Value.Contains("%"))
                {
                    var toFind = keywords.Value.ToLower();
                    queryable = queryable.Where(r => r.Keywords.ToLower().Like(toFind));
                }
                else
                {
                    queryable = queryable.Where(r => r.Keywords.ToLower() == keywords.Value.ToLower());
                }
                criteria.Remove(keywords);
            }


            return queryable.ToList();
        }

        private async Task<List<RTSPFSPatentWatchOutput>> ApplyPatentWatchUpdatesCriteria(IQueryable<RTSPFSPatentWatchOutput> queryable, List<QueryFilterViewModel> criteria, string cpiClientCode)
        {
            var country = criteria.FirstOrDefault(f => f.Property == "UpdatesCountry");
            if (country != null)
            {
                queryable = queryable.Where(r => r.Country == country.Value);
                criteria.Remove(country);
            }

            var status = criteria.FirstOrDefault(f => f.Property == "CurrentStatus");
            if (status != null)
            {
                queryable = queryable.Where(r => r.CurrentStatus == status.Value);
                criteria.Remove(status);
            }

            var createdBy = criteria.FirstOrDefault(f => f.Property == "CreatedBy");
            if (createdBy != null)
            {
                queryable = queryable.Where(r => r.CreatedBy == createdBy.Value);
                criteria.Remove(createdBy);
            }

            var email = criteria.FirstOrDefault(f => f.Property == "UpdatesEmail");
            if (email != null)
            {
                var notifyEmails = (await _rtsService.PatentWatchGetUsersToNotify(cpiClientCode, 0)).Where(e => e.Email.StartsWith(email.Value)).ToList();
                queryable = queryable.Where(r => notifyEmails.Any(e => e.WatchId == r.WatchId));
                criteria.Remove(email);
            }

            var remarks = criteria.FirstOrDefault(f => f.Property == "Remarks");
            if (remarks != null)
            {
                if (remarks.Value.Contains("%"))
                {
                    var toFind = remarks.Value.ToLower();
                    queryable = queryable.Where(r => r.Remarks.ToLower().Like(toFind));
                }
                else
                {
                    queryable = queryable.Where(r => r.Remarks.ToLower() == remarks.Value.ToLower());
                }
                criteria.Remove(remarks);
            }

            var keywords = criteria.FirstOrDefault(f => f.Property == "Keywords");
            if (keywords != null)
            {
                if (keywords.Value.Contains("%"))
                {
                    var toFind = keywords.Value.ToLower();
                    queryable = queryable.Where(r => r.Keywords.ToLower().Like(toFind));
                }
                else
                {
                    queryable = queryable.Where(r => r.Keywords.ToLower() == keywords.Value.ToLower());
                }
                criteria.Remove(keywords);
            }

            return queryable.ToList();
        }

        private string  BuildLinkUrl(RTSPFSPatentWatchOutput item)
        {
            var titleSearch = "";
            if (item.PubDate != null)
            {
                DateTime docDate = (DateTime)item.PubDate;
                var pubDate = docDate.Year.ToString() + "-" + docDate.Month.ToString("00") + "-" + docDate.Day.ToString("00");
                titleSearch = $" and ti=\"{item.Title}\" and pd=\"{pubDate}\"";
            }
            else
            {
                titleSearch = $" and ti=\"{item.Title}\"";
            }
            return titleSearch;
        }

        private async Task<List<RTSPFSPatentWatchOutput>> GetPatentWatchUpdates()
        {
            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            var result = await _rtsService.PatentWatchGetUpdates(cpiClientCode);
            return result;
        }

        private async Task<List<RTSPFSPatentWatchOutput>> GetPatentWatchUpdatesForEmail(string email)
        {
            var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
            var result = await _rtsService.PatentWatchGetUpdatesForEmail(cpiClientCode,email);
            return result;
        }

        private CPiDataSourceResult CreateViewModelForGrid(DataSourceRequest request, IQueryable<RTSPFSPatentWatchOutput> searchResult)
        {
            var ids =  searchResult.Select(app => app.AppId).ToArray();

            return new CPiDataSourceResult()
            {
               Data = searchResult,
                Total = ids.Length,
                Ids = ids
            };
        }

        [AllowAnonymous()]
        public async Task<IActionResult> Espacenet (string searchType, string country, string searchNo)
        {
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>()
            {
                new QueryFilterViewModel(){Property="NumberType",Value=searchType},
                new QueryFilterViewModel(){Property="Numbers",Value=CleanSearchNo(country, searchNo)}
            };
                var searchResult = await SearchInpadoc(mainSearchFilters);

                var settings = await _settings.GetSetting();
                var linkUrl = settings.PatentSearchLinkUrl;

            RTSPFSPatentWatchOutput item = searchResult.FirstOrDefault();
            if (item == null)
                return Content(_localizer["Can not find the record in Espacenet"]);
                if (item.Title.StartsWith("&#"))
                    item.Title = HttpUtility.HtmlDecode(item.Title);

                var titleSearch = BuildLinkUrl(item);
                var searchUrl = linkUrl.Replace("<<AppNo>>", item.SearchNo.Left(2)) + WebUtility.UrlEncode(titleSearch);
            
            return Redirect(searchUrl);
            
        }

        public string CleanSearchNo(string country, string searchNo)
        {
            string searchNumber = "";
            foreach(char n in searchNo)
            {
                if (n.ToString().IsNumeric())
                    searchNumber += n.ToString();
            }
            searchNumber = country + searchNumber;
            return searchNumber;
        }
    }    
}
 