using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Web.Areas.Clearance.ViewModels.Report;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Clearance.Controllers
{
    [Area("SearchRequest"), Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
    public class ReportController : Microsoft.AspNetCore.Mvc.Controller
    {
        private readonly IReportService reportService;
        private readonly IAuthorizationService _authService;
        private readonly ITmcClearanceViewModelService _clearanceViewModelService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public ReportController(IReportService reportService
            , IAuthorizationService authService
            , ITmcClearanceViewModelService clearanceViewModelService
            , IStringLocalizer<SharedResource> localizer)
        {
            this.reportService = reportService;
            _authService = authService;
            _clearanceViewModelService = clearanceViewModelService;
            _localizer = localizer;
        }

        [HttpGet]
        public async Task<IActionResult> SRSearchRequestList(bool d = true)
        {
            ViewBag.Url = Url.Action("SRSearchRequestList", "Report");
            ViewBag.Questionnaire = await _clearanceViewModelService.GetQuestionTabList(0);
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult SRSearchRequestList([FromBody] SRSearchRequestListViewModel clearancelist)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(clearancelist, ReportType.SRSearchRequestList).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailSRSearchRequestList(SRSearchRequestListViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.SRSearchRequestList);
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
    }
}
