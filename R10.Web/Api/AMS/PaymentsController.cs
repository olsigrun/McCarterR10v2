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
using R10.Web.Areas.AMS.Services;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using R10.Web.Security;

namespace R10.Web.Api.AMS
{
    [Route("api/ams/[controller]")]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = AMSAuthorizationPolicy.RegularUser)]
    [ApiController]
    public class PaymentsController : WebApiControllerBase
    {
        private readonly IAMSDueService _amsDueService;
        private readonly IAMSDueViewModelService _amsDueViewModelService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        public PaymentsController(
            IAMSDueService amsDueService, 
            IAMSDueViewModelService amsDueViewModelService, 
            ISystemSettings<AMSSetting> amsSettings,
            IEntityService<WebServiceLog> logService) : base(logService)
        {
            _amsDueService = amsDueService;
            _amsDueViewModelService = amsDueViewModelService;
            _amsSettings = amsSettings;
        }

        [HttpGet]
        public async Task<IActionResult> Get([FromQuery] PaymentsCriteria criteria)
        {
            var settings = await _amsSettings.GetSetting();

            if (!criteria.IsValid())
                return BadRequest(criteria.ErrorMessage);

            var config = User.GetAMSMapperConfig();
            var data = _amsDueViewModelService.AddCriteria(criteria.ToQueryFilter(), _amsDueService.QueryableList);
            var total = await data.CountAsync();

            await InitWebService("SearchAnnuityPayments", criteria.StartDate, criteria.EndDate, DateTime.Now, CPiWebApiStatus.Success, total);

            return Ok(new ApiResult<PaymentsData>()
            {
                Data = await data.ApplyPaging(criteria.Page, criteria.PageSize, settings.MaxApiPageSize).ProjectTo<PaymentsData>(settings, _amsDueService.GetAnnuityCost, config).ToListAsync(),
                Total = total
            });
        }
    }
}
