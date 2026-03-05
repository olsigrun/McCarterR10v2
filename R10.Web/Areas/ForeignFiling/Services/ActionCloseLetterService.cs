using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.ForeignFiling;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Interfaces.ForeignFiling;
using R10.Web.Models;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net.Mail;
using System.Security.Claims;
using System.Threading.Tasks;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;

namespace R10.Web.Areas.ForeignFiling.Services
{
    public class ActionCloseLetterService : IActionCloseLetterService
    {
        protected readonly IFFActionCloseService _actionCloseService;
        protected readonly IFFActionCloseViewModelService _actionCloseViewModelService;
        protected readonly IClientContactService _clientContactService;
        protected readonly IAgentContactService _agentContactService;
        protected readonly IEmailSender _emailSender;
        protected readonly IEmailTemplateService _emailTemplateService;
        protected readonly IStringLocalizer<SharedResource> _localizer;
        protected readonly IReportService _reportService;
        protected readonly IHostingEnvironment _hostingEnvironment;
        protected readonly ClaimsPrincipal _user;
        protected readonly IUrlHelper _url;
        protected readonly HttpContext _context;
        protected readonly ISystemSettings<FFSetting> _ffSettings;

        public ActionCloseLetterService(IFFActionCloseService actionCloseService, IFFActionCloseViewModelService actionCloseViewModelService, IClientContactService clientContactService, IAgentContactService agentContactService, IEmailSender emailSender, IEmailTemplateService emailTemplateService, IStringLocalizer<SharedResource> localizer, IReportService reportService, IHostingEnvironment hostingEnvironment, ClaimsPrincipal user, IUrlHelper url, IHttpContextAccessor context, ISystemSettings<FFSetting> ffSettings)
        {
            _actionCloseService = actionCloseService;
            _actionCloseViewModelService = actionCloseViewModelService;
            _clientContactService = clientContactService;
            _agentContactService = agentContactService;
            _emailSender = emailSender;
            _emailTemplateService = emailTemplateService;
            _localizer = localizer;
            _reportService = reportService;
            _hostingEnvironment = hostingEnvironment;
            _user = user;
            _url = url;
            _context = context.HttpContext;
            _ffSettings = ffSettings;
        }

        public async Task<FFConfirmationEmailResult> SendClientConfirmationLetter(int logId, string token)
        {
            var ffSettings = await _ffSettings.GetSetting();
            var entityType = "CLIENT";
            var confirmationEmailResult = new FFConfirmationEmailResult();
            var senderEmail = _user.GetEmail();
            var senderName = _user.GetFullName();
            var entities = _actionCloseService.GetClients(logId);
            var recipients = await _actionCloseViewModelService.GetConfirmationLetterRecipients(entities);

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
                    var report = await GenerateReport(new FFConfirmationReportCriteriaViewModel()
                    {
                        Token = token,
                        LogId = logId,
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
                        confirmationEmailResult.Errors.Add(await LogError(logId, "Unable to find cover letter for {0}: {1}", client.ClientCode, $"{client.CoverLetter} ({languageCulture})"));
                        continue;
                    }

                    //group recipients by language
                    foreach (var recipient in recipientsbyClient.Where(r => r.LanguageCulture == languageCulture))
                    {
                        //apply message template data
                        var emailMessage = new EmailMessage(emailTemplate.Subject, emailTemplate.Body);
                        emailMessage.ApplyData(new FFConfirmationCoverLetter()
                        {
                            SenderEmail = senderEmail,
                            SenderName = senderName,
                            ClientCode = client.ClientCode,
                            ClientName = client.ClientName,
                            ContactName = recipient.ContactName,
                            ContactGreeting = recipient.ContactGreeting,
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
                            await _clientContactService.SaveLastRenewalConfirmationLetterSentDate(recipient.ClientContactID, letterSentDate, _user.GetUserName());

                            //save recipient log
                            await _actionCloseService.SaveRecipient(new FFActionCloseLogEmail()
                            {
                                LogId = logId,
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

                            confirmationEmailResult.Recipients.Add(new ActionCloseLetterRecipient()
                            {
                                EntityType = entityType,
                                EntityCode = client.ClientCode,
                                ContactName = recipient.ContactName
                            });
                            confirmationEmailResult.LetterSentDate = letterSentDate;
                        }
                        else
                            confirmationEmailResult.Errors.Add(await LogError(logId, result.ErrorMessage));
                    }
                }
            }

            return confirmationEmailResult;
        }

        public async Task<FFConfirmationEmailResult> SendAgentResponsibilityLetter(int logId, string token)
        {
            var entityType = "AGENT";
            var confirmationEmailResult = new FFConfirmationEmailResult();
            var senderEmail = _user.GetEmail();
            var senderName = _user.GetFullName();
            var recipients = await _actionCloseViewModelService.GetAgentResponsibilityLetterRecipients(_actionCloseService.GetAgents(logId));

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
                    var report = await GenerateReport(new FFConfirmationReportCriteriaViewModel()
                    {
                        Token = token,
                        LogId = logId,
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
                        confirmationEmailResult.Errors.Add(await LogError(logId, "Unable to find cover letter for {0}: {1}", agent.AgentCode, $"{agent.CoverLetter} ({languageCulture})"));
                        continue;
                    }

                    //group recipients by language
                    foreach (var recipient in recipientsbyAgent.Where(r => r.LanguageCulture == languageCulture))
                    {
                        //apply message template data
                        var emailMessage = new EmailMessage(emailTemplate.Subject, emailTemplate.Body);
                        emailMessage.ApplyData(new FFAgentResponsibilityCoverLetter()
                        {
                            SenderEmail = senderEmail,
                            SenderName = senderName,
                            AgentCode = agent.AgentCode,
                            AgentName = agent.AgentName,
                            ContactName = recipient.ContactName,
                            ContactGreeting = recipient.ContactGreeting,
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
                            await _agentContactService.SaveLastFFResponsibilityLetterSentDate(recipient.AgentContactID, letterSentDate, _user.GetUserName());

                            //save recipient log
                            await _actionCloseService.SaveRecipient(new FFActionCloseLogEmail()
                            {
                                LogId = logId,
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

                            confirmationEmailResult.Recipients.Add(new ActionCloseLetterRecipient()
                            {
                                EntityType = entityType,
                                EntityCode = agent.AgentCode,
                                ContactName = recipient.ContactName
                            });
                            confirmationEmailResult.LetterSentDate = letterSentDate;
                        }
                        else
                            confirmationEmailResult.Errors.Add(await LogError(logId, result.ErrorMessage));
                    }
                }
            }

            return confirmationEmailResult;
        }

        //Returns localized error message for ui display
        protected async Task<string> LogError(int logId, string message, params object[] args)
        {
            await _actionCloseService.SaveError(new FFActionCloseLogError() { LogId = logId, Message = string.Format(message, args) });
            return string.Format(_localizer[message], args);
        }

        protected async Task<string> GenerateReport(FFConfirmationReportCriteriaViewModel criteria)
        {
            try
            {
                FileStreamResult fsr = (FileStreamResult)(await _reportService.GetReport(criteria,
                    criteria.EntityType.ToUpper() == "AGENT" ? ReportType.FFAgentConfirmationReport : ReportType.FFClientConfirmationReport));

                var fileName = $"RenewalConfirmation_{criteria.EntityCode}.pdf".AppendTimeStamp();
                var fullPath = Path.Combine(_hostingEnvironment.GetFFLogFolder(), fileName);

                using (FileStream outputFileStream = new FileStream(fullPath, FileMode.Create))
                {
                    fsr.FileStream.CopyTo(outputFileStream);
                }

                return fullPath;
            }
            catch (Exception e)
            {
                await LogError(criteria.LogId, "Unable to generate {1} report for: {2}. Error: {0}", e.Message, criteria.EntityType.ToLower(), criteria.EntityCode);
                return "";
            }
        }
    }
}
