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
using R10.Web.Helpers;
using R10.Web.Security;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using AutoMapper.QueryableExtensions;
using R10.Web.Areas.Shared.ViewModels;

namespace R10.Web.Areas.Shared.Controllers
{
    [Area("Shared"), Authorize(Policy = SharedAuthorizationPolicy.CanAccessSystem)]
    public class CountryController : BaseController
    {
        private readonly ICountryLookupViewModelService _countryLookupService;

        public CountryController(ICountryLookupViewModelService countryLookupService)
        {
            _countryLookupService = countryLookupService;
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            //return await GetPicklistData(_countryLookupService.Countries, request, property, text, filterType, new string[] { "CountryID", "Country", "CountryName" }, requiredRelation);
            return await GetPicklistData(_countryLookupService.Countries, request, property, text, filterType, requiredRelation, false);
        }

        [HttpGet()]
        public IActionResult DetailLink(string id)
        {
            return RedirectToAction("DetailLink", "Country", new { area = _countryLookupService.CountrySource, id = id });
        }
    }
}