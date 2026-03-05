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
    public class CountryController : BaseController
    {
        private readonly IParentEntityService<TmkCountry, TmkAreaCountry> _tmkCountryService;

        public CountryController(IParentEntityService<TmkCountry, TmkAreaCountry> tmkCountryService)
        {
            _tmkCountryService = tmkCountryService;
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_tmkCountryService.QueryableList, request, property, text, filterType, new string[] { "Country", "CountryName" }, requiredRelation);
        }

        [HttpGet()]
        public IActionResult DetailLink(string id)
        {
            return RedirectToAction("DetailLink", "Country", new { Area = "Trademark", id = id });
        }
    }
}
