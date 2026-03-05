using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.AMS.Controllers
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
    public class InstructCPIController : Microsoft.AspNetCore.Mvc.Controller
    {
        private readonly ISendToCPiService _sendToCPiService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        public InstructCPIController(
            ISendToCPiService sendToCPiService,
            ISystemSettings<AMSSetting> amsSettings)
        {
            _sendToCPiService = sendToCPiService;
            _amsSettings = amsSettings;
        }

        public async Task<IActionResult> DataInquiry()
        {
            return Redirect(await GetUrl("DATAINQUIRY"));
        }

        public async Task<IActionResult> AnnuityReports()
        {
            return Redirect(await GetUrl("CLIENTREPORTS"));
        }

        private async Task<string> GetUrl(string returnPage)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var clientCode = await _sendToCPiService.GetCPiClientCode();
            var sessionId = 1093;

            if (await _sendToCPiService.ValidateAccount())
                sessionId = await _sendToCPiService.GetSessionId();

            return $"{amsSettings.CPiOnlineUrl}" +
                $"&PAGENAME=Login.jsp" +
                $"&Returnpage={returnPage.ToUpper()}" +
                $"&Parm1={clientCode}" +
                $"&Parm2={User.GetEmail()}" +
                $"&Parm3={sessionId}";
        }
    }
}
