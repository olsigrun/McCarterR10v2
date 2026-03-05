using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ViewEngines;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.ForeignFiling;
using R10.Web.Areas.ForeignFiling.Helpers;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Interfaces.ForeignFiling;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Core;
using R10.Core.Exceptions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.Controllers.ActionClose
{
    [Area("ForeignFiling"), Authorize(Policy = ForeignFilingAuthorizationPolicy.RegularUser)]
    public class ActionCloseController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IFFDueService _dueService;
        private readonly IFFDueCountryService _dueCountryService;
        private readonly IFFActionCloseViewModelService _viewModelService;
        private readonly IActionCloseLetterService _letterService;
        private readonly IFFActionCloseService _logService;
        private readonly ISystemSettings<FFSetting> _settings;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private ICompositeViewEngine _viewEngine;
        private readonly IReportService _reportService;
        private readonly IReportParameterService _reportParametersService;

        public ActionCloseController(
            IAuthorizationService authService, 
            IFFDueService dueService, 
            IFFDueCountryService dueCountryService, 
            IFFActionCloseViewModelService viewModelService, 
            IActionCloseLetterService letterService, 
            IFFActionCloseService logService, 
            ISystemSettings<FFSetting> settings, 
            IStringLocalizer<SharedResource> localizer, 
            ICompositeViewEngine viewEngine, 
            IReportService reportService, 
            IReportParameterService reportParametersService)
        {
            _authService = authService;
            _dueService = dueService;
            _dueCountryService = dueCountryService;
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
            var model = new InstructionPageViewModel()
            {
                Page = PageType.Search,
                PageId = "ffActionCloseSearch",
                Title = _localizer["Action Closing"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, ForeignFilingAuthorizationPolicy.FullModify)).Succeeded &&
                                     (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded, 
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
            var model = new InstructionPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "ffActionClose",
                Title = _localizer["Action Closing"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, ForeignFilingAuthorizationPolicy.FullModify)).Succeeded &&
                                     (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded, 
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
                var result = await _viewModelService.CreateViewModelForGrid(request, instructions);
                return Json(result);
            }

            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = ForeignFilingAuthorizationPolicy.FullModify)]
        public IActionResult ActionCloseConfirm()
        {
            return PartialView("_ActionCloseConfirm");
        }

        [HttpPost, Authorize(Policy = ForeignFilingAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CloseAction([FromBody] ActionCloseConfirmViewModel options)
        {
            //user needs full modify role on Patent and Foreign Filing
            Guard.Against.UnAuthorizedAccess((await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded);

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
            var instructions = await _dueService.ActionClosingList
                            .Where(d => dueIds.Contains(d.DDId) &&
                                !(d.FFDue.Exclude ?? false))       //do not process excluded actions)
                            .Select(d => new FFActionCloseLogDue()
                            {
                                DueId = d.DDId,
                                ClientInstructionLogId = d.FFDue.ClientInstructionLogId ?? 0,
                                SentInstructionDate = (DateTime)d.FFDue.ClientInstructionDate,
                                SentInstructionType = d.FFDue.ClientInstructionType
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
            var clientLetterResult = new FFConfirmationEmailResult();
            if (sendConfirmationLetter)
                clientLetterResult = await _letterService.SendClientConfirmationLetter(logId, token);

            var agentLetterResult = new FFConfirmationEmailResult();
            if (sendAgentResponsibilityLetter)
                agentLetterResult = await _letterService.SendAgentResponsibilityLetter(logId, token);

            //update ffdue letters sent date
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
            var closeActions = true;
            await _logService.CloseActions(instructions, closeDate, User.GetUserName());

            //get countries count
            var genAppCount = await _dueCountryService.GenAppList.Where(c => c.FFDue.CloseDate == closeDate).CountAsync();

            //return success confirmation dialog
            return Ok(new {
                html = await _viewEngine.RenderPartialViewToString(this, "_ActionCloseResult", new ActionCloseResultViewModel()
                {
                    Success = closeActions,
                    Message = _localizer[(closeActions ? "Actions have been closed successfully." : "Unable to close actions.")].Value,
                    SendConfirmationLetter = sendConfirmationLetter,
                    SendAgentResponsibilityLetter = sendAgentResponsibilityLetter,
                    GenAppCount = genAppCount,
                    ConfirmationLetterResult = clientLetterResult,
                    AgentResponsibilityLetterResult = agentLetterResult
                }),
                genAppCount = genAppCount,
                genAppUrl = genAppCount == 0 ? "" : Url.Action("Index", "GenerateApplications"),
                genAppLabel = genAppCount == 0 ? "" : _localizer["Review Country Applications"].Value
            });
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

        [HttpPost, Authorize(Policy = ForeignFilingAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetReport([FromBody] FFActionCloseReportCriteria criteria)
        {
            var paramId = await _reportParametersService.SaveParameter(criteria.Ids);
            try
            {
                return await _reportService.GetReport(new FFActionCloseReportCriteriaViewModel()
                {
                    Token = criteria.Token,
                    ParameterId = paramId
                }, ReportType.FFActionClose);
            }
            catch
            {
                return BadRequest(_reportService.GetErrorMessage());
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> ShowCountries(int dueId)
        {
            var model = await _dueCountryService.QueryableList.Where(c => c.DueId == dueId)
                                                .Select(c => new SelectedCountryViewModel()
                                                {
                                                    Country = c.Country,
                                                    CountryName = c.DesCountry.CountryName,
                                                    Source = c.Source,
                                                    IsGenerated = (c.GenId ?? 0) > 0
                                                }).ToListAsync();

            ViewData.Model = model;
            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_SelectedCountries",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        public async Task<IActionResult> GetActionDueList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.ActionClosingList.Select(d => new { ActionDue = string.IsNullOrEmpty(d.PatActionDue.FFInstrxTypeAction.ActionDue) ? d.ActionDue : d.PatActionDue.FFInstrxTypeAction.ActionDue }).Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.ActionClosingList.ProjectTo<ClientListViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetInstructionTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.ActionClosingList.ProjectTo<FFInstructionTypeViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.ActionClosingList.ProjectTo<CountryLookupViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.ActionClosingList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetPatPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.CountryApplicationList.Where(t => t.ActionDues.Any(a => a.DueDates.Any(d => !string.IsNullOrEmpty(d.FFDue.ClientInstructionType)))), request, property, text, filterType, requiredRelation);
        }
    }
}
