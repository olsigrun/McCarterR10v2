using R10.Web.Helpers;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ViewEngines;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.Entities.RMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.RMS;
using R10.Web.Areas.RMS.Helpers;
using static R10.Web.Areas.RMS.Helpers.Delegates;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Interfaces.RMS;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Core;
using R10.Core.Exceptions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.Controllers.ActionClose
{
    [Area("RMS"), Authorize(Policy = RMSAuthorizationPolicy.RegularUser)]
    public class ActionCloseController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IRMSDueService _dueService;
        private readonly IRMSActionCloseViewModelService _viewModelService;
        private readonly IActionCloseLetterService _letterService;
        private readonly IRMSActionCloseService _logService;
        //todo: status update
        //private readonly IRMSStatusChangeLogService _statusChangeLogService;
        private readonly ISystemSettings<RMSSetting> _settings;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private ICompositeViewEngine _viewEngine;
        private readonly IReportService _reportService;
        private readonly IReportParameterService _reportParametersService;

        public ActionCloseController(
            IAuthorizationService authService,
            ITmkTrademarkService trademarkService,
            IRMSDueService dueService, 
            IRMSActionCloseViewModelService viewModelService, 
            IActionCloseLetterService letterService, 
            IRMSActionCloseService logService, 
            ISystemSettings<RMSSetting> settings, 
            IStringLocalizer<SharedResource> localizer, 
            ICompositeViewEngine viewEngine, 
            IReportService reportService, 
            IReportParameterService reportParametersService)
        {
            _authService = authService;
            _trademarkService = trademarkService;
            _dueService = dueService;
            _viewModelService = viewModelService;
            _letterService = letterService;
            _logService = logService;
            _settings = settings;
            _localizer = localizer;
            _viewEngine = viewEngine;
            _reportService = reportService;
            _reportParametersService = reportParametersService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new RMSInstructionPageViewModel()
            {
                Page = PageType.Search,
                PageId = "rmsActionCloseSearch",
                Title = _localizer["Action Closing"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.FullModify)).Succeeded &&
                                     (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded,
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
                PageId = "rmsActionClose",
                Title = _localizer["Action Closing"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.FullModify)).Succeeded &&
                                     (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded,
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
                var instructions = _dueService.ActionClosingList.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, instructions, _trademarkService.GetTrademarkRenewalDate);
                return Json(result);
            }

            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.FullModify)]
        public IActionResult ActionCloseConfirm()
        {
            return PartialView("_ActionCloseConfirm");
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CloseAction([FromBody] ActionCloseConfirmViewModel options)
        {
            //user needs full modify role on Trademark and Renewal Management
            Guard.Against.UnAuthorizedAccess((await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded);

            var nothingToSendMessage = _localizer["There are no actions selected."].Value;
            if (options == null || options.Instructions.Count <= 0)
                return BadRequest(nothingToSendMessage);

            //get web api authorization token for report generation
            var token = options.Token;

            //save search filters for action close log
            var filters = JsonConvert.SerializeObject(options.Filters);

            var settings = await _settings.GetSetting();
            var sendConfirmationLetter = settings.HasConfirmation && options.SendConfirmationLetter;
            var sendAgentResponsibilityLetter = settings.HasAgentResp && options.SendAgentResponsibilityLetter;

            //validate if any instructions had changed
            var dueIds = options.Instructions.Keys.ToList();
            GetTrademarkRenewalDate GetTrademarkRenewalDate = _trademarkService.GetTrademarkRenewalDate;
            var instructions = await _dueService.ActionClosingList
                            .Where(d => dueIds.Contains(d.DDId) && 
                                !(d.RMSDue.Exclude ?? false))       //do not process excluded actions
                            .ProjectTo<RMSActionCloseLogDue>(new {
                                GetTrademarkRenewalDate = GetTrademarkRenewalDate
                            })
                            .ToListAsync();

            if (instructions.Any(d => options.Instructions[d.DueId] != d.SentInstructionType))
                throw new Exception("Records have changed since your last search. Please review the instructions.");

            if (instructions.Count <= 0)
                return BadRequest(nothingToSendMessage);

            //create logs
            var closeDate = DateTime.Now;
            var logId = await _logService.SaveActionCloseLog(instructions, closeDate, filters, User.GetUserName());

            //send letters
            var clientLetterResult = new RMSConfirmationEmailResult();
            if (sendConfirmationLetter)
                clientLetterResult = await _letterService.SendClientConfirmationLetter(logId, token);

            var agentLetterResult = new RMSConfirmationEmailResult();
            if (sendAgentResponsibilityLetter)
                agentLetterResult = await _letterService.SendAgentResponsibilityLetter(logId, token);

            //update rmsdue letters sent date
            if (clientLetterResult.Recipients.Any())
                await _dueService.SaveClientReceiptLetterSentDate(logId, clientLetterResult.LetterSentDate, clientLetterResult.Recipients.Select(r => r.EntityCode).Distinct().ToList());

            if (agentLetterResult.Recipients.Any())
                await _dueService.SaveClientInstructionSentToAgent(logId, agentLetterResult.LetterSentDate, agentLetterResult.Recipients.Select(r => r.EntityCode).Distinct().ToList());

            //close actions
            //skip if there were errors
            //var closeActions = clientLetterResult.Errors.Count == 0 && agentLetterResult.Errors.Count == 0;
            //if (closeActions)
            //ignore client letters
            //letters can be resent using log viewer
            var actionCloseErrors = await _logService.CloseActions(instructions, closeDate, logId, User.GetUserName());
            var actionCloseSuccess = actionCloseErrors.Count == 0;

            //status update
            var statusUpdateCount = 0;
            //if (settings.HasStatusUpdate)
            //    statusUpdateCount = await _statusChangeLogService.SaveStatusChangeLog(sendToCPiDate);

            //return success confirmation dialog
            return Ok(new {
                html = await _viewEngine.RenderPartialViewToString(this, "_ActionCloseResult", new ActionCloseResultViewModel()
                {
                    Success = actionCloseSuccess,
                    Message = _localizer[actionCloseSuccess ? "Actions have been closed successfully." : "Unable to close all actions."].Value,
                    SendConfirmationLetter = sendConfirmationLetter,
                    SendAgentResponsibilityLetter = sendAgentResponsibilityLetter,
                    StatusUpdateCount = statusUpdateCount,
                    ConfirmationLetterResult = clientLetterResult,
                    AgentResponsibilityLetterResult = agentLetterResult,
                    ActionCloseErrors = actionCloseErrors
                }),
                statusUpdateCount = statusUpdateCount,
                statusUpdateUrl = statusUpdateCount == 0 ? "" : Url.Action("Index", "StatusUpdate"),
                statusUpdateLabel = statusUpdateCount == 0 ? "" : _localizer["Review Status Change"].Value
            });
        }

        [ValidateAntiForgeryToken]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> EditNextRenewalDate(int dueId)
        {
            if (dueId > 0)
            {
                GetTrademarkRenewalDate GetTrademarkRenewalDate = _trademarkService.GetTrademarkRenewalDate;
                ViewData.Model = await _dueService.ActionClosingList.Where(d => d.DDId == dueId)
                                .ProjectTo<RMSActionCloseViewModel>(new {
                                    GetTrademarkRenewalDate = GetTrademarkRenewalDate
                                })
                                .FirstOrDefaultAsync();
            }
            else
                ViewData.Model = new RMSActionCloseViewModel();

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_DatePickerNextRenewalDate",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveNextRenewalDate(int dueId, DateTime? nextRenewalDate, string tStamp)
        {
            var userName = User.GetUserName();

            await _dueService.SaveNextRenewalDate(dueId, nextRenewalDate, Convert.FromBase64String(tStamp), userName);
            return Json(new { message = _localizer["Next Renewal date has been saved successfully."].Value });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveUpdateOption(int dueId, ActionCloseOption option, bool value, string tStamp)
        {
            var result = option == ActionCloseOption.Exclude ?
                    await _dueService.SaveExclude(dueId, value, Convert.FromBase64String(tStamp), User.GetUserName()) :
                    new byte[] { };

            return Json(new { tStamp = result, message = _localizer["Record has been saved successfully."].ToString() });
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetReport([FromBody] RMSActionCloseReportCriteria criteria)
        {
            var paramId = await _reportParametersService.SaveParameter(criteria.Ids);
            try
            {
                return await _reportService.GetReport(new RMSActionCloseReportCriteriaViewModel()
                {
                    Token = criteria.Token,
                    ParameterId = paramId
                }, ReportType.RMSActionClose);
            }
            catch
            {
                return BadRequest(_reportService.GetErrorMessage());
            }
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.ActionClosingList.ProjectTo<ClientListViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetInstructionTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.ActionClosingList.ProjectTo<RMSInstructionTypeViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.ActionClosingList.ProjectTo<CountryLookupViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.ActionClosingList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetTmkPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.TrademarkList.Where(t => t.ActionDues.Any(a => a.DueDates.Any(d => !string.IsNullOrEmpty(d.RMSDue.ClientInstructionType)))), request, property, text, filterType, requiredRelation);
        }
    }
}
