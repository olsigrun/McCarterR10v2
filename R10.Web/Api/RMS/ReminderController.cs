using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Filters;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using OpenIddict.Validation.AspNetCore;

namespace R10.Web.Api.RMS
{
    [Route("api/rms/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = RMSAuthorizationPolicy.RegularUser)]
    [ApiController]
    public class ReminderController : ControllerBase
    {
        private readonly IDueDateService<TmkActionDue, TmkDueDate> _dueService;

        public ReminderController(IDueDateService<TmkActionDue, TmkDueDate> dueService)
        {
            _dueService = dueService;
        }

        [HttpGet]
        public async Task<IActionResult> Get(int remId, string? client)
        {
            if (remId <= 0)
                return BadRequest("Reminder Log ID is required");

            var data = _dueService.QueryableList.Where(d => d.RMSRemLogDues.Any(l => l.RemId == remId));

            if (!string.IsNullOrEmpty(client))
                data = data.Where(d => d.TmkActionDue.TmkTrademark.Client.ClientCode == client);

            return Ok(await data.ProjectTo<RMSReminderReportViewModel>().ToListAsync());
        }
    }
}
