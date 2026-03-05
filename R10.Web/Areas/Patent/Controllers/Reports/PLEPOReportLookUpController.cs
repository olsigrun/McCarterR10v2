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
    public class PLEPOReportLookUpController : PatReportBaseLookUpController
    {
        private readonly IRTSService _rtsService;
        public PLEPOReportLookUpController(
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
            CountryApplications = applicationService.CountryApplications.Where(c => c.Country.ToLower().Equals("EP".ToLower()));
            Inventions = inventionService.QueryableList.Where(i => CountryApplications.Any(ca => ca.InvId == i.InvId));
        }

        public async Task<IActionResult> GetApplicantList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetApplicants(0)).Select(c => new { Applicant = c.Name }).Distinct().Where(c => c.Applicant != null).OrderBy(c => c.Applicant).ToList());
        }

        public async Task<IActionResult> GetApplAddressList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetApplicants(0)).Select(c => new { ApplAddress = c.Address }).Distinct().Where(c => c.ApplAddress != null).OrderBy(c => c.ApplAddress).ToList());
        }

        public async Task<IActionResult> GetApplCountryList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetApplicants(0)).Select(c => new { ApplCountry = c.Country }).Distinct().Where(c => c.ApplCountry != null).OrderBy(c => c.ApplCountry).ToList());
        }

        public async Task<IActionResult> GetInventorNameList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetInventors(0)).Select(c => new { Inventor = c.Name }).Distinct().Where(c => c.Inventor != null).OrderBy(c => c.Inventor).ToList());
        }

        public async Task<IActionResult> GetInvAddressList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetInventors(0)).Select(c => new { InvAddress = c.Address }).Distinct().Where(c => c.InvAddress != null).OrderBy(c => c.InvAddress).ToList());
        }

        public async Task<IActionResult> GetInvCountryList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetInventors(0)).Select(c => new { InvCountry = c.Country }).Distinct().Where(c => c.InvCountry != null).OrderBy(c => c.InvCountry).ToList());
        }

        public async Task<IActionResult> GetRepNameList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetAgents(0)).Select(c => new { RepName = c.Agent }).Distinct().Where(c => c.RepName != null).OrderBy(c => c.RepName).ToList());
        }

        public async Task<IActionResult> GetRepCountryList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetAgents(0)).Select(c => new { RepCountry = c.AgentCountry }).Distinct().Where(c => c.RepCountry != null).OrderBy(c => c.RepCountry).ToList());
        }

        public async Task<IActionResult> GetIPClassList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetIPClasses(0)).Select(c => new { IPClass = c.IPClass }).Distinct().Where(c => c.IPClass != null).OrderBy(c => c.IPClass).ToList());
        }

        public async Task<IActionResult> GetExamActionList(string property, string text, FilterType filterType)
        {
            var rtsSearches = _rtsService.RTSSearchRecords.Where(c => CountryApplications.Any(d => d.AppId == c.PMSAppId));
            return Json(await _rtsService.RTSSearchActions.Where(c => rtsSearches.Any(d => d.PLAppId == c.PLAppId)).Select(c => new { ExamAction = c.SearchAction }).Distinct().Where(c => c.ExamAction != null).OrderBy(c => c.ExamAction).ToListAsync());
        }

        public async Task<IActionResult> GetPrioCountryList(string property, string text, FilterType filterType)
        {
            return Json((await _rtsService.GetPriorities(0)).Select(c => new { PrioCountry = c.PrioCountry }).Distinct().Where(c => c.PrioCountry != null).OrderBy(c => c.PrioCountry).ToList());
        }
    }
}
