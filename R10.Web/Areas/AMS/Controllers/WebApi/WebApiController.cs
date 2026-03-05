using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R10.Web.Api.Models;
using R10.Web.Helpers;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Xml;
using System.Xml.Schema;

namespace R10.Web.Areas.AMS.Controllers.Api
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.InternalFullModify)]
    public class WebApiController : BaseController
    {
        public IActionResult Index()
        {
            //Get sample responses based on returning data
            //Only supports JSON and XML
            var sampleResponses = ApiSampleGenerator.GetSample(new ApiResult<AnnuityDueData>());
            ViewBag.SampleResponses = sampleResponses;
            return View();
        }

        public Microsoft.AspNetCore.Mvc.ActionResult GetResponseSchema()
        {
            var schemaData = ApiSampleGenerator.GetResponseSchema(new ApiResult<AnnuityDueData>());
            return File(Encoding.ASCII.GetBytes(schemaData), "text/xml");
        }
    }
}
