using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net.Mail;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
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
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;

namespace R10.Web.Areas.AMS.Controllers.PrepayReminders
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
    public class PrepayRemindersController : RemindersBaseController
    {
        private readonly IAMSPrepayViewModelService _amsPrepayViewModelService;
        private readonly IEmailSender _emailSender;
        private readonly IEmailTemplateService _emailTemplateService;
        private readonly IClientContactService _clientContactService;

        public PrepayRemindersController(
            IAuthorizationService authService,
            IAMSDueService amsDueService,
            IReminderLogService<AMSDue, AMSRemLogDue> amsReminderLogService,
            IAMSPrepayViewModelService amsPrepayViewModelService,
            IClientContactService clientContactService,
            IEmailSender emailSender,
            IEmailTemplateService emailTemplateService,
            ISystemSettings<AMSSetting> amsSettings,
            IStringLocalizer<SharedResource> localizer,
            IReportService reportService,
            IHostingEnvironment hostingEnvironment) : base(authService, amsDueService, amsReminderLogService, amsSettings, localizer, reportService, hostingEnvironment)
        {
            _amsPrepayViewModelService = amsPrepayViewModelService;
            _emailSender = emailSender;
            _emailTemplateService = emailTemplateService;
            _clientContactService = clientContactService;
        }

        [Authorize(Policy = AMSAuthorizationPolicy.IsLawFirm)]
        public async Task<IActionResult> Index()
        {
            var model = new AMSReminderPageViewModel()
            {
                Page = PageType.Search,
                PageId = "amsPrepayRemindersSearch",
                Title = _localizer["Send Prepay Reminder"].ToString(),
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
                Title = _localizer["Send Prepay Reminder"].ToString(),
                CanAddRecord = false,
                CanSendReminder = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.FullModify)).Succeeded, 
                HasSavedCriteria = false
            };

            return PartialView("Index", model);
        }

        protected override async Task<IQueryable<AMSDue>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> instructables)
        {
            return await _amsPrepayViewModelService.AddCriteria(mainSearchFilters, _amsDueService.PortfolioReviewList, User.IsAMSIntegrated());
        }

        protected override async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSDue> instructions)
        {
            return await _amsPrepayViewModelService.CreateViewModelForGrid(request, instructions, User.IsAMSIntegrated());
        }

        protected override async Task<IQueryable<AMSDue>> GetAMSDueWithValidContacts(List<AMSReminderValidContactsViewModel> validContacts, IQueryable<AMSDue> instructables)
        {
            return await _amsPrepayViewModelService.GetAMSDueWithValidContacts(validContacts, instructables, User.IsAMSIntegrated());
        }

        protected override async Task<List<AMSReminderValidContactsViewModel>> GetValidContacts(IQueryable<AMSDue> amsDue)
        {
            return await _amsPrepayViewModelService.GetValidContacts(amsDue, User.IsAMSIntegrated());
        }

        protected override async Task<byte[]> SaveReminderOption(int recipientID, ReminderOption option, bool value, byte[] tStamp)
        {
            return await _clientContactService.SaveReminderOption(recipientID, option, value, tStamp, User.GetUserName());
        }

        protected override async Task SaveClientLastReminderDate(int remId, DateTime remDate)
        {
            await _amsDueService.SaveClientLastPrepayReminderDate(remId, remDate);
        }

        protected override async Task SendReminder(int remId, string token)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var senderEmail = User.GetEmail();
            var senderName = User.GetFullName();
            var remLogDues = _amsReminderLogService.RemLogDues.Where(d => d.RemId == remId);

            //From address is overriden with Smpt.Sender if Smpt.AllowSpoofing is false
            var fromAddress = new MailAddress(senderEmail, senderName);
            _emailSender.From = fromAddress;

            // bcc sender on both reminder email and atty summary email
            //todo: send one email confirmation/summary (remlog data) to sender instead of bcc?
            _emailSender.Bcc.Add(fromAddress);

            //get recipients based on remId
            var recipients = await _amsPrepayViewModelService.GetRecipients(remLogDues);

            //loop through recipients by client
            foreach (var client in recipients.Select(r => new { r.ClientCode, r.ClientName, r.PrepayCoverLetter, r.ClientLanguageCulture }).Distinct())
            {
                var recipientsbyClient = recipients.Where(r => r.ClientCode == client.ClientCode).Distinct().ToList();
                var recipientList = string.Join("<br/>", recipientsbyClient.Select(r => $"{r.ContactName} &lt;{r.Email}&gt;").ToArray());

                //generate cover letter and report by language
                foreach (var languageCulture in recipientsbyClient.Select(r => r.LanguageCulture).Distinct())
                {
                    //generate report
                    var reminderReport = await GenerateReport(new AMSReminderReportCriteriaViewModel()
                    {
                        Token = token,
                        RemID = remId,
                        Client = client.ClientCode,
                        Attorney = "",
                        ClientRefLabel = amsSettings.LabelClientRef,
                        ShowClientRef = amsSettings.PortfolioHasClientRef,
                        ShowCostToExpiration = amsSettings.PortfolioHasCostToExpiration,
                        IsFamilyLayout = amsSettings.PortfolioHasFamilyLayout,
                        LanguageCode = languageCulture
                    });

                    //get message template
                    var emailTemplate = await _emailTemplateService.GetEmailMessage(client.PrepayCoverLetter, languageCulture);
                    if (emailTemplate == null)
                    {
                        await LogError(remId, string.Format(_localizer["Unable to find cover letter for {0}: {1}"].ToString(), client.ClientCode, $"{client.PrepayCoverLetter} ({languageCulture})"));
                        continue;
                    }

                    //group recipients by language
                    foreach (var recipient in recipientsbyClient.Where(r => r.LanguageCulture == languageCulture))
                    {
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
                            CallToActionUrl = "",
                            LogoUrl = Url.CPiLogoLink(Request.Scheme)
                        });

                        //attach report
                        _emailSender.Attachments = new List<string>();
                        if (recipient.ReceivePrepayReminder ?? false)
                            _emailSender.Attachments.Add(reminderReport);

                        //send reminder email
                        var result = await _emailSender.SendEmailAsync(recipient.Email, emailMessage.Subject, emailMessage.Body);

                        if (result.Success)
                        {
                            var sentDate = DateTime.Now;

                            //save reminder sent date
                            await _clientContactService.SaveLastPrepayReminderSentDate(recipient.ClientContactID, sentDate, User.GetUserName());

                            //get sent options for reminder log
                            var sendOptions = new List<string>();

                            if (recipient.ReceivePrepayReminder ?? false)
                                sendOptions.Add("PREPAY");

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
                        }
                        else
                            await LogError(remId, result.ErrorMessage);
                    }
                }
            }
        }
    }
}
