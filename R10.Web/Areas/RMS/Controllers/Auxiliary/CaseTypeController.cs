using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.Controllers.Auxiliary
{
    [Area("RMS"), Authorize(Policy = RMSAuthorizationPolicy.CanAccessAuxiliary)]
    public class CaseTypeController : BaseController
    {
        private readonly IEntityService<TmkCaseType> _auxService;

        public CaseTypeController(IEntityService<TmkCaseType> auxService)
        {
            _auxService = auxService;
        }

        public async Task<IActionResult> GetCaseTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "CaseTypeId", "CaseType", "Description" }, requiredRelation);
        }

        public async Task<IActionResult> GetCaseTypesByCountry(string country)
        {
            var caseTypes = _auxService.QueryableList.Where(c => c.CaseTypeCountryLaws.Any(cl => cl.Country == country));
            var list = await caseTypes.Select(c => new { CaseType = c.CaseType, Description = c.Description }).OrderBy(c => c.CaseType).ToListAsync();
            return Json(list);
        }

        [HttpGet()]
        public IActionResult DetailLink(string id)
        {
            return RedirectToAction("DetailLink", "CaseType", new { Area = "Trademark", id = id });
        }
    }
}
