using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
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
using R10.Web.Interfaces.ForeignFiling;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net.Mail;
using System.Threading.Tasks;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;

namespace R10.Web.Areas.ForeignFiling.Controllers.Reminders
{
    [Area("ForeignFiling"), Authorize(Policy = ForeignFilingAuthorizationPolicy.RegularUser)]
    public class RemindersController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IFFDueService _dueService;
        private readonly IReminderLogService<PatDueDate, FFRemLogDue> _reminderLogService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;
        private readonly IHostingEnvironment _hostingEnvironment;
        private readonly IFFReminderViewModelService _reminderViewModelService;
        private readonly IEmailSender _emailSender;
        private readonly IEmailTemplateService _emailTemplateService;
        private readonly ISystemSettings<FFSetting> _settings;
        private readonly IUserAccountService _userAccountService;

        public RemindersController(IAuthorizationService authService, IFFDueService dueService, IReminderLogService<PatDueDate, FFRemLogDue> reminderLogService, IStringLocalizer<SharedResource> localizer, IReportService reportService, IHostingEnvironment hostingEnvironment, IFFReminderViewModelService reminderViewModelService, IEmailSender emailSender, IEmailTemplateService emailTemplateService, ISystemSettings<FFSetting> settings, IUserAccountService userAccountService)
        {
            _authService = authService;
            _dueService = dueService;
            _reminderLogService = reminderLogService;
            _localizer = localizer;
            _reportService = reportService;
            _hostingEnvironment = hostingEnvironment;
            _reminderViewModelService = reminderViewModelService;
            _emailSender = emailSender;
            _emailTemplateService = emailTemplateService;
            _settings = settings;
            _userAccountService = userAccountService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new FFReminderPageViewModel()
            {
                Page = PageType.Search,
                PageId = "ffRemindersSearch",
                Title = _localizer["Foreign Filing Reminder"].ToString(),
                CanAddRecord = false,
                CanSendReminder = (await _authService.AuthorizeAsync(User, ForeignFilingAuthorizationPolicy.FullModify)).Succeeded, 
                HasSavedCriteria = false
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new FFReminderPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "ffRemindersSearchResults",
                Title = _localizer["Foreign Filing Reminder"].ToString(),
                CanAddRecord = false,
                CanSendReminder = (await _authService.AuthorizeAsync(User, ForeignFilingAuthorizationPolicy.FullModify)).Succeeded, 
                HasSavedCriteria = false
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                //remove token and instructBydate from filters list
                var token = mainSearchFilters.GetToken();
                var instructByDate = mainSearchFilters.GetInstructByDate();

                var instructables = _dueService.InstructableList.AddCriteria(mainSearchFilters);
                var result = await _reminderViewModelService.CreateViewModelForGrid(request, instructables);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = ForeignFilingAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveReminderOption(int clientContactID, ReminderOption option, bool value, string tStamp)
        {
            var result = await _reminderViewModelService.SaveReminderOption(clientContactID, option, value, Convert.FromBase64String(tStamp), User.GetUserName());
            return Json(new { tStamp = result, message = _localizer["Record has been saved successfully."].ToString() });
        }

        [HttpPost, Authorize(Policy = ForeignFilingAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SendReminder(List<QueryFilterViewModel> mainSearchFilters)
        {
            //get web api authorization token for report generation
            var token = mainSearchFilters.GetToken();

            //save search filters for reminder log
            //mainSearchFilters will be empty after AddCriteria call
            var filter = JsonConvert.SerializeObject(mainSearchFilters);
            //get instruct by date
            var instructByDate = mainSearchFilters.GetInstructByDate();
            var instructables = _dueService.InstructableList.AddCriteria(mainSearchFilters);
            var validContacts = await _reminderViewModelService.GetValidContacts(instructables);

            if (validContacts.Count == 0)
                return BadRequest(_localizer["No recipients selected."].ToString());

            //return BadRequest(_localizer["Not implemented."].ToString());
            //save reminder logs
            var remDate = DateTime.Now;
            var ffDueWithValidContacts = _reminderViewModelService.GetDueWithValidContacts(validContacts, instructables);
            var remId = await _reminderLogService.SaveRemLog(ffDueWithValidContacts, remDate, filter, User.GetUserName());

            //send reminders
            await SendReminder(remId, token, instructByDate);

            //update ffdue
            await _dueService.SaveClientLastReminderDate(remId, remDate);

            return Json(new { message = _localizer["Reminders has been sent successfully."].ToString() });
        }

        private async Task SendReminder(int remId, string token, DateTime? instructByDate)
        {
            var settings = await _settings.GetSetting();
            var senderEmail = User.GetEmail();
            var senderName = User.GetFullName();
            var sentNewDecisionMakerAccounts = new List<string>();
            var newPasswordNotification = string.Empty;
            var remLogDues = _reminderLogService.RemLogDues.Where(d => d.RemId == remId);

            //From address is overriden with Smpt.Sender if Smpt.AllowSpoofing is false
            var fromAddress = new MailAddress(senderEmail, senderName);
            _emailSender.From = fromAddress;

            // bcc sender on both reminder email and atty summary email
            //todo: send one email confirmation/summary (remlog data) to sender instead of bcc?
            _emailSender.Bcc.Add(fromAddress);

            //get recipients based on remId
            var recipients = await _reminderViewModelService.GetRecipients(remLogDues);

            //get new password notification letter for sending decision maker's password
            if (recipients.Any(r => (r.FFReceiveReminder ?? false)))
            {
                newPasswordNotification = await _reminderViewModelService.GetNewDecisionMakerNotification();
                if (string.IsNullOrEmpty(newPasswordNotification))
                    newPasswordNotification = await _userAccountService.GetDefaultNewPasswordNotification(settings.DecisionMakerRequireChangePassword);
            }

            //loop through recipients by client
            foreach (var client in recipients.Select(r => new { r.ClientCode, r.ClientName, r.ReminderCoverLetter, r.ClientLanguageCulture }).Distinct())
            {
                var recipientsbyClient = recipients.Where(r => r.ClientCode == client.ClientCode).Distinct().ToList();
                var recipientList = string.Join("<br/>", recipientsbyClient.Select(r => $"{r.ContactName} &lt;{r.Email}&gt;").ToArray());

                //generate cover letter and report by language
                foreach (var languageCulture in recipientsbyClient.Select(r => r.LanguageCulture).Distinct())
                {
                    //generate report
                    var reminderReport = "";
                    if (recipientsbyClient.Any(r => r.LanguageCulture == languageCulture && (r.FFReceiveReminderReport ?? false)))
                    {
                        reminderReport = await GenerateReport(new FFReminderReportCriteriaViewModel()
                        {
                            Token = token,
                            RemID = remId,
                            Client = client.ClientCode,
                            ClientRefLabel = settings.LabelClientRef,
                            ShowClientRef = settings.PortfolioHasClientRef,
                            LanguageCode = languageCulture
                        });
                    }

                    //get message template
                    var emailTemplate = await _emailTemplateService.GetEmailMessage(client.ReminderCoverLetter, languageCulture);
                    if (emailTemplate == null)
                    {
                        await LogError(remId, string.Format(_localizer["Unable to find cover letter for {0}: {1}"].ToString(), client.ClientCode, $"{client.ReminderCoverLetter} ({languageCulture})"));
                        continue;
                    }

                    //group recipients by language
                    foreach (var recipient in recipientsbyClient.Where(r => r.LanguageCulture == languageCulture))
                    {
                        //do not show cta if reminder option is report only
                        var callToActionUrl = (recipient.FFReceiveReminder ?? false) ? Url.FFPortfolioReviewPageLink(remId, Request.Scheme) : "";

                        //apply message template data
                        var emailMessage = new EmailMessage(emailTemplate.Subject, emailTemplate.Body);
                        if (settings.HasInstructByDate)
                            emailMessage.ApplyData(new FFReminderWithInstructByDateCoverLetter()
                            {
                                SenderEmail = senderEmail,
                                SenderName = senderName,
                                ClientCode = client.ClientCode,
                                ClientName = client.ClientName,
                                ContactName = recipient.ContactName,
                                ContactGreeting = recipient.ContactGreeting,
                                RecipientList = recipientList,
                                CallToAction = _localizer.GetStringWithCulture("View Foreign Filing", languageCulture),
                                CallToActionUrl = callToActionUrl,
                                LogoUrl = Url.CPiLogoLink(Request.Scheme),
                                InstructByDate = instructByDate.FormatToDisplay()
                            });
                        else
                            emailMessage.ApplyData(new FFReminderCoverLetter()
                            {
                                SenderEmail = senderEmail,
                                SenderName = senderName,
                                ClientCode = client.ClientCode,
                                ClientName = client.ClientName,
                                ContactName = recipient.ContactName,
                                ContactGreeting = recipient.ContactGreeting,
                                RecipientList = recipientList,
                                CallToAction = _localizer.GetStringWithCulture("View Foreign Filing", languageCulture),
                                CallToActionUrl = callToActionUrl,
                                LogoUrl = Url.CPiLogoLink(Request.Scheme)
                            });

                        //remove cta if reminder option is report only
                        if (string.IsNullOrEmpty(callToActionUrl))
                            emailMessage.Body = emailMessage.Body.RemoveSection("cta");

                        //attach report
                        _emailSender.Attachments = new List<string>();
                        if (recipient.FFReceiveReminderReport ?? false)
                            _emailSender.Attachments.Add(reminderReport);

                        //send reminder email
                        var result = await _emailSender.SendEmailAsync(recipient.Email, emailMessage.Subject, emailMessage.Body);

                        if (result.Success)
                        {
                            var sentDate = DateTime.Now;

                            //save reminder sent date
                            await _reminderViewModelService.SaveLastReminderSentDate(recipient.ClientContactID, sentDate, User.GetUserName());

                            //get sent options for reminder log
                            var sendOptions = new List<string>();

                            if (recipient.FFReceiveReminder ?? false)
                                sendOptions.Add("ONLINE");

                            if (recipient.FFReceiveReminderReport ?? false)
                                sendOptions.Add("REPORT");

                            var sendOption = string.Join("|", sendOptions.ToArray());

                            //save reminder recipient log
                            await _reminderLogService.SaveRecipient(new RemLogEmail<PatDueDate, FFRemLogDue>()
                            {
                                RemId = remId,
                                SentDate = sentDate,
                                Sender = senderEmail,
                                SendOption = sendOption,
                                Client = recipient.ClientCode,
                                ClientName = recipient.ClientName,
                                Contact = recipient.Contact,
                                ContactName = recipient.ContactName,
                                Email = recipient.Email,
                                Subject = emailMessage.Subject,
                                Body = emailMessage.Body,
                                Attachment = Path.GetFileName(reminderReport)
                            });

                            //create decision maker user account
                            if ((recipient.FFReceiveReminder ?? false) && !sentNewDecisionMakerAccounts.Contains(recipient.Email))
                            {
                                var newPassword = string.Empty;
                                var requireChangePassword = false;

                                try
                                {
                                    newPassword = await _userAccountService.CreateDecisionMakerUser(
                                        CPiUserType.ContactPerson,
                                        SystemType.ForeignFiling,
                                        recipient.Email,
                                        recipient.FirstName,
                                        recipient.LastName,
                                        recipient.ContactID,
                                        requireChangePassword);
                                }
                                catch (Exception e)
                                {
                                    await LogError(remId, string.Format(_localizer["Error creating user account for {0}: {1}"].ToString(), recipient.Email, e.Message), true);
                                }

                                //send new password to recipient
                                if (!string.IsNullOrEmpty(newPassword))
                                {
                                    var sendNewPasswordResult = await _userAccountService.SendNewPassword(recipient.LanguageCulture, newPasswordNotification,
                                        new UserAccountEmail()
                                        {
                                            FirstName = recipient.FirstName,
                                            LastName = recipient.LastName,
                                            Email = recipient.Email,
                                            Password = newPassword,
                                            CallToAction = _localizer.GetStringWithCulture("Login", languageCulture),
                                            CallToActionUrl = Url.LoginLink(Request.Scheme),
                                            LogoUrl = Url.CPiLogoLink(Request.Scheme)
                                        });

                                    if (!sendNewPasswordResult.Success)
                                        await LogError(remId, string.Format(_localizer["Error sending new password for {0}: {1}"].ToString(), recipient.Email, sendNewPasswordResult.ErrorMessage), true);
                                }

                                sentNewDecisionMakerAccounts.Add(recipient.Email);
                            }
                        }
                        else
                            await LogError(remId, result.ErrorMessage);
                    }
                }
            }
        }

        protected async Task<string> GenerateReport(FFReminderReportCriteriaViewModel criteria)
        {
            try
            {
                FileStreamResult fsr = (FileStreamResult)(await _reportService.GetReport(criteria, ReportType.FFReminder));

                var fileName = $"ForeignFilingList_{criteria.Client}.pdf".AppendTimeStamp();
                var fullPath = Path.Combine(_hostingEnvironment.GetFFLogFolder(), fileName);

                using (FileStream outputFileStream = new FileStream(fullPath, FileMode.Create))
                {
                    fsr.FileStream.CopyTo(outputFileStream);
                }

                return fullPath;
            }
            catch (Exception e)
            {
                await LogError(criteria.RemID, e.Message);
                return "";
            }
        }

        [ValidateAntiForgeryToken]
        public Microsoft.AspNetCore.Mvc.PartialViewResult GetInstructByDate(DateTime? instructByDate)
        {
            return PartialView("_DatePickerInstructByDate", instructByDate);
        }

        protected async Task LogError(int remId, string message, bool ignore = false)
        {
            await _reminderLogService.SaveError(new RemLogError<PatDueDate, FFRemLogDue>() { RemId = remId, Message = message });

            if (!ignore)
                throw new ApplicationException(message);
        }
    }
}
