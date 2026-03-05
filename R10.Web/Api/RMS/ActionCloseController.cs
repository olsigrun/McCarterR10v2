using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Interfaces;
using R10.Core.Interfaces.RMS;
using static R10.Web.Areas.RMS.Helpers.Delegates;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Filters;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using OpenIddict.Validation.AspNetCore;

namespace R10.Web.Api.RMS
{
    [Route("api/rms/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = RMSAuthorizationPolicy.RegularUser)]
    [ApiController]
    public class ActionCloseController : ControllerBase
    {
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IRMSDueService _dueService;
        private readonly IReportParameterService _reportParametersService;
        private readonly IMapper _mapper;

        public ActionCloseController(ITmkTrademarkService trademarkService, IRMSDueService dueService, IReportParameterService reportParametersService, IMapper mapper)
        {
            _trademarkService = trademarkService;
            _dueService = dueService;
            _reportParametersService = reportParametersService;
            _mapper = mapper;
        }

        [HttpGet]
        public async Task<IActionResult> Get(string paramId)
        {
            GetTrademarkRenewalDate GetTrademarkRenewalDate = _trademarkService.GetTrademarkRenewalDate;
            var instructions = await _reportParametersService.GetParameter<Dictionary<int, string>>(paramId);
            await _reportParametersService.DeleteParameter(paramId);

            var dueIds = instructions.Keys.ToList();
            var data = await _mapper
                            .ProjectTo<RMSActionCloseViewModel>(_dueService.ActionClosingList
                            .Where(d => dueIds.Contains(d.DDId)), new {
                                GetTrademarkRenewalDate = GetTrademarkRenewalDate
                            })
                            .ToListAsync();

            if (data.Any(d => instructions[d.DueId] != d.ClientInstructionType))
                return BadRequest("Records have changed since your last search.");

            return Ok(data);
        }
    }
}
