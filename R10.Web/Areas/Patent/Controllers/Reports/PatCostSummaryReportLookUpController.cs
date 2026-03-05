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
    public class PatCostSummaryReportLookUpController : PatReportBaseLookUpController
    {
        private readonly IRTSService _rtsService;
        private readonly ICostTrackingService<PatCostTrack> _costTrackingService;

        public PatCostSummaryReportLookUpController(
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
            ICostTrackingService<PatCostTrack> costTrackingService,
            IRTSService rtsService,
            ISystemSettings<PatSetting> settings,
            IEntityService<PatDisclosureStatus> disclosureStatusService,
            IEntityService<PatApplicationStatus> applicationStatusService,
            IProductService productService
) : base(patInventorInvService, patInventorAppService, patOwnerInvService, patOwnerAppService, inventorService, keywordService, patAreaService, inventionService, applicationService, settings, disclosureStatusService, applicationStatusService, productService)
        {
            _rtsService = rtsService;
            _costTrackingService = costTrackingService;
            CountryApplications = applicationService.CountryApplications.Where(c => _costTrackingService.QueryableList.Any(ct => ct.AppId == c.AppId));
            Inventions = inventionService.QueryableList.Where(i => CountryApplications.Any(ca => ca.InvId == i.InvId));
        }

        public async Task<IActionResult> GetGroupArtUnitList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetBiblioUSs(0)).Select(c => new { GroupArtUnit = c.GroupArtUnit }).Distinct().Where(c => c.GroupArtUnit != null).OrderBy(c => c.GroupArtUnit).ToList());
        }

        public async Task<IActionResult> GetCostTypeList(string property, string text, FilterType filterType)
        {
            var costTrackings = _costTrackingService.QueryableList.Where(c => c.CostType != null);

            return Json(await costTrackings.Select(c => new { CostType = c.CostType }).OrderBy(c => c.CostType).Distinct().ToListAsync());
        }
    }
}