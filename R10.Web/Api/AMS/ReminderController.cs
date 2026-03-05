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
using R10.Web.Interfaces;
using R10.Web.Security;

namespace R10.Web.Api.AMS
{
    [Route("api/ams/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = AMSAuthorizationPolicy.RegularUser)]
    [ApiController]
    public class ReminderController : ControllerBase
    {
        private readonly IAMSDueService _amsDueService;
        private readonly IAMSReminderViewModelService _amsReminderViewModelService;
        private readonly IAMSPrepayViewModelService _amsPrepayViewModelService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        public ReminderController(IAMSDueService amsDueService,
            IAMSReminderViewModelService amsReminderViewModelService,
            IAMSPrepayViewModelService amsPrepayViewModelService,
            ISystemSettings<AMSSetting> amsSettings)
        {
            _amsDueService = amsDueService;
            _amsReminderViewModelService = amsReminderViewModelService;
            _amsPrepayViewModelService = amsPrepayViewModelService;
            _amsSettings = amsSettings;
        }

        [HttpGet]
        public async Task<IActionResult> Get(int remId, string? client, string? attorney)
        {
            IQueryable<AMSDue> amsDue;
            var filters = new List<QueryFilterViewModel>();
            var amsSettings = await _amsSettings.GetSetting();
            var isAMSIntegrated = User.IsAMSIntegrated();

            if (!string.IsNullOrEmpty(client))
                filters.Add(new QueryFilterViewModel() { Property = "AMSMain.CPIClient", Value = client });

            if (!string.IsNullOrEmpty(attorney))
                filters.Add(new QueryFilterViewModel() { Property = "AMSMain.CPIAttorney", Value = attorney });

            //reminder report
            if (remId > 0)
            {
                amsDue = _amsDueService.QueryableList.Where(d => d.AMSRemLogDues.Any(l => l.RemId == remId));
                amsDue = amsDue.AddCriteria(filters, isAMSIntegrated);
            }
            //preview report
            else
            {
                amsDue = _amsDueService.PortfolioReviewList;

                filters.Add(new QueryFilterViewModel() { Property = "IncludeHiddenInstructionTypes", Value = "1", Operator = "eq" });

                if (amsSettings.PortfolioHasNP)
                    filters.Add(new QueryFilterViewModel() { Property = "IncludeNP", Value = "1" });
                                
                if (remId == 0) //reminder
                    amsDue = await _amsReminderViewModelService.AddCriteria(filters, amsDue, isAMSIntegrated);
                if (remId == -1) //prepay
                {
                    filters.Add(new QueryFilterViewModel() { Property = "PayBeforeSending", Value = "1", Operator = "eq" });
                    amsDue = await _amsPrepayViewModelService.AddCriteria(filters, amsDue, isAMSIntegrated);
                }
            }

            var data = amsDue.ProjectTo<AMSReminderReportViewModel>(amsSettings, _amsDueService.GetAnnuityCost, User.GetAMSMapperConfig());

            return Ok(await data.ToListAsync());
        }
    }
}
