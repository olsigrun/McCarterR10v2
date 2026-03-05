using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Api.Models;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using R10.Web.Security;
using OpenIddict.Validation.AspNetCore;
using R10.Core.Exceptions;
using R10.Core;

namespace R10.Web.Api.Patent
{
    [Route("api/patent/[controller]")]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    [ApiController]
    public class CountryApplicationsController : WebApiControllerBase
    {
        private readonly ICountryApplicationViewModelService _applicationViewModelService;
        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly ILogger _logger;
        private readonly IWebApiBaseService<CountryApplicationWebSvc, CountryApplication> _applicationApiService;

        public CountryApplicationsController( 
            ICountryApplicationViewModelService applicationViewModelService,
            ISystemSettings<PatSetting> patSettings,
            ILogger<CountryApplicationsController> logger,
            IWebApiBaseService<CountryApplicationWebSvc, CountryApplication> applicationApiService,
            IEntityService<WebServiceLog> logService
            ) : base(logService)
        {
            _applicationViewModelService = applicationViewModelService;
            _patSettings = patSettings;
            _logger = logger;
            _applicationApiService = applicationApiService;
        }

        /// <summary>
        /// Get country application
        /// GET api/patent/countryapplications/{appid}
        /// </summary>
        /// <param name="id"></param>
        /// <returns>Country application data</returns>
        [HttpGet("{id}")]
        public async Task<IActionResult> Get(int id)
        {
            var data = await _applicationApiService.QueryableList.Where(ca => ca.AppId == id).ProjectTo<CountryApplicationData>().FirstOrDefaultAsync();
            await InitWebService("GetCountryApplication", null, null, DateTime.Now, CPiWebApiStatus.Success, data == null ? 0 : 1);

            return Ok(data);
        }

        /// <summary>
        /// Search country applications
        /// GET api/patent/countryapplications/?startDate={startDate}&endDate={endDate}
        /// </summary>
        /// <param name="criteria"></param>
        /// <returns>Paged list of country application data and the total number of records.</returns>
        [HttpGet]
        public async Task<IActionResult> Get([FromQuery] CountryApplicationCriteria criteria)
        {   
            var settings = await _patSettings.GetSetting();

            if (!criteria.IsValid())
                return BadRequest(criteria.ErrorMessage);            

            var data = _applicationViewModelService.AddCriteria(_applicationApiService.QueryableList, criteria.ToQueryFilter());
            var total = await data.CountAsync();

            await InitWebService("SearchCountryApplications", criteria.StartDate, criteria.EndDate, DateTime.Now, CPiWebApiStatus.Success, total);

            return Ok(new ApiResult<CountryApplicationData>()
            {
                Data = await data.ApplyPaging(criteria.Page, criteria.PageSize, settings.MaxApiPageSize).ProjectTo<CountryApplicationData>().ToListAsync(),
                Total = total
            });
        }

        /// <summary>
        /// Update country application
        /// PATCH api/patent/countryapplications/{appId}
        /// </summary>
        /// <param name="id"></param>
        /// <param name="countryApplication"></param>
        /// <returns></returns>
        [HttpPatch("{id}")]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Update(int id, [FromBody] CountryApplicationWebSvc countryApplication)
        {
            Guard.Against.ModuleNotEnabled((await _patSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("UpdateCountryApplication", null, null, runDate);

            try
            {
                countryApplication.LogId = logId;
                await _applicationApiService.Update(id, countryApplication, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, 1);

                return Ok();
            }
            catch (Exception ex)
            {
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Failed);
                _logger.LogError(ex, ex.Message);

                return BadRequest(ex.Message);
            }
        }

        /// <summary>
        /// Batch update
        /// PATCH api/patent/countryapplications/
        /// </summary>
        /// <param name="countryApplications"></param>
        /// <returns></returns>
        [HttpPatch]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]        
        public async Task<IActionResult> Update([FromBody] List<CountryApplicationWebSvc> countryApplications)
        {
            Guard.Against.ModuleNotEnabled((await _patSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("BatchUpdateCountryApplications", null, null, runDate);

            try
            {
                countryApplications.ForEach(app => app.LogId = logId);
                await _applicationApiService.Update(countryApplications, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, countryApplications.Count);

                return Ok();
            }
            catch (Exception ex)
            {
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Failed);
                _logger.LogError(ex, ex.Message);

                if (ex is WebApiValidationException)
                    return BadRequest(GetWebApiError((WebApiValidationException)ex));

                return BadRequest(ex.Message);
            }
        }

        /// <summary>
        /// Add country application
        /// POST api/patent/countryapplications/
        /// </summary>
        /// <param name="countryApplication"></param>
        /// <returns>New country application and location header</returns>
        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add([FromBody] CountryApplicationWebSvc countryApplication)
        {
            Guard.Against.ModuleNotEnabled((await _patSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("AddCountryApplication", null, null, runDate);

            try
            {
                countryApplication.LogId = logId;
                var id = await _applicationApiService.Add(countryApplication, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, 1);

                var data = await _applicationApiService.QueryableList.Where(ca => ca.AppId == id).ProjectTo<CountryApplicationData>().FirstOrDefaultAsync();
                return CreatedAtAction("Get", new { id = id }, data);
            }
            catch (Exception ex)
            {
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Failed);
                _logger.LogError(ex, ex.Message);

                return BadRequest(ex.Message);
            }
        }

        /// <summary>
        /// Import country applications
        /// POST api/patent/countryapplications/import/
        /// </summary>
        /// <param name="countryApplications"></param>
        /// <returns>Imported country applications</returns>
        [HttpPost("Import")]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Import([FromBody] List<CountryApplicationWebSvc> countryApplications)
        {
            Guard.Against.ModuleNotEnabled((await _patSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("ImportCountryApplications", null, null, runDate);

            try
            {
                countryApplications.ForEach(app => app.LogId = logId);
                var ids = await _applicationApiService.Import(countryApplications, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, countryApplications.Count);

                var data = await _applicationApiService.QueryableList.Where(ca => ids.Contains(ca.AppId)).ProjectTo<CountryApplicationData>().ToListAsync();
                return Ok(data);
            }
            catch (Exception ex)
            {
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Failed);
                _logger.LogError(ex, ex.Message);

                if (ex is WebApiValidationException)
                    return BadRequest(GetWebApiError((WebApiValidationException)ex));

                return BadRequest(ex.Message);
            }
        }
    }
}
