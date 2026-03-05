using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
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
    public class ReminderController : ControllerBase
    {
        private readonly IDueDateService<PatActionDue, PatDueDate> _dueService;

        public ReminderController(IDueDateService<PatActionDue, PatDueDate> dueService)
        {
            _dueService = dueService;
        }

        [HttpGet]
        public async Task<IActionResult> Get(int remId, string? client)
        {
            if (remId <= 0)
                return BadRequest("Reminder Log ID is required");

            var data = _dueService.QueryableList.Where(d => d.FFRemLogDues.Any(l => l.RemId == remId));

            if (!string.IsNullOrEmpty(client))
                data = data.Where(d => d.PatActionDue.CountryApplication.Invention.Client.ClientCode == client);

            return Ok(await data.ProjectTo<FFReminderReportViewModel>().ToListAsync());
        }
    }
}
