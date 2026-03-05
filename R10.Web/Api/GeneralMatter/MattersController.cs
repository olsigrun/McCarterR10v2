using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Interfaces;
using R10.Core.Interfaces.GeneralMatter;
using R10.Web.Api.Models;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using R10.Web.Security;
using R10.Core.Entities;
using R10.Core.Helpers;
using OpenIddict.Validation.AspNetCore;

namespace R10.Web.Api.GeneralMatter
{
    [Route("api/generalmatter/[controller]")]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    [ApiController]
    public class MattersController : WebApiControllerBase
    {
        private readonly IGMMatterService _gmMatterService;
        private readonly IGMMatterViewModelService _gmMatterViewModelService;
        private readonly ISystemSettings<GMSetting> _gmSettings;

        public MattersController(
            IGMMatterService gmMatterService,
            IGMMatterViewModelService gmMatterViewModelService,
            ISystemSettings<GMSetting> gmSettings,
            IEntityService<WebServiceLog> logService) : base(logService)
        {
            _gmMatterService = gmMatterService;
            _gmMatterViewModelService = gmMatterViewModelService;
            _gmSettings = gmSettings;
        }

        /// <summary>
        /// Get matter
        /// GET api/generalmatter/matters/{matId}
        /// </summary>
        /// <param name="id"></param>
        /// <returns>General matter data</returns>
        [HttpGet("{id}")]
        public async Task<IActionResult> Get(int id)
        {
            var data = await _gmMatterService.QueryableList.Where(gm => gm.MatId == id).ProjectTo<MatterData>().FirstOrDefaultAsync();

            await InitWebService("GetGeneralMatter", null, null, DateTime.Now, CPiWebApiStatus.Success, data == null ? 0 : 1);

            return Ok(data);
        }

        /// <summary>
        /// Search matters
        /// api/generalmatter/matters/?startDate={startDate}&endDate={endDate}
        /// </summary>
        /// <param name="criteria"></param>
        /// <returns>Paged list of general matter data and the total number of records.</returns>
        [HttpGet]
        public async Task<IActionResult> Get([FromQuery] MatterCriteria criteria)
        {
            var settings = await _gmSettings.GetSetting();

            if (!criteria.IsValid())
                return BadRequest(criteria.ErrorMessage);

            var data = _gmMatterViewModelService.AddCriteria(criteria.ToQueryFilter(), _gmMatterService.QueryableList);
            var total = await data.CountAsync();

            await InitWebService("SearchGeneralMatters", criteria.StartDate, criteria.EndDate, DateTime.Now, CPiWebApiStatus.Success, total);

            return Ok(new ApiResult<MatterData>()
            {
                Data = await data.ApplyPaging(criteria.Page, criteria.PageSize, settings.MaxApiPageSize).ProjectTo<MatterData>().ToListAsync(),
                Total = total
            });
        }
    }
}
