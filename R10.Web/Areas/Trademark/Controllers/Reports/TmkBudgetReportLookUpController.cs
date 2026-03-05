using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Trademark;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.Trademark.Controllers.Reports
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkBudgetReportLookUpController : TmkReportBaseLookUpController
    {
        private readonly IEntityService<TmkBudgetManagement> _auxCriteriaService;
        private readonly ICostTrackingService<TmkCostTrack> _costTrackingService;

        public TmkBudgetReportLookUpController(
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
                IProductService productService,
            IEntityService<TmkBudgetManagement> auxCriteriaService,
            ICostTrackingService<TmkCostTrack> costTrackingService
) : base(trademarkService, tmkAreaService, tmkCountryService, attorneyRepository, clientService, agentService, ownerService, tmkOwnerService, conflictService, keywordService, tmkStandardGoodService, trademarkStatusService, conflictStatusService, productService)
        {
            _auxCriteriaService = auxCriteriaService;
            _costTrackingService = costTrackingService;

            TmkTrademarks = _trademarkService.TmkTrademarks.Where(c => _costTrackingService.QueryableList.Any(ct => ct.TmkId == c.TmkId && (_auxCriteriaService.QueryableList.Any(bm => (bm.Country == null || bm.Country == c.Country) && (bm.CaseType == null || bm.CaseType == c.CaseType) && (bm.CurrencyType == null || bm.CurrencyType == ct.CurrencyType) && bm.FromDate <= ct.InvoiceDate && bm.ToDate >= ct.InvoiceDate))));
        }

        public async Task<IActionResult> GetCostTypeList(string property, string text, FilterType filterType)
        {
            var budgetManagements = _auxCriteriaService.QueryableList.Where(c => c.CostType != null);

            return Json(await budgetManagements.Select(c => new { CostType = c.CostType }).OrderBy(c => c.CostType).Distinct().ToListAsync());
        }
    }
}
