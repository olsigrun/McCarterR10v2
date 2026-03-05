using AutoMapper.QueryableExtensions;
using DocumentFormat.OpenXml.Drawing.Charts;
using Kendo.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Validation.AspNetCore;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Api.Models;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Api.AMS
{
    [Route("api/ams/[controller]")]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = AMSAuthorizationPolicy.RegularUser)]
    [ApiController]
    public class AnnuitiesController : WebApiControllerBase
    {
        private readonly IAMSDueService _amsDueService;
        private readonly IAMSInstructionViewModelService _amsInstructionViewModelService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        public AnnuitiesController(
            IAMSDueService amsDueService, 
            IAMSInstructionViewModelService amsInstructionViewModelService, 
            ISystemSettings<AMSSetting> amsSettings,
            IEntityService<WebServiceLog> logService) : base(logService)
        {
            _amsDueService = amsDueService;
            _amsInstructionViewModelService = amsInstructionViewModelService;
            _amsSettings = amsSettings;
        }

        /// <summary>
        /// Search annuity due dates
        /// GET api/ams/annuities/?cpiCode={cpiCode}&startDate={startDueDate}&endDate={endDueDate}
        /// </summary>
        /// <param name="criteria"></param>
        /// <returns>Paged list of annuity due data and the total number of records.</returns>
        [HttpGet]
        public async Task<IActionResult> Get([FromQuery] AnnuityDueCriteria criteria)
        {
            var amsSettings = await _amsSettings.GetSetting();

            if (!criteria.IsValid())
                return BadRequest(criteria.ErrorMessage);

            var mainSearchFilters = criteria.ToQueryFilter();

            var config = User.GetAMSMapperConfig();
            var includeFamily = false;
            var includeServiceFee = mainSearchFilters.GetServiceFeeOption(amsSettings.HasServiceFee);
            var sort = new SortDescriptor() { Member = (includeFamily ? "CaseNumber" : "AnnuityDueDate"), SortDirection = ListSortDirection.Ascending };

            var amsDue = await _amsInstructionViewModelService.AddCriteria(mainSearchFilters, _amsDueService.InstructableList, User.IsAMSIntegrated());
            var instructionIds = await _amsInstructionViewModelService.GetInstructionIds(amsDue, config, sort, includeFamily, includeServiceFee);
            var ids = instructionIds.AsQueryable().ApplyPaging(criteria.Page, criteria.PageSize, amsSettings.MaxApiPageSize).ToList();
            var total = instructionIds.Count();

            await InitWebService("SearchAnnuitiesDue", criteria.StartDate, criteria.EndDate, DateTime.Now, CPiWebApiStatus.Success, total);

            return Ok(new ApiResult<AnnuityDueData>()
            {
                Data = await _amsInstructionViewModelService.CreateViewModel<AnnuityDueData>(ids, config, sort, includeServiceFee),
                Total = total
            });
        }
    }
}
