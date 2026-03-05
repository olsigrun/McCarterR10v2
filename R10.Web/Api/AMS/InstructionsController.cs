using AutoMapper;
using DocumentFormat.OpenXml.Wordprocessing;
using Kendo.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Validation.AspNetCore;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Entities.ReportScheduler;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Core.Services.AMS;
using R10.Web.Api.Models;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.Services;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;

namespace R10.Web.Api.AMS
{
    [Route("api/ams/[controller]")]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = AMSAuthorizationPolicy.Internal)]
    [ApiController]
    public class InstructionsController : WebApiControllerBase
    {
        private readonly IAMSInstrxApiService _instrxApiService;
        private readonly ISendToCPiService _sendToCPiService;
        private readonly IAMSInstrxCPiLogService _instrxCPiLogService;
        private readonly IMapper _mapper;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly ILogger _logger;

        public InstructionsController(
            IAMSInstrxApiService instrxApiService, 
            ISendToCPiService sendToCPiService,
            IAMSInstrxCPiLogService instrxCPiLogService,
            IMapper mapper,
            ISystemSettings<AMSSetting> amsSettings,
            ILogger<InstructionsController> logger,
            IEntityService<WebServiceLog> logService) : base(logService)
        {
            _instrxApiService = instrxApiService;
            _sendToCPiService = sendToCPiService;
            _instrxCPiLogService = instrxCPiLogService;
            _mapper = mapper;
            _amsSettings = amsSettings;
            _logger = logger;
        }

        /// <summary>
        /// Get valid instruction types
        /// GET api/ams/instructions/instructiontypes
        /// </summary>
        /// <returns>Valid isntruction types and description</returns>
        [HttpGet("InstructionTypes")]
        public async Task<IActionResult> InstructionTypes()
        {
            var data = await _instrxApiService.InstructionTypes.OrderBy(i => i.OrderOfDisplay).Select(i => new { Instruction = i.ClientDescription, Description = i.Description }).ToListAsync();
            await InitWebService("GetInstructionTypes", null, null, DateTime.Now, CPiWebApiStatus.Success, data.Count);
            return Ok(data);
        }

        /// <summary>
        /// Get sent instructions logs
        /// GET api/ams/instructions/logs/?startDate={sendDateFrom}&endDate={sendDateTo}
        /// </summary>
        /// <param name="criteria"></param>
        /// <returns>Paged list of instruction data and the total number of records.</returns>
        [HttpGet("Logs")]
        public async Task<IActionResult> SentIntructionsLogs([FromQuery] InstructionCriteria criteria)
        {
            var settings = await _amsSettings.GetSetting();

            if (!criteria.IsValid())
                return BadRequest(criteria.ErrorMessage);

            var data = _instrxApiService.InstructionCPiLogDetails.BuildCriteria(criteria.ToQueryFilter());
            var total = await data.CountAsync();

            await InitWebService("GetSentIntructionsLogs", criteria.StartDate, criteria.EndDate, DateTime.Now, CPiWebApiStatus.Success, total);

            return Ok(new ApiResult<InstructionData>()
            {
                Data = await data.ApplyPaging(criteria.Page, criteria.PageSize, settings.MaxApiPageSize).ProjectTo<InstructionData>().ToListAsync(),
                Total = total
            });
        }

        /// <summary>
        /// Send instructions to CPI
        /// POST api/ams/instructions
        /// </summary>
        /// <param name="instructions"></param>
        /// <returns>Confirmation list of instruction data</returns>
        [HttpPost]
        [Authorize(Policy = AMSAuthorizationPolicy.InternalFullModify)]
        public async Task<IActionResult> SendAMSInstructions([FromBody] List<AMSInstrxWebSvc> instructions)
        {
            Guard.Against.ModuleNotEnabled((await _amsSettings.GetSetting()).IsSendToCPiAPIOn);

            var runDate = DateTime.Now;
            var logId = await InitWebService("SendAMSInstructions", null, null, runDate);

            try
            {
                if (instructions == null || instructions.Count == 0)
                    throw new Exception("Instructions not found.");

                instructions.ForEach(app => app.LogId = logId);

                //save client instructions
                var ids = await _instrxApiService.SaveInstructions(instructions, runDate);

                //get instructions to cpi 
                var instructionsToCPI = await (await _instrxApiService.GetInstructionsToCPi()).Where(d => ids.Contains(d.DueID)).ProjectTo<SendToCPiDataViewModel>().ToListAsync();

                //web service authentication
                if (!await _sendToCPiService.ValidateAccount())
                    throw new Exception($"Unable to send instructions using email {User.GetEmail()} and client code {await _sendToCPiService.GetCPiClientCode()}. Invalid InstructCPI account.");

                //upload instructions
                var sendToCPiDate = await _sendToCPiService.UploadInstructions(_mapper.Map<List<SendToCPiData>>(instructionsToCPI));

                //update amsdue and create logs
                var sendId = await _instrxCPiLogService.SaveInstrxCPiLog(_mapper.Map<List<AMSInstrxCPiLogDetail>>(instructionsToCPI), sendToCPiDate, User.GetUserName());

                //get log details
                var data = await _instrxApiService.InstructionCPiLogDetails.Where(l => l.SendId == sendId).ProjectTo<InstructionData>().ToListAsync();

                //status update
                //var settings = await _amsSettings.GetSetting();
                //var statusUpdateCount = 0;
                //if (User.IsAMSIntegrated() && settings.HasStatusUpdate)
                //    statusUpdateCount = await _statusChangeLogService.SaveStatusChangeLog(sendToCPiDate);

                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, data.Count);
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
