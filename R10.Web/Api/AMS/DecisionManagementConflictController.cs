using System.Collections.Generic;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;
using Kendo.Mvc;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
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
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = AMSAuthorizationPolicy.HasDecisionManagement)]
    [ApiController]
    public class DecisionManagementConflictController : ControllerBase
    {
        private readonly IAMSDueService _amsDueService;
        private readonly IAMSInstructionViewModelService _amsInstructionViewModelService;
        private readonly IReportParameterService _reportParametersService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        public DecisionManagementConflictController(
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

        [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = AMSAuthorizationPolicy.RegularUser)]
        [HttpGet]
        public async Task<IActionResult> Get(string? sort, int dir)
        {
            var ids = await _amsDueService.GetDecisionConflicts();
            var criteria = new TicklerExportCriteria()
            {
                Ids = ids.Select(i => new int[] { i, 1 }).ToArray(),
                Sort = new SortDescriptor() { Member = string.IsNullOrEmpty(sort) ? "CaseNumber" : sort, SortDirection = (ListSortDirection)dir },
                IncludeServiceFee = true
            };

            var settings = await _amsSettings.GetSetting();
            var webLinksBaseUrl = settings.ShowWeblinksInExportToExcel ? Url.Action("AMS", "WebLinks", new { area = "Shared" }, Request.Scheme) : "";
            var mapperOptions = new AMSMapperOptions(settings.HasDecisionMgt, await _amsDueService.IsDecisionManagementUser(), await _amsDueService.GetUserEntityId(), User.HasRespOfficeFilter(SystemType.AMS), await _amsDueService.IsPatentScoreOn(), webLinksBaseUrl ?? "");
            var data = await _amsInstructionViewModelService.CreateViewModelForExport<AMSDecisionManagementConflictReportViewModel>(criteria, User.GetAMSMapperConfig(mapperOptions));
            var instructions = await (from cc in _amsDueService.DecisionMakers
                               join d in _amsDueService.QueryableList on cc.Client.ClientCode equals
                                    !User.IsAMSIntegrated() || d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode
                               join dm in _amsDueService.InstrxDecisionMgtList on
                                    new { dueId = d.DueID, contactId = cc.ContactID } equals
                                    new { dueId = dm.DueID, contactId = dm.ContactID } into gj //group join/left outer join
                               from i in gj.DefaultIfEmpty()
                               where (cc.Client.UseDecisionMgt ?? false) && (cc.IsDecisionMaker ?? false) &&
                                    (ids.Any(id => id == d.DueID))
                               select new AMSInstrxDecisionMgtViewModel()
                               {
                                   DueID = d.DueID,
                                   ContactName = cc.Contact.ContactName,
                                   ClientInstruction = i.AMSInstrxType.ClientDescription ?? "",
                                   ClientInstructionDate = i.ClientInstructionDate,
                                   ClientInstrxRemarks = i.ClientInstrxRemarks ?? ""
                               }).ToListAsync();

            for (var i = 0; i <= data.Count - 1; i++)
            {
                data[i].Instructions = instructions.Where(d => d.DueID == data[i].DueID).ToList();
            }

            return Ok(data);
        }
    }
}
