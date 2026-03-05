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
    public class PLUSReportLookUpController : PatReportBaseLookUpController
    {
        private readonly IRTSService _rtsService;

        public PLUSReportLookUpController(
            IMultipleEntityService<Invention, PatInventorInv> patInventorInvService,
            IMultipleEntityService<PatInventorApp> patInventorAppService,
            IMultipleEntityService<Invention, PatOwnerInv> patOwnerInvService,
            IMultipleEntityService<PatOwnerApp> patOwnerAppService,
            IPatInventorService inventorService,
            IChildEntityService<Invention, PatKeyword> keywordService,
            IParentEntityService<PatArea, PatAreaCountry> patAreaService,
            IInventionService inventionService,
            ICountryApplicationService applicationService,
            IRTSService rtsService,
            ISystemSettings<PatSetting> settings,
            IEntityService<PatDisclosureStatus> disclosureStatusService,
            IEntityService<PatApplicationStatus> applicationStatusService,
            IProductService productService
) : base(patInventorInvService, patInventorAppService, patOwnerInvService, patOwnerAppService, inventorService, keywordService, patAreaService, inventionService, applicationService, settings, disclosureStatusService, applicationStatusService, productService)
        {
            _rtsService = rtsService;
            CountryApplications = applicationService.CountryApplications.Where(c => c.Country.ToLower().Equals("US".ToLower()));
            Inventions = inventionService.QueryableList.Where(i => CountryApplications.Any(ca => ca.InvId == i.InvId));
        }



        public async Task<IActionResult> GetExaminerList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetBiblioUSs(0)).Select(c => new { Examiner = c.Examiner }).Distinct().Where(c => c.Examiner != null).OrderBy(c => c.Examiner).ToList());
        }

        public async Task<IActionResult> GetGroupArtList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetBiblioUSs(0)).Select(c => new { GroupArt = c.GroupArtUnit }).Distinct().Where(c => c.GroupArt != null).OrderBy(c => c.GroupArt).ToList());
        }

        public async Task<IActionResult> GetConfirmationList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetBiblioUSs(0)).Select(c => new { Confirmation = c.ConfirmNo }).Distinct().Where(c => c.Confirmation != null).OrderBy(c => c.Confirmation).ToList());
        }

        public async Task<IActionResult> GetClassList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetBiblioUSs(0)).Select(c => new { Class = c.Class }).Distinct().Where(c => c.Class != null).OrderBy(c => c.Class).ToList());
        }

        public async Task<IActionResult> GetCorrespondenceList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetCorrespondences(0)).Select(c => new { Correspondence = c.Correspondence }).Distinct().Where(c => c.Correspondence != null).OrderBy(c => c.Correspondence).ToList());
        }

        public async Task<IActionResult> GetDocDescriptionList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetIFWs(0)).Select(c => new { DocDescription = c.Description }).Distinct().Where(c => c.DocDescription != null).OrderBy(c => c.DocDescription).ToList());
        }

        public async Task<IActionResult> GetTranDescList(string property, string text, FilterType filterType)
        {
            var rtsSearches = _rtsService.RTSSearchRecords.Where(c => CountryApplications.Any(d => d.AppId == c.PMSAppId));
            return Json(await _rtsService.RTSSearchActions.Where(c => rtsSearches.Any(d => d.PLAppId == c.PLAppId)).Select(c => new { TranDesc = c.SearchAction }).Distinct().Where(c => c.TranDesc != null).OrderBy(c => c.TranDesc).ToListAsync());
        }
    }
}
