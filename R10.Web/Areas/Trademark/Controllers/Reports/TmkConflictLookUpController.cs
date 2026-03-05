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
    public class TmkConflictLookUpController : TmkReportBaseLookUpController
    {
        public TmkConflictLookUpController(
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
            TmkTrademarks = _trademarkService.TmkTrademarks.Where(c => _conflictService.TmkConflicts.Any(ct => ct.TmkId == c.TmkId));
        }

        public override async Task<IActionResult> GetAgentList(string property, string text, FilterType filterType)
        {
            var confilicts = _conflictService.TmkConflicts;
            var agents = _agentService.QueryableList;
            agents = agents.Where(a => confilicts.Any(t => t.AgentId == a.AgentID));

            //agents = QueryHelper.BuildCriteria(agents, property, text, filterType);
            if (property.Equals("AgentCode"))
                return Json(await agents.Select(a => new { AgentID = a.AgentID, AgentCode = a.AgentCode, AgentName = a.AgentName }).OrderBy(a => a.AgentCode).ToListAsync());
            else
                return Json(await agents.Select(a => new { AgentID = a.AgentID, AgentCode = a.AgentCode, AgentName = a.AgentName }).OrderBy(a => a.AgentName).ToListAsync());
        }
    }
}