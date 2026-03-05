using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Kendo.Mvc.Extensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Interfaces;
using R10.Web.Helpers;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Security;
using AutoMapper;
using R10.Core.Identity;
using R10.Web.Models.PageViewModels;
using R10.Core.Helpers;
using R10.Core;
using R10.Core.Exceptions;
using R10.Web.Models;
using R10.Core.Entities.Shared;
using R10.Web.Areas.Shared.ViewModels;
using R10.Core.Entities.Patent;
using R10.Web.Areas.Patent.ViewModels;
using AutoMapper.QueryableExtensions;
using ExpressionHelper = R10.Web.Helpers.ExpressionHelper;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
    public class RTSActionController : BaseController
    {
        private readonly IStringLocalizer<PTOActionResource> _localizer;
        private readonly IRTSActionSearchService _rtsActionSearchService;
        private readonly IParentEntityService<PatCountry, PatAreaCountry> _patCountryService;
        private readonly IClientService _clientService;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "rtsActionDetail";

        public RTSActionController(
            IStringLocalizer<PTOActionResource> localizer,
            IRTSActionSearchService rtsActionSearchService,
            IParentEntityService<PatCountry, PatAreaCountry> patCountryService,
            IClientService clientService,
            IReportService reportService
          )
        {
            _localizer = localizer;
            _rtsActionSearchService = rtsActionSearchService;
            _patCountryService = patCountryService;
            _clientService = clientService;
            _reportService = reportService;
        }

        public IActionResult Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "rtsActionSearch",
                Title = _localizer[$"Patent Office Action Search"].ToString(),
                CanAddRecord = false
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "rtsActionSearchResults",
                Title = _localizer[$"Patent Office Action Search Results"].ToString(),
                CanAddRecord = false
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
                var rtsActions = AddCriteria(mainSearchFilters, this.CountryApplications);
                var result = await CreateViewModelForGrid(request, rtsActions);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        
        
        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {

            var page = await PrepareDisplayScreen(id);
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
                Title = _localizer[$"Patent Office Action Detail"].ToString(),
                RecordId = detail.AppId,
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

        public async Task<IActionResult> GetCountryList(string property, string text, FilterType filterType)
        {
            var countries = _patCountryService.QueryableList;
            countries = countries.Where(c => this.CountryApplications.Any(a => a.Country == c.Country));

            countries = QueryHelper.BuildCriteria(countries, property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<PatCountry>(property);
            var list = await countries.OrderBy(orderBy).Select(c => new CountryLookupViewModel { CountryID = c.CountryID, Country = c.Country, CountryName = c.CountryName }).ToListAsync();
            return Json(list);
        }

        public IActionResult GetClientList(string property, string text, FilterType filterType)
        {
            var clients = _clientService.QueryableList;
            clients = clients.Where(c => this.CountryApplications.Any(ca => ca.Invention.ClientID == c.ClientID));

            clients = QueryHelper.BuildCriteria(clients, property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Client>(property);
            var list = clients.OrderBy(orderBy).Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).ToList();
            return Json(list);
        }

        private IQueryable<CountryApplication> CountryApplications => _rtsActionSearchService.CountryApplications;

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(this.CountryApplications, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetSearchAction([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var actions = _rtsActionSearchService.SearchActions;
            return await GetPicklistData(actions, request, property, text, filterType);
        }


        private async Task<DetailPageViewModel<RTSActionSearchDetailViewModel>> PrepareDisplayScreen(int id)
        {
            var viewModel = new DetailPageViewModel<RTSActionSearchDetailViewModel>();
            if (User.HasRespOfficeFilter(SystemType.Patent) || User.HasEntityFilter())
            {
                if (!this.CountryApplications.Any(ca => ca.AppId  == id))
                {
                    return viewModel;
                }
            }

            viewModel.Detail = await _rtsActionSearchService.CountryApplications
                .ProjectTo<RTSActionSearchDetailViewModel>().SingleOrDefaultAsync(ca => ca.AppId == id);

            if (viewModel.Detail == null) return viewModel;

            viewModel.CanAddRecord = false;
            viewModel.CanDeleteRecord = false;
            viewModel.CanEditRecord = false;
            viewModel.CanEditRemarksOnly = false;

            if (User.IsSuper()) {
                viewModel.PageActions = GetMorePageActions();
            }
                
            viewModel.Container = _dataContainer;
            viewModel.SearchScreenUrl = Url.Action("Index");
            viewModel.PrintScreenUrl = Url.Action("Print");
            return viewModel;
        }

        private List<DetailPageAction> GetMorePageActions()
        {
            var pageActions = new List<DetailPageAction>();
            pageActions.Add(new DetailPageAction { Url = Url.Action("Index", "PTOActionMapping", new { area = "Patent"}), Label = "Mapping Table", IsPopup = false, IconClass = "fal fa-table", ControlId = "openMapTable", AppendContent=true, IsPageNav = true });
            return pageActions;
        }


        private IQueryable<CountryApplication> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<CountryApplication> countryApps)
        {
            if (mainSearchFilters.Count > 0)
            {

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Client.")) != null)
                {
                    var clientCode = mainSearchFilters.FirstOrDefault(f => f.Property == "Client.ClientCode");
                    var clientName = mainSearchFilters.FirstOrDefault(f => f.Property == "Client.ClientName");

                    countryApps = countryApps.Where(ca =>
                        (clientCode == null || EF.Functions.Like(ca.Invention.Client.ClientCode, clientCode.Value)) &&
                        (clientName == null || EF.Functions.Like(ca.Invention.Client.ClientName, clientName.Value))
                    );

                    mainSearchFilters.Remove(clientCode);
                    mainSearchFilters.Remove(clientName);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Action.")) != null)
                {
                    var searchAction = mainSearchFilters.FirstOrDefault(f => f.Property == "Action.SearchAction");
                    var actionFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "Action.ActionDateFrom");
                    var actionTo = mainSearchFilters.FirstOrDefault(f => f.Property == "Action.ActionDateTo");
                    var downloadedFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "Action.DownloadedDateFrom");
                    var downloadedTo = mainSearchFilters.FirstOrDefault(f => f.Property == "Action.DownloadedDateTo");

                    countryApps = countryApps.Where(t => t.RTSSearch.RTSSearchActions.Any(a=>
                        (searchAction==null || EF.Functions.Like(a.SearchAction, searchAction.Value)) &&
                        (actionFrom == null || a.BaseDate >= Convert.ToDateTime(actionFrom.Value)) &&
                        (actionTo == null || a.BaseDate <= Convert.ToDateTime(actionTo.Value)) &&
                        (downloadedFrom == null || a.LastWebUpdate >= Convert.ToDateTime(downloadedFrom.Value)) &&
                        (downloadedTo == null || a.LastWebUpdate <= Convert.ToDateTime(downloadedTo.Value))));

                    mainSearchFilters.Remove(searchAction);
                    mainSearchFilters.Remove(actionFrom);
                    mainSearchFilters.Remove(actionTo);
                    mainSearchFilters.Remove(downloadedFrom);
                    mainSearchFilters.Remove(downloadedTo);
                }

                if (mainSearchFilters.Any())
                    countryApps = QueryHelper.BuildCriteria<CountryApplication>(countryApps, mainSearchFilters);
            }
            return countryApps;
        }

        private async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<CountryApplication> countryApps)
        {
            var model = countryApps.ProjectTo<CountryApplicationSearchResultViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(pat => pat.CaseNumber).ThenBy(pat => pat.Country).ThenBy(pat => pat.SubCase);

            var ids = await model.Select(pat => pat.AppId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Patent Office Action Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PatOfficeActionPrintViewModel patOfficeActionPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patOfficeActionPrintModel, ReportType.PatOfficeActionPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

    }
}