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
    public class TLUSTTABLookUpController : TmkReportBaseLookUpController
    {
        private IEntityService<TLSearchTTAB> _tlSearchTTABService;
        private IEntityService<TLSearchTTABParty> _tlSearchTTABPartyService;
        private IEntityService<TLSearch> _tlSearchService;
        public TLUSTTABLookUpController(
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
                IEntityService<TLSearchTTAB> tlSearchTTABService,
                IEntityService<TLSearchTTABParty> tlSearchTTABPartyService,
                IEntityService<TLSearch> tlSearchService,
                IEntityService<TmkTrademarkStatus> trademarkStatusService,
                IEntityService<TmkConflictStatus> conflictStatusService,
                IProductService productService
            ) : base(trademarkService, tmkAreaService, tmkCountryService, attorneyRepository, clientService, agentService, ownerService, tmkOwnerService, conflictService, keywordService, tmkStandardGoodService, trademarkStatusService, conflictStatusService, productService)
        {
            _tlSearchTTABService = tlSearchTTABService;
            _tlSearchTTABPartyService = tlSearchTTABPartyService;
            _tlSearchService = tlSearchService;
            TmkTrademarks = _trademarkService.TmkTrademarks.Where(t => _tlSearchTTABService.QueryableList.Any(st=> _tlSearchService.QueryableList.Any(s=>s.TLTmkId==st.TLTmkId && t.TmkId==s.TMSTmkId)));
        }

        public async Task<IActionResult> GetPlaintiffList(string property, string text, FilterType filterType)
        {
            var plaintiffs = _tlSearchTTABPartyService.QueryableList.Where(c=>c.RoleCode=="P");

            return Json(await plaintiffs.Select(c => new { Plaintiff = c.Name }).Distinct().OrderBy(c => c.Plaintiff).ToListAsync());
        }

        public async Task<IActionResult> GetDefendantList(string property, string text, FilterType filterType)
        {
            var defendants = _tlSearchTTABPartyService.QueryableList.Where(c => c.RoleCode == "D");

            return Json(await defendants.Select(c => new { Defendant = c.Name }).Distinct().OrderBy(c => c.Defendant).ToListAsync());
        }

        public async Task<IActionResult> GetTTABStatusList(string property, string text, FilterType filterType)
        {
            var TTABs = _tlSearchTTABService.QueryableList;

            return Json(await TTABs.Select(c => new { Status = c.Status }).Distinct().OrderBy(c => c.Status).ToListAsync());
        }
    }
}