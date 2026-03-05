using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.Trademark.Controllers.Reports
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkStatisticsLookUpController : TmkReportBaseLookUpController
    {

        public TmkStatisticsLookUpController(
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
            TmkTrademarks = _trademarkService.TmkTrademarks.Where(c => 
            c.FilDate != null || c.RegDate != null || c.PubDate!= null
            );
        }

        public IActionResult GetChartTypeList(string property, string text, FilterType filterType, int reportId)
        {
            var list = new List<ChartTypeClass>();
            ChartTypeClass class1 = new ChartTypeClass() { ChartType = 1, ChartTypeText = "Bar" };
            ChartTypeClass class2 = new ChartTypeClass() { ChartType = 2, ChartTypeText = "Stacked Bar" };
            ChartTypeClass class3 = new ChartTypeClass() { ChartType = 3, ChartTypeText = "Line" };
            ChartTypeClass class4 = new ChartTypeClass() { ChartType = 4, ChartTypeText = "Pie" };

            list.Add(class1);
            list.Add(class2);
            list.Add(class3);
            list.Add(class4);
            return Json(list);
        }

        private class ChartTypeClass
        {
            public int ChartType { get; set; }
            public string ChartTypeText { get; set; }
        }
    }
}