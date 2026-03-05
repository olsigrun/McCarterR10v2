
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Validation.AspNetCore;
using R10.Core.Entities.RMS;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Core.Interfaces.RMS;
using R10.Web.Areas.RMS.Helpers;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Filters;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Api.RMS
{
    [Route("api/rms/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = RMSAuthorizationPolicy.CanAccessSystem)]
    [ApiController]
    public class PortfolioReviewController : ControllerBase
    {
        private readonly IRMSDueService _dueService;
        private readonly IReportParameterService _reportParametersService;
        private readonly ISystemSettings<TmkSetting> _tmkSettings;
        private readonly IMapper _mapper;

        public PortfolioReviewController(IRMSDueService dueService, IReportParameterService reportParametersService, ISystemSettings<TmkSetting> tmkSettings, IMapper mapper)
        {
            _dueService = dueService;
            _reportParametersService = reportParametersService;
            _tmkSettings = tmkSettings;
            _mapper = mapper;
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

            var tmkSettings = await _tmkSettings.GetSetting();
            var isProductsOn = tmkSettings.IsProductsOn;
            var isLicenseesOn = tmkSettings.IsLicenseesOn;

            var data = await _mapper
                                .ProjectTo<RMSInstructionReportViewModel>(_dueService.InstructableList
                                .Where(d => criteria.Ids.Contains(d.DDId))
                                .AddSort(criteria.Sort), new {
                                    isProductsOn = isProductsOn,
                                    isLicenseesOn = isLicenseesOn
                                })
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
