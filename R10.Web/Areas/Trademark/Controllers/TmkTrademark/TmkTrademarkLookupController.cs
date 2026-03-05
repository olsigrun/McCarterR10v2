using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;


namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkTrademarkLookupController  : Microsoft.AspNetCore.Mvc.Controller
    {

        private readonly IParentEntityService<TmkCountry, TmkAreaCountry> _tmkCountryService;
        private readonly IAttorneyService _attorneyService;
        private readonly IClientService _clientService;
        private readonly IAgentService _agentService;
        private readonly IOwnerService _ownerService;
        protected readonly IEntityService<TmkOwner> _tmkOwnerService;
        private readonly ITmkTrademarkViewModelService _trademarkViewModelService;
        private readonly ITmkTrademarkService _trademarkService;

        private IQueryable<TmkTrademark> TmkTrademarks => _trademarkService.TmkTrademarks;


        public TmkTrademarkLookupController(
                ITmkTrademarkService trademarkService, 
                ITmkTrademarkViewModelService trademarkViewModelService,
                IParentEntityService<TmkCountry, TmkAreaCountry> tmkCountryService,
                IAttorneyService attorneyRepository, 
                IClientService clientService,
                IAgentService agentService,
                IEntityService<TmkOwner> tmkOwnerService,
                IOwnerService ownerService) // base(trademarkService)
        {
            _trademarkViewModelService = trademarkViewModelService;
            _trademarkService = trademarkService;
            _tmkCountryService = tmkCountryService;
            _attorneyService = attorneyRepository;
            _clientService = clientService;
            _agentService = agentService;
            _ownerService = ownerService;
            _tmkOwnerService = tmkOwnerService;
        }

        //todo: fsn - replace with updated logic
        public async Task<IActionResult> GetCaseNumbersList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            // we need GetCaseNumbersList because it is used in ComboBoxCaseNumber component
            var trademarks = TmkTrademarks;
            var result = _trademarkViewModelService.GetCaseNumbersList(trademarks, request, property, text, filterType);
            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> CaseNumberSearchValueMapper(string value)
        {
            var trademarks = TmkTrademarks;
            var result = await _trademarkViewModelService.CaseNumberSearchValueMapper(trademarks, value);
            return Json(result);
        }


        public async Task<IActionResult> AppNumberSearchValueMapper(string value)
        {
            var result = new { AppNumber = value};
            return Json(result);
        }

        public async Task<IActionResult> PubNumberSearchValueMapper(string value)
        {
            var result = new { PubNumber = value };
            return Json(result);
        }

        public async Task<IActionResult> RegNumberSearchValueMapper(string value)
        {
            var result = new { RegNumber = value };
            return Json(result);
        }


        public async Task<IActionResult> TrademarkNameValueMapper(string value)
        {
            var trademarks = TmkTrademarks;
            var result = await _trademarkViewModelService.TrademarkNameValueMapper(trademarks, value);
            return Json(result);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var trademarks = TmkTrademarks;
            if (request.PageSize > 0)
            {
                var list = QueryHelper.BuildQueryablePicklist(trademarks, property, text, filterType, requiredRelation);
                request.Filters.Clear();
                var result = await list.ToDataSourceResultAsync(request);
                result.Data = (result.Data as List<string>).Select(d => new Dictionary<string, string> { { property, d } });
                return Json(result);
            }
            else {
                var list = await QueryHelper.BuildQueryableStringPicklist(trademarks, property, text, filterType, requiredRelation).ToListAsync();
                var result = list.Select(d => new Dictionary<string, string> { { property, d } });
                return Json(result);
            }
        }

        public async Task<IActionResult> GetTVTrademarkList()
        {
            var trademarks = TmkTrademarks;
            // to do: use valuemapper, remove top 100 clause
            var list = await trademarks.Select(c => new { c.TmkId, TmkData = c.CaseNumber + "/" + c.Country + (string.IsNullOrEmpty(c.SubCase) ? "" : "-" + c.SubCase) + "/" + c.CaseType })
                        .OrderBy(c => c.TmkData).Take(100).ToListAsync();
            return Json(list);
        }


        public async Task<IActionResult> GetCountryList(string property, string text, FilterType filterType)
        {
            var countries = _tmkCountryService.QueryableList;
            countries = countries.Where(c => TmkTrademarks.Any(a => a.Country == c.Country));

            countries = QueryHelper.BuildCriteria(countries, property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<TmkCountry>(property);
            var list = await countries.OrderBy(orderBy).Select(c => new CountryLookupViewModel { CountryID = c.CountryID, Country = c.Country, CountryName = c.CountryName }).ToListAsync();
            return Json(list);
        }

        public IActionResult GetAttorneyList(string property, string text, FilterType filterType)
        {
            var attorneys = _attorneyService.QueryableList;
            attorneys = attorneys.Where(a => TmkTrademarks.Any(t => t.Attorney1ID == a.AttorneyID || t.Attorney2ID == a.AttorneyID || t.Attorney3ID == a.AttorneyID || t.Attorney4ID == a.AttorneyID || t.Attorney5ID == a.AttorneyID));

            attorneys = QueryHelper.BuildCriteria(attorneys, property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Attorney>(property);
            var list = attorneys.OrderBy(orderBy).Select(a => new { AttorneyID = a.AttorneyID, AttorneyCode = a.AttorneyCode, AttorneyName = a.AttorneyName }).ToList();
            return Json(list);
        }

        public IActionResult GetAttorney1List(string property, string text, FilterType filterType)
        {
            // for global update
            return GetNthAttorneyList(property, text, filterType, 1);
        }

        public IActionResult GetAttorney2List(string property, string text, FilterType filterType)
        {
            // for global update
            return GetNthAttorneyList(property, text, filterType, 2);
        }

        public IActionResult GetAttorney3List(string property, string text, FilterType filterType)
        {
            // for global update
            return GetNthAttorneyList(property, text, filterType, 3);
        }

        public IActionResult GetAttorney4List(string property, string text, FilterType filterType)
        {
            // for global update
            return GetNthAttorneyList(property, text, filterType, 4);
        }

        public IActionResult GetAttorney5List(string property, string text, FilterType filterType)
        {
            // for global update
            return GetNthAttorneyList(property, text, filterType, 5);
        }


        private IActionResult GetNthAttorneyList(string property, string text, FilterType filterType, int order)
        {
            // for global update
            var attorneys = _attorneyService.QueryableList;
            if (order == 1)
                attorneys = attorneys.Where(a => TmkTrademarks.Any(i => i.Attorney1ID == a.AttorneyID));
            else if (order == 2)
                attorneys = attorneys.Where(a => TmkTrademarks.Any(i => i.Attorney2ID == a.AttorneyID));
            else if (order == 3)
                attorneys = attorneys.Where(a => TmkTrademarks.Any(i => i.Attorney3ID == a.AttorneyID));
            else if (order == 4)
                attorneys = attorneys.Where(a => TmkTrademarks.Any(i => i.Attorney4ID == a.AttorneyID));
            else if (order == 5)
                attorneys = attorneys.Where(a => TmkTrademarks.Any(i => i.Attorney5ID == a.AttorneyID));

            attorneys = attorneys.BuildCriteria(property, text, filterType);
            var list = attorneys.OrderBy(property).Select(a => new { AttorneyID = a.AttorneyID, AttorneyCode = a.AttorneyCode, AttorneyName = a.AttorneyName }).ToList();
            return Json(list);

        }


        public IActionResult GetClientList(string property, string text, FilterType filterType)
        {
            var clients = _clientService.QueryableList;
            clients = clients.Where(c => TmkTrademarks.Any(t => t.ClientID == c.ClientID));

            clients = QueryHelper.BuildCriteria(clients, property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Client>(property);
            var list = clients.OrderBy(orderBy).Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).ToList();
            return Json(list);
        }

        public async Task<IActionResult> GetAgentList(string property, string text, FilterType filterType)
        {
            var agents = _agentService.QueryableList;
            agents = agents.Where(a => TmkTrademarks.Any(t => t.AgentID == a.AgentID));

            agents = QueryHelper.BuildCriteria(agents, property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Agent>(property);
            var list = await agents.OrderBy(orderBy).Select(a => new { AgentID = a.AgentID, AgentCode = a.AgentCode, AgentName = a.AgentName }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetOwnerList(string property, string text, FilterType filterType)
        {
            var owners = _ownerService.QueryableList;
            owners = owners.Where(o => _tmkOwnerService.QueryableList.Any(t => t.OwnerID == o.OwnerID));

            owners = QueryHelper.BuildCriteria(owners, property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Owner>(property);
            var list = await owners.OrderBy(orderBy).Select(o => new { OwnerID = o.OwnerID, OwnerCode = o.OwnerCode, OwnerName = o.OwnerName }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetProductList(string property, string text, FilterType filterType)
        {
            var products = _trademarkService.Products;
            products = products.Where(p => this.TmkTrademarks.Any(t => t.TmkProducts.Any(tp => tp.ProductId == p.ProductId)));
            products = products.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Product>(property);
            var list = await products.OrderBy(orderBy).Select(p => new { ProductId = p.ProductId, ProductName = p.ProductName }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetFamilyReferenceList(string property, string text, FilterType filterType)
        {
            // search screen lookup
            var list = await _trademarkService.ParentTrademarks();
            return Json(list);
        }


    }
}
