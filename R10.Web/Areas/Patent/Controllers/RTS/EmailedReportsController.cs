using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Web.Areas.Patent.Services;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Patent.ViewModels.Report;
using R10.Web.Extensions;
using R10.Web.Models;
using R10.Web.Security;
using System.Text;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;

namespace R10.Web.Areas.Patent.Controllers.RTS
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
    public class EmailedReportsController : BaseController
    {
        private readonly IRTSService _rtsService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IConfiguration _configuration;
        private EmailedReportsViewModelService emailedReportsViewModelService;
        private readonly IHttpContextAccessor _httpContextAccessor;
        private IHostingEnvironment _environment;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        public EmailedReportsController(IRTSService rtsService,
                                  IStringLocalizer<SharedResource> localizer, IConfiguration configuration, IHttpContextAccessor httpContextAccessor,
                                  IHostingEnvironment env, IMemoryCache memoryCache, IHostingEnvironment environment, ISystemSettings<AMSSetting> amsSettings)
        {
            _rtsService = rtsService;
            _localizer = localizer;
            _configuration = configuration;
            _httpContextAccessor = httpContextAccessor;
            _environment = environment;
            emailedReportsViewModelService = new EmailedReportsViewModelService(configuration,httpContextAccessor,env, memoryCache);
            _amsSettings = amsSettings;
        }

        public async Task<IActionResult> GetEmailedReportResultData([DataSourceRequest] DataSourceRequest request)
        {
            //return Json(emailedReportsViewModelService.GetEmailedReports(await SystemSettingsExtensions.GetMainCPIClientCode(_amsSettings),",U,C,").ToDataSourceResult(request));

            string sharedPath = _configuration.GetValue<string>("UpdateService:UpdateServiceReportPath");
            var list = new List<RTSEmailedReportViewModel>();
            using (var client = new HttpClient())
            {
                using (var messageRequest = new HttpRequestMessage())
                {
                    var url = $"{sharedPath}/GetClientReports";
                    messageRequest.RequestUri = new Uri(url);
                    messageRequest.Method = HttpMethod.Get;

                    var annuityCode = await SystemSettingsExtensions.GetMainCPIClientCode(_amsSettings);
                    var data = new { annuityCode = annuityCode, reportTypes = ",U,C," };
                    var jsonData = JsonConvert.SerializeObject(data);
                    var postData = new StringContent(jsonData, Encoding.UTF8, "application/json");
                    messageRequest.Content = postData;
                    HttpResponseMessage response = client.SendAsync(messageRequest).Result;

                    var result = await response.Content.ReadAsStringAsync();
                    list = JsonConvert.DeserializeObject<List<RTSEmailedReportViewModel>>(result);
                }
            }
            return Json(list.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GetReport([FromBody] ReportData reportPath)
        {
            string sharedPath = _configuration.GetValue<string>("UpdateService:UpdateServiceReportPath");
            string fullPath = Path.Combine(sharedPath, reportPath.path);
            string streamFileName = reportPath.path.Substring(reportPath.path.LastIndexOf('\\')+1);

            //if (_environment.IsDevelopment())
            if (false)
            {
                //Development Code
                string testFullPath = Path.Combine("D:\\R9 Dev Files\\EmailedReports", reportPath.path);
                if (System.IO.File.Exists(testFullPath))
                {
                    FileStream fileOnDisk = new FileStream(testFullPath, FileMode.Open, FileAccess.Read);
                    byte[] fileBytes;
                    using (BinaryReader br = new BinaryReader(fileOnDisk))
                    {
                        fileBytes = br.ReadBytes((int)fileOnDisk.Length);
                    }
                    return File(fileBytes, "application/pdf");
                }
            }
            else
            {
                //Production Code
                //if (System.IO.File.Exists(fullPath))
                //{
                //    FileStream fileOnDisk = new FileStream(fullPath, FileMode.Open, FileAccess.Read);
                //    byte[] fileBytes;
                //    using (BinaryReader br = new BinaryReader(fileOnDisk))
                //    {
                //        fileBytes = br.ReadBytes((int)fileOnDisk.Length);
                //    }
                //    return File(fileBytes, "application/pdf");
                //}

                using (var client = new HttpClient())
                {
                    using (var request = new HttpRequestMessage())
                    {
                        var url = $"{sharedPath}/OpenClientReport";
                        request.RequestUri = new Uri(url);
                        request.Method = HttpMethod.Post;

                        var annuityCode = await SystemSettingsExtensions.GetMainCPIClientCode(_amsSettings);
                        var data = new { annuityCode = annuityCode, path = reportPath.path};
                        var jsonData = JsonConvert.SerializeObject(data);
                        var postData = new StringContent(jsonData, Encoding.UTF8, "application/json");
                        request.Content = postData;
                        HttpResponseMessage response = client.SendAsync(request).Result;

                        var result = await response.Content.ReadAsStreamAsync();
                        return File(result, "application/pdf");
                    }
                }

            }

            return Content("Can not find file. Please contact your programmer about this issue.");
        }

        public class ReportData
        {
            public string path { get; set; }
        }
    }
}
