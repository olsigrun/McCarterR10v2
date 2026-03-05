using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Trademark;
using R10.Web.Api.Models;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using R10.Web.Security;
using OpenIddict.Validation.AspNetCore;
using R10.Core.Exceptions;
using R10.Core.Entities.Patent;
using R10.Core;

namespace R10.Web.Api.Trademark
{
    [Route("api/trademark/[controller]")]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    [ApiController]
    public class TrademarksController : WebApiControllerBase
    {
        private readonly ITmkTrademarkViewModelService _trademarkViewModelService;
        private readonly ISystemSettings<TmkSetting> _tmkSettings;
        private readonly ILogger _logger;
        private readonly IWebApiBaseService<TmkTrademarkWebSvc, TmkTrademark> _tmkTrademarkApiService;

        public TrademarksController(
            ITmkTrademarkViewModelService trademarkViewModelService,
            ISystemSettings<TmkSetting> tmkSettings,
            ILogger<TrademarksController> logger,
            IWebApiBaseService<TmkTrademarkWebSvc, TmkTrademark> tmkTrademarkApiService,
            IEntityService<WebServiceLog> logService) : base(logService)
        {
            _trademarkViewModelService = trademarkViewModelService;
            _tmkSettings = tmkSettings;
            _logger = logger;
            _tmkTrademarkApiService = tmkTrademarkApiService;
        }

        /// <summary>
        /// Get trademark
        /// GET api/trademark/trademarks/{tmkId}
        /// </summary>
        /// <param name="id"></param>
        /// <returns>Trademark data</returns>
        [HttpGet("{id}")]
        public async Task<IActionResult> Get(int id)
        {
            var data = await _tmkTrademarkApiService.QueryableList.Where(t => t.TmkId == id).ProjectTo<TrademarkData>().FirstOrDefaultAsync();
            await InitWebService("GetTrademark", null, null, DateTime.Now, CPiWebApiStatus.Success, data == null ? 0 : 1);

            return Ok(data);
        }

        /// <summary>
        /// Search trademarks
        /// GET api/trademark/trademarks/?startDate={startDate}&endDate={endDate}
        /// </summary>
        /// <param name="criteria"></param>
        /// <returns>Paged list of trademark data and the total number of records.</returns>
        [HttpGet]
        public async Task<IActionResult> Get([FromQuery] TrademarkCriteria criteria)
        {
            var settings = await _tmkSettings.GetSetting();

            if (!criteria.IsValid())
                return BadRequest(criteria.ErrorMessage);

            var data = _trademarkViewModelService.AddCriteria(criteria.ToQueryFilter(), _tmkTrademarkApiService.QueryableList);
            var total = await data.CountAsync();

            await InitWebService("SearchTrademarks", criteria.StartDate, criteria.EndDate, DateTime.Now, CPiWebApiStatus.Success, total);

            return Ok(new ApiResult<TrademarkData>()
            {
                Data = await data.ApplyPaging(criteria.Page, criteria.PageSize, settings.MaxApiPageSize).ProjectTo<TrademarkData>().ToListAsync(),
                Total = total
            });
        }

        /// <summary>
        /// Update trademark
        /// PATCH api/trademark/trademarks/{tmkId}
        /// </summary>
        /// <param name="id"></param>
        /// <param name="trademark"></param>
        /// <returns></returns>
        [HttpPatch("{id}")]
        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Update(int id, [FromBody] TmkTrademarkWebSvc trademark)
        {
            Guard.Against.ModuleNotEnabled((await _tmkSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("UpdateTrademark", null, null, runDate);

            try
            {
                trademark.LogId = logId;
                await _tmkTrademarkApiService.Update(id, trademark, runDate);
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
        /// PATCH api/trademark/trademarks/
        /// </summary>
        /// <param name="trademarks"></param>
        /// <returns></returns>
        [HttpPatch]
        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Update([FromBody] List<TmkTrademarkWebSvc> trademarks)
        {
            Guard.Against.ModuleNotEnabled((await _tmkSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("BatchUpdateTrademarks", null, null, runDate);

            try
            {
                trademarks.ForEach(app => app.LogId = logId);
                await _tmkTrademarkApiService.Update(trademarks, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, trademarks.Count);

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
        /// Add trademark
        /// POST api/trademark/trademarks/
        /// </summary>
        /// <param name="trademark"></param>
        /// <returns>New trademark and location header</returns>
        [HttpPost]
        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add([FromBody] TmkTrademarkWebSvc trademark)
        {
            Guard.Against.ModuleNotEnabled((await _tmkSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("AddTrademark", null, null, runDate);

            try
            {
                trademark.LogId = logId;
                var id = await _tmkTrademarkApiService.Add(trademark, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, 1);

                var data = await _tmkTrademarkApiService.QueryableList.Where(t => t.TmkId == id).ProjectTo<TrademarkData>().FirstOrDefaultAsync();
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
        /// Import trademarks
        /// POST api/trademark/trademarks/import/
        /// </summary>
        /// <param name="trademarks"></param>
        /// <returns>Imported trademarks</returns>
        [HttpPost("Import")]
        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Import([FromBody] List<TmkTrademarkWebSvc> trademarks)
        {
            Guard.Against.ModuleNotEnabled((await _tmkSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("ImportTrademarks", null, null, runDate);

            try
            {
                trademarks.ForEach(app => app.LogId = logId);
                var ids = await _tmkTrademarkApiService.Import(trademarks, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, trademarks.Count);

                var data = await _tmkTrademarkApiService.QueryableList.Where(t => ids.Contains(t.TmkId)).ProjectTo<TrademarkData>().ToListAsync();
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
