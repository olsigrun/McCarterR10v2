using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R10.Web.Security;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class QuickDocketController : Microsoft.AspNetCore.Mvc.Controller
    {
        public IActionResult Index()
        {
            return RedirectToAction("Index", "QuickDocket", new { area = "Shared", sys = "G" });
        }
    }
}