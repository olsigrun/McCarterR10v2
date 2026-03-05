using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.Trademark.Controllers.Reports
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkCostSummaryReportLookUpController : TmkReportBaseLookUpController
    {
        private readonly ICostTrackingService<TmkCostTrack> _costTrackingService;

        public TmkCostSummaryReportLookUpController(
            ICostTrackingService<TmkCostTrack> costTrackingService,
                ITmkTrademarkService trademarkService,
                IParentEntityService<TmkArea, TmkAreaCountry> tmkAreaService,
                IParentEntityService<TmkCountry, TmkAreaCountry> tmkCountryService,
                IAttorneyService attorneyRepository,
                IClientService clientService,
                IAgentService agentService,
                IOwnerService ownerService,
                IEntityService<TmkOwner> tmkOwnerService,
                ITmkConflictService conflictService,
                IChildEntityService<TmkTrademark, TmkKeyword> keywordService,
                IEntityService<TmkStandardGood> tmkStandardGoodService,
                IEntityService<TmkTrademarkStatus> trademarkStatusService,
                IEntityService<TmkConflictStatus> conflictStatusService,
                IProductService productService
            ) : base(trademarkService, tmkAreaService, tmkCountryService, attorneyRepository, clientService, agentService, ownerService, tmkOwnerService, conflictService, keywordService, tmkStandardGoodService, trademarkStatusService, conflictStatusService, productService)
        {
            _costTrackingService = costTrackingService;
            TmkTrademarks = _trademarkService.TmkTrademarks.Where(c => _costTrackingService.QueryableList.Any(ct=>ct.TmkId==c.TmkId));
        }

        public async Task<IActionResult> GetCostTypeList(string property, string text, FilterType filterType)
        {
            var costTrackings = _costTrackingService.QueryableList.Where(c => c.CostType != null);

            return Json(await costTrackings.Select(c => new { CostType = c.CostType }).OrderBy(c => c.CostType).Distinct().ToListAsync());
        }
    }
}