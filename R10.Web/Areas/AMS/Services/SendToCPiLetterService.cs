using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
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
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net.Mail;
using System.Security.Claims;
using System.Threading.Tasks;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;

namespace R10.Web.Areas.AMS.Services
{
    public class SendToCPiLetterService : ISendToCPiLetterService
    {
        protected readonly IAMSInstrxCPiLogService _instrxCPiLogService;
        protected readonly IAMSInstructionsToCPiViewModelService _amsInstructionsToCPiViewModelService;
        protected readonly IClientContactService _clientContactService;
        protected readonly IAttorneyService _attorneyService;
        protected readonly IAgentContactService _agentContactService;
        protected readonly IEmailSender _emailSender;
        protected readonly IEmailTemplateService _emailTemplateService;
        protected readonly IStringLocalizer<SharedResource> _localizer;
        protected readonly IReportService _reportService;
        protected readonly IHostingEnvironment _hostingEnvironment;
        protected readonly ClaimsPrincipal _user;
        protected readonly IUrlHelper _url;
        protected readonly HttpContext _context;
        protected readonly ISystemSettings<AMSSetting> _amsSettings;

        public SendToCPiLetterService(
            IAMSInstrxCPiLogService instrxCPiLogService,
            IAMSInstructionsToCPiViewModelService amsInstructionsToCPiViewModelService,
            IClientContactService clientContactService,
            IAttorneyService attorneyService,
            IAgentContactService agentContactService,
            IEmailSender emailSender, 
            IEmailTemplateService emailTemplateService, 
            IStringLocalizer<SharedResource> localizer, 
            IReportService reportService, 
            IHostingEnvironment hostingEnvironment,
            ClaimsPrincipal user,
            IUrlHelper url,
            IHttpContextAccessor context,
            ISystemSettings<AMSSetting> amsSettings)
        {
            _instrxCPiLogService = instrxCPiLogService;
            _amsInstructionsToCPiViewModelService = amsInstructionsToCPiViewModelService;
            _clientContactService = clientContactService;
            _attorneyService = attorneyService;
            _agentContactService = agentContactService;
            _emailSender = emailSender;
            _emailTemplateService = emailTemplateService;
            _localizer = localizer;
            _reportService = reportService;
            _hostingEnvironment = hostingEnvironment;
            _user = user;
            _url = url;
            _context = context.HttpContext;
            _amsSettings = amsSettings;
        }

        public async Task<ConfirmationEmailResult> SendClientConfirmationLetter(int sendId, string token)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var sendToAttorney = amsSettings.IsSendRemindersToAttorney;
            var entityType = sendToAttorney ? "ATTORNEY" : "CLIENT";
            var confirmationEmailResult = new ConfirmationEmailResult();
            var senderEmail = _user.GetEmail();
            var senderName = _user.GetFullName();
            var entities = sendToAttorney ? _instrxCPiLogService.GetAttorneys(sendId) : _instrxCPiLogService.GetClients(sendId);
            var recipients = await _amsInstructionsToCPiViewModelService.GetConfirmationLetterRecipients(entities);

            //return error if no recipients
            if (!recipients.Any())
            {
                confirmationEmailResult.Errors.Add(_localizer["There are no email recipients."].Value);
                return confirmationEmailResult;
            }

            //use same sent date for batch
            var letterSentDate = DateTime.Now;

            // bcc sender 
            _emailSender.Bcc.Add(new MailAddress(senderEmail, senderName));

