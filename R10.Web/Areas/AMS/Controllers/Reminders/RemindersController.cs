using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Linq.Expressions;
using System.Net;
using System.Net.Mail;
using System.Reflection;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;

namespace R10.Web.Areas.AMS.Controllers
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
    public class RemindersController : RemindersBaseController
    {
        private readonly IAMSReminderViewModelService _amsReminderViewModelService;
        private readonly IEmailSender _emailSender;
        private readonly IEmailTemplateService _emailTemplateService;
        private readonly IUserAccountService _userAccountService;

        public RemindersController(
            IAuthorizationService authService, 
            IAMSDueService amsDueService,
            IReminderLogService<AMSDue, AMSRemLogDue> amsReminderLogService, 
            IAMSReminderViewModelService amsReminderViewModelService, 
            IEmailSender emailSender, 
            IEmailTemplateService emailTemplateService, 
            ISystemSettings<AMSSetting> amsSettings, 
            IStringLocalizer<SharedResource> localizer, 
            IReportService reportService, 
            IHostingEnvironment hostingEnvironment, 
            IUserAccountService userAccountService) : base(authService, amsDueService, amsReminderLogService, amsSettings, localizer, reportService, hostingEnvironment)
        {
            _amsReminderViewModelService = amsReminderViewModelService;
            _emailSender = emailSender;
            _emailTemplateService = emailTemplateService;
            _userAccountService = userAccountService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new AMSReminderPageViewModel()
            {
                Page = PageType.Search,
                PageId = "amsRemindersSearch",
                Title = _localizer["Send Reminder"].ToString(),
                CanAddRecord = false,
                CanSendReminder = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.FullModify)).Succeeded, 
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
            var model = new AMSReminderPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "amsRemindersSearchResults",
                Title = _localizer["Send Reminder"].ToString(),
                CanAddRecord = false,
                CanSendReminder = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.FullModify)).Succeeded, 
                HasSavedCriteria = false
            };

            return PartialView("Index", model);
        }

        protected override async Task<IQueryable<AMSDue>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> instructables)
        {
            return await _amsReminderViewModelService.AddCriteria(mainSearchFilters, _amsDueService.PortfolioReviewList, User.IsAMSIntegrated());
        }

        protected override async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSDue> instructions)
        {
            return await _amsReminderViewModelService.CreateViewModelForGrid(request, instructions, User.IsAMSIntegrated());
        }

        protected override async Task<IQueryable<AMSDue>> GetAMSDueWithValidContacts(List<AMSReminderValidContactsViewModel> validContacts, IQueryable<AMSDue> instructables)
        {
            return await _amsReminderViewModelService.GetAMSDueWithValidContacts(validContacts, instructables, User.IsAMSIntegrated());
        }

        protected override async Task<List<AMSReminderValidContactsViewModel>> GetValidContacts(IQueryable<AMSDue> amsDue)
        {
            return await _amsReminderViewModelService.GetValidContacts(amsDue, User.IsAMSIntegrated());
        }

        protected override async Task<byte[]> SaveReminderOption(int recipientID, ReminderOption option, bool value, byte[] tStamp)
        {
            return await _amsReminderViewModelService.SaveReminderOption(recipientID, option, value, tStamp, User.GetUserName());
        }

        protected override async Task SaveClientLastReminderDate(int remId, DateTime remDate)
        {
            await _amsDueService.SaveClientLastReminderDate(remId, remDate);
        }

        protected override async Task SendReminder(int remId, string token)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var senderEmail = User.GetEmail();
            var senderName = User.GetFullName();
            var sentNewDecisionMakerAccounts = new List<string>();
            var newPasswordNotification = string.Empty;
            var remLogDues = _amsReminderLogService.RemLogDues.Where(d => d.RemId == remId);

            //From address is overriden with Smpt.Sender if Smpt.AllowSpoofing is false
            var fromAddress = new MailAddress(senderEmail, senderName);
            _emailSender.From = fromAddress;

            // bcc sender on both reminder email and atty summary email
            //todo: send one email confirmation/summary (remlog data) to sender instead of bcc?
            _emailSender.Bcc.Add(fromAddress);

            //get recipients based on remId
            var recipients = await _amsReminderViewModelService.GetRecipients(remLogDues);

            //get new password notification letter for sending decision maker's password
            if (recipients.Any(r => (r.ReceiveReminderOnline ?? false)))
            {
                newPasswordNotification = await _amsReminderViewModelService.GetNewDecisionMakerNotification();
                if (string.IsNullOrEmpty(newPasswordNotification))
                    newPasswordNotification = await _userAccountService.GetDefaultNewPasswordNotification(amsSettings.DecisionMakerRequireChangePassword);
            }

            //loop through recipients by client
            foreach (var client in recipients.Select(r => new { r.ClientCode, r.ClientName, r.GenerateCcRemToAtty, r.ReminderCoverLetter, r.AttorneySummaryCoverLetter, r.ClientLanguageCulture }).Distinct())
            {
                var recipientsbyClient = recipients.Where(r => r.ClientCode == client.ClientCode).Distinct().ToList();
                var recipientList = string.Join("<br/>", recipientsbyClient.Select(r => $"{r.ContactName} &lt;{r.Email}&gt;").ToArray());
                
                //generate cover letter and report by language
                foreach (var languageCulture in recipientsbyClient.Select(r => r.LanguageCulture).Distinct())
                {
                    //generate report
                    var reminderReport = "";
                    if (recipientsbyClient.Any(r => r.LanguageCulture == languageCulture && (r.ReceiveReminderReport ?? false)))
                    {
                        reminderReport = await GenerateReport(new AMSReminderReportCriteriaViewModel()
                        {
                            Token = token,
                            RemID = remId,
                            Client = amsSettings.IsSendRemindersToAttorney ? "" : client.ClientCode,
                            Attorney = amsSettings.IsSendRemindersToAttorney ? client.ClientCode : "",
                            ClientRefLabel = amsSettings.LabelClientRef,
                            ShowClientRef = amsSettings.PortfolioHasClientRef,
                            ShowCostToExpiration = amsSettings.PortfolioHasCostToExpiration,
                            IsFamilyLayout = amsSettings.PortfolioHasFamilyLayout,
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
                        var callToActionUrl = (recipient.ReceiveReminderOnline ?? false) ? Url.AMSPortfolioReviewPageLink(Request.Scheme) : "";

                        //apply message template data
                        var emailMessage = new EmailMessage(emailTemplate.Subject, emailTemplate.Body);
                        emailMessage.ApplyData(new AMSReminderCoverLetter()
                        {
                            SenderEmail = senderEmail,
                            SenderName = senderName,
                            ClientCode = client.ClientCode,
                            ClientName = client.ClientName,
                            ContactName = recipient.ContactName,
                            ContactGreeting = recipient.Greeting,
                            RecipientList = recipientList,
                            CallToAction = _localizer.GetStringWithCulture("View Annuities", languageCulture),
                            CallToActionUrl = callToActionUrl,
                            LogoUrl = Url.CPiLogoLink(Request.Scheme)
                        });

                        //remove cta if reminder option is report only
                        if (string.IsNullOrEmpty(callToActionUrl))
                            emailMessage.Body = emailMessage.Body.RemoveSection("cta");

                        //attach report
                        _emailSender.Attachments = new List<string>();
                        if (recipient.ReceiveReminderReport ?? false)
                            _emailSender.Attachments.Add(reminderReport);

                        //send reminder email
                        var result = await _emailSender.SendEmailAsync(recipient.Email, emailMessage.Subject, emailMessage.Body);

                        if (result.Success)
                        {
                            var sentDate = DateTime.Now;

                            //save reminder sent date
                            await _amsReminderViewModelService.SaveLastReminderSentDate(recipient.ClientContactID, sentDate, User.GetUserName());

                            //get sent options for reminder log
                            var sendOptions = new List<string>();

                            if (recipient.ReceiveReminderOnline ?? false)
                                sendOptions.Add("ONLINE");

                            if (recipient.ReceiveReminderReport ?? false)
                                sendOptions.Add("REPORT");

                            var sendOption = string.Join("|", sendOptions.ToArray());

                            //save reminder recipient log
                            await _amsReminderLogService.SaveRecipient(new RemLogEmail<AMSDue, AMSRemLogDue>()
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
                            if ((recipient.ReceiveReminderOnline ?? false) && !sentNewDecisionMakerAccounts.Contains(recipient.Email))
                            {
                                await CreateDecisionMakerAccount(remId, recipient.Email, recipient.FirstName, recipient.LastName, recipient.ContactID, recipient.LanguageCulture, newPasswordNotification);
                                sentNewDecisionMakerAccounts.Add(recipient.Email);
                            }
                        }
                        else
                            await LogError(remId, result.ErrorMessage);
                    }
                }

                //send summary to attorneys
                if (amsSettings.HasCcRemAttorney && (client.GenerateCcRemToAtty ?? false))
                {
                    //get recipients based on remlog
                    var attorneys = await _amsReminderViewModelService.GetCCAttorneysByClient(remLogDues, client.ClientCode, client.ClientLanguageCulture);

                    //generate cover letter by language
                    foreach (var locale in attorneys.Select(a => a.Locale).Distinct())
                    {
                        //get message template
                        //use ReminderCoverLetter if AttorneySummaryCoverLetter is not defined
                        var emailTemplate = await _emailTemplateService.GetEmailMessage(string.IsNullOrEmpty(client.AttorneySummaryCoverLetter) ? client.ReminderCoverLetter : client.AttorneySummaryCoverLetter, locale);
                        if (emailTemplate == null)
                            await LogError(remId, string.Format(_localizer["Unable to find cover letter for {0}: {1}"].ToString(), client.ClientCode, $"{client.ReminderCoverLetter} ({locale})"));

                        //group recipients by language
                        foreach (var attorney in attorneys.Where(a => a.Locale == locale))
                        {
                            //apply message template data
                            var emailMessage = new EmailMessage(emailTemplate.Subject, emailTemplate.Body);
                            emailMessage.ApplyData(new AMSReminderCoverLetter()
                            {
                                SenderEmail = senderEmail,
                                SenderName = senderName,
                                ClientCode = client.ClientCode,
                                ClientName = client.ClientName,
                                ContactName = attorney.DisplayName,
                                ContactGreeting = attorney.Greeting,
                                RecipientList = "",     //do not display cc list
                                CallToAction = _localizer.GetStringWithCulture("View Annuities", locale),
                                CallToActionUrl = "",   //do not display call to action
                                LogoUrl = Url.CPiLogoLink(Request.Scheme)
                            });

                            //remove call to action
                            emailMessage.Body = emailMessage.Body.RemoveSection("cta");

                            //remove cc list section
                            emailMessage.Body = emailMessage.Body.RemoveSection("cc");

                            //generate report
                            var attorneySummary = await GenerateReport(new AMSReminderReportCriteriaViewModel()
                            {
                                Token = token,
                                RemID = remId,
                                Client = client.ClientCode,
                                Attorney = attorney.AttorneyCode,
                                ClientRefLabel = amsSettings.LabelClientRef,
                                ShowClientRef = amsSettings.PortfolioHasClientRef,
                                ShowCostToExpiration = amsSettings.PortfolioHasCostToExpiration,
                                IsFamilyLayout = amsSettings.PortfolioHasFamilyLayout,
                                LanguageCode = locale
                            });

                            //attach report
                            _emailSender.Attachments = new List<string>() { attorneySummary };

                            //send attorney summary email
                            var result = await _emailSender.SendEmailAsync(attorney.MailAddress.Address, emailMessage.Subject, emailMessage.Body);

                            if (result.Success)
                            {
                                //save reminder recipient log
                                await _amsReminderLogService.SaveRecipient(new RemLogEmail<AMSDue, AMSRemLogDue>()
                                {
                                    RemId = remId,
                                    SentDate = DateTime.Now,
                                    Sender = senderEmail,
                                    SendOption = "CCATTORNEY",
                                    Client = client.ClientCode,
                                    ClientName = client.ClientName,
                                    Contact = attorney.AttorneyCode,
                                    ContactName = attorney.DisplayName,
                                    Email = attorney.Address,
                                    Subject = emailMessage.Subject,
                                    Body = emailMessage.Body,
                                    Attachment = Path.GetFileName(attorneySummary)
                                });
                            }
                            else
                                await LogError(remId, result.ErrorMessage);
                        }
                    }
                }
            }
        }

        [HttpPost]
        [Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Preview(string code, int contactId)
        {
            var amsSettings = await _amsSettings.GetSetting();

            if (!amsSettings.HasReminderPreview)
                return Forbid();

            var recipients = await _amsReminderViewModelService.GetPreviewRecipients(code, _amsDueService.PortfolioReviewList, User.IsAMSIntegrated());
            var recipient = recipients.Where(r => r.ContactID == contactId).FirstOrDefault();

            if (recipient == null)
                return BadRequest(_localizer["Recipient not found."].ToString());

            var emailTemplate = await _emailTemplateService.GetEmailMessage(recipient.ReminderCoverLetter, recipient.LanguageCulture);

            //do not show cta if reminder option is report only
            var callToActionUrl = (recipient.ReceiveReminderOnline ?? false) ? Url.AMSPortfolioReviewPageLink(Request.Scheme) : "";

            //apply message template data
            var emailMessage = new EmailMessage(emailTemplate.Subject, emailTemplate.Body);
            var senderEmail = User.GetEmail();
            var senderName = User.GetFullName();

            emailMessage.ApplyData(new AMSReminderCoverLetter()
            {
                SenderEmail = senderEmail,
                SenderName = senderName,
                ClientCode = recipient.ClientCode,
                ClientName = recipient.ClientName,
                ContactName = recipient.ContactName,
                ContactGreeting = recipient.Greeting,
                //RecipientList = recipientList,
                CallToAction = _localizer.GetStringWithCulture("View Annuities", recipient.LanguageCulture),
                CallToActionUrl = callToActionUrl,
                LogoUrl = Url.CPiLogoLink(Request.Scheme)
            });

            //remove cc section
            emailMessage.Body = emailMessage.Body.RemoveSection("cc");

            //remove cta if reminder option is report only
            if (string.IsNullOrEmpty(callToActionUrl))
                emailMessage.Body = emailMessage.Body.RemoveSection("cta");

            var model = new AMSReminderPreviewViewModel()
            {
                ToRecipients = $"{recipient.ContactName} <{recipient.Email}>",
                BccRecipients = $"{senderName} <{senderEmail}>",
                Recipients = recipients.Where(recipient => recipient.ContactID != contactId).Select(recipient => $"{recipient.ContactName} <{recipient.Email}>").ToList(),
                Subject = emailMessage.Subject,
                Body = emailMessage.Body,
                ReceiveReminderOnline = recipient.ReceiveReminderOnline,
                ReceiveReminderReport = recipient.ReceiveReminderReport,
                ClientCode = recipient.ClientCode,
                ClientName = recipient.ClientName,
                ClientContactID = recipient.ClientContactID,
                ContactID = recipient.ContactID,
                Contact = recipient.Contact,
                ContactName = recipient.ContactName,
                ContactEmail = recipient.Email,
                ContactFirstName = recipient.FirstName,
                ContactLastName = recipient.LastName,
                LanguageCulture = recipient.LanguageCulture
            };

            return PartialView("_ReminderPreview", model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        [Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> SendEmail(AMSReminderPreviewViewModel message, string authToken)
        {
            var amsSettings = await _amsSettings.GetSetting();

            if (!amsSettings.HasReminderPreview)
                return Forbid();

            var senderEmail = User.GetEmail();
            var senderName = User.GetFullName();

            //to data entry field is disabled
            if (string.IsNullOrEmpty(message.ToRecipients))
                message.ToRecipients = $"{message.ContactName} <{message.ContactEmail}>";

            //no search filter
            var mainSearchFilters = new List<QueryFilterViewModel>();

            //save search filters for reminder log
            //mainSearchFilters will be empty after AddCriteria call
            var filter = JsonConvert.SerializeObject(mainSearchFilters);
            var amsDue = await AddCriteria(mainSearchFilters, _amsDueService.PortfolioReviewList);
            var validContacts = new List<AMSReminderValidContactsViewModel>()
            {
                new AMSReminderValidContactsViewModel() { Client = message.ClientCode, ClientContactID = message.ClientContactID }
            };

            //save reminder logs
            var remDate = DateTime.Now;
            var amsDueWithValidContacts = await GetAMSDueWithValidContacts(validContacts, amsDue);
            var remId = await _amsReminderLogService.SaveRemLog(amsDueWithValidContacts, remDate, filter, User.GetUserName());

            //generate report
            var reminderReport = "";
            if (message.ReceiveReminderReport ?? false)
            {
                reminderReport = await GenerateReport(new AMSReminderReportCriteriaViewModel()
                {
                    Token = authToken,
                    RemID = remId,
                    Client = amsSettings.IsSendRemindersToAttorney ? "" : message.ClientCode,
                    Attorney = amsSettings.IsSendRemindersToAttorney ? message.ClientCode : "",
                    ClientRefLabel = amsSettings.LabelClientRef,
                    ShowClientRef = amsSettings.PortfolioHasClientRef,
                    ShowCostToExpiration = amsSettings.PortfolioHasCostToExpiration,
                    IsFamilyLayout = amsSettings.PortfolioHasFamilyLayout,
                    LanguageCode = message.LanguageCulture
                });
            }

            //attach report
            _emailSender.Attachments = new List<string>();
            if (!string.IsNullOrEmpty(reminderReport))
                _emailSender.Attachments.Add(reminderReport);

            //from address is overriden with Smpt.Sender if Smpt.AllowSpoofing is false
            _emailSender.From = new MailAddress(senderEmail, senderName);
            
            //cc addresses
            _emailSender.Cc = message.CcRecipients.SplitEmails();

            //bcc addresses
            _emailSender.Bcc = message.BccRecipients.SplitEmails();

            //send reminder email
            var body = WebUtility.HtmlDecode(message.Body);
            var result = await _emailSender.SendEmailAsync(message.ToRecipients.SplitEmails(), message.Subject, body);

            if (result.Success)
            {
                var sentDate = DateTime.Now;

                //save reminder sent date
                await _amsReminderViewModelService.SaveLastReminderSentDate(message.ClientContactID, sentDate, User.GetUserName());

                //get sent options for reminder log
                var sendOptions = new List<string>();

                if (message.ReceiveReminderOnline ?? false)
                    sendOptions.Add("ONLINE");

                if (message.ReceiveReminderReport ?? false)
                    sendOptions.Add("REPORT");

                var sendOption = string.Join("|", sendOptions.ToArray());

                //save reminder recipient log
                await _amsReminderLogService.SaveRecipient(new RemLogEmail<AMSDue, AMSRemLogDue>()
                {
                    RemId = remId,
                    SentDate = sentDate,
                    Sender = senderEmail,
                    SendOption = sendOption,
                    Client = message.ClientCode,
                    ClientName = message.ClientName,
                    Contact = message.Contact,
                    ContactName = message.ContactName,
                    Email = message.ContactEmail,
                    Subject = message.Subject,
                    Body = body,
                    Attachment = Path.GetFileName(reminderReport)
                });

                //create decision maker user account
                if (message.ReceiveReminderOnline ?? false)
                {
                    var newPasswordNotification = await _amsReminderViewModelService.GetNewDecisionMakerNotification();
                    if (string.IsNullOrEmpty(newPasswordNotification))
                        newPasswordNotification = await _userAccountService.GetDefaultNewPasswordNotification(amsSettings.DecisionMakerRequireChangePassword);

                    await CreateDecisionMakerAccount(remId, message.ContactEmail, message.ContactFirstName, message.ContactLastName, message.ContactID, message.LanguageCulture, newPasswordNotification);
                }

                //update amsdue
                await SaveClientLastReminderDate(remId, remDate);

                return Json(new { message = _localizer["Reminder has been sent successfully."].ToString() });
            }
            else
                await LogError(remId, result.ErrorMessage);

            return BadRequest(result.ErrorMessage);
        }

        private async Task CreateDecisionMakerAccount(int remId, string email, string firstName, string lastName, int contactId, string languageCulture, string newPasswordNotification)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var newPassword = string.Empty;
            var requireChangePassword = false;

            try
            {
                newPassword = await _userAccountService.CreateDecisionMakerUser(
                    amsSettings.IsSendRemindersToAttorney ? CPiUserType.Attorney : CPiUserType.ContactPerson,
                    SystemType.AMS,
                    email,
                    firstName,
                    lastName,
                    contactId,
                    requireChangePassword);
            }
            catch (Exception e)
            {
                await LogError(remId, string.Format(_localizer["Error creating user account for {0}: {1}"].ToString(), email, e.Message), true);
            }

            //send new password to recipient
            if (!string.IsNullOrEmpty(newPassword))
            {
                var sendNewPasswordResult = await _userAccountService.SendNewPassword(languageCulture, newPasswordNotification,
                    new UserAccountEmail()
                    {
                        FirstName = firstName,
                        LastName = lastName,
                        Email = email,
                        Password = newPassword,
                        CallToAction = _localizer.GetStringWithCulture("Login", languageCulture),
                        CallToActionUrl = Url.LoginLink(Request.Scheme),
                        LogoUrl = Url.CPiLogoLink(Request.Scheme)
                    });

                if (!sendNewPasswordResult.Success)
                    await LogError(remId, string.Format(_localizer["Error sending new password for {0}: {1}"].ToString(), email, sendNewPasswordResult.ErrorMessage), true);
            }
        }
    }
}