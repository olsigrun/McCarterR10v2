using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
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
    public class ActionCloseController : ControllerBase
    {
        private readonly IFFDueService _dueService;
        private readonly IReportParameterService _reportParametersService;

        public ActionCloseController(IFFDueService dueService, IReportParameterService reportParametersService)
        {
            _dueService = dueService;
            _reportParametersService = reportParametersService;
        }

        [HttpGet]
        public async Task<IActionResult> Get(string paramId)
        {
            var instructions = await _reportParametersService.GetParameter<Dictionary<int, string>>(paramId);
            await _reportParametersService.DeleteParameter(paramId);

            var dueIds = instructions.Keys.ToList();
            var data = await _dueService.ActionClosingList
                            .Where(d => dueIds.Contains(d.DDId))
                            .ProjectTo<FFActionCloseViewModel>()
                            .ToListAsync();

            if (data.Any(d => instructions[d.DueId] != d.ClientInstructionType))
                return BadRequest("Records have changed since your last search.");

            return Ok(data);
        }
    }
}
