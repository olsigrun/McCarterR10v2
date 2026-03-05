using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Validation.AspNetCore;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Interfaces;
using R10.Core.Services.GeneralMatter;
using R10.Core.Services.Patent;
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
    public class ActionsController : WebApiControllerBase
    {
        private readonly IPatActionDueViewModelService _actionDueViewModelService;
        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly ILogger _logger;
        private readonly IPatActionDueApiService _actionDueApiService;

        public ActionsController(
            IPatActionDueViewModelService actionDueViewModelService, 
            ISystemSettings<PatSetting> patSettings, 
            ILogger<ActionsController> logger, 
            IPatActionDueApiService actionDueApiService,
            IEntityService<WebServiceLog> logService) : base(logService)
        {
            _actionDueViewModelService = actionDueViewModelService;
            _patSettings = patSettings;
            _logger = logger;
            _actionDueApiService = actionDueApiService;
        }

        /// <summary>
        /// Get actions due
        /// GET api/patent/actions/{actid}
        /// </summary>
        /// <param name="id"></param>
        /// <returns>Actions due data</returns>
        [HttpGet("{id}")]
        public async Task<IActionResult> Get(int id)
        {
            var data = await _actionDueApiService.QueryableList.Where(a => a.ActId == id).ProjectTo<ActionDueData>().FirstOrDefaultAsync();
            await InitWebService("GetActionsDue", null, null, DateTime.Now, CPiWebApiStatus.Success, data == null ? 0 : 1);

            if (data == null)
                return NotFound();

            return Ok(data);
        }

        /// <summary>
        /// Search actions due
        /// GET api/patent/actionsdue/?startDate={startDueDate}&endDate={endDueDate}
        /// </summary>
        /// <param name="criteria"></param>
        /// <returns>Paged list of actions due data and the total number of records.</returns>
        [HttpGet]
        public async Task<IActionResult> Get([FromQuery] ActionDueCriteria criteria)
        {
            var settings = await _patSettings.GetSetting();

            if (!criteria.IsValid())
                return BadRequest(criteria.ErrorMessage);

            var data = _actionDueViewModelService.AddCriteria(criteria.ToQueryFilter(), _actionDueApiService.QueryableList);
            var total = await data.CountAsync();

            await InitWebService("SearchActionsDue", criteria.StartDate, criteria.EndDate, DateTime.Now, CPiWebApiStatus.Success, total);

            return Ok(new ApiResult<ActionDueData>()
            {
                Data = await data.ApplyPaging(criteria.Page, criteria.PageSize, settings.MaxApiPageSize).ProjectTo<ActionDueData>().ToListAsync(),
                Total = total
            });
        }

        /// <summary>
        /// Get due dates
        /// GET api/patent/actions/{actid}/duedates
        /// </summary>
        /// <param name="id"></param>
        /// <returns>Due dates data</returns>
        [HttpGet("{id}/duedates")]
        public async Task<IActionResult> DueDates(int id)
        {
            var data = await _actionDueApiService.QueryableList.Where(a => a.ActId == id).ProjectTo<ActionDueData>().FirstOrDefaultAsync();
            await InitWebService("GetDueDates", null, null, DateTime.Now, CPiWebApiStatus.Success, data == null ? 0 : data.DueDates?.Count() ?? 0);

            if (data == null)
                return NotFound();

            return Ok(data.DueDates);
        }

        /// <summary>
        /// Update action due
        /// PATCH api/patent/actions/{actId}
        /// </summary>
        /// <param name="id"></param>
        /// <param name="actionDue"></param>
        /// <returns></returns>
        [HttpPatch("{id}")]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Update(int id, [FromBody] PatActionDueWebSvc actionDue)
        {
            Guard.Against.ModuleNotEnabled((await _patSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("UpdateActionDue", null, null, runDate);

            try
            {
                actionDue.LogId = logId;
                actionDue.DueDates?.ForEach(d => d.LogId = logId);

                await _actionDueApiService.Update(id, actionDue, runDate);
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
        /// Batch update action due
        /// PATCH api/patent/actions/
        /// </summary>
        /// <param name="actionsDue"></param>
        /// <returns></returns>
        [HttpPatch]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Update([FromBody] List<PatActionDueWebSvc> actionsDue)
        {
            Guard.Against.ModuleNotEnabled((await _patSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("BatchUpdateActionsDue", null, null, runDate);

            try
            {
                actionsDue.ForEach(a => { a.LogId = logId; a.DueDates?.ForEach(d => d.LogId = logId); });

                await _actionDueApiService.Update(actionsDue, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, actionsDue.Count);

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
        /// Add action due and due dates
        /// POST api/patent/actions/
        /// </summary>
        /// <param name="actionDue"></param>
        /// <returns>New action due and location header</returns>
        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add([FromBody] PatActionDueWebSvc actionDue)
        {
            Guard.Against.ModuleNotEnabled((await _patSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("AddActionDue", null, null, runDate);

            try
            {
                actionDue.LogId = logId;
                actionDue.DueDates?.ForEach(d => d.LogId = logId);

                var id = await _actionDueApiService.Add(actionDue, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, 1);

                var data = await _actionDueApiService.QueryableList.Where(a => a.ActId == id).ProjectTo<ActionDueData>().FirstOrDefaultAsync();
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
        /// Import actions due and due dates
        /// POST api/patent/actions/import/
        /// </summary>
        /// <param name="actionsDue"></param>
        /// <returns>Imported actions due</returns>
        [HttpPost("Import")]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Import([FromBody] List<PatActionDueWebSvc> actionsDue)
        {
            Guard.Against.ModuleNotEnabled((await _patSettings.GetSetting()).IsPushAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("ImportActionsDue", null, null, runDate);

            try
            {
                actionsDue.ForEach(a => { a.LogId = logId; a.DueDates?.ForEach(d => d.LogId = logId); });

                var ids = await _actionDueApiService.Import(actionsDue, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, actionsDue.Count);

                var data = await _actionDueApiService.QueryableList.Where(a => ids.Contains(a.ActId)).ProjectTo<ActionDueData>().ToListAsync();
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

        /// <summary>
        /// Add due dates
        /// POST api/patent/actions/{actid}/duedates
        /// </summary>
        /// <param name="id"></param>
        /// <param name="dueDates"></param>
        /// <returns>New due dates</returns>
        [HttpPost("{id}/duedates")]
        public async Task<IActionResult> AddDueDates(int id, [FromBody] List<PatDueDateWebSvc> dueDates)
        {
            var runDate = DateTime.Now;
            var logId = await InitWebService("AddDueDates", null, null, runDate);

            try
            {
                dueDates.ForEach(d => d.LogId = logId);

                var ids = await _actionDueApiService.AddDueDates(id, dueDates, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, dueDates.Count);

                var data = await _actionDueApiService.DueDates.Where(d => ids.Contains(d.DDId)).ProjectTo<DueDateData>().ToListAsync();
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

        /// <summary>
        /// Update due dates
        /// PATCH api/patent/actions/{actid}/duedates
        /// </summary>
        /// <param name="id"></param>
        /// <param name="dueDates"></param>
        /// <returns>New due dates</returns>
        [HttpPatch("{id}/duedates")]
        public async Task<IActionResult> UpdateDueDates(int id, [FromBody] List<PatDueDateWebSvc> dueDates)
        {
            var runDate = DateTime.Now;
            var logId = await InitWebService("UpdateDueDates", null, null, runDate);

            try
            {
                dueDates.ForEach(d => d.LogId = logId);

                await _actionDueApiService.UpdateDueDates(id, dueDates, runDate);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, dueDates.Count);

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
    }
}
