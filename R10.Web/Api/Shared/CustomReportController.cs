using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Shared;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;

namespace R10.Web.Api.Shared
{
    [ApiController]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Route("api/customreport/[action]")]
    public class CustomReportController : ControllerBase
    {
        private readonly ICustomReportService _customReportService;

        private readonly ISystemSettings<DefaultSetting> _sharedSettings;
        private readonly ClaimsPrincipal _user;
        private readonly ExportHelper _exportHelper;

        public CustomReportController(
            ICustomReportService customReportService,
            ISystemSettings<DefaultSetting> sharedSettings, 
            ClaimsPrincipal user,
            ExportHelper exportHelper
            )
        {
            _customReportService = customReportService;
            _sharedSettings = sharedSettings;
            _user = user;
            _exportHelper = exportHelper;
        }
        /***
         * p1: UserID, 
         * p2: APIKey, 
         * p3: QueryId
         ***/
        public async Task<IActionResult> Get(string p1, string p2, int p3)
        {
            var settings = await _sharedSettings.GetSetting();
            if (!settings.IsCustomReportON || !p2.Equals(settings.CustomReportAPIKey))
                return null;
            var dt = await _customReportService.RunQuery(p1, p3);
            var fileStream = _exportHelper.DataTableToXMLMemoryStream(dt, "CPiReport");
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xml"), "CustomQueryExport.xml");
        }
    }
}
