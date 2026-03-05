using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Validation.AspNetCore;
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Filters;
using R10.Web.Security;

namespace R10.Web.Api.AMS
{
    [Route("api/ams/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = AMSAuthorizationPolicy.RegularUser)]
    [ApiController]
    public class InstructionConfirmationController : ControllerBase
    {
        protected readonly IAMSInstrxCPiLogService _instrxCPiLogService;
        private readonly IAMSDueService _amsDueService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly ClaimsPrincipal _user;

        public InstructionConfirmationController(
            IAMSInstrxCPiLogService instrxCPiLogService,
            IAMSDueService amsDueService, 
            ISystemSettings<AMSSetting> amsSettings, 
            ClaimsPrincipal user)
        {
            _instrxCPiLogService = instrxCPiLogService;
            _amsDueService = amsDueService;
            _amsSettings = amsSettings;
            _user = user;
        }

        [HttpGet]
        public async Task<IActionResult> Get(int sendId, string entityType, string? entityCode)
        {
            if (sendId == 0)
                return BadRequest("Instruction Sent Log ID is required");

            //Allow empty entityCode when previewing report
            //if (string.IsNullOrEmpty(entityType) || string.IsNullOrEmpty(entityCode))
            //    return BadRequest("Entity definition is required");

            if (string.IsNullOrEmpty(entityType))
                return BadRequest("Entity Type is required");

            var isClientConfirmation = entityType.ToUpper() == "CLIENT" || entityType.ToUpper() == "ATTORNEY";
            var amsSettings = await _amsSettings.GetSetting();
            var amsDue = _amsDueService.QueryableList;

            var data = _instrxCPiLogService.AMSInstrxCPiLogDetails.Where(l => l.SendId == sendId);

            if (!isClientConfirmation)
            {
                //agent report
                //only include pay and abandon
                var instructions = new string[] { "Y", "A" };
                data = data.Where(l => instructions.Contains(l.SentInstructionType));
            }

            if (!string.IsNullOrEmpty(entityCode))
            {
                amsDue = amsDue.AddCriteria(new List<QueryFilterViewModel>()
                {
                    new QueryFilterViewModel() { Property = isClientConfirmation ? entityType.ToUpper() == "ATTORNEY" ? "AMSMain.CPIAttorney" : "AMSMain.CPIClient" : "AMSMain.CPIAgent", Value = entityCode }
                }, _user.IsAMSIntegrated());

                data = data.Where(l => amsDue.Any(d => d.DueID == l.DueId));
            }

            if (isClientConfirmation)
                return Ok(await data.ProjectTo<AMSClientConfirmationReportViewModel>(amsSettings, _amsDueService.GetAnnuityCost, _user.GetAMSMapperConfig()).ToListAsync());
            else
                return Ok(await data.ProjectTo<AMSAgentConfirmationReportViewModel>(amsSettings, _amsDueService.GetAnnuityCost, _user.GetAMSMapperConfig()).ToListAsync());
        }
    }
}
