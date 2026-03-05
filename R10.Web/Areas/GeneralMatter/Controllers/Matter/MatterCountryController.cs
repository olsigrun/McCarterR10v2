using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Reflection;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class MatterCountryController : BaseController
    {
        private readonly IGMMatterCountryService _matterCountryService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public MatterCountryController(
            IGMMatterCountryService matterCountryService,
            IStringLocalizer<SharedResource> localizer
            )
        {
            _matterCountryService = matterCountryService;
            _localizer = localizer;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _matterCountryService.QueryableList.Where(p => p.MatId == id).ProjectTo<GMMatterCountryViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int id, 
            [Bind(Prefix = "updated")]IEnumerable<GMMatterCountry> updated,
            [Bind(Prefix = "new")]IEnumerable<GMMatterCountry> added, 
            [Bind(Prefix = "deleted")]IEnumerable<GMMatterCountry> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _matterCountryService.Update(id, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Country has been saved successfully."].ToString() :
                    _localizer["Countries have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] GMMatterCountry deleted)
        {
            if (deleted.CtryID >= 0)
            {
                await _matterCountryService.Update(deleted.MatId, User.GetUserName(), new List<GMMatterCountry>(), new List<GMMatterCountry>(), new List<GMMatterCountry>() { deleted });
                return Ok(new { success = _localizer["Country has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var countries = _matterCountryService.QueryableList.Select(c => new { CountryID = c.GMCountry.CountryID, Country = c.Country, CountryName = c.GMCountry.CountryName });

            return await GetPicklistData(countries, request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAreaList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var areas = _matterCountryService.GMMatterCountryAreas.Select(c => new { Area = c.GMArea.Area, Description = c.GMArea.Description });

            return await GetPicklistData(areas, request, property, text, filterType, requiredRelation, false);
        }
    }
}