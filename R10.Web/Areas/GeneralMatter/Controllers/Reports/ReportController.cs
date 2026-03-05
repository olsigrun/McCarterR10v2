using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Web.Areas.GeneralMatter.ViewModels.Report;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.GeneralMatter.Controllers.Reports
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class ReportController : Microsoft.AspNetCore.Mvc.Controller
    {
        private readonly IReportService reportService;
        private readonly IAuthorizationService _authService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public ReportController(IReportService reportService
            , IAuthorizationService authService
            , IStringLocalizer<SharedResource> localizer)
        {
            this.reportService = reportService;
            _authService = authService;
            _localizer = localizer;
        }

        [HttpGet]
        public async Task<IActionResult> GMMatterList(bool d = true)
        {
            ViewBag.Url = Url.Action("GMMatterList", "Report");
            ViewBag.CanAddSchedule = (await _authService.AuthorizeAsync(User, SharedAuthorizationPolicy.FullModify)).Succeeded;
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult GMMatterList([FromBody] GMMatterListReportViewModel matterlist)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(matterlist, ReportType.GMMatterList).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailGMMatterList(GMMatterListReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.GMMatterList);
                    return PartialView("_EmailReport", emailReport);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }
            try
            {
                return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
            }
            catch
            {
                return BadRequest(_localizer[reportService.GetUnhandledErrorMessage()].ToString());
            }

        }

        [HttpGet, Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult GMBudgetReport(bool d = true)
        {
            ViewBag.Url = Url.Action("GMBudgetReport", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult GMBudgetReport([FromBody] GMBudgetReportViewModel budgetReport)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(budgetReport, ReportType.GMBudgetReport).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessCostTracking)]
        public async Task<IActionResult> EmailGMBudgetReport(GMBudgetReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.GMBudgetReport);
                    return PartialView("_EmailReport", emailReport);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }
            try
            {
                return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
            }
            catch
            {
                return BadRequest(_localizer[reportService.GetUnhandledErrorMessage()].ToString());
            }

        }

        [HttpGet]
        public IActionResult DueDate()
        {
            return RedirectToAction("DueDate", "Report", new { Area = "Shared", sys = "G" });
        }

        [HttpGet, Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult CostTracking()
        {
            return RedirectToAction("CostTracking", "Report", new { Area = "Shared", sys = "G" });
        }
    }
}