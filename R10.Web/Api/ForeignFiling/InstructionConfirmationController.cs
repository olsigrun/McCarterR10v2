using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Interfaces;
using R10.Core.Interfaces.ForeignFiling;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Filters;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using OpenIddict.Validation.AspNetCore;

namespace R10.Web.Api.ForeignFiling
{
    [Route("api/foreignfiling/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = ForeignFilingAuthorizationPolicy.RegularUser)]
    [ApiController]
    public class InstructionConfirmationController : ControllerBase
    {
        private readonly IFFActionCloseService _actionCloseService;
        private readonly IFFDueService _dueService;

        public InstructionConfirmationController(IFFActionCloseService actionCloseService, IFFDueService dueService)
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
            var ffDue = _dueService.QueryableList;

            var data = _actionCloseService.FFActionCloseLogDues.Where(l => l.LogId == logId);

            if (!isClientConfirmation)
            {
                //agent report
                //check instrx type send to agent flag
                data = data.Where(l => l.SentInstrxType.SendToAgent);
            }

            if (!string.IsNullOrEmpty(entityCode))
            {
                if (isClientConfirmation)
                    data = data.Where(l => l.PatDueDate.PatActionDue.CountryApplication.Invention.Client.ClientCode == entityCode);
                else
                    data = data.Where(l => l.PatDueDate.PatActionDue.CountryApplication.Agent.AgentCode == entityCode);
            }

            if (isClientConfirmation)
                return Ok(await data.ProjectTo<FFClientConfirmationReportViewModel>().ToListAsync());
            else
                return Ok(await data.ProjectTo<FFAgentConfirmationReportViewModel>().ToListAsync());
        }
    }
}
