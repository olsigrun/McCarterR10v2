using System.Collections.Generic;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Validation.AspNetCore;
using R10.Core.Entities.AMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Filters;
using R10.Web.Security;

namespace R10.Web.Api.AMS
{
    [Route("api/ams/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = AMSAuthorizationPolicy.RegularUser)]
    [ApiController]
    public class InstructionsToCPiController : ControllerBase
    {
        private readonly IAMSDueService _amsDueService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly ClaimsPrincipal _user;
        private readonly IReportParameterService _reportParametersService;

        public InstructionsToCPiController(IAMSDueService amsDueService, ISystemSettings<AMSSetting> amsSettings, ClaimsPrincipal user,
            IReportParameterService reportParametersService)
        {
            _amsDueService = amsDueService;
            _amsSettings = amsSettings;
            _user = user;
            _reportParametersService = reportParametersService;
        }

        [HttpGet]
        public async Task<IActionResult> Get(string paramId)
        {
            var instructions = await _reportParametersService.GetParameter<Dictionary<int, string>>(paramId);
            await _reportParametersService.DeleteParameter(paramId);

            var dueIds = instructions.Keys.ToList();
            var data = await _amsDueService.InstructionsToCPiList
                            .Where(d => dueIds.Contains(d.DueID))
                            .ProjectTo<AMSInstructionsToCPiViewModel>(await _amsSettings.GetSetting(), _amsDueService.GetAnnuityCost, _amsDueService.IsInstructable, _amsDueService.IsInGracePeriod, _amsDueService.IsClientPaymentNeeded, _user.GetAMSMapperConfig())
                            .ToListAsync();

            if (data.Any(d => instructions[d.DueID] != d.ClientInstructionType))
                return BadRequest("Records have changed since your last search.");

            return Ok(data);
        }
    }
}
