using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ApiExplorer;
using Microsoft.Extensions.Localization;
using MimeKit;
using Newtonsoft.Json;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Web.Api.Models;
using R10.Web.Helpers;
using R10.Web.Security;
using System.Text;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.InternalFullModify)]
    public class PatApiController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public static readonly string MapFolder = @"Resources\Api";

        public PatApiController(
                    IAuthorizationService authService,
                    ISystemSettings<PatSetting> settings,
                    IStringLocalizer<SharedResource> localizer)
                    
        {
            _authService = authService;
            _settings = settings;
            _localizer = localizer;
        }

        public IActionResult Index()
        {
            //Get sample responses based on returning data
            //Only supports JSON and XML
            var sampleResponses = ApiSampleGenerator.GetSample(new ApiResult<CountryApplicationData>());
            ViewBag.SampleResponses = sampleResponses;
            return View();
        }

        public Microsoft.AspNetCore.Mvc.ActionResult GetResponseSchema()
        {
            var schemaData = ApiSampleGenerator.GetResponseSchema(new ApiResult<CountryApplicationData>());
            return File(Encoding.ASCII.GetBytes(schemaData), "text/xml");
        }
    }
}
