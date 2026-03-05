using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatStatisticsLookUpController : PatReportBaseLookUpController
    {

        public PatStatisticsLookUpController(
            IMultipleEntityService<Invention, PatInventorInv> patInventorInvService,
            IMultipleEntityService<PatInventorApp> patInventorAppService,
            IMultipleEntityService<Invention, PatOwnerInv> patOwnerInvService,
            IMultipleEntityService<PatOwnerApp> patOwnerAppService,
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
            CountryApplications = applicationService.CountryApplications.Where(c => c.FilDate!=null||c.IssDate!=null||c.PubDate != null);
            //Inventions = inventionService.QueryableList.Where(i => CountryApplications.Any(ca => ca.InvId == i.InvId));
        }

        public IActionResult GetChartTypeList(string property, string text, FilterType filterType, int reportId)
        {
            var list = new List<ChartTypeClass>();
            ChartTypeClass class1 = new ChartTypeClass() { ChartType = 1, ChartTypeText = "Bar"};
            ChartTypeClass class2 = new ChartTypeClass() { ChartType = 2, ChartTypeText = "Stacked Bar" };
            ChartTypeClass class3 = new ChartTypeClass() { ChartType = 3, ChartTypeText = "Line" };
            ChartTypeClass class4 = new ChartTypeClass() { ChartType = 4, ChartTypeText = "Pie" };

            list.Add(class1);
            list.Add(class2);
            list.Add(class3);
            list.Add(class4);
            return Json(list);
        }

        private class ChartTypeClass
        {
            public int ChartType { get; set; }
            public string ChartTypeText { get; set; }
        }
    }
}