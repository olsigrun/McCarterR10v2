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
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatInventorIndexLookUpController : PatReportBaseLookUpController
    {

        public PatInventorIndexLookUpController(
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
            IProductService productService
) : base(patInventorInvService, patInventorAppService, patOwnerInvService, patOwnerAppService, inventorService, keywordService, patAreaService, inventionService, applicationService, settings, disclosureStatusService, applicationStatusService, productService)
        {
            Inventions = inventionService.QueryableList.Where(i => patInventorInvService.QueryableList.Any(ii => ii.InvId == i.InvId));
            CountryApplications = applicationService.CountryApplications.Where(ca => inventionService.QueryableList.Any(i => i.InvId == ca.InvId));
        }
        public override async Task<IActionResult> GetInventorList(string property, string text, FilterType filterType)
        {
            var inventors = _inventorService.QueryableList;
            var inventorInvs = _patInventorInvService.QueryableList;
            inventors = inventors.Where(c => inventorInvs.Any(a => Inventions.Any(i => a.InventorID == c.InventorID && i.InvId == a.InvId)));

            return Json(await inventors.Select(c => new { InventorID = c.InventorID, Inventor = c.Inventor }).OrderBy(c => c.Inventor).ToListAsync());
        }
    }
}