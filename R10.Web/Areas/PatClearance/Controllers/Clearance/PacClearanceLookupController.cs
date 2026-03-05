using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Entities.PatClearance;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.PatClearance.Controllers
{
    [Area("PatClearance"), Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
    public class PacClearanceLookupController : Microsoft.AspNetCore.Mvc.Controller
    {
        private readonly IPacClearanceViewModelService _clearanceViewModelService;
        private readonly IPacClearanceService _clearanceService;
        private readonly IChildEntityService<PacClearance, PacQuestion> _questionService;
        private readonly IClientService _clientService;

        private IQueryable<PacClearance> PacClearances => _clearanceService.QueryableList;

        public PacClearanceLookupController(
                IPacClearanceService clearanceService,
                IPacClearanceViewModelService clearanceViewModelService,
                IChildEntityService<PacClearance, PacQuestion> questionService,
                IClientService clientService
                )
        {
            _clearanceViewModelService = clearanceViewModelService;
            _clearanceService = clearanceService;
            _questionService = questionService;
            _clientService = clientService;
        }

        //todo: fsn - replace with updated logic
        public async Task<IActionResult> GetCaseNumbersList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            // we need GetCaseNumbersList because it is used in ComboBoxCaseNumber component
            var clearances = PacClearances;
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
            var clearances = PacClearances;
            var result = await _clearanceViewModelService.CaseNumberSearchValueMapper(clearances, value);
            return Json(result);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var clearances = PacClearances;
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
                
        public IActionResult GetClientList(string property, string text, FilterType filterType)
        {
            var clients = _clientService.QueryableList;
            clients = clients.Where(c => PacClearances.Any(t => t.ClientID == c.ClientID));

            clients = QueryHelper.BuildCriteria(clients, property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Client>(property);
            var list = clients.OrderBy(orderBy).Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).ToList();
            return Json(list);
        }

    }
}