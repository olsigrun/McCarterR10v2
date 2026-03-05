using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ViewEngines;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Core;
using R10.Core.Exceptions;

namespace R10.Web.Areas.AMS.Controllers
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
    public class InstructionsToCPiController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IAMSDueService _amsDueService;
        private readonly IAMSInstructionsToCPiViewModelService _amsInstructionsToCPiViewModelService;
        private readonly ISendToCPiService _sendToCPiService;
        private readonly ISendToCPiLetterService _letterService;
        private readonly IAMSInstrxCPiLogService _instrxCPiLogService;
        private readonly IAMSStatusChangeLogService _statusChangeLogService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;
        private ICompositeViewEngine _viewEngine;
        private readonly IReportService _reportService;
        private readonly IReportParameterService _reportParametersService;

        public InstructionsToCPiController(
            IAuthorizationService authService, 
            IAMSDueService amsDueService,
            IAMSInstructionsToCPiViewModelService amsInstructionsToCPiViewModelService,
            ISendToCPiService sendToCPiService,
            ISendToCPiLetterService letterService,
            IAMSInstrxCPiLogService instrxCPiLogService,
            IAMSStatusChangeLogService statusChangeLogService,
            ISystemSettings<AMSSetting> amsSettings, 
            IStringLocalizer<SharedResource> localizer,
            IMapper mapper,
            ICompositeViewEngine viewEngine,
            IReportService reportService,
            IReportParameterService reportParametersService
            )
        {
            _authService = authService;
            _amsDueService = amsDueService;
            _amsInstructionsToCPiViewModelService = amsInstructionsToCPiViewModelService;
            _sendToCPiService = sendToCPiService;
            _letterService = letterService;
            _instrxCPiLogService = instrxCPiLogService;
            _statusChangeLogService = statusChangeLogService;
            _amsSettings = amsSettings;
            _localizer = localizer;
            _mapper = mapper;
            _viewEngine = viewEngine;
            _reportService = reportService;
            _reportParametersService = reportParametersService;
        }

        public async Task<IActionResult> Index()
        {
            var settings = await _amsSettings.GetSetting();
            var model = new AMSInstructionPageViewModel()
            {
                Page = PageType.Search,
                PageId = "amsInstructionsToCpiSearch",
                Title = _localizer["Instructions to CPI"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = settings.AllowSendToCPi && (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.FullModify)).Succeeded,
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
            var settings = await _amsSettings.GetSetting();
            var model = new AMSInstructionPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "amsInstructionsToCpi",
                Title = _localizer["Instructions to CPI"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = settings.AllowSendToCPi && (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.FullModify)).Succeeded, 
                HasSavedCriteria = false
            };

            return PartialView("Index", model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var instructions = await _amsInstructionsToCPiViewModelService.AddCriteria(mainSearchFilters, _amsDueService.InstructionsToCPiList, User.IsAMSIntegrated());
                var result = await _amsInstructionsToCPiViewModelService.CreateViewModelForGrid(request, instructions, User.GetAMSMapperConfig());
                return Json(result);
            }

            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [ValidateAntiForgeryToken]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> EditPaymentDate(int dueId)
        {
            if (dueId > 0)
                ViewData.Model = await _amsDueService.InstructionsToCPiList.Where(d => d.DueID == dueId)
                                .ProjectTo<AMSInstructionsToCPiViewModel>(await _amsSettings.GetSetting(), _amsDueService.GetAnnuityCost, _amsDueService.IsInstructable, _amsDueService.IsInGracePeriod, _amsDueService.IsClientPaymentNeeded, User.GetAMSMapperConfig())
                                .FirstOrDefaultAsync();
            else
                ViewData.Model = new AMSInstructionsToCPiViewModel();

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_DatePickerClientPaymentDate",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SavePaymentDate(int[] dueIds, DateTime? paymentDate, string[] tStamps) //, int dueId, DateTime? paymentDate, string tStamp)
        {
            var userName = User.GetUserName();

            for (int i = 0; i < dueIds.Length; i++)
            {
                await _amsDueService.SaveClientPaymentDate(dueIds[i], paymentDate, Convert.FromBase64String(tStamps[i]), userName);
            }
            return Json(new { message = _localizer["Payment date has been saved successfully."].Value });

            //var result = await _amsDueService.SaveClientPaymentDate(dueId, paymentDate, Convert.FromBase64String(tStamp), User.GetUserName());
            //return Json(new { tStamp = result, message = _localizer["Payment date has been saved successfully."].Value });
        }

        [HttpPost]
        public async Task<IActionResult> GetPayTotal(List<int> payDueIds)
        {
            return Json(await _amsInstructionsToCPiViewModelService.GetPayTotal(payDueIds));
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        public IActionResult SendToCPiConfirm()
        {
            return PartialView("_SendToCPiConfirm");
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SendToCPi([FromBody] SendToCPiConfirmViewModel options)
        {
            var nothingToSendMessage = _localizer["There is nothing to send."].Value;
            if (options == null || options.Instructions.Count <= 0)
                return BadRequest(nothingToSendMessage);

            var settings = await _amsSettings.GetSetting();
            var sendConfirmationLetter = settings.HasConfirmation && options.SendConfirmationLetter;
            var sendAgentResponsibilityLetter = settings.HasAgentResp && options.SendAgentResponsibilityLetter;

            //get instructions based on DueIds from search screen
            var instructions = await _amsInstructionsToCPiViewModelService.GetInstructionsToCPi(options.Instructions);

            if (instructions.Count <= 0)
                return BadRequest(nothingToSendMessage);

            //web service authentication
            if (!await _sendToCPiService.ValidateAccount())
                return BadRequest(_localizer["Authentication failed."].ToString());

            //upload instructions
            var sendToCPiDate = await _sendToCPiService.UploadInstructions(_mapper.Map<List<SendToCPiData>>(instructions));

            //update amsdue and create logs
            var sendId = await _instrxCPiLogService.SaveInstrxCPiLog(_mapper.Map<List<AMSInstrxCPiLogDetail>>(instructions), sendToCPiDate, User.GetUserName());

            //send letters
            var clientLetterResult = new ConfirmationEmailResult();
            if (sendConfirmationLetter)
                clientLetterResult = await _letterService.SendClientConfirmationLetter(sendId, options.Token);

            var agentLetterResult = new ConfirmationEmailResult();
            if (sendAgentResponsibilityLetter)
                agentLetterResult = await _letterService.SendAgentResponsibilityLetter(sendId, options.Token);

            //update amsdue letters sent date
            if (clientLetterResult.Recipients.Any())
                await _amsDueService.SaveClientReceiptLetterSentDate(sendId, clientLetterResult.LetterSentDate, clientLetterResult.Recipients.Select(r => r.EntityCode).Distinct().ToList());

            if (agentLetterResult.Recipients.Any())
                await _amsDueService.SaveClientInstructionSentToAgent(sendId, agentLetterResult.LetterSentDate, agentLetterResult.Recipients.Select(r => r.EntityCode).Distinct().ToList());

            //status update
            var statusUpdateCount = 0;
            if (User.IsAMSIntegrated() && settings.HasStatusUpdate)
                statusUpdateCount = await _statusChangeLogService.SaveStatusChangeLog(sendToCPiDate);

            //return success confirmation dialog
            return Ok(new { 
                html = await _viewEngine.RenderPartialViewToString(this, "_SendToCPiResult", new SendToCPiResultViewModel()
                {
                    Message = _localizer["Instructions have been sent successfully."].Value,
                    SendConfirmationLetter = sendConfirmationLetter,
                    SendAgentResponsibilityLetter = sendAgentResponsibilityLetter,
                    StatusUpdateCount = statusUpdateCount,
                    ConfirmationLetterResult = clientLetterResult,
                    AgentResponsibilityLetterResult = agentLetterResult
                }),
                statusUpdateCount = statusUpdateCount, 
                statusUpdateUrl = statusUpdateCount == 0 ? "" : Url.Action("Index", "StatusUpdate"),
                statusUpdateLabel = statusUpdateCount == 0 ? "" : _localizer["Review Status Change"].Value });
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetReport([FromBody] AMSInstructionsToCPiReportCriteria criteria)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var paramId = await _reportParametersService.SaveParameter(criteria.Ids);
            try
            {
                return await _reportService.GetReport(new AMSInstructionsToCPiReportCriteriaViewModel()
                {
                    Token = criteria.Token,
                    ParameterId = paramId,
                    ClientRefLabel = amsSettings.LabelClientRef,
                    ShowClientRef = amsSettings.HasClientRef,
                    ShowClientPaymentDate = !amsSettings.IsCorporation
                }, ReportType.AMSInstructionsToCPi);
            }
            catch
            {
                return BadRequest(_reportService.GetErrorMessage());
            }
        }
    }
}