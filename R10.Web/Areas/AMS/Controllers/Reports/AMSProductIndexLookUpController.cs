using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Controllers.Reports
{
    public class AMSProductIndexLookUpController : AMSReportBaseLookUpController
    {
        private IAMSMainService _amsMainService;

        private IQueryable<AMSMain> AMSMains;
        public AMSProductIndexLookUpController(IAMSDueService amsDueService,
            ClaimsPrincipal user,
            IMultipleEntityService<PatOwnerApp> patOwnerAppService,
            IAMSMainService amsMainService,
            IChildEntityService<AMSMain, AMSProduct> amsProductService
            ) : base(amsDueService, user, patOwnerAppService, amsProductService)
        {
            _amsMainService = amsMainService;

            AMSMains = _amsMainService.QueryableList.Where(c => _amsProductService.QueryableList.Any(d => d.AnnID == c.AnnID));
        }

        public override async Task<IActionResult> GetClientList(string property, string text, FilterType filterType)
        {
            if (property.Equals("ClientCode"))
                return Json(await AMSMains.Select(c => new { ClientCode = c.CPIClient, ClientName = c.Client.ClientName }).Where(c => !String.IsNullOrWhiteSpace(c.ClientCode)).Distinct().OrderBy(c => c.ClientCode).ToListAsync());
            else
                return Json(await AMSMains.Select(c => new { ClientCode = c.CPIClient, ClientName = c.Client.ClientName }).Where(c => !String.IsNullOrWhiteSpace(c.ClientCode) && !String.IsNullOrWhiteSpace(c.ClientName)).Distinct().OrderBy(c => c.ClientName).ToListAsync());
        }

        public override async Task<IActionResult> GetAttorneyList(string property, string text, FilterType filterType)
        {
            if (property.Equals("AttorneyCode"))
                return Json(await AMSMains.Select(c => new { AttorneyCode = c.CPIAttorney, AttorneyName = c.Attorney.AttorneyName }).Where(c => !String.IsNullOrWhiteSpace(c.AttorneyCode)).Distinct().OrderBy(c => c.AttorneyCode).ToListAsync());
            else
                return Json(await AMSMains.Select(c => new { AttorneyCode = c.CPIAttorney, AttorneyName = c.Attorney.AttorneyName }).Where(c => !String.IsNullOrWhiteSpace(c.AttorneyCode) && !String.IsNullOrWhiteSpace(c.AttorneyName)).Distinct().OrderBy(c => c.AttorneyName).ToListAsync());
        }

        public override async Task<IActionResult> GetRespOfficeList(string property, string text, string systemType, FilterType filterType, string requiredRelation = "")
        {
            return Json(await AMSMains.Select(c => new { RespOffice = c.CPIClientCode }).Distinct().Where(c => !String.IsNullOrWhiteSpace(c.RespOffice)).OrderBy(c => c.RespOffice).ToListAsync());
        }
    }
}
