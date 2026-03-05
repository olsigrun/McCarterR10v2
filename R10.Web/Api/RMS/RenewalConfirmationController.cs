using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.RMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.RMS;
using R10.Web.Areas.RMS.Helpers;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Filters;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;
using OpenIddict.Validation.AspNetCore;

namespace R10.Web.Api.RMS
{
    [Route("api/rms/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = RMSAuthorizationPolicy.RegularUser)]
    [ApiController]
    public class RenewalConfirmationController : ControllerBase
    {
        private readonly IRMSActionCloseService _actionCloseService;
        private readonly IRMSDueService _dueService;

        public RenewalConfirmationController(
            IRMSActionCloseService actionCloseService, 
            IRMSDueService dueService)
        {
            _actionCloseService = actionCloseService;
            _dueService = dueService;
        }

        [HttpGet]
        public async Task<IActionResult> Get(int logId, string entityType, string? entityCode)
        {
            if (logId == 0)
                return BadRequest("Action Close Log ID is required");

            //Allow empty entityCode when previewing report
            //if (string.IsNullOrEmpty(entityType) || string.IsNullOrEmpty(entityCode))
            //    return BadRequest("Entity definition is required");

            if (string.IsNullOrEmpty(entityType))
                return BadRequest("Entity Type is required");

            var isClientConfirmation = entityType.ToUpper() == "CLIENT";
            var rmsDue = _dueService.QueryableList;

            var data = _actionCloseService.RMSActionCloseLogDues.Where(l => l.LogId == logId);

            if (!isClientConfirmation)
            {
                //agent report
                //check instrx type send to agent flag
                data = data.Where(l => l.SentInstrxType.SendToAgent);
            }

            if (!string.IsNullOrEmpty(entityCode))
            {
                if (isClientConfirmation)
                    data = data.Where(l => l.TmkDueDate.TmkActionDue.TmkTrademark.Client.ClientCode == entityCode);
                else
                    data = data.Where(l => l.TmkDueDate.TmkActionDue.TmkTrademark.Agent.AgentCode == entityCode);
            }

            if (isClientConfirmation)
                return Ok(await data.ProjectTo<RMSClientConfirmationReportViewModel>().ToListAsync());
            else
                return Ok(await data.ProjectTo<RMSAgentConfirmationReportViewModel>().ToListAsync());
        }
    }
}