            //loop through recipients by client
            foreach (var client in recipients.Select(r => new { r.ClientCode, r.ClientName, r.ClientLanguageCulture, r.CoverLetter }).Distinct())
            {
                var recipientsbyClient = recipients.Where(r => r.ClientCode == client.ClientCode).Distinct().ToList();
                var recipientList = string.Join("<br/>", recipientsbyClient.Select(r => $"{r.ContactName} &lt;{r.Email}&gt;").ToArray());

                //generate cover letter and report by language
                foreach (var languageCulture in recipientsbyClient.Select(r => r.LanguageCulture).Distinct())
                {
                    //generate report
                    var report = await GenerateReport(new AMSConfirmationReportCriteriaViewModel()
                    {
                        Token = token,
                        SendId = sendId,
                        EntityType = entityType,
                        EntityCode = client.ClientCode,
                        LanguageCode = languageCulture
                    });

                    //exit if no report generated
                    if (string.IsNullOrEmpty(report))
                    {
                        confirmationEmailResult.Errors.Add(string.Format(_localizer["Unable to generate report for client {0}"].Value, client.ClientCode));
                        continue;
                    };

                    //get message template
                    var emailTemplate = await _emailTemplateService.GetEmailMessage(client.CoverLetter, languageCulture);
                    if (emailTemplate == null)
                    {
                        confirmationEmailResult.Errors.Add(await LogError(sendId, "Unable to find cover letter for {0}: {1}", client.ClientCode, $"{client.CoverLetter} ({languageCulture})"));
                        continue;
                    }

                    //group recipients by language
                    foreach (var recipient in recipientsbyClient.Where(r => r.LanguageCulture == languageCulture))
                    {
                        //apply message template data
                        var emailMessage = new EmailMessage(emailTemplate.Subject, emailTemplate.Body);
                        emailMessage.ApplyData(new AMSConfirmationCoverLetter()
                        {
                            SenderEmail = senderEmail,
                            SenderName = senderName,
                            ClientCode = client.ClientCode,
                            ClientName = client.ClientName,
                            ContactGreeting = recipient.ContactGreeting,
                            ContactName = recipient.ContactName,
                            RecipientList = recipientList,
                            LogoUrl = _url.CPiLogoLink(_context.Request.Scheme)
                        });

                        //attach report
                        if (!string.IsNullOrEmpty(report))
                            _emailSender.Attachments = new List<string>() { report };

                        //send email
                        var result = await _emailSender.SendEmailAsync(recipient.Email, emailMessage.Subject, emailMessage.Body);

                        if (result.Success)
                        {
                            //save sent date
                            if (sendToAttorney)
                                await _attorneyService.SaveLastConfirmationLetterSentDate(recipient.ClientContactID, letterSentDate, _user.GetUserName());
                            else
                                await _clientContactService.SaveLastConfirmationLetterSentDate(recipient.ClientContactID, letterSentDate, _user.GetUserName());

                            //save recipient log
                            await _instrxCPiLogService.SaveRecipient(new AMSInstrxCPiLogEmail()
                            {
                                SendId = sendId,
                                SentDate = letterSentDate,
                                Sender = senderEmail,
                                EntityType = entityType,
                                Entity = recipient.ClientCode,
                                EntityName = recipient.ClientName,
                                Contact = recipient.Contact,
                                ContactName = recipient.ContactName,
                                Email = recipient.Email,
                                Subject = emailMessage.Subject,
                                Body = emailMessage.Body,
                                Attachment = Path.GetFileName(report)
                            });

                            confirmationEmailResult.Recipients.Add(new SendToCPiLetterRecipient()
                            {
                                EntityType = entityType,
                                EntityCode = client.ClientCode,
                                ContactName = recipient.ContactName
                            });
                            confirmationEmailResult.LetterSentDate = letterSentDate;
                        }
                        else
                            confirmationEmailResult.Errors.Add(await LogError(sendId, result.ErrorMessage));
                    }
                }
            }

            return confirmationEmailResult;
        }

