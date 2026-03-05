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
using R10.Core.Entities.Trademark;
using R10.Web.Areas.Trademark.ViewModels;
using AutoMapper.QueryableExtensions;
using ExpressionHelper = R10.Web.Helpers.ExpressionHelper;
using R10.Web.Areas.Trademark.ViewModels.Report;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessTrademarkLinks)]
    public class TLActionController : BaseController
    {
        //private readonly IMapper _mapper;
        private readonly IStringLocalizer<PTOActionResource> _localizer;
        private readonly ITLActionSearchService _tlActionSearchService;
        private readonly IParentEntityService<TmkCountry, TmkAreaCountry> _tmkCountryService;
        private readonly IClientService _clientService;
        //private readonly ISystemSettings<DefaultSetting> _settings;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "tlActionDetail";

        public TLActionController(
            //  IMapper mapper,
            IStringLocalizer<PTOActionResource> localizer,
            ITLActionSearchService trademarkService,
            IParentEntityService<TmkCountry, TmkAreaCountry> tmkCountryService,
            IClientService clientService,
            IReportService reportService
          //  ISystemSettings<DefaultSetting> settings
          )
        {
            _localizer = localizer;
            _tlActionSearchService = trademarkService;
            _tmkCountryService = tmkCountryService;
            _clientService = clientService;
            //_settings = settings;
            _reportService = reportService;
        }

        public IActionResult Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "tlActionSearch",
                Title = _localizer[$"Trademark Office Action Search"].ToString(),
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
                PageId = "tlActionSearchResults",
                Title = _localizer[$"Trademark Office Action Search Results"].ToString(),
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
                var tlActions = AddCriteria(mainSearchFilters, this.Trademarks);
                var result = await CreateViewModelForGrid(request, tlActions);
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
                Title = _localizer[$"Trademark Office Action Detail"].ToString(),
                RecordId = detail.TmkId,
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
            var countries = _tmkCountryService.QueryableList;
            countries = countries.Where(c => this.Trademarks.Any(a => a.Country == c.Country));

            countries = QueryHelper.BuildCriteria(countries, property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<TmkCountry>(property);
            var list = await countries.OrderBy(orderBy).Select(c => new CountryLookupViewModel { CountryID = c.CountryID, Country = c.Country, CountryName = c.CountryName }).ToListAsync();
            return Json(list);
        }

        public IActionResult GetClientList(string property, string text, FilterType filterType)
        {
            var clients = _clientService.QueryableList;
            clients = clients.Where(c => this.Trademarks.Any(t => t.ClientID == c.ClientID));

            clients = QueryHelper.BuildCriteria(clients, property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Client>(property);
            var list = clients.OrderBy(orderBy).Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).ToList();
            return Json(list);
        }

        private IQueryable<TmkTrademark> Trademarks => _tlActionSearchService.TmkTrademarks;


        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(this.Trademarks, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetSearchAction([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var actions = _tlActionSearchService.SearchActions;
            return await GetPicklistData(actions, request, property, text, filterType);
        }


        private async Task<DetailPageViewModel<TLActionSearchDetailViewModel>> PrepareDisplayScreen(int id)
        {
            var viewModel = new DetailPageViewModel<TLActionSearchDetailViewModel>();
            if (User.HasRespOfficeFilter(SystemType.Trademark) || User.HasEntityFilter())
            {
                if (!this.Trademarks.Any(t => t.TmkId == id))
                {
                    return viewModel;
                }
            }

            viewModel.Detail = await _tlActionSearchService.TmkTrademarks
                .ProjectTo<TLActionSearchDetailViewModel>().SingleOrDefaultAsync(t => t.TmkId == id);

            if (viewModel.Detail == null) return viewModel;

            viewModel.CanAddRecord = false;
            viewModel.CanDeleteRecord = false;
            viewModel.CanEditRecord = false;
            viewModel.CanEditRemarksOnly = false;

            viewModel.PageActions = GetMorePageActions();
            viewModel.Container = _dataContainer;
            viewModel.SearchScreenUrl = Url.Action("Index");
            viewModel.PrintScreenUrl = Url.Action("Print");

            return viewModel;
        }

        private List<DetailPageAction> GetMorePageActions()
        {
            var pageActions = new List<DetailPageAction>();
            pageActions.Add(new DetailPageAction { Url = Url.Action("Index", "PTOActionMapping", new { area = "Trademark"}), Label = "Mapping Table", IsPopup = false, IconClass = "fal fa-table", ControlId = "openMapTable", AppendContent=true, IsPageNav = true });
            return pageActions;
        }


        private IQueryable<TmkTrademark> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<TmkTrademark> trademarks)
        {
            if (mainSearchFilters.Count > 0)
            {

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Client.")) != null)
                {
                    var clientCode = mainSearchFilters.FirstOrDefault(f => f.Property == "Client.ClientCode");
                    var clientName = mainSearchFilters.FirstOrDefault(f => f.Property == "Client.ClientName");

                    trademarks = trademarks.Where(t =>
                        (clientCode == null || EF.Functions.Like(t.Client.ClientCode, clientCode.Value)) &&
                        (clientName == null || EF.Functions.Like(t.Client.ClientName, clientName.Value))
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

                    trademarks = trademarks.Where(t => t.TLSearch.TLSearchActions.Any(a=>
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
                    trademarks = QueryHelper.BuildCriteria<TmkTrademark>(trademarks, mainSearchFilters);
            }
            return trademarks;
        }

        private async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<TmkTrademark> trademarks)
        {
            var model = trademarks.ProjectTo<TmkTrademarkSearchResultViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(tmk => tmk.CaseNumber).ThenBy(tmk => tmk.Country).ThenBy(tmk => tmk.SubCase);

            var ids = await model.Select(tmk => tmk.TmkId).ToArrayAsync();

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
            ViewBag.DownloadName = "Trademark Office Action Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] TmkOfficeActionPrintViewModel tmkOfficeActionPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(tmkOfficeActionPrintModel, ReportType.TmkOfficeActionPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

    }
}