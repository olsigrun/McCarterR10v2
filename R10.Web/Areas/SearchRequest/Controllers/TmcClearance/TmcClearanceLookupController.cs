using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Entities.Clearance;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;


namespace R10.Web.Areas.Clearance.Controllers
{
    [Area("SearchRequest"), Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
    public class TmcClearanceLookupController : Microsoft.AspNetCore.Mvc.Controller
    {

        private readonly IParentEntityService<TmkCountry, TmkAreaCountry> _tmcCountryService;
        private readonly ITmcClearanceViewModelService _clearanceViewModelService;
        private readonly ITmcClearanceService _clearanceService;
        private readonly IChildEntityService<TmcClearance, TmcQuestion> _questionService;
        private readonly IClientService _clientService;

        private IQueryable<TmcClearance> TmcClearances => _clearanceService.QueryableList;


        public TmcClearanceLookupController(
                ITmcClearanceService clearanceService,
                ITmcClearanceViewModelService clearanceViewModelService,
                IParentEntityService<TmkCountry, TmkAreaCountry> tmcCountryService,
                IChildEntityService<TmcClearance, TmcQuestion> questionService,
                IClientService clientService
                )
        {
            _clearanceViewModelService = clearanceViewModelService;
            _clearanceService = clearanceService;
            _tmcCountryService = tmcCountryService;
            _questionService = questionService;
            _clientService = clientService;
        }

        //todo: fsn - replace with updated logic
        public async Task<IActionResult> GetCaseNumbersList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            // we need GetCaseNumbersList because it is used in ComboBoxCaseNumber component
            var clearances = TmcClearances;
            var result = _clearanceViewModelService.GetCaseNumbersList(clearances, request, property, text, filterType);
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
            var clearances = TmcClearances;
            var result = await _clearanceViewModelService.CaseNumberSearchValueMapper(clearances, value);
            return Json(result);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var clearances = TmcClearances;
            if (request.PageSize > 0)
            {
                var list = QueryHelper.BuildQueryablePicklist(clearances, property, text, filterType, requiredRelation);
                request.Filters.Clear();
                var result = await list.ToDataSourceResultAsync(request);
                result.Data = (result.Data as List<string>).Select(d => new Dictionary<string, string> { { property, d } });
                return Json(result);
            }
            return Json(await QueryHelper.GetPicklistDataAsync(clearances, property, text, filterType, requiredRelation));
        }

        public async Task<IActionResult> GetTrademarkTaglineList(string property, string text, FilterType filterType)
        {
            // search screen lookup
            var list = await _questionService.QueryableList.Where(q => q.TmcQuestionGuide.GroupId == 1 && q.TmcQuestionGuide.OrderOfEntry == 1 && q.Answer != null).Select(q => new { TrademarkTagline = q.Answer }).ToListAsync();
            return Json(list);
        }

        public IActionResult GetClientList(string property, string text, FilterType filterType)
        {
            var clients = _clientService.QueryableList;
            clients = clients.Where(c => TmcClearances.Any(t => t.ClientID == c.ClientID));

            clients = QueryHelper.BuildCriteria(clients, property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Client>(property);
            var list = clients.OrderBy(orderBy).Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).ToList();
            return Json(list);
        }

    }
}