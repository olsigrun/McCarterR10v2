using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ModelBinding;
using Microsoft.Extensions.Localization;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Trademark.ViewModels.Report;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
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
        public async Task<IActionResult> TmkTrademarkList(bool d = true)
        {
            ViewBag.Url = Url.Action("TmkTrademarkList", "Report");
            ViewBag.CanAddSchedule = (await _authService.AuthorizeAsync(User, SharedAuthorizationPolicy.FullModify)).Succeeded;
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult TmkTrademarkList([FromBody] TmkTrademarkListReportViewModel trademarklist)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(trademarklist, ReportType.TmkTrademarkList).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailTmkTrademarkList(TmkTrademarkListReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.TmkTrademarkList);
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
        public IActionResult TmkPendingRegistered(bool d = true)
        {
            ViewBag.Url = Url.Action("TmkPendingRegistered", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult TmkPendingRegistered([FromBody] TmkPendingRegisteredReportViewModel pendingregistered)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(pendingregistered, ReportType.TmkPendingRegistered).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailTmkPendingRegistered(TmkPendingRegisteredReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.TmkPendingRegistered);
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
        public IActionResult TmkRenewal(bool d = true)
        {
            ViewBag.Url = Url.Action("TmkRenewal", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult TmkRenewal([FromBody] TmkRenewalViewModel renewal)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(renewal, ReportType.TmkRenewal).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailTmkRenewal(TmkRenewalViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.TmkRenewal);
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
        public IActionResult TmkStatistics(bool d = true)
        {
            ViewBag.Url = Url.Action("TmkStatistics", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult TmkStatistics([FromBody] TmkStatisticsViewModel statistics)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(statistics, ReportType.TmkStatistics).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }
            if (statistics.FromDate == null)
                return BadRequest(_localizer["Please Enter From Date"].ToString());
            if (statistics.ToDate == null)
                return BadRequest(_localizer["Please Enter To Date"].ToString());
            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailTmkStatistics(TmkStatisticsViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.TmkStatistics);
                    return PartialView("_EmailReport", emailReport);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }
            if (criteria.FromDate == null)
                return BadRequest(_localizer["Please Enter From Date"].ToString());
            if (criteria.ToDate == null)
                return BadRequest(_localizer["Please Enter To Date"].ToString());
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
        public IActionResult TmkConflict(bool d = true)
        {
            ViewBag.Url = Url.Action("TmkConflict", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult TmkConflict([FromBody] TmkConflictViewModel tmkConflict)
        {
            var t = Request;
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(tmkConflict, ReportType.TmkConflict).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailTmkConflict(TmkConflictViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.TmkConflict);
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

        [HttpGet, Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult TmkCostSummaryReport(bool d = true)
        {
            ViewBag.Url = Url.Action("TmkCostSummaryReport", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult TmkCostSummaryReport([FromBody] TmkCostSummaryReportViewModel costSummary)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(costSummary, ReportType.TmkCostSummaryReport).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessCostTracking)]
        public async Task<IActionResult> EmailTmkCostSummaryReport(TmkCostSummaryReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.TmkCostSummaryReport);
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
        [Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessTrademarkLinks)]
        public IActionResult TLUSTTAB(bool d = true)
        {
            ViewBag.Url = Url.Action("TLUSTTAB", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        [Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessTrademarkLinks)]
        public IActionResult TLUSTTAB([FromBody] TLUSTTABViewModel ttabViewModel)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(ttabViewModel, ReportType.TLUSTTAB).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailTLUSTTAB(TLUSTTABViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.TLUSTTAB);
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
        public IActionResult TmkProductIndex(bool d = true)
        {
            ViewBag.Url = Url.Action("TmkProductIndex", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult TmkProductIndex([FromBody] TmkProductIndexViewModel productIndex)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(productIndex, ReportType.TmkProductIndex).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailTmkProductIndex(TmkProductIndexViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.TmkProductIndex);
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
        public IActionResult TmkKeywordIndex(bool d = true)
        {
            ViewBag.Url = Url.Action("TmkKeywordIndex", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult TmkKeywordIndex([FromBody] TmkKeywordIndexViewModel keywordIndex)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(keywordIndex, ReportType.TmkKeywordIndex).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailTmkKeywordIndex(TmkKeywordIndexViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.TmkKeywordIndex);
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
        public IActionResult TLOppositionIndex(bool d = true)
        {
            ViewBag.Url = Url.Action("TLOppositionIndex", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult TLOppositionIndex([FromBody] TLOppositionIndexViewModel opponentIndex)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(opponentIndex, ReportType.TLOppositionIndex).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailTLOppositionIndex(TLOppositionIndexViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.TLOppositionIndex);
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

        [HttpGet, Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult TmkBudgetReport(bool d = true)
        {
            ViewBag.Url = Url.Action("TmkBudgetReport", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult TmkBudgetReport([FromBody] TmkBudgetReportViewModel budgetReport)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(budgetReport, ReportType.TmkBudgetReport).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessCostTracking)]
        public async Task<IActionResult> EmailTmkBudgetReport(TmkBudgetReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.TmkBudgetReport);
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
            return RedirectToAction("DueDate", "Report", new { Area = "Shared", sys = "T" });
        }


        [HttpGet, Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult CostTracking()
        {
            return RedirectToAction("CostTracking", "Report", new { Area = "Shared", sys = "T" });
        }
    }
}