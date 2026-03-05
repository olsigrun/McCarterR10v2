using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ModelBinding;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Patent.Services;
using R10.Web.Areas.Patent.ViewModels.Report;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using static R10.Web.Areas.Patent.Services.PatentReportService;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class ReportController : Microsoft.AspNetCore.Mvc.Controller
    {
        private readonly IReportService reportService;
        private readonly IAuthorizationService _authService;
        private readonly PatentReportService _patReportService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public ReportController(IReportService reportService
            , IAuthorizationService authService
            , IApplicationDbContext repository
            , IStringLocalizer<SharedResource> localizer
            , IHttpContextAccessor httpContextAccessor)
        {
            this.reportService = reportService;
            _authService = authService;
            _patReportService = new PatentReportService(repository, httpContextAccessor);
            _localizer = localizer;
        }

        [HttpGet]
        public IActionResult PatMasterList(bool d = true)
        {
            ViewBag.Url = Url.Action("PatMasterList", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult PatMasterList([FromBody] PatMasterListReportViewModel masterlist)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(masterlist, ReportType.PatMasterList).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
                
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailPatMasterList(PatMasterListReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatMasterList);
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
        public IActionResult PatDisclosureStatus(bool d = true)
        {
            ViewBag.Url = Url.Action("PatDisclosureStatus", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult PatDisclosureStatus([FromBody] PatDisclosureStatusReportViewModel disclosureStatus)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(disclosureStatus, ReportType.PatDisclosureStatus).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailPatDisclosureStatus(PatDisclosureStatusReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatDisclosureStatus);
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
        public async Task<IActionResult> PatPatentList(bool d = true)
        {
            ViewBag.Url = Url.Action("PatPatentList", "Report");
            ViewBag.CanAddSchedule = (await _authService.AuthorizeAsync(User, SharedAuthorizationPolicy.FullModify)).Succeeded;
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult PatPatentList([FromBody] PatPatentListReportViewModel patentList)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(patentList, ReportType.PatPatentList).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailPatPatentList(PatPatentListReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatPatentList);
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
        public IActionResult PatPendingGrantedList(bool d = true)
        {
            ViewBag.Url = Url.Action("PatPendingGrantedList", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult PatPendingGrantedList([FromBody] PatPendingGrantedReportViewModel pendingGranted)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(pendingGranted, ReportType.PatPendingGrantedList).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailPatPendingGrantedList(PatPendingGrantedReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatPendingGrantedList);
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
        public IActionResult PatInventorIndex(bool d = true)
        {
            ViewBag.Url = Url.Action("PatInventorIndex", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult PatInventorIndex([FromBody] PatInventorIndexViewModel inventorIndex)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(inventorIndex, ReportType.PatInventorIndex).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailPatInventorIndex(PatInventorIndexViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatInventorIndex);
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
        public IActionResult PatKeywordIndex(bool d = true)
        {
            ViewBag.Url = Url.Action("PatKeywordIndex", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult PatKeywordIndex([FromBody] PatKeywordIndexViewModel keywordIndex)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(keywordIndex, ReportType.PatKeywordIndex).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailPatKeywordIndex(PatKeywordIndexViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatKeywordIndex);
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
        public IActionResult PatStatistics(bool d = true)
        {
            ViewBag.Url = Url.Action("PatStatistics", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult PatStatistics([FromBody] PatStatisticsViewModel statistics)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(statistics, ReportType.PatStatistics).Result;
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
        public async Task<IActionResult> EmailPatStatistics(PatStatisticsViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatStatistics);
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
        [Authorize(Policy = IDSAuthorizationPolicy.CanAccessSystem)]
        public IActionResult PatIDSCrossCheck(bool d = true)
        {
            ViewBag.Url = Url.Action("PatIDSCrossCheck", "Report");
            ViewBag.Url2 = Url.Action("CaseNumberSearchValueMapper", "PatIDSCrossCheckLookUp");///r9/Patent/Report/CaseNumberSearchValueMapper
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        [Authorize(Policy = IDSAuthorizationPolicy.CanAccessSystem)]
        public IActionResult PatIDSCrossCheck([FromBody] PatIDSCrossCheckViewModel IDSCrossCheck)
        {
            if (ModelState.IsValid)
            {
                if (IDSCrossCheck.ReportFormat == 99)
                {
                    ViewBag.LogoUrl = HttpContext.Request.Scheme + "://" + HttpContext.Request.Host + HttpContext.Request.PathBase + "/images/site_report_logo.png";
                    ViewBag.SyncUrl = Url.Action("CopyRelatedCasesForIDSCrossCheck", "PatIDS", new { Area = "Patent" });
                    IDSCrossCheckData viewModel = _patReportService.GetIDSCrossCheckData(IDSCrossCheck);
                    return View("PatIDSCrossCheck_HTML", viewModel);
                }
                try
                {
                    return reportService.GetReport(IDSCrossCheck, ReportType.PatIDSCrossCheck).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            if (IDSCrossCheck.BaseCaseNumber == null)
                return BadRequest(_localizer["Please Enter Base Case Number"].ToString());
            if (IDSCrossCheck.BaseCountry == null)
                return BadRequest(_localizer["Please Enter Base Country"].ToString());
            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        [Authorize(Policy = IDSAuthorizationPolicy.CanAccessSystem)]
        public IActionResult PatIDSCrossCheckHTML(PatIDSCrossCheckViewModel IDSCrossCheck)
        {
            if (ModelState.IsValid)
            {
                if (IDSCrossCheck.ReportFormat == 99)
                {
                    ViewBag.LogoUrl = HttpContext.Request.Scheme + "://" + HttpContext.Request.Host + HttpContext.Request.PathBase + "/images/site_report_logo.png";
                    ViewBag.SyncUrl = Url.Action("CopyRelatedCasesForIDSCrossCheck", "PatIDS", new { Area = "Patent" });
                    IDSCrossCheckData viewModel = _patReportService.GetIDSCrossCheckData(IDSCrossCheck);

                    return View("PatIDSCrossCheck_HTML", viewModel);
                }
                try
                {
                    return reportService.GetReport(IDSCrossCheck, ReportType.PatIDSCrossCheck).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            if (IDSCrossCheck.BaseCaseNumber == null)
                return BadRequest(_localizer["Please Enter Base Case Number"].ToString());
            if (IDSCrossCheck.BaseCountry == null)
                return BadRequest(_localizer["Please Enter Base Country"].ToString());
            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        [Authorize(Policy = IDSAuthorizationPolicy.CanAccessSystem)]
        public async Task<IActionResult> EmailPatIDSCrossCheck(PatIDSCrossCheckViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatIDSCrossCheck);
                    return PartialView("_EmailReport", emailReport);
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }
            if (criteria.BaseCaseNumber == null)
                return BadRequest(_localizer["Please Enter Base Case Number"].ToString());
            if (criteria.BaseCountry == null)
                return BadRequest(_localizer["Please Enter Base Country"].ToString());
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
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public IActionResult PLUSReport(bool d = true)
        {
            ViewBag.Url = Url.Action("PLUSReport", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public IActionResult PLUSReport([FromBody] PLUSReportViewModel pLUSReportViewModel)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(pLUSReportViewModel, ReportType.PLUSReport).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public async Task<IActionResult> EmailPLUSReport(PLUSReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PLUSReport);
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
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public IActionResult PLEPOReport(bool d = true)
        {
            ViewBag.Url = Url.Action("PLEPOReport", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public IActionResult PLEPOReport([FromBody] PLEPOReportViewModel pLEPOReportViewModel)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(pLEPOReportViewModel, ReportType.PLEPOReport).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public async Task<IActionResult> EmailPLEPOReport(PLEPOReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PLEPOReport);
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
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public IActionResult PLActionCompareException()
        {
            HttpContext.Session.Remove("PLActionCompareExceptionActionCutOffMonths");
            HttpContext.Session.Remove("PLActionCompareExceptionCaseNumber");
            HttpContext.Session.Remove("PLActionCompareExceptionCaseType");
            HttpContext.Session.Remove("PLActionCompareExceptionCompareOptions");
            HttpContext.Session.Remove("PLActionCompareExceptionCountry");
            HttpContext.Session.Remove("PLActionCompareExceptionReportFormat");
            HttpContext.Session.Remove("PLActionCompareExceptionSubCase");
            HttpContext.Session.Remove("PLActionCompareExceptionRespOffice");
            HttpContext.Session.Remove("PLActionCompareExceptionRespOffices");
            ViewBag.Url = Url.Action("PLActionCompareException", "Report");
            ViewBag.searchUrl = Url.Action("SetCriteria", "ActionCompareException");
            return View();
        }
        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public IActionResult PLActionCompareException([FromBody] PLActionCompareExceptionViewModel pLActionCompareExceptionViewModel)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(pLActionCompareExceptionViewModel, ReportType.PLActionCompareException).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public async Task<IActionResult> EmailPLActionCompareException(PLActionCompareExceptionViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PLActionCompareException);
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
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public async Task<IActionResult> PLEmailedReports()
        {
            var limited = User.HasClaim(c => c.Type == ClaimTypes.Role && c.Value.ToLower().StartsWith("patentlimited"));
            if (limited)
                return Unauthorized();

            ViewBag.Url = Url.Action("PLEmailedReports", "Report");
            return View();
        }

        [HttpGet]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public IActionResult PLLegalStatusReport(bool d = true)
        {
            ViewBag.Url = Url.Action("PLLegalStatusReport", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public IActionResult PLLegalStatusReport([FromBody] PLLegalStatusReportViewModel pLLegalStatusViewModel)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(pLLegalStatusViewModel, ReportType.PLLegalStatusReport).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public async Task<IActionResult> EmailPLLegalStatusReport(PLLegalStatusReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PLLegalStatusReport);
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
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public IActionResult PLOpponentIndexReport(bool d = true)
        {
            ViewBag.Url = Url.Action("PLOpponentIndexReport", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public IActionResult PLOpponentIndexReport([FromBody] PLOpponentIndexReportViewModel pLOppenetIndexViewModel)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(pLOppenetIndexViewModel, ReportType.PLOpponentIndexReport).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
        public async Task<IActionResult> EmailPLOpponentIndexReport(PLOpponentIndexReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PLOpponentIndexReport);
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

        [HttpGet, Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult PatCostSummaryReport(bool d = true)
        {
            ViewBag.Url = Url.Action("PatCostSummaryReport", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult PatCostSummaryReport([FromBody] PatCostSummaryReportViewModel costSummary)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(costSummary, ReportType.PatCostSummaryReport).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostTracking)]
        public async Task<IActionResult> EmailPatCostSummaryReport(PatCostSummaryReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatCostSummaryReport);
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
        public IActionResult PatProductIndex(bool d = true)
        {
            ViewBag.Url = Url.Action("PatProductIndex", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult PatProductIndex([FromBody] PatProductIndexViewModel productIndex)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(productIndex, ReportType.PatProductIndex).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailPatProductIndex(PatProductIndexViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatProductIndex);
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
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessInventorAward)]
        public IActionResult PatInventorAwards(bool d = true)
        {
            ViewBag.Url = Url.Action("PatInventorAwards", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessInventorAward)]
        public IActionResult PatInventorAwards([FromBody] PatInventorAwardsReportViewModel inventorAwards)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(inventorAwards, ReportType.PatInventorAwards).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessInventorAward)]
        public async Task<IActionResult> EmailPatInventorAwards(PatInventorAwardsReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatInventorAwards);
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

        [HttpGet, Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult PatBudgetReport(bool d = true)
        {
            ViewBag.Url = Url.Action("PatBudgetReport", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult PatBudgetReport([FromBody] PatBudgetReportViewModel budgetReport)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(budgetReport, ReportType.PatBudgetReport).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostTracking)]
        public async Task<IActionResult> EmailPatBudgetReport(PatBudgetReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatBudgetReport);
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
        public IActionResult PatScoreReport(bool d = true)
        {
            ViewBag.Url = Url.Action("PatScoreReport", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        public IActionResult PatScoreReport([FromBody] PatScoreReportViewModel scoreReport)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(scoreReport, ReportType.PatScoreReport).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        public async Task<IActionResult> EmailPatScoreReport(PatScoreReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatScoreReport);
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
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessGermanRemuneration)]
        public IActionResult PatRemunerationReport(bool d = true)
        {
            ViewBag.Url = Url.Action("PatRemunerationReport", "Report");
            ViewBag.LoadDefault = d;
            return View();
        }
        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessGermanRemuneration)]
        public IActionResult PatRemunerationReport([FromBody] PatRemunerationReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    return reportService.GetReport(criteria, ReportType.PatRemunerationReport).Result;
                }
                catch
                {
                    return BadRequest(_localizer[reportService.GetErrorMessage()].ToString());
                }
            }

            return BadRequest(_localizer[ModelState.Root.Errors[0].ErrorMessage].ToString());
        }

        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessGermanRemuneration)]
        public async Task<IActionResult> EmailPatRemunerationReport(PatRemunerationReportViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                try
                {
                    var emailReport = await reportService.SaveEmailReport(criteria, ReportType.PatRemunerationReport);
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
            return RedirectToAction("DueDate", "Report", new { Area = "Shared", sys = "P" });
        }

        [HttpGet, Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostTracking)]
        public IActionResult CostTracking()
        {
            return RedirectToAction("CostTracking", "Report", new { Area = "Shared", sys = "P" });
        }
    }
}
