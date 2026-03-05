using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using Kendo.Mvc;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.Entities;
using R10.Core.Entities.RMS;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.RMS;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Areas.RMS.Helpers;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Microsoft.EntityFrameworkCore;
using System.Net.Mail;
using R10.Web.Filters;
using R10.Web.Helpers;
using System.IO;
using R10.Core.Identity;
using R10.Web.Interfaces.RMS;

namespace R10.Web.Areas.RMS.Controllers
{
    //[Area("RMS"), Authorize(Policy = RMSAuthorizationPolicy.DecisionMaker)]
    [Area("RMS"), Authorize(Policy = RMSAuthorizationPolicy.CanAccessSystem)]
    public class PortfolioReviewController : PortfolioReviewBaseController
    {
        private readonly IEmailSender _emailSender;
        private readonly IEmailTemplateService _emailTemplateService;
        private readonly INotificationSettingManager _settingsManager;
        private readonly IReminderLogService<TmkDueDate, RMSRemLogDue> _rmsReminderLogService;
        private readonly ICPiUserPermissionManager _permissionManager;

        public PortfolioReviewController(
            IAuthorizationService authService,
            IRMSDueService rmsDueService,
            IRMSReminderSetupService reminderSetup,
            IEmailSender emailSender,
            IEmailTemplateService emailTemplateService,
            ISystemSettings<RMSSetting> rmsSettings,
            ISystemSettings<TmkSetting> tmkSettings,
            IStringLocalizer<SharedResource> localizer,
            INotificationSettingManager settingsManager,
            IReminderLogService<TmkDueDate, RMSRemLogDue> rmsReminderLogService,
            ICPiUserPermissionManager permissionManager,
            ExportHelper exportHelper,
            IReportService reportService,
            IReportParameterService reportParametersService,
            IRMSDocViewModelService rmsDocService,
            IBaseService<RMSReminderSetupDoc> reminderSetupDocService,
            IDocumentHelper documentHelper) :
            base(authService, rmsDueService, localizer, exportHelper, reportService, reportParametersService, rmsSettings, tmkSettings, rmsDocService, documentHelper)
        {
            _emailSender = emailSender;
            _emailTemplateService = emailTemplateService;
            _settingsManager = settingsManager;
            _rmsReminderLogService = rmsReminderLogService;
            _permissionManager = permissionManager;
        }

        public async Task<IActionResult> Index(int remId)
        {
            //redirect decision makers to IPDecisionCentral
            if (User.ShowIPDecisionCentral())
                return RedirectToAction("RMS", "IPDecisionCentral", remId > 0 ? new { area = "", remId = remId } : new { area = "" });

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

                var remLog = await _rmsReminderLogService.RemLogs.Where(l => l.RemId == remId && (User.IsSuper() || l.RemLogEmails.Any(e => e.Email.ToLower() == email))).FirstOrDefaultAsync();
                if (remLog != null)
                    mainSearchFilters = JsonConvert.DeserializeObject<List<QueryFilterViewModel>>(remLog.Filter);
            }
            return await Index(mainSearchFilters);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Index(List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new RMSInstructionPageViewModel()
            {
                Page = PageType.Search,
                PageId = "rmsPortfolioReviewSearch",
                Title = _localizer["Portfolio Review"].ToString(),
                CanAddRecord = false, 
                CanSendInstruction = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.DecisionMaker)).Succeeded,
                HasSavedCriteria = false,
                IsDecisionManagementUser = false //TODO: DECISION MANAGEMENT ?? await _rmsDueService.IsDecisionManagementUser()
            };

            foreach(var filter in mainSearchFilters)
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
            var model = new RMSInstructionPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "rmsPortfolioReview",
                Title = _localizer["Portfolio Review"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.DecisionMaker)).Succeeded,
                HasSavedCriteria = false,
                DefaultSort = DefaultSort,
                IsDecisionManagementUser = false, //TODO: DECISION MANAGEMENT ?? await _rmsDueService.IsDecisionManagementUser()
                InstructionTypes = await _rmsDueService.TicklerActionInstrxTypes.ProjectTo<RMSInstructionTypeActionDueViewModel>().ToListAsync()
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
            return await _settingsManager.GetRMSInstructionNotificationRecipients();
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult>  SendNotification(RMSInstructionNotification data, bool isClearedInstruction = false)
        {
            //todo: setting if notification is enabled
            var rmsSettings = await _rmsSettings.GetSetting();
            var result = new EmailSenderResult();
            var recipients = await GetNotificationRecipients();

            if (recipients.Count > 0)
            {
                //group email by locale
                var localeErrors = new List<string>();
                foreach (var locale in recipients.Select(m => m.Locale).Distinct().ToList())
                {
                    var emailType = string.IsNullOrEmpty(data.ClientInstruction) ? rmsSettings.ClearedInstructionNotification : rmsSettings.InstructionNotification;
                    var emailMessage = await _emailTemplateService.GetEmailMessage(emailType, locale,
                        new RMSInstructionNotification()
                        {
                            SenderEmail = User.GetEmail(),
                            SenderName = User.GetFullName(),
                            ClientCode = data.ClientCode,
                            CaseNumber = data.CaseNumber,
                            Country = data.Country,
                            TrademarkName = data.TrademarkName,
                            ActionDue = data.ActionDue,
                            DueDate = data.DueDate,
                            ClientInstruction = data.ClientInstruction,
                            CallToAction = "View Instructions",
                            CallToActionUrl = Url.RMSInstructionPageLink(Request.Scheme),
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

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveInstructionRemarks(int dueId, string remarks, string tStamp)
        {
            var result = await _rmsDueService.SaveInstructionRemarks(dueId, remarks, Convert.FromBase64String(tStamp ?? ""), User.GetUserName());
            return Json(new { tStamp = result, message = _localizer["Remarks has been saved successfully."].ToString() });
        }
    }
}