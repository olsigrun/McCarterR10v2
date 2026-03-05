using System.Collections.Generic;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;
using Kendo.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using OpenIddict.Validation.AspNetCore;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Filters;
using R10.Web.Interfaces;
using R10.Web.Security;

namespace R10.Web.Api.AMS
{
    [Route("api/ams/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = AMSAuthorizationPolicy.CanAccessSystem)]
    [ApiController]
    public class PortfolioReviewController : ControllerBase
    {
        private readonly IAMSDueService _amsDueService;
        private readonly IAMSInstructionViewModelService _amsInstructionViewModelService;
        private readonly IReportParameterService _reportParametersService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        public PortfolioReviewController(
            IAMSDueService amsDueService,
            IAMSInstructionViewModelService amsInstructionViewModelService,
            IReportParameterService reportParametersService, 
            ISystemSettings<AMSSetting> amsSettings)
        {
            _amsDueService = amsDueService;
            _amsInstructionViewModelService = amsInstructionViewModelService;
            _reportParametersService = reportParametersService;
            _amsSettings = amsSettings;
        }

        [HttpGet]
        public async Task<IActionResult> Get(string paramId, string sort, int dir, bool sf)
        {
            var param = await _reportParametersService.GetParameter<Dictionary<int, int>>(paramId);
            await _reportParametersService.DeleteParameter(paramId);
            var criteria = new TicklerExportCriteria()
            {
                Ids = param.Select(i => new int[] { i.Key, i.Value }).ToArray(),
                Sort = new SortDescriptor() { Member = sort, SortDirection = (ListSortDirection)dir },
                IncludeServiceFee = sf
            };

            var settings = await _amsSettings.GetSetting();
            var webLinksBaseUrl = settings.ShowWeblinksInExportToExcel ? Url.Action("AMS", "WebLinks", new { area = "Shared" }, Request.Scheme) : "";
            var mapperOptions = new AMSMapperOptions(settings.HasDecisionMgt, await _amsDueService.IsDecisionManagementUser(), await _amsDueService.GetUserEntityId(), User.HasRespOfficeFilter(SystemType.AMS), await _amsDueService.IsPatentScoreOn(), webLinksBaseUrl ?? "");
            var data = await _amsInstructionViewModelService.CreateViewModelForExport<AMSInstructionReportViewModel>(criteria, User.GetAMSMapperConfig(mapperOptions));

            if (await _amsDueService.IsLicenseesOn())
            {
                for (var i = 0; i <= data.Count-1; i++)
                {
                    if (data[i].Licensees.Count == 0)
                        data[i].Licensees.Add(new LicenseeExport()); //DUMMY ROW FOR SSRS

                    var row = 0;
                    for (var ii = 0; ii <= data[i].Licensees.Count - 1; ii++)
                    {
                        data[i].Licensees[ii].LicenseRow = ++row;
                    }
                }
            }
            return Ok(data);
        }
    }
}
