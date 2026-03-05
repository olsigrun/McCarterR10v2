using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.AMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;

namespace R10.Web.Areas.AMS.Controllers
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
    public class InstructionsToCPiLogController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IAMSInstrxCPiLogViewModelService _viewModelService;
        private readonly ISendToCPiLetterService _letterService;
        private readonly IAMSInstrxCPiLogService _instrxCPiLogService;
        private readonly IAMSDueService _amsDueService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        public InstructionsToCPiLogController(
            IAuthorizationService authService,
            IAMSInstrxCPiLogViewModelService viewModelService, 
            ISendToCPiLetterService letterService, 
            IAMSInstrxCPiLogService instrxCPiLogService,
            IAMSDueService amsDueService,
            ISystemSettings<AMSSetting> amsSettings, 
            IStringLocalizer<SharedResource> localizer,
            IReportService reportService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _letterService = letterService;
            _instrxCPiLogService = instrxCPiLogService;
            _amsDueService = amsDueService;
            _amsSettings = amsSettings;
            _localizer = localizer;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new AMSInstructionPageViewModel()
            {
                Page = PageType.Search,
                PageId = "amsInstructionsToCpiLogSearch",
                Title = _localizer["Sent Instructions Log"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.FullModify)).Succeeded,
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
            var model = new AMSInstructionPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "amsInstructionsToCpiLog",
                Title = _localizer["Sent Instructions Log"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.FullModify)).Succeeded,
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

        public async Task<IActionResult> GetLogDetails([DataSourceRequest] DataSourceRequest request, int sendId)
        {
            var result = await _viewModelService.GetLogDetails(request, sendId);
            return Json(result);
        }


        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetReport([FromBody] AMSConfirmationReportCriteriaViewModel criteria)
        {
            try
            {
                return await _reportService.GetReport(criteria, criteria.EntityType.ToUpper() == "AGENT" ? ReportType.AMSAgentConfirmationReport : ReportType.AMSClientConfirmationReport);
            }
            catch
            {
                return BadRequest(_reportService.GetErrorMessage());
            }
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SendLetter(AMSConfirmationReportCriteriaViewModel criteria)
        {
            var sendConfirmationLetter = criteria.EntityType.ToUpper() == "CLIENT" || criteria.EntityType.ToUpper() == "ATTORNEY";
            var sendAgentResponsibilityLetter = criteria.EntityType.ToUpper() == "AGENT";
            var confirmationEmailResult = new ConfirmationEmailResult();

            if (sendConfirmationLetter)
            {
                confirmationEmailResult = await _letterService.SendClientConfirmationLetter(criteria.SendId, criteria.Token);
                if (confirmationEmailResult.Recipients.Any())
                    await _amsDueService.SaveClientReceiptLetterSentDate(criteria.SendId, confirmationEmailResult.LetterSentDate, confirmationEmailResult.Recipients.Select(r => r.EntityCode).Distinct().ToList());
            }
            if (sendAgentResponsibilityLetter)
            {
                confirmationEmailResult = await _letterService.SendAgentResponsibilityLetter(criteria.SendId, criteria.Token);
                if (confirmationEmailResult.Recipients.Any())
                    await _amsDueService.SaveClientInstructionSentToAgent(criteria.SendId, confirmationEmailResult.LetterSentDate, confirmationEmailResult.Recipients.Select(r => r.EntityCode).Distinct().ToList());
            }

            var message = string.Empty;
            if (confirmationEmailResult.Recipients.Any())
                message = _localizer["Emails have been sent successfully."].Value;

            //return success confirmation dialog
            return PartialView("_SendToCPiResult", new SendToCPiResultViewModel()
            {
                Message = message,
                SendConfirmationLetter = sendConfirmationLetter,
                SendAgentResponsibilityLetter = sendAgentResponsibilityLetter,
                ConfirmationLetterResult = sendConfirmationLetter ? confirmationEmailResult : new ConfirmationEmailResult(),
                AgentResponsibilityLetterResult = sendAgentResponsibilityLetter ? confirmationEmailResult : new ConfirmationEmailResult()
            });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_instrxCPiLogService.AMSInstrxCPiLogs, request, property, text, filterType, requiredRelation);
        }
    }
}
