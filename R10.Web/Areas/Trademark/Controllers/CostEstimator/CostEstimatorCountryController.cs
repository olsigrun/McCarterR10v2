using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Kendo.Mvc.Extensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Security;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities.Trademark;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Core.Helpers;
using ActiveQueryBuilder.Core;
using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessCostEstimator)]
    public class CostEstimatorCountryController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IChildEntityService<TmkCostEstimator, TmkCostEstimatorCountry> _costEstCountryService;
        private readonly ITmkCostEstimatorService _costEstimatorService;
        private readonly IParentEntityService<TmkCountry, TmkAreaCountry> _tmkCountryService;
        private readonly IStringLocalizer<CostEstimatorResource> _localizer;
        private readonly IMapper _mapper;
        private readonly ITmkCECountrySetupService _ceCountrySetupService;

        public CostEstimatorCountryController(
            IAuthorizationService authService,
            IChildEntityService<TmkCostEstimator, TmkCostEstimatorCountry> costEstCountryService,
            IParentEntityService<TmkCountry, TmkAreaCountry> tmkCountryService,
            ITmkCostEstimatorService costEstimatorService,
            IStringLocalizer<CostEstimatorResource> localizer, 
            IMapper mapper,
            ITmkCECountrySetupService ceCountrySetupService
            )
        {
            _authService = authService;
            _costEstCountryService = costEstCountryService;
            _costEstimatorService = costEstimatorService;
            _tmkCountryService = tmkCountryService;
            _localizer = localizer;
            _mapper = mapper;
            _ceCountrySetupService = ceCountrySetupService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _costEstCountryService.QueryableList.Where(p => p.KeyId == id).ProjectTo<TmkCostEstimatorCountryViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> GridUpdate(int id,
            [Bind(Prefix = "updated")] IEnumerable<TmkCostEstimatorCountryViewModel> updated,
            [Bind(Prefix = "new")] IEnumerable<TmkCostEstimatorCountryViewModel> added,
            [Bind(Prefix = "deleted")] IEnumerable<TmkCostEstimatorCountryViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                //no delete validation
                var canDelete = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CostEstimatorCanDelete)).Succeeded;
                if (deleted.Any() && !canDelete)
                    return Forbid("Not authorized.");

                //added is handled SaveCountries() below; data is coming popup form;

                var userName = User.GetUserName();

                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                if (updated.Any())
                {
                    var entityIds = updated.Select(d => d.EntityId).ToList();
                    var existingCECountries = await _costEstCountryService.QueryableList.Where(d => entityIds.Contains(d.EntityId)).ToListAsync();

                    var deleteCECountries = new List<TmkCostEstimatorCountry>();
                    if (existingCECountries.Any())
                    {                       
                        foreach (var country in existingCECountries)
                        {
                            if (updated.Any(d => d.EntityId == country.EntityId && d.CECountryId != country.CECountryId))
                            {
                                deleteCECountries.Add(new TmkCostEstimatorCountry() { EntityId = country.EntityId, KeyId = id, Country = country.Country, CECountryId = country.CECountryId });
                            }   
                        }
                    }
                    await _costEstimatorService.AddCountryQuestions(id, userName, updated);

                    if (deleteCECountries.Any(d => d.CECountryId > 0))
                    {
                        await _costEstimatorService.DeleteCountryQuestions(id, userName, deleteCECountries);
                    }
                }

                await _costEstCountryService.Update(id, userName,
                    _mapper.Map<List<TmkCostEstimatorCountry>>(updated),
                    _mapper.Map<List<TmkCostEstimatorCountry>>(added),
                    _mapper.Map<List<TmkCostEstimatorCountry>>(deleted)
                    );                

                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Country has been saved successfully."].ToString() :
                    _localizer["Countries have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorCanDelete)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] TmkCostEstimatorCountryViewModel deleted)
        {
            if (deleted.EntityId >= 0)
            {
                var userName = User.GetUserName();

                //Pull record and use it to delete to avoid weird issue with concurrency
                var deletedCountry = await _costEstCountryService.GetByIdAsync(deleted.EntityId);

                await _costEstimatorService.DeleteCountryQuestions(deleted.KeyId, userName, new List<TmkCostEstimatorCountry>() { deletedCountry });

                await _costEstCountryService.Update(deleted.KeyId, userName, new List<TmkCostEstimatorCountry>(), new List<TmkCostEstimatorCountry>(), new List<TmkCostEstimatorCountry>() { deletedCountry });
                return Ok(new { success = _localizer["Country has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveCountries(int id, List<int> countries, string countrySource, bool isChecked = false)
        {
            var userName = User.GetUserName();
            
            var added = new List<TmkCostEstimatorCountry>();

            added.AddRange(_ceCountrySetupService.TmkCECountrySetups
                                .Select(d => new { d.CECountryId, d.Country, d.CaseType })
                                .AsEnumerable()
                                .Where(d => countries.Contains(d.CECountryId))
                                .Select(d => new TmkCostEstimatorCountry()
                                {
                                    KeyId = id,
                                    CECountryId = d.CECountryId,
                                    Country = d.Country,
                                    CaseType = d.CaseType,                                    
                                    Source = countrySource
                                })
                                .Distinct()
                                .ToList());

            //Generate/delete country-questions
            if (added.Any(d => d.CECountryId > 0))
            {
                await _costEstimatorService.AddCountryQuestions(id, userName, added);
            }

            await _costEstCountryService.Update(id, userName, new List<TmkCostEstimatorCountry>(), added, new List<TmkCostEstimatorCountry>());          

            return Json(new { message = _localizer["Countries have been saved successfully."].ToString() });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            return await GetPicklistData(_costEstCountryService.QueryableList, request, property, text, filterType);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string country, int keyId)
        {
            var costEst = await _costEstimatorService.QueryableList.AsNoTracking().Where(d => d.KeyId == keyId).FirstOrDefaultAsync();
            //Get Application Type
            //0 = Trademark; 1 = PCT National Phase; 2 = EPO Validation
            
            var result = await _ceCountrySetupService.TmkCECountrySetups
                                .Where(d => d.Country == country                                     
                                    && ((costEst.ApplicationType == 0 && d.CaseType != "MPR") || 
                                            (costEst.ApplicationType == 1 && d.CaseType == "MPR")
                                        )
                                    )
                                .Select(i => new {
                                    i.CECountryId,
                                    i.CaseType
                                })
                               .OrderBy(i => i.CaseType).ToDataSourceResultAsync(request);

            return Json(result);
        }
    }
}