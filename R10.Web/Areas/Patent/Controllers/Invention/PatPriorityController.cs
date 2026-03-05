using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatPriorityController : BaseController
    {
        private readonly IChildEntityService<Invention, PatPriority> _priorityService;
        private readonly ICountryApplicationService _countryApplicationService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public PatPriorityController(
                                    IChildEntityService<Invention, PatPriority> priorityService,
                                    ICountryApplicationService countryApplicationService,
                                    IMapper mapper,
                                    IStringLocalizer<SharedResource> localizer)
        {

            _priorityService = priorityService;
            _countryApplicationService = countryApplicationService;
            _mapper = mapper;
            _localizer = localizer;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _priorityService.QueryableList.Where(p => p.InvId == id).ProjectTo<InventionPriorityViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }
        
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int invId, 
            [Bind(Prefix = "updated")]IEnumerable<InventionPriorityViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<InventionPriorityViewModel> added, 
            [Bind(Prefix = "deleted")]IEnumerable<InventionPriorityViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _priorityService.Update(invId, User.GetUserName(),
                    _mapper.Map<List<PatPriority>>(updated),
                    _mapper.Map<List<PatPriority>>(added),
                    _mapper.Map<List<PatPriority>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Priority country has been saved successfully."].ToString() :
                    _localizer["Priority countries have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] PatPriority deleted)
        {
            if (deleted.PriId >= 0)
            {
                await _priorityService.Update(deleted.InvId, User.GetUserName(), new List<PatPriority>(), new List<PatPriority>(), new List<PatPriority>() { _mapper.Map<PatPriority>(deleted) });
                return Ok(new { success = _localizer["Priority country has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            return await GetPicklistData(_priorityService.QueryableList, request, property, text, filterType);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var countries = _priorityService.QueryableList
                                    .Select(s => new { Country = s.Country, CountryName = s.PriorityCountry.CountryName })
                                    .Distinct().OrderBy(property)
                                    .BuildCriteria(property, text, filterType);
            return await GetPicklistData(countries, request);
        }

 
        public async Task<IActionResult> GetAppNumberAndFilDateList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var applications = _countryApplicationService.CountryApplications
                                     .Select(c => new { c.AppId, c.AppNumber, c.FilDate, c.CaseType, c.Country })
                                    .OrderBy(property)
                                    .BuildCriteria(property, text, filterType);
            applications = applications.Take(5000);
            return await GetPicklistData(applications, request);
        }
    }
}