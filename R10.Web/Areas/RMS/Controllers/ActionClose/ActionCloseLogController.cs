using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces.RMS;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using R10.Web.Interfaces.RMS;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.Controllers.ActionClose
{
    [Area("RMS"), Authorize(Policy = RMSAuthorizationPolicy.RegularUser)]
    public class ActionCloseLogController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IRMSActionCloseLogViewModelService _viewModelService;
        private readonly IActionCloseLetterService _letterService;
        private readonly IRMSActionCloseService _logService;
        private readonly IRMSDueService _dueService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        public ActionCloseLogController(IAuthorizationService authService, IRMSActionCloseLogViewModelService viewModelService, IActionCloseLetterService letterService, IRMSActionCloseService logService, IRMSDueService dueService, IStringLocalizer<SharedResource> localizer, IReportService reportService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _letterService = letterService;
            _logService = logService;
            _dueService = dueService;
            _localizer = localizer;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new RMSInstructionPageViewModel()
            {
                Page = PageType.Search,
                PageId = "rmsActionCloseLogSearch",
                Title = _localizer["Action Closing Log"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = false
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new RMSInstructionPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "rmsActionCloseLog",
                Title = _localizer["Action Closing Log"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = false
            };

            return PartialView("Index", model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        public async Task<IActionResult> GetLogHeaders([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            var result = await _viewModelService.GetLogHeaders(request, mainSearchFilters);
            return Json(result);
        }

        public async Task<IActionResult> GetLogDetails([DataSourceRequest] DataSourceRequest request, int logId)
        {
            var result = await _viewModelService.GetLogDetails(request, logId);
            return Json(result);
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetReport([FromBody] RMSConfirmationReportCriteriaViewModel criteria)
        {
            try
            {
                return await _reportService.GetReport(criteria, criteria.EntityType.ToUpper() == "AGENT" ? ReportType.RMSAgentConfirmationReport : ReportType.RMSClientConfirmationReport);
            }
            catch
            {
                return BadRequest(_reportService.GetErrorMessage());
            }
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SendLetter(RMSConfirmationReportCriteriaViewModel criteria)
        {
            var sendConfirmationLetter = criteria.EntityType.ToUpper() == "CLIENT";
            var sendAgentResponsibilityLetter = criteria.EntityType.ToUpper() == "AGENT";
            var confirmationEmailResult = new RMSConfirmationEmailResult();

            if (sendConfirmationLetter)
            {
                confirmationEmailResult = await _letterService.SendClientConfirmationLetter(criteria.LogId, criteria.Token);
                if (confirmationEmailResult.Recipients.Any())
                    await _dueService.SaveClientReceiptLetterSentDate(criteria.LogId, confirmationEmailResult.LetterSentDate, confirmationEmailResult.Recipients.Select(r => r.EntityCode).Distinct().ToList());
            }
            if (sendAgentResponsibilityLetter)
            {
                confirmationEmailResult = await _letterService.SendAgentResponsibilityLetter(criteria.LogId, criteria.Token);
                if (confirmationEmailResult.Recipients.Any())
                    await _dueService.SaveClientInstructionSentToAgent(criteria.LogId, confirmationEmailResult.LetterSentDate, confirmationEmailResult.Recipients.Select(r => r.EntityCode).Distinct().ToList());
            }

            var message = string.Empty;
            if (confirmationEmailResult.Recipients.Any())
                message = _localizer["Emails have been sent successfully."].Value;

            //return success confirmation dialog
            return PartialView("_ActionCloseResult", new ActionCloseResultViewModel()
            {
                Success = true,
                Message = message,
                SendConfirmationLetter = sendConfirmationLetter,
                SendAgentResponsibilityLetter = sendAgentResponsibilityLetter,
                ConfirmationLetterResult = sendConfirmationLetter ? confirmationEmailResult : new RMSConfirmationEmailResult(),
                AgentResponsibilityLetterResult = sendAgentResponsibilityLetter ? confirmationEmailResult : new RMSConfirmationEmailResult()
            });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_logService.RMSActionCloseLogs, request, property, text, filterType, requiredRelation);
        }
    }
}
