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
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Api.Models;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using R10.Web.Security;
using OpenIddict.Validation.AspNetCore;
using R10.Core.DTOs;
using Sustainsys.Saml2.Metadata;
using R10.Core;
using R10.Core.Exceptions;
using Newtonsoft.Json;
using System.Text;
using R10.Web.Services.DocumentStorage;
using System.Runtime.Serialization.Formatters.Binary;
using System.IO.Compression;
using R10.Web.Services;
using Microsoft.Extensions.Options;
using System.Net;
using R10.Core.Entities.Shared;
using R10.Web.Services.SharePoint;
using ActiveQueryBuilder.Web.Server.Models;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using Microsoft.Graph;
using Newtonsoft.Json.Linq;
using R10.Core.Interfaces.Shared;
using R10.Core.Services.Shared;
using R10.Core.Entities.Documents;
using GleamTech.AspNet;
using R10.Core.Identity;

namespace R10.Web.Api.Patent
{
    [Route("api/patent/[controller]")]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    [ApiController]
    public class MyEPOController : WebApiControllerBase
    {
        private readonly IEPOService _epoService;
        private readonly ICountryApplicationService _countryApplicationService;
        private readonly ServiceAccount _serviceAccount;

        public MyEPOController(
            IEPOService epoService,
            ICountryApplicationService countryApplicationService,
            IEntityService<WebServiceLog> logService,
            IOptions<ServiceAccount> serviceAccount
            ) : base(logService)
        {
            _epoService = epoService;
            _countryApplicationService = countryApplicationService;
            _serviceAccount = serviceAccount.Value;
        }

        /// <summary>
        /// Download documents from MyEPO mailbox    
        /// POST api/patent/myepo/epomailboxdownload/
        /// </summary>
        /// <param name="appIds"></param>
        /// <returns></returns>
        [HttpPost("EPOMailboxDownload")]
        [Authorize(Policy = CPiAuthorizationPolicy.CPiAdmin)]
        public async Task<IActionResult> EPOMailboxDownload([FromBody] List<int>? appIds)
        {
            if (!_epoService.IsAPIOn()) return BadRequest("EPI API is not enabled.");

            //Only allow scheduler or cpiAdmin users
            var userName = User.GetUserName();
            if (userName != _serviceAccount.UserName && !(User.IsSuper())) return Unauthorized();

            DateTime runDate = DateTime.Now;
            var userEmail = User.GetEmail();

            var logId = await InitWebService("EPOMailboxDownload", runDate, null, runDate);
            try
            {
                if (appIds == null)
                {
                    appIds = await _countryApplicationService.CountryApplications.AsNoTracking().Where(d => !string.IsNullOrEmpty(d.AppNumber)).Select(d => d.AppId).ToListAsync();
                }

                var resultCount = await _epoService.DownloadEPOMailDocuments(appIds, userName, userEmail, logId);
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, resultCount, DateTime.Now);
                return Ok();
            }
            catch (Exception ex)
            {
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Failed);
                return BadRequest(ex.Message);
            }
        }
    }
}
