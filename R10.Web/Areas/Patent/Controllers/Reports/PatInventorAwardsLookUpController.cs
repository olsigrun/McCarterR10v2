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
    public class PatInventorAwardsLookUpController : PatReportBaseLookUpController
    {
        private readonly IEntityService<PatInventorAppAward> _awardService;
        private readonly IEntityService<PatInventorDMSAward> _awardDMSService;
        private readonly IEntityService<PatInventorAwardType> _awardTypeService;

        public PatInventorAwardsLookUpController(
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
            IEntityService<PatInventorAppAward> awardService,
            IEntityService<PatInventorDMSAward> awardDMSService,
            IEntityService<PatInventorAwardType> awardTypeService,
            IProductService productService
) : base(patInventorInvService, patInventorAppService, patOwnerInvService, patOwnerAppService, inventorService, keywordService, patAreaService, inventionService, applicationService, settings, disclosureStatusService, applicationStatusService, productService)
        {
            _awardService = awardService;
            _awardDMSService = awardDMSService;
            _awardTypeService = awardTypeService;
            CountryApplications = applicationService.CountryApplications.Where(c => _awardService.QueryableList.Any(a => a.AppId == c.AppId));
            Inventions = inventionService.QueryableList.Where(i => CountryApplications.Any(ca => ca.InvId == i.InvId));
        }

        public async Task<IActionResult> GetAwardTypeList(string property, string text, FilterType filterType)
        {
            var awardTypes = _awardTypeService.QueryableList;
            return Json(await awardTypes.Select(c => new { AwardType = c.AwardType }).OrderBy(c => c.AwardType).ToListAsync());
        }

        public override async Task<IActionResult> GetInventorList(string property, string text, FilterType filterType)
        {
            var inventors = _inventorService.QueryableList.Where(i=> _awardService.QueryableList.Any(a => a.InventorID == i.InventorID) || _awardDMSService.QueryableList.Any(a => a.InventorID == i.InventorID));
           
            return Json(await inventors.Select(c => new { InventorID = c.InventorID, Inventor = c.Inventor }).OrderBy(c => c.Inventor).ToListAsync());
        }

    }
}
