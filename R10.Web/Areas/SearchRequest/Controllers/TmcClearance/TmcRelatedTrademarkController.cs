using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Clearance;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Clearance.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Clearance.Controllers
{
    [Area("SearchRequest"), Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
    public class TmcRelatedTrademarkController : BaseController
    {
        private readonly IChildEntityService<TmcClearance, TmcRelatedTrademark> _relatedTrademarkService;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly ITmcClearanceService _clearanceService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<TrademarkResource> _localizer;

        public TmcRelatedTrademarkController(
            IChildEntityService<TmcClearance, TmcRelatedTrademark> relatedTrademarkService,
            ITmkTrademarkService trademarkService,
            ITmcClearanceService clearanceService,
            IMapper mapper,
            IStringLocalizer<TrademarkResource> localizer)
        {
            _relatedTrademarkService = relatedTrademarkService;
            _trademarkService = trademarkService;
            _clearanceService = clearanceService;
            _mapper = mapper;
            _localizer = localizer;
        }

        public async Task<IActionResult> RelatedTrademarkRead([DataSourceRequest] DataSourceRequest request, int tmcId)
        {
            var result = await _relatedTrademarkService.QueryableList.Where(a => a.TmcId == tmcId).ProjectTo<RelatedTrademarkViewModel>().ToDataSourceResultAsync(request);
            return Json(result);
        }

        [Authorize(Policy = SearchRequestAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedTrademarkDelete(
            [Bind(Prefix = "deleted")] TmcRelatedTrademark deleted)
        {
            if (deleted.KeyId > 0)
            {
                await _relatedTrademarkService.Update(deleted.TmcId, User.GetUserName(), new List<TmcRelatedTrademark>(), new List<TmcRelatedTrademark>(), new List<TmcRelatedTrademark>() { deleted });
                return Ok(new { success = _localizer["Related trademark has been deleted successfully."].ToString() });
            }
            return Ok();
        }


        [Authorize(Policy = SearchRequestAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedTrademarksUpdate(int tmcId,
            [Bind(Prefix = "updated")] IEnumerable<RelatedTrademarkViewModel> updated,
            [Bind(Prefix = "new")] IEnumerable<RelatedTrademarkViewModel> added,
            [Bind(Prefix = "deleted")] IEnumerable<RelatedTrademarkViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _relatedTrademarkService.Update(tmcId, User.GetUserName(),
                    _mapper.Map<List<TmcRelatedTrademark>>(updated),
                    _mapper.Map<List<TmcRelatedTrademark>>(added),
                    _mapper.Map<List<TmcRelatedTrademark>>(deleted));

                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Related trademark has been saved successfully."].ToString() :
                    _localizer["Related trademarks have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        private async Task<int> GetTmkId(string caseNumber)
        {
            var trademark = await _trademarkService.TmkTrademarks.Where(d => d.CaseNumber == caseNumber).FirstOrDefaultAsync();
            return trademark.TmkId;
        }

        private IQueryable<TmcClearance> Clearances => _clearanceService.QueryableList;

        private IQueryable<RelatedTrademarkViewModel> ClearanceRelatedTrademarks => _relatedTrademarkService.QueryableList
                                    .Where(a => Clearances.Any(i => i.TmcId == a.TmcId))
                                    .Select(s => new RelatedTrademarkViewModel
                                    {
                                        RelatedCaseNumber = s.ClearanceTrademark.CaseNumber,
                                        ClientCode = s.ClearanceTrademark.Client.ClientCode,
                                        ClientName = s.ClearanceTrademark.Client.ClientName,
                                        TrademarkName = s.ClearanceTrademark.TrademarkName
                                    });

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            return await GetPicklistData(ClearanceRelatedTrademarks, request, property, text, filterType);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            IQueryable<ClientListViewModel> clients = ClearanceRelatedTrademarks.Select(s => new ClientListViewModel { ClientCode = s.ClientCode, ClientName = s.ClientName });

            clients = clients.Distinct().OrderBy(property).BuildCriteria(property, text, filterType);
            return await GetPicklistData(clients, request);
        }

        public async Task<IActionResult> GetTrademarkList([DataSourceRequest] DataSourceRequest request)
        {
            var result = await _trademarkService.TmkTrademarks.Select(d => new {
                d.TmkId,
                d.CaseNumber,
                d.TrademarkStatus,
                TrademarkStatusDate = d.TrademarkStatusDate.FormatToDisplay(),
                d.Client.ClientCode,
                d.TrademarkName
            })
            .OrderBy(t => t.CaseNumber).ToDataSourceResultAsync(request);
            return Json(result.Data);
        }

    }
}