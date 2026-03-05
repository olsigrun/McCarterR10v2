using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Interfaces;
using R10.Web.Api.Models;
using R10.Web.Helpers;
using R10.Web.Models;
using R10.Web.Security;
using System.IO;
using System.Linq;
using System.Text;
using System.Xml;
using System.Xml.Schema;

namespace R10.Web.Areas.GeneralMatter.Controllers
{

    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.InternalFullModify)]
    public class GMApiController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly ISystemSettings<GMSetting> _settings;
        private readonly IStringLocalizer<MatterResource> _localizer;

        public GMApiController(
                    IAuthorizationService authService, 
                    ISystemSettings<GMSetting> settings,
                    IStringLocalizer<MatterResource> localizer)
        {
            _authService = authService;
            _settings = settings;
            _localizer = localizer;           
        }

        public IActionResult Index()
        {
            //Get sample responses based on returning data
            //Only supports JSON and XML
            var sampleResponses = ApiSampleGenerator.GetSample(new ApiResult<MatterData>());
            ViewBag.SampleResponses = sampleResponses;
            return View();
        }

        public Microsoft.AspNetCore.Mvc.ActionResult GetResponseSchema()
        {
            var schemaData = ApiSampleGenerator.GetResponseSchema(new ApiResult<MatterData>());
            return File(Encoding.ASCII.GetBytes(schemaData), "text/xml");
        }
    }
}