        public async Task<ConfirmationEmailResult> SendAgentResponsibilityLetter(int sendId, string token)
        {
            var entityType = "AGENT";
            var confirmationEmailResult = new ConfirmationEmailResult();
            var senderEmail = _user.GetEmail();
            var senderName = _user.GetFullName();
            var recipients = await _amsInstructionsToCPiViewModelService.GetAgentResponsibilityLetterRecipients(_instrxCPiLogService.GetAgents(sendId));

            //return error if no recipients
            if (!recipients.Any())
            {
                confirmationEmailResult.Errors.Add(_localizer["There are no email recipients."].Value);
                return confirmationEmailResult;
            }

            //use same sent date for batch
            var letterSentDate = DateTime.Now;

            // bcc sender 
            _emailSender.Bcc.Add(new MailAddress(senderEmail, senderName));

            //loop through recipients by client
            foreach (var agent in recipients.Select(r => new { r.AgentCode, r.AgentName, r.AgentLanguageCulture, r.CoverLetter }).Distinct())
            {
                var recipientsbyAgent = recipients.Where(r => r.AgentCode == agent.AgentCode).Distinct().ToList();
                var recipientList = string.Join("<br/>", recipientsbyAgent.Select(r => $"{r.ContactName} &lt;{r.Email}&gt;").ToArray());

                //generate cover letter and report by language
                foreach (var languageCulture in recipientsbyAgent.Select(r => r.LanguageCulture).Distinct())
                {
                    //generate report
                    var report = await GenerateReport(new AMSConfirmationReportCriteriaViewModel()
                    {
                        Token = token,
                        SendId = sendId,
                        EntityType = entityType,
                        EntityCode = agent.AgentCode,
                        LanguageCode = languageCulture
                    });

                    //exit if no report generated
                    if (string.IsNullOrEmpty(report))
                    {
                        confirmationEmailResult.Errors.Add(string.Format(_localizer["Unable to generate report for agent {0}"].Value, agent.AgentCode));
                        continue;
                    };

                    //get message template
                    var emailTemplate = await _emailTemplateService.GetEmailMessage(agent.CoverLetter, languageCulture);
                    if (emailTemplate == null)
                    {
                        confirmationEmailResult.Errors.Add(await LogError(sendId, "Unable to find cover letter for {0}: {1}", agent.AgentCode, $"{agent.CoverLetter} ({languageCulture})"));
                        continue;
                    }

                    //group recipients by language
                    foreach (var recipient in recipientsbyAgent.Where(r => r.LanguageCulture == languageCulture))
                    {
                        //apply message template data
                        var emailMessage = new EmailMessage(emailTemplate.Subject, emailTemplate.Body);
                        emailMessage.ApplyData(new AMSAgentResponsibilityCoverLetter()
                        {
                            SenderEmail = senderEmail,
                            SenderName = senderName,
                            AgentCode = agent.AgentCode,
                            AgentName = agent.AgentName,
                            ContactName = recipient.ContactName,
                            RecipientList = recipientList,
                            LogoUrl = _url.CPiLogoLink(_context.Request.Scheme)
                        });

                        //attach report
                        if (!string.IsNullOrEmpty(report))
                            _emailSender.Attachments = new List<string>() { report };

                        //send email
                        var result = await _emailSender.SendEmailAsync(recipient.Email, emailMessage.Subject, emailMessage.Body);

                        if (result.Success)
                        {
                            //save sent date
                            await _agentContactService.SaveLastResponsibilityLetterSentDate(recipient.AgentContactID, letterSentDate, _user.GetUserName());

                            //save recipient log
                            await _instrxCPiLogService.SaveRecipient(new AMSInstrxCPiLogEmail()
                            {
                                SendId = sendId,
                                SentDate = letterSentDate,
                                Sender = senderEmail,
                                EntityType = entityType,
                                Entity = recipient.AgentCode,
                                EntityName = recipient.AgentName,
                                Contact = recipient.Contact,
                                ContactName = recipient.ContactName,
                                Email = recipient.Email,
                                Subject = emailMessage.Subject,
                                Body = emailMessage.Body,
                                Attachment = Path.GetFileName(report)
                            });

                            confirmationEmailResult.Recipients.Add(new SendToCPiLetterRecipient()
                            {
                                EntityType = entityType,
                                EntityCode = agent.AgentCode,
                                ContactName = recipient.ContactName
                            });
                            confirmationEmailResult.LetterSentDate = letterSentDate;
                        }
                        else
                            confirmationEmailResult.Errors.Add(await LogError(sendId, result.ErrorMessage));
                    }
                }
            }

            return confirmationEmailResult;
        }

        //Returns localized error message for ui display
        protected async Task<string> LogError(int sendId, string message, params object[] args)
        {
            await _instrxCPiLogService.SaveError(new AMSInstrxCPiLogError() { SendId = sendId, Message = string.Format(message, args) });
            return string.Format(_localizer[message], args);
        }

        protected async Task<string> GenerateReport(AMSConfirmationReportCriteriaViewModel criteria)
        {
            try
            {
                FileStreamResult fsr = (FileStreamResult)(await _reportService.GetReport(criteria, 
                    criteria.EntityType.ToUpper() == "AGENT" ? ReportType.AMSAgentConfirmationReport : ReportType.AMSClientConfirmationReport));

                var fileName = $"InstructionConfirmation_{criteria.EntityCode}.pdf".AppendTimeStamp();
                var fullPath = Path.Combine(_hostingEnvironment.GetAMSLogFolder(), fileName);

                using (FileStream outputFileStream = new FileStream(fullPath, FileMode.Create))
                {
                    fsr.FileStream.CopyTo(outputFileStream);
                }

                return fullPath;
            }
            catch (Exception e)
            {
                await LogError(criteria.SendId, "Unable to generate {1} report for: {2}. Error: {0}", e.Message, criteria.EntityType.ToLower(), criteria.EntityCode);
                return "";
            }
        }
    }
}
