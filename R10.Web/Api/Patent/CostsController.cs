using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Validation.AspNetCore;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Interfaces;
using R10.Core.Services;
using R10.Web.Api.Models;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;

namespace R10.Web.Api.Patent
{
    [Route("api/patent/[controller]")]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    [ApiController]
    public class CostsController : WebApiControllerBase
    {
        private readonly IPatCostTrackingViewModelService _costTrackingViewModelService;
        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly ILogger _logger;
        private readonly IWebApiBaseService<PatCostTrackWebSvc, PatCostTrack> _costTrackingApiService;

        public CostsController(
            IPatCostTrackingViewModelService costTrackingViewModelService, 
            ISystemSettings<PatSetting> patSettings, 
            ILogger<CostsController> logger, 
            IWebApiBaseService<PatCostTrackWebSvc, PatCostTrack> costTrackingApiService,
            IEntityService<WebServiceLog> logService) : base(logService)
        {
            _costTrackingViewModelService = costTrackingViewModelService;
            _patSettings = patSettings;
            _logger = logger;
            _costTrackingApiService = costTrackingApiService;
        }

        /// <summary>
        /// Get cost tracking
        /// GET api/patent/costs/{costTrackId}
        /// </summary>
        /// <param name="id"></param>
        /// <returns>Cost tracking data</returns>
        [HttpGet("{id}")]
        public async Task<IActionResult> Get(int id)
        {
            var data = await _costTrackingApiService.QueryableList.Where(c => c.CostTrackId == id).ProjectTo<PatCostTrackingData>().FirstOrDefaultAsync();
            await InitWebService("GetCostTracking", null, null, DateTime.Now, CPiWebApiStatus.Success, data == null ? 0 : 1);

            return Ok(data);
        }

        /// <summary>
        /// Search cost tracking
        /// GET api/patent/costs/?startDate={startDate}&endDate={endDate}
        /// </summary>
        /// <param name="criteria"></param>
        /// <returns>Paged list of cost tracking data and the total number of records.</returns>
        [HttpGet]
        public async Task<IActionResult> Get([FromQuery] PatCostTrackingCriteria criteria)
        {
            var settings = await _patSettings.GetSetting();

            if (!criteria.IsValid())
                return BadRequest(criteria.ErrorMessage);

            var data = _costTrackingViewModelService.AddCriteria(criteria.ToQueryFilter(), _costTrackingApiService.QueryableList);
            var total = await data.CountAsync();

            await InitWebService("SearchCostTracking", criteria.StartDate, criteria.EndDate, DateTime.Now, CPiWebApiStatus.Success, total);

            return Ok(new ApiResult<PatCostTrackingData>()
            {
                Data = await data.ApplyPaging(criteria.Page, criteria.PageSize, settings.MaxApiPageSize).ProjectTo<PatCostTrackingData>().ToListAsync(),
                Total = total
            });
        }

        /// <summary>
        /// Update cost tracking
        /// PATCH api/patent/costs/{costTrackId}
        /// </summary>
        /// <param name="id"></param>
        /// <param name="costTracking"></param>
        /// <returns></returns>
        [HttpPatch("{id}")]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Update(int id, [FromBody] PatCostTrackWebSvc costTracking)
        {
            Guard.Against.ModuleNotEnabled((await _patSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("UpdateCostTracking", null, null, runDate);

            try
            {
                costTracking.LogId = logId;
                await _costTrackingApiService.Update(id, costTracking, runDate);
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
        /// PATCH api/patent/costs/
        /// </summary>
        /// <param name="costTrackingList"></param>
        /// <returns></returns>
        [HttpPatch]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Update([FromBody] List<PatCostTrackWebSvc> costTrackingList)
        {
            Guard.Against.ModuleNotEnabled((await _patSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("BatchUpdateCostTracking", null, null, runDate);

            try
            {
                costTrackingList.ForEach(app => app.LogId = logId);
                await _costTrackingApiService.Update(costTrackingList, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, costTrackingList.Count);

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
        /// Add cost tracking
        /// POST api/patent/costs/
        /// </summary>
        /// <param name="costTracking"></param>
        /// <returns>New cost tracking and location header</returns>
        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add([FromBody] PatCostTrackWebSvc costTracking)
        {
            Guard.Against.ModuleNotEnabled((await _patSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("AddCostTracking", null, null, runDate);

            try
            {
                costTracking.LogId = logId;
                var id = await _costTrackingApiService.Add(costTracking, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, 1);

                var data = await _costTrackingApiService.QueryableList.Where(c => c.CostTrackId == id).ProjectTo<PatCostTrackingData>().FirstOrDefaultAsync();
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
        /// Import cost tracking
        /// POST api/patent/costs/import/
        /// </summary>
        /// <param name="costTrackingList"></param>
        /// <returns>Imported cost tracking data</returns>
        [HttpPost("Import")]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Import([FromBody] List<PatCostTrackWebSvc> costTrackingList)
        {
            Guard.Against.ModuleNotEnabled((await _patSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("ImportCostTracking", null, null, runDate);

            try
            {
                costTrackingList.ForEach(app => app.LogId = logId);
                var ids = await _costTrackingApiService.Import(costTrackingList, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, costTrackingList.Count);

                var data = await _costTrackingApiService.QueryableList.Where(c => ids.Contains(c.CostTrackId)).ProjectTo<PatCostTrackingData>().ToListAsync();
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
