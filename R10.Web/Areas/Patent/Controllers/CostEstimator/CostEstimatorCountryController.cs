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
using R10.Core.Entities.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Core.Helpers;
using ActiveQueryBuilder.Core;
using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostEstimator)]
    public class CostEstimatorCountryController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IChildEntityService<PatCostEstimator, PatCostEstimatorCountry> _costEstCountryService;
        private readonly IPatCostEstimatorService _costEstimatorService;
        private readonly IParentEntityService<PatCountry, PatAreaCountry> _patCountryService;
        private readonly IStringLocalizer<CostEstimatorResource> _localizer;
        private readonly IMapper _mapper;
        private readonly IPatCECountrySetupService _ceCountrySetupService;

        public CostEstimatorCountryController(
            IAuthorizationService authService,
            IChildEntityService<PatCostEstimator, PatCostEstimatorCountry> costEstCountryService,
            IParentEntityService<PatCountry, PatAreaCountry> patCountryService,
            IPatCostEstimatorService costEstimatorService,
            IStringLocalizer<CostEstimatorResource> localizer, 
            IMapper mapper,
            IPatCECountrySetupService ceCountrySetupService
            )
        {
            _authService = authService;
            _costEstCountryService = costEstCountryService;
            _costEstimatorService = costEstimatorService;
            _patCountryService = patCountryService;
            _localizer = localizer;
            _mapper = mapper;
            _ceCountrySetupService = ceCountrySetupService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _costEstCountryService.QueryableList.Where(p => p.KeyId == id).ProjectTo<PatCostEstimatorCountryViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> GridUpdate(int id,
            [Bind(Prefix = "updated")] IEnumerable<PatCostEstimatorCountryViewModel> updated,
            [Bind(Prefix = "new")] IEnumerable<PatCostEstimatorCountryViewModel> added,
            [Bind(Prefix = "deleted")] IEnumerable<PatCostEstimatorCountryViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                //no delete validation
                var canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CostEstimatorCanDelete)).Succeeded;
                if (deleted.Any() && !canDelete)
                    return Forbid("Not authorized.");

                var userName = User.GetUserName();

                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var newCECountryIds = new List<int>();
                var deleteEntityIds = new List<int>();

                var newAdded = added.ToList();
                newAdded.AddRange(updated.Where(d => d.EntityId == 0).ToList());

                var tempUpdated = updated.Where(d => d.EntityId > 0).ToList();
                if (tempUpdated.Any())
                {
                    var entityIds = tempUpdated.Select(d => d.EntityId).ToList();
                    var existingCECountries = await _costEstCountryService.QueryableList.Where(d => entityIds.Contains(d.EntityId)).ToListAsync();

                    if (existingCECountries.Any())
                    {                       
                        foreach (var country in existingCECountries)
                        {
                            if (tempUpdated.Any(d => d.EntityId == country.EntityId && d.CECountryId != country.CECountryId))
                                deleteEntityIds.Add(country.EntityId);
                        }
                    }
                    newCECountryIds.AddRange(tempUpdated.Select(d => d.CECountryId ?? 0).Distinct().ToList());
                }

                if (newAdded.Any())
                {
                    newAdded.ForEach(d => { d.KeyId = id; });
                    newCECountryIds.AddRange(newAdded.Select(d => d.CECountryId ?? 0).Distinct().ToList());
                }

                await _costEstCountryService.Update(id, userName,
                    _mapper.Map<List<PatCostEstimatorCountry>>(tempUpdated),
                    _mapper.Map<List<PatCostEstimatorCountry>>(newAdded),
                    _mapper.Map<List<PatCostEstimatorCountry>>(deleted)
                    );                

                if (newCECountryIds.Any())
                    await _costEstimatorService.AddCountryQuestions(id, userName, newCECountryIds.Where(d => d > 0).Distinct().ToList());

                if (deleteEntityIds.Any())
                    await _costEstimatorService.DeleteCountryQuestions(id, userName, deleteEntityIds);

                var success = deleted.Count() + tempUpdated.Count() + added.Count() == 1 ?
                    _localizer["Country has been saved successfully."].ToString() :
                    _localizer["Countries have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorCanDelete)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] PatCostEstimatorCountryViewModel deleted)
        {
            if (deleted.EntityId >= 0)
            {
                var userName = User.GetUserName();
                //Pull record and use it to delete to avoid weird issue with concurrency
                var deletedCountry = await _costEstCountryService.GetByIdAsync(deleted.EntityId);

                await _costEstimatorService.DeleteCountryQuestions(deleted.KeyId, userName, new List<int>() { deleted.EntityId });

                await _costEstCountryService.Update(deleted.KeyId, userName, new List<PatCostEstimatorCountry>(), new List<PatCostEstimatorCountry>(), new List<PatCostEstimatorCountry>() { deletedCountry });                

                return Ok(new { success = _localizer["Country has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveCountries(int id, List<int> countries, string countrySource, bool isChecked = false)
        {
            var userName = User.GetUserName();
            
            var added = new List<PatCostEstimatorCountry>();

            added.AddRange(_ceCountrySetupService.PatCECountrySetups
                                .Select(d => new { d.CECountryId, d.Country, d.CaseType, d.EntityStatus })
                                .AsEnumerable()
                                .Where(d => countries.Contains(d.CECountryId))
                                .Select(d => new PatCostEstimatorCountry()
                                {
                                    KeyId = id,
                                    CECountryId = d.CECountryId,
                                    Country = d.Country,
                                    CaseType = d.CaseType,
                                    EntityStatus = d.EntityStatus,
                                    Source = countrySource
                                })
                                .Distinct()
                                .ToList());

            //Generate/delete country-questions
            if (added.Any(d => d.CECountryId > 0))
                await _costEstimatorService.AddCountryQuestions(id, userName, added.Where(d => d.CECountryId > 0).Select(d => d.CECountryId ?? 0).ToList());

            //Handle EPO/PCT checkboxes
            if (countrySource == "EPO" || countrySource == "PCT")
            {
                var costEstimator = await _costEstimatorService.GetByIdAsync(id);
                if (countrySource == "EPO")
                {
                    costEstimator.FileEPO = isChecked;
                }
                else if (countrySource == "PCT")
                {
                    costEstimator.FilePCT = isChecked;
                }
                await _costEstimatorService.Update(costEstimator);
            }

            await _costEstCountryService.Update(id, userName, new List<PatCostEstimatorCountry>(), added, new List<PatCostEstimatorCountry>());          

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
            //0 = Patent; 1 = PCT National Phase; 2 = EPO Validation
            //0 = Large Entity; 1 = Small Entity; 2 = Micro Entity
            var entityStatus = costEst.Applicant == 0 ? "LE" : costEst.Applicant == 1 ? "SE" : costEst.Applicant == 2 ? "ME" : "";

            var result = await _ceCountrySetupService.PatCECountrySetups
                                .Where(d => d.Country == country 
                                    && (string.IsNullOrEmpty(d.EntityStatus) || d.EntityStatus == entityStatus)
                                    && ((costEst.ApplicationType == 0 && d.CaseType != "PCT" && d.CaseType != "EPC" && d.CaseType != "EPP") || 
                                            (costEst.ApplicationType == 1 && d.CaseType == "PCT") || 
                                            (costEst.ApplicationType == 2 && (d.CaseType == "EPC" || d.CaseType == "EPP"))
                                        )
                                    )
                                .Select(i => new {
                                    i.CECountryId,
                                    i.CaseType,
                                    i.EntityStatus,
                                    CaseTypeEntityStatus = i.CaseType + (!string.IsNullOrEmpty(i.EntityStatus) ? " - " : "") + i.EntityStatus
                                })
                               .OrderBy(i => i.CaseType).ThenBy(i => i.EntityStatus).ToDataSourceResultAsync(request);

            return Json(result);
        }
    }
}