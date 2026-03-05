using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net.Http.Headers;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Controllers.Reports
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
    public class ReportController : Microsoft.AspNetCore.Mvc.Controller
    {
        private readonly IReportService reportService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public ReportController(IReportService reportService,
            IStringLocalizer<SharedResource> localizer
            )
        {
            this.reportService = reportService;
            _localizer = localizer;
        }

        [HttpGet]
        public IActionResult AMSCostProjection(bool d = true)
        {
            ViewBag.Url = Url.Action("AMSCostProjection", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }

        [HttpPost]
        public async Task<IActionResult> AMSCostProjection([FromBody] AMSCostProjectionReportCriteriaViewModel costProjection)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return await reportService.GetReport(costProjection, ReportType.AMSCostProjection);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }
            if (costProjection.FromDate == null)
                return BadRequest(_localizer["Please enter From Date"].ToString());
            if (costProjection.ToDate == null)
                return BadRequest(_localizer["Please enter To Date"].ToString());
            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailAMSCostProjection(AMSCostProjectionReportCriteriaViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.AMSCostProjection);
                    return PartialView("_EmailReport", emailReport);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }
            if (criteria.FromDate == null)
                return BadRequest(_localizer["Please enter From Date"].ToString());
            if (criteria.ToDate == null)
                return BadRequest(_localizer["Please enter To Date"].ToString());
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
        public IActionResult AMSCostSummary(bool d = true)
        {
            ViewBag.Url = Url.Action("AMSCostSummary", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }

        [HttpPost]
        public async Task<IActionResult> AMSCostSummary([FromBody] AMSCostSummaryReportCriteriaViewModel costSummary)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return await reportService.GetReport(costSummary, ReportType.AMSCostSummary);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            if (costSummary.FromDate == null)
                return BadRequest(_localizer["Please enter From Date"].ToString());
            if (costSummary.ToDate == null)
                return BadRequest(_localizer["Please enter To Date"].ToString());
            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailAMSCostSummary(AMSCostSummaryReportCriteriaViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.AMSCostSummary);
                    return PartialView("_EmailReport", emailReport);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }
            if (criteria.FromDate == null)
                return BadRequest(_localizer["Please enter From Date"].ToString());
            if (criteria.ToDate == null)
                return BadRequest(_localizer["Please enter To Date"].ToString());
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
        public IActionResult AMSPaymentConfirmation(bool d = true)
        {
            ViewBag.Url = Url.Action("AMSPaymentConfirmation", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }

        [HttpPost]
        public async Task<IActionResult> AMSPaymentConfirmation([FromBody] AMSPaymentConfirmationReportCriteriaViewModel paymentConfirmation)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return await reportService.GetReport(paymentConfirmation, ReportType.AMSPaymentConfirmation);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            if (paymentConfirmation.FromDate == null)
                return BadRequest(_localizer["Please enter From Date"].ToString());
            if (paymentConfirmation.ToDate == null)
                return BadRequest(_localizer["Please enter To Date"].ToString());
            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailAMSPaymentConfirmation(AMSPaymentConfirmationReportCriteriaViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.AMSPaymentConfirmation);
                    return PartialView("_EmailReport", emailReport);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }
            if (criteria.FromDate == null)
                return BadRequest(_localizer["Please enter From Date"].ToString());
            if (criteria.ToDate == null)
                return BadRequest(_localizer["Please enter To Date"].ToString());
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
        public IActionResult AMSReceiptManagement(bool d = true)
        {
            ViewBag.Url = Url.Action("AMSReceiptManagement", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }

        [HttpPost]
        public async Task<IActionResult> AMSReceiptManagement([FromBody] AMSReceiptManagementReportCriteriaViewModel receiptManagement)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return await reportService.GetReport(receiptManagement, ReportType.AMSReceiptManagement);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }
            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailAMSReceiptManagement(AMSReceiptManagementReportCriteriaViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.AMSReceiptManagement);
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
        public IActionResult AMSProductIndex(bool d = true)
        {
            ViewBag.Url = Url.Action("AMSProductIndex", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }

        [HttpPost]
        public async Task<IActionResult> AMSProductIndex([FromBody] AMSProductIndexReportCriteriaViewModel productIndex)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return await reportService.GetReport(productIndex, ReportType.AMSProductIndex);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }
            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailAMSProductIndex(AMSProductIndexReportCriteriaViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.AMSProductIndex);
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
            return RedirectToAction("DueDate", "Report", new { Area = "Shared", sys = "A" });
        }

        [HttpGet, Authorize(Policy = AMSAuthorizationPolicy.HasDecisionManagement)]
        public IActionResult AMSDecisionManagementConflict(bool d = true)
        {
            ViewBag.Url = Url.Action("AMSDecisionManagementConflict", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.HasDecisionManagement)]
        public async Task<IActionResult> AMSDecisionManagementConflict([FromBody] AMSDecisionManagementConflictReportCriteriaViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    if (criteria.ReportFormat == (int)ReportOutputType.XML) 
                    {

                        using (HttpClient client = new HttpClient())
                        {
                            var apiUrl = $"{Url.ApplicationBaseUrl(Request.Scheme)}/api/ams/decisionmanagementconflict";

                            client.BaseAddress = new Uri(apiUrl);
                            client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", criteria.token);

                            var response = await client.GetAsync($"{apiUrl}?type=XML&lang={User.GetLocale()}");
                            if (response.IsSuccessStatusCode)
                            {
                                var data = await response.Content.ReadAsStringAsync();
                                return Content(data, "text/xml", System.Text.Encoding.UTF8);
                            }

                            return BadRequest();
                        }
                    }

                    return await reportService.GetReport(criteria, ReportType.AMSDecisionManagementConflict);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }
            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.HasDecisionManagement)]
        public async Task<IActionResult> EmailAMSDecisionManagementConflict(AMSDecisionManagementConflictReportCriteriaViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.AMSDecisionManagementConflict);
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
