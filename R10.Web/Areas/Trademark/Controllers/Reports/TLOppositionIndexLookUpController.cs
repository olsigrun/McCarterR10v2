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
    public class TLOppositionIndexLookUpController : TmkReportBaseLookUpController
    {
        private IEntityService<TLSearch> _tlSearchService;
        private IEntityService<TLSearchAction> _tlSearchActionService;
        public TLOppositionIndexLookUpController(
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
                IEntityService<TLSearch> tlSearchService,
                IEntityService<TLSearchAction> tlSearchActionService,
                IEntityService<TmkTrademarkStatus> trademarkStatusService,
                IEntityService<TmkConflictStatus> conflictStatusService,
                IProductService productService
            ) : base(trademarkService, tmkAreaService, tmkCountryService, attorneyRepository, clientService, agentService, ownerService, tmkOwnerService, conflictService, keywordService, tmkStandardGoodService, trademarkStatusService, conflictStatusService, productService)
        {
            _tlSearchService = tlSearchService;
            _tlSearchActionService = tlSearchActionService;
            TmkTrademarks = _trademarkService.TmkTrademarks.Where(t => _tlSearchActionService.QueryableList.Any(sa => sa.SearchAction.Contains("oppo") && _tlSearchService.QueryableList.Any(s => s.TLTmkId == sa.TLTmkId && t.TmkId == s.TMSTmkId)));
        }
    }
}