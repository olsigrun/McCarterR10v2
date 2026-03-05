
using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Validation.AspNetCore;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.ForeignFiling;
using R10.Web.Areas.ForeignFiling.Helpers;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Filters;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Api.ForeignFiling
{
    [Route("api/foreignfiling/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = ForeignFilingAuthorizationPolicy.CanAccessSystem)]
    [ApiController]
    public class PortfolioReviewController : ControllerBase
    {
        private readonly IFFDueService _dueService;
        private readonly IReportParameterService _reportParametersService;
        private readonly ISystemSettings<PatSetting> _patSettings;

        public PortfolioReviewController(IFFDueService dueService, IReportParameterService reportParametersService, ISystemSettings<PatSetting> patSettings)
        {
            _dueService = dueService;
            _reportParametersService = reportParametersService;
            _patSettings = patSettings;
        }

        [HttpGet]
        public async Task<IActionResult> Get(string paramId, string sort, int dir)
        {
            var dueIds = await _reportParametersService.GetParameter<List<int>>(paramId);
            await _reportParametersService.DeleteParameter(paramId);
            var criteria = new TicklerExportCriteria()
            {
                Ids = dueIds.ToArray(),
                Sort = new SortDescriptor() { Member = sort, SortDirection = (ListSortDirection)dir }
            };

            var patSettings = await _patSettings.GetSetting();
            var isLicenseesOn = patSettings.IsLicenseesOn;

            var data = await _dueService.InstructableList
                                .Where(d => criteria.Ids.Contains(d.DDId))
                                .AddSort(criteria.Sort)
                                .ProjectTo<FFInstructionReportViewModel>(patSettings.GetForeingFilingMapperConfig())
                                .ToListAsync();

            if (isLicenseesOn)
            {
                for (var i = 0; i <= data.Count - 1; i++)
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
