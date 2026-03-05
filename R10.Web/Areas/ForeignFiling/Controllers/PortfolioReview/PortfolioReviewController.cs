using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.ForeignFiling;
using R10.Web.Areas.ForeignFiling.Helpers;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.Controllers
{
    [Area("ForeignFiling"), Authorize(Policy = ForeignFilingAuthorizationPolicy.CanAccessSystem)]
    public class PortfolioReviewController : PortfolioReviewBaseController
    {
        private readonly IEmailSender _emailSender;
        private readonly IEmailTemplateService _emailTemplateService;
        private readonly INotificationSettingManager _settingsManager;
        private readonly IReminderLogService<PatDueDate, FFRemLogDue> _reminderLogService;
        private readonly ICPiUserPermissionManager _permissionManager;

        public PortfolioReviewController(
            IAuthorizationService authService, 
            IEmailSender emailSender, 
            IEmailTemplateService emailTemplateService,
            INotificationSettingManager settingsManager,
            IReminderLogService<PatDueDate, FFRemLogDue> reminderLogService,
            ICPiUserPermissionManager permissionManager,
            IFFDueService dueService,
            IFFDueCountryService dueCountryService,
            IStringLocalizer<SharedResource> localizer, 
            ExportHelper exportHelper, 
            IReportService reportService, 
            IReportParameterService reportParametersService, 
            ISystemSettings<FFSetting> ffSettings, 
            ISystemSettings<PatSetting> patSettings) : base(authService, dueService, dueCountryService, localizer, exportHelper, reportService, reportParametersService, ffSettings, patSettings)
        {
            _emailSender = emailSender;
            _emailTemplateService = emailTemplateService;
            _settingsManager = settingsManager;
            _reminderLogService = reminderLogService;
            _permissionManager = permissionManager;
        }

        public async Task<IActionResult> Index(int remId)
        {
            //redirect decision makers to IPDecisionCentral
            if (User.ShowIPDecisionCentral())
                return RedirectToAction("ForeignFiling", "IPDecisionCentral", remId > 0 ? new { area = "", remId = remId } : new { area = "" });

            var mainSearchFilters = new List<QueryFilterViewModel>();
            if (remId > 0)
            {
                var email = User.GetEmail().ToLower();
                if (User.GetUserType() == CPiUserType.ContactPerson)
                {
                    var entityFilter = await _permissionManager.UserEntityFilter(CPiEntityType.ContactPerson, User.GetUserIdentifier()).FirstOrDefaultAsync();
                    if (entityFilter != null && !string.IsNullOrEmpty(entityFilter.Email))
                        email = entityFilter.Email;
                }

                var remLog = await _reminderLogService.RemLogs.Where(l => l.RemId == remId && (User.IsSuper() || l.RemLogEmails.Any(e => e.Email.ToLower() == email))).FirstOrDefaultAsync();
                if (remLog != null)
                    mainSearchFilters = JsonConvert.DeserializeObject<List<QueryFilterViewModel>>(remLog.Filter);
            }
            return await Index(mainSearchFilters);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Index(List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new InstructionPageViewModel()
            {
                Page = PageType.Search,
                PageId = "foreignFilingPortfolioReviewSearch",
                Title = _localizer["Portfolio Review"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, ForeignFilingAuthorizationPolicy.DecisionMaker)).Succeeded,
                HasSavedCriteria = false
            };

            foreach (var filter in mainSearchFilters)
            {
                ViewData[filter.Property] = filter.Value;
            }

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var ffSettings = await _ffSettings.GetSetting();
            var model = new InstructionPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "foreignFilingPortfolioReview",
                Title = _localizer["Portfolio Review"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, ForeignFilingAuthorizationPolicy.DecisionMaker)).Succeeded,
                HasSavedCriteria = false,
                DefaultSort = DefaultSort,
                InstructionTypes = await _dueService.TicklerActionInstrxTypes.ProjectTo<FFInstructionTypeActionDueViewModel>().ToListAsync()
        };

            return PartialView("Index", model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        private async Task<List<LocalizedMailAddress>> GetNotificationRecipients()
        {
            return await _settingsManager.GetFFInstructionNotificationRecipients();
        }

        [HttpPost, Authorize(Policy = ForeignFilingAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SendNotification(FFInstructionNotification data, bool isClearedInstruction = false)
        {
            //todo: setting if notification is enabled
            var ffSettings = await _ffSettings.GetSetting();
            var result = new EmailSenderResult();
            var recipients = await GetNotificationRecipients();

            if (recipients.Count > 0)
            {
                //group email by locale
                var localeErrors = new List<string>();
                foreach (var locale in recipients.Select(m => m.Locale).Distinct().ToList())
                {
                    var emailType = string.IsNullOrEmpty(data.ClientInstruction) ? ffSettings.ClearedInstructionNotification : ffSettings.InstructionNotification;
                    var emailMessage = await _emailTemplateService.GetEmailMessage(emailType, locale,
                        new FFInstructionNotification()
                        {
                            SenderEmail = User.GetEmail(),
                            SenderName = User.GetFullName(),
                            ClientCode = data.ClientCode,
                            CaseNumber = data.CaseNumber,
                            Country = data.Country,
                            Title = data.Title,
                            ActionDue = data.ActionDue,
                            DueDate = data.DueDate,
                            ClientInstruction = data.ClientInstruction,
                            CallToAction = "View Instructions",
                            CallToActionUrl = Url.FFInstructionPageLink(Request.Scheme),
                            LogoUrl = Url.CPiLogoLink(Request.Scheme)
                        });

                    if (emailMessage != null)
                        result = await _emailSender.SendEmailAsync(recipients.Where(m => m.Locale == locale).Select(m => m.MailAddress).ToList(), emailMessage.Subject, emailMessage.Body);
                    else
                        localeErrors.Add(locale);
                }

                if (localeErrors.Count > 0)
                    result = new EmailSenderResult() { ErrorMessage = $"{_localizer["Email template not found. Unable to send email to all recipients."]} ({string.Join(",", localeErrors.ToArray())})" };
            }
            else
                result = new EmailSenderResult() { ErrorMessage = _localizer["Instruction notification recipient not found. Unable to send email."].ToString() };

            if (result.Success)
                return Ok();
            else
                return new JsonBadRequest(result.ErrorMessage);

            //todo: error logging
        }

        [HttpPost, Authorize(Policy = ForeignFilingAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveInstructionRemarks(int dueId, string remarks, string tStamp)
        {
            var result = await _dueService.SaveInstructionRemarks(dueId, remarks, Convert.FromBase64String(tStamp ?? ""), User.GetUserName());
            return Json(new { tStamp = result, message = _localizer["Remarks has been saved successfully."].ToString() });
        }
    }
}
