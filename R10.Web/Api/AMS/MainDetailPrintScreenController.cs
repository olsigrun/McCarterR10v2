using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Security.Claims;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Cors;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Validation.AspNetCore;
using R10.Core.DTOs;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Filters;
using R10.Web.Security;
using static R10.Web.Areas.AMS.Helpers.Delegates;
namespace R10.Web.Api.AMS
{
    [Route("api/ams/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = AMSAuthorizationPolicy.RegularUser)]
    public class MainDetailPrintScreenController : Microsoft.AspNetCore.Mvc.Controller
    {
        private readonly IAMSDueService _amsDueService;
        private readonly IAMSMainService _amsMainService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly ClaimsPrincipal _user;
        private readonly IEntityService<PatApplicationStatus> _auxService;

        public MainDetailPrintScreenController(
            IEntityService<PatApplicationStatus> auxService, 
            IAMSDueService amsDueService, 
            ISystemSettings<AMSSetting> amsSettings,
            ClaimsPrincipal user,
            IAMSMainService amsMainService)
        {
            _amsDueService = amsDueService;
            _amsSettings = amsSettings;
            _user = user;
            _auxService = auxService;
            _amsMainService = amsMainService;
        }

        [HttpGet]
        //TODO: USE List<QueryFilterViewModel> FOR CRITERIA TO REUSE AMSDueModelService.AddCriteria ?
        public async Task<IActionResult> Get(AMSMainPrintScreenCriteriaViewModel criteria) //USE VIEWMODEL AS PARAMETER
        {
            var amsSettings = await _amsSettings.GetSetting();

            var details = _amsDueService.QueryableList.Where(d => criteria.IDs.Contains("|" + d.AnnID.ToString() + "|"));

            var data = details.ProjectTo<AMSMainPrintScreenViewModel>(amsSettings, _amsDueService.GetAnnuityCost, _user.GetAMSMapperConfig());

            if (data.Count() == 0 || !criteria.PrintAnnuities)
            {
                var mainDetails = _amsMainService.QueryableList.Where(d => criteria.IDs.Contains("|" + d.AnnID.ToString() + "|"));
                data = mainDetails.ProjectTo<AMSMainPrintScreenViewModel>(amsSettings, _user.GetAMSMapperConfig(), await _amsMainService.CanAccessProducts(), await _amsMainService.IsLicenseesOn());
            }

            return Ok(await data.ToListAsync());
        }
    }
}
