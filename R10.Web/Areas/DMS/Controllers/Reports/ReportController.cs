using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.DMS;
using R10.Core.Interfaces;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.DMS.ViewModels.Report;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.DMS.Controllers.Reports
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class ReportController : Microsoft.AspNetCore.Mvc.Controller
    {
        private readonly IReportService reportService;
        private readonly ISystemSettings<DMSSetting> _settings;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public ReportController(IReportService reportService, ISystemSettings<DMSSetting> settings, IStringLocalizer<SharedResource> localizer)
        {
            this.reportService = reportService;
            _settings = settings;
            _localizer = localizer;
        }

        [HttpGet]
        public IActionResult DMSDisclosureStatus(bool d = true)
        {
            ViewBag.Url = Url.Action("DMSDisclosureStatus", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult DMSDisclosureStatus([FromBody] DMSDisclosureStatusReportViewModel disclosureStatus)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(disclosureStatus, ReportType.DMSDisclosureStatus).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailDMSDisclosureStatus(DMSDisclosureStatusReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.DMSDisclosureStatus);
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
        public IActionResult DMSInventorIndex(bool d = true)
        {
            ViewBag.Url = Url.Action("DMSInventorIndex", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult DMSInventorIndex([FromBody] DMSInventorIndexViewModel inventorIndex)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(inventorIndex, ReportType.DMSInventorIndex).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailDMSInventorIndex(DMSInventorIndexViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.DMSInventorIndex);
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
        public IActionResult DMSKeywordIndex(bool d = true)
        {
            ViewBag.Url = Url.Action("DMSKeywordIndex", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult DMSKeywordIndex([FromBody] DMSKeywordIndexViewModel keywordIndex)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(keywordIndex, ReportType.DMSKeywordIndex).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailDMSKeywordIndex(DMSKeywordIndexViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.DMSKeywordIndex);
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

        [Authorize(Policy = DMSAuthorizationPolicy.CanAccessDueDateList)]
        [HttpGet]
        public async Task<IActionResult> DueDate()
        {
            if ((await _settings.GetSetting()).IsActionOn)
                return RedirectToAction("DueDate", "Report", new { Area = "Shared", sys = "D" });
            else
                return RedirectToAction("DueDate", "Report", new { Area = "Shared", sys = "" });
            // return NotFound();
        }
    }
}