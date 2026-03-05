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

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatDisclosureStatusLookUpController : PatReportBaseLookUpController
    {
        public PatDisclosureStatusLookUpController(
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
        }

        //public async Task<IActionResult> GetLowCaseNumberList(string property, string text, FilterType filterType)
        //{
        //    var inventions = _inventionService.QueryableList;

        //    return Json(await inventions.Select(c => new { LowCaseNumber = c.CaseNumber }).OrderBy(c => c.LowCaseNumber).Distinct().ToListAsync());
        //}

        //public async Task<IActionResult> GetHighCaseNumberList(string property, string text, FilterType filterType)
        //{
        //    var inventions = _inventionService.QueryableList;

        //    return Json(await inventions.Select(c => new { HighCaseNumber = c.CaseNumber }).OrderBy(c => c.HighCaseNumber).Distinct().ToListAsync());
        //}
    }
}