using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Interfaces;
using R10.Core.Interfaces.GeneralMatter;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class GMBudgetReportLookUpController : GMReportBaseLookUpController
    {
        private readonly IEntityService<GMBudgetManagement> _auxCriteriaService;
        private readonly ICostTrackingService<GMCostTrack> _costTrackingService;

        public GMBudgetReportLookUpController(
            IParentEntityService<GMArea, GMAreaCountry> gmAreaService,
            IParentEntityService<GMCountry, GMAreaCountry> gmCountryService,
            IGMMatterCountryService matterCountryService,
            IMultipleEntityService<GMMatter, GMMatterAttorney> matterAttorneyService,
            IAttorneyService attorneyRepository,
                IClientService clientService,
                IAgentService agentService,
            IGMMatterService gmMatterService,
            IEntityService<GMMatterStatus> matterStatusService,
            IChildEntityService<GMMatter, GMMatterKeyword> keywordService,
            IEntityService<GMBudgetManagement> auxCriteriaService,
            ICostTrackingService<GMCostTrack> costTrackingService,
            IProductService productService,
            IChildEntityService<GMMatter, GMProduct> matterProductService
            ) : base(gmAreaService, gmCountryService, matterCountryService, matterAttorneyService, attorneyRepository, clientService, agentService, gmMatterService, matterStatusService, keywordService, productService, matterProductService)
        {
            _auxCriteriaService = auxCriteriaService;
            _costTrackingService = costTrackingService;

            GMMatters = gmMatterService.QueryableList.Where(c => _costTrackingService.QueryableList.Any(ct => ct.MatId == c.MatId && (_auxCriteriaService.QueryableList.Any(bm => (bm.Country == null || matterCountryService.QueryableList.Any(mc=> mc.MatId==c.MatId && bm.Country == mc.Country)) && (bm.MatterType == null || bm.MatterType == c.MatterType) && (bm.CurrencyType == null || bm.CurrencyType == ct.CurrencyType) && bm.FromDate <= ct.InvoiceDate && bm.ToDate >= ct.InvoiceDate))));
        }

        public async Task<IActionResult> GetCostTypeList(string property, string text, FilterType filterType)
        {
            var budgetManagements = _auxCriteriaService.QueryableList.Where(c => c.CostType != null);

            return Json(await budgetManagements.Select(c => new { CostType = c.CostType }).OrderBy(c => c.CostType).Distinct().ToListAsync());
        }
    }
}
