using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers.Reports
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatBudgetReportLookUpController : PatReportBaseLookUpController
    {
        private readonly IEntityService<PatBudgetManagement> _auxCriteriaService;
        private readonly ICostTrackingService<PatCostTrack> _costTrackingService;

        public PatBudgetReportLookUpController(
            IMultipleEntityService<Invention, PatInventorInv> patInventorInvService,
            IMultipleEntityService<PatInventorApp> patInventorAppService,
            IMultipleEntityService<Invention, PatOwnerInv> patOwnerInvService,
            IMultipleEntityService<PatOwnerApp> patOwnerAppService,
            //IEntityService<PatInventor> inventorService,
            IPatInventorService inventorService,
            IChildEntityService<Invention, PatKeyword> keywordService,
            IParentEntityService<PatArea, PatAreaCountry> patAreaService,
            IInventionService inventionService,
            ICountryApplicationService applicationService,
            ISystemSettings<PatSetting> settings,
            IEntityService<PatDisclosureStatus> disclosureStatusService,
            IEntityService<PatApplicationStatus> applicationStatusService,
            IProductService productService,
            IEntityService<PatBudgetManagement> auxCriteriaService,
            ICostTrackingService<PatCostTrack> costTrackingService
) : base(patInventorInvService, patInventorAppService, patOwnerInvService, patOwnerAppService, inventorService, keywordService, patAreaService, inventionService, applicationService, settings, disclosureStatusService, applicationStatusService, productService)
        {
            _auxCriteriaService = auxCriteriaService;
            _costTrackingService = costTrackingService;

            CountryApplications = applicationService.CountryApplications.Where(c => _costTrackingService.QueryableList.Any(ct => ct.AppId == c.AppId && (_auxCriteriaService.QueryableList.Any(bm => (bm.Country == null || bm.Country == c.Country) && (bm.CaseType == null || bm.CaseType == c.CaseType) && (bm.CurrencyType == null || bm.CurrencyType == ct.CurrencyType) && bm.FromDate <= ct.InvoiceDate && bm.ToDate >= ct.InvoiceDate))));
            Inventions = inventionService.QueryableList.Where(i => CountryApplications.Any(ca => ca.InvId == i.InvId));
        }

        public async Task<IActionResult> GetCostTypeList(string property, string text, FilterType filterType)
        {
            var budgetManagements = _auxCriteriaService.QueryableList.Where(c => c.CostType != null);

            return Json(await budgetManagements.Select(c => new { CostType = c.CostType }).OrderBy(c => c.CostType).Distinct().ToListAsync());
        }
    }
}
