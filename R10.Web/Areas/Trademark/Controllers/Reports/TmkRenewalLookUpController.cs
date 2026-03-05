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
    public class TmkRenewalLookUpController : TmkReportBaseLookUpController
    {
        public TmkRenewalLookUpController(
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
                IActionDueService<TmkActionDue, TmkDueDate> actionDueService,
                IDueDateService<TmkActionDue, TmkDueDate> dueDateService,
                IProductService productService
            ) : base(trademarkService, tmkAreaService, tmkCountryService, attorneyRepository, clientService, agentService, ownerService, tmkOwnerService, conflictService, keywordService, tmkStandardGoodService, trademarkStatusService, conflictStatusService, productService)
        {
            TmkTrademarks = _trademarkService.TmkTrademarks.Where(t =>
            //actionDueService.QueryableList.Any(ad => dueDateService.QueryableList.Any(dd => t.TmkId == ad.TmkId && ad.ActId == dd.ActId && dd.DateTaken == null && (dd.Indicator.ToLower().Equals("Ren/Due".ToLower()) || dd.ActionDue.ToLower().Equals("Aff of Use - 6 Year".ToLower()) || dd.ActionDue.ToLower().Equals("Sec. 71 Aff of Use - 10 Year".ToLower()))))
            t.LastRenewalDate != null
            || 
            t.NextRenewalDate != null
            );
        }

    }
}