using System;
using System.Collections.Generic;
using System.Data;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Mail;
using System.Reflection;
using System.Text;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using OpenIddict.Validation.AspNetCore;
using R10.Core.DTOs;
using R10.Core.Entities.ReportScheduler;
using R10.Core.Entities.Shared;
using R10.Core.Interfaces;
using R10.Web.Areas;
using R10.Web.Filters;
using R10.Web.Interfaces;
using R10.Web.Security;
using R10.Web.Areas.Shared.ViewModels;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;
using R10.Web.Areas.AMS.Controllers;
using Microsoft.AspNetCore.Mvc.Abstractions;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.AMS;
using R10.Core.Interfaces.AMS;
using R10.Web.Models;
using R10.Core.Identity;
using System.Security.Claims;
using Microsoft.AspNetCore.Identity;
using System.Security.Principal;
using R10.Web.Helpers;
using Newtonsoft.Json;
using R10.Core.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Extensions;
using R10.Core.Entities;
using Org.BouncyCastle.Asn1.Ocsp;

namespace R10.Web.Api.ReportScheduler
{
    [Route("api/reportscheduler/[action]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = SharedAuthorizationPolicy.CanAccessSystem)]
    [ApiController]
    public class ReportSchedulerController : ControllerBase
    {
        private string _emailSubject;
        private string _emailBody;
        private string _emailCopyTo;

        private readonly IRSMainService _rSMainService;
        private readonly IRSHistoryService _rSHistoryService;
        private readonly IRSActionService _rsActionService;
        private readonly IRSCriteriaService _rSCriteriaService;
        private readonly IHostingEnvironment _hostingEnvironment;
        private readonly IReportService _reportService;
        private readonly IDelegationService _delegationService;
        private readonly ISystemSettings<DefaultSetting> _defaultSettings;
        private readonly UserManager<CPiUser> _userManager;
        private readonly IEmailSender _emailSender;

        private readonly IAMSReminderViewModelService _amsReminderViewModelService;
        protected readonly IAMSDueService _amsDueService;
        protected readonly IReminderLogService<AMSDue, AMSRemLogDue> _amsReminderLogService;
        protected readonly ISystemSettings<AMSSetting> _amsSettings;
        protected readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IEmailTemplateService _emailTemplateService;
        private readonly IUserAccountService _userAccountService;
        private readonly IRSCTMService _rSCTMService;

        public ReportSchedulerController(
            IRSMainService rSMainService,
            IRSHistoryService rSHistoryService,
            IRSActionService rsActionService,
            IRSCriteriaService rSCriteriaService,
            IHostingEnvironment hostingEnvironment,
            IReportService reportService,
            IDelegationService delegationService,
            ISystemSettings<DefaultSetting> defaultSettings,
            UserManager<CPiUser> userManager,
            IEmailSender emailSender,

            IAuthorizationService authService,
            IAMSDueService amsDueService,
            IReminderLogService<AMSDue, AMSRemLogDue> amsReminderLogService,
            IAMSReminderViewModelService amsReminderViewModelService,
            IEmailTemplateService emailTemplateService,
            ISystemSettings<AMSSetting> amsSettings,
            IStringLocalizer<SharedResource> localizer,
            IUserAccountService userAccountService,
            IRSCTMService rSCTMService
            )
        {
            _rSMainService = rSMainService;
            _rSHistoryService = rSHistoryService;
            _rsActionService = rsActionService;
            _rSCriteriaService = rSCriteriaService;
            _hostingEnvironment = hostingEnvironment;
            _reportService = reportService;
            _delegationService = delegationService;
            _defaultSettings = defaultSettings;
            _userManager = userManager;
            _emailSender = emailSender;

            _amsReminderViewModelService = amsReminderViewModelService;
            _amsDueService = amsDueService;
            _amsReminderLogService = amsReminderLogService;
            _amsSettings = amsSettings;
            _localizer = localizer;
            _emailTemplateService = emailTemplateService;
            _userAccountService = userAccountService;
            _rSCTMService = rSCTMService;
        }

        [HttpGet]
        [ActionName("RunReportSchedulerTask")]
        public async Task<IActionResult> RunReportSchedulerTask(int taskId, int actionId, int? ctmId, int? attempts, string? taskSubType, string t)
        {
            try
            {
                await SyncWithCTM(taskId, 1, (int)ctmId, attempts, taskSubType, null);
                int reportId = _rSMainService.RSMains.FirstOrDefault(c => c.TaskId == taskId).ReportId;
                var rsAction = _rsActionService.GetRSActionById(actionId);
                if (reportId == 8)
                {
                    return await EmailAMSReminder(taskId, actionId, t, ctmId, attempts, taskSubType);
                }
                else if (rsAction.SortOrder.ToLower() == "attorney")
                {
                    return await EmailDueDateListReportByAttorney(taskId, actionId, ctmId, attempts, taskSubType);
                }
                else
                {
                    return await GenerateReport(taskId, actionId, ctmId, attempts, taskSubType);
                }

            }
            catch (Exception e)
            {
                WebServiceCallStatus callStatus = new WebServiceCallStatus();

                callStatus.Success = false;
                callStatus.Message = "Software exception occurred on RunReportSchedulerTask.";
                callStatus.ErrorMessage = e.Message.ToString();
                callStatus.InnerException = e.InnerException == null ? "" : e.InnerException.ToString();

                await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);

                return Ok(callStatus);
            }
        }

        [HttpGet]
        [ActionName("EmailAMSReminder")]
        public async Task<IActionResult> EmailAMSReminder(int taskId, int actionId, string token, int? ctmId, int? attempts, string? taskSubType)
        {
            WebServiceCallStatus callStatus = new WebServiceCallStatus();

            try
            {
                var isRunning = await CheckIfTaskCurrentlyRunning(taskId, actionId, ctmId, attempts, taskSubType, callStatus);
                if (isRunning)
                {
                    return Ok(callStatus);
                }

                callStatus.LogId = RegisterSchedule(taskId, actionId);
                if (callStatus.LogId == 0)
                {
                    callStatus.Success = false;
                    callStatus.Message = "Failed to Register Schedule.";
                    callStatus.ErrorMessage = callStatus.Message;
                    await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);
                    return Ok(callStatus);
                }

                RSHistory rSHistory = _rSHistoryService.GetRSHistory(callStatus.LogId);
                rSHistory.Status = "Processing";
                rSHistory.Message = "Processing";
                await _rSHistoryService.UpdateRSHistory(rSHistory);

                //Run AMS Reminder
                var criteria = _rSCriteriaService.GetRSCriterias(taskId);
                var cpiClient = criteria.FirstOrDefault(c => c.FieldName == "Clients");
                var cpiClientText = "";
                var cpiClientCode = criteria.FirstOrDefault(c => c.FieldName == "CPIClientCode");
                if (cpiClient != null)
                {
                    string[]? cpiClientArray;
                    if (cpiClient.FieldValue.Contains("|"))
                    {
                        cpiClientArray = cpiClient.FieldValue.Split("|");
                    }
                    else
                    {
                        cpiClientArray = cpiClient.FieldValue.Split(",");
                    }
                    cpiClientText = JsonConvert.SerializeObject(cpiClientArray);
                }

                List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
                mainSearchFilters.Add(new QueryFilterViewModel() { Property="Token", Value = token });
                mainSearchFilters.Add(new QueryFilterViewModel() { Property= "IncludeHiddenInstructionTypes", Value = "1"});
                mainSearchFilters.Add(new QueryFilterViewModel() { Property= "IncludeNP", Value = "1"});
                if (cpiClient != null)
                {
                    mainSearchFilters.Add(new QueryFilterViewModel() { Property = "AMSMain.CPIClient", Value = cpiClientText });
                }
                if (cpiClientCode != null)
                {
                    mainSearchFilters.Add(new QueryFilterViewModel() { Property = "AMSMain.CPIClientCode", Value = cpiClientCode.FieldValue });
                }

                var rsMain = _rSMainService.RSMains.FirstOrDefault(c => c.TaskId == taskId);
                CPiUser user = await _userManager.FindByIdAsync(rsMain.TaskCreatorId);

                await SendReminder(mainSearchFilters, user.Email, user.FullName);

                callStatus.Success = true;
                callStatus.NextRunTime = await GetNextRunTime(taskId);

                if (callStatus.NextRunTime == DateTime.MinValue)
                {
                    callStatus.Success = false;
                    callStatus.Message = "Failed to calculate NextRunTime.";
                    callStatus.ErrorMessage = callStatus.Message;
                    await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);

                    rSHistory.Status = "Failed";
                    rSHistory.Message = callStatus.Message;
                    rSHistory.EndDateTime = DateTime.Now;
                    rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);
                }
                else
                {
                    callStatus.Message = "The operation completed successfully.";
                    await SyncWithCTM(taskId, 2, (int)ctmId, attempts, taskSubType, null);
                    rSHistory.Status = "Success";
                    rSHistory.Message = callStatus.Message;
                    rSHistory.EndDateTime = DateTime.Now;
                    rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);
                }

                return Ok(callStatus);

            }
            catch (Exception e)
            {
                callStatus.Success = false;
                callStatus.Message = "Software exception occurred on service GenerateReport.";
                callStatus.ErrorMessage = e.Message.ToString();
                callStatus.InnerException = e.InnerException == null ? "" : e.InnerException.ToString();
                await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);

                RSHistory rSHistory = _rSHistoryService.GetRSHistory(callStatus.LogId);
                if (rSHistory != null)
                {
                    rSHistory.Status = "Failed";
                    rSHistory.Message = callStatus.Message;
                    rSHistory.EndDateTime = DateTime.Now;
                    rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);
                }

                return Ok(callStatus);
            }
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task SendReminder(List<QueryFilterViewModel> mainSearchFilters, string senderEmail, string senderName)
        {
            //user needs full modify role on both AMS and Shared systems
            //Guard.Against.UnAuthorizedAccess((await _authService.AuthorizeAsync(User, SharedAuthorizationPolicy.FullModify)).Succeeded);

            //get web api authorization token for report generation
            var token = mainSearchFilters.GetToken();

            //save search filters for reminder log
            //mainSearchFilters will be empty after AddCriteria call
            var filter = JsonConvert.SerializeObject(mainSearchFilters);
            var amsDue = await AddCriteria(mainSearchFilters, _amsDueService.PortfolioReviewList);
            var validContacts = await GetValidContacts(amsDue);

            if (validContacts.Count == 0)
                return;

            //save reminder logs
            var remDate = DateTime.Now;
            var amsDueWithValidContacts = await GetAMSDueWithValidContacts(validContacts, amsDue);
            var remId = await _amsReminderLogService.SaveRemLog(amsDueWithValidContacts, remDate, filter, User.GetUserName());

            //send reminders
            await SendReminderWithRemId(remId, token, senderEmail, senderName);

            //update amsdue
            await SaveClientLastReminderDate(remId, remDate);
        }

        [HttpGet]
        [ActionName("GenerateReport")]
        public async Task<IActionResult> GenerateReport(int taskId, int actionId, int? ctmId, int? attempts, string? taskSubType)
        {
            WebServiceCallStatus callStatus = new WebServiceCallStatus();

            try
            {
                var isRunning = await CheckIfTaskCurrentlyRunning(taskId, actionId, ctmId, attempts, taskSubType, callStatus);
                if (isRunning)
                {
                    return Ok(callStatus);
                }

                callStatus.LogId = RegisterSchedule(taskId, actionId);
                if (callStatus.LogId == 0)
                {
                    callStatus.Success = false;
                    callStatus.Message = "Failed to Register Schedule.";
                    callStatus.ErrorMessage = callStatus.Message;
                    await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);
                    return Ok(callStatus);
                }

                RSHistory rSHistory = _rSHistoryService.GetRSHistory(callStatus.LogId);
                rSHistory.Status = "Processing";
                rSHistory.Message = "Processing";
                await _rSHistoryService.UpdateRSHistory(rSHistory);

                GeneratedReportInfo generatedReportInfo = new GeneratedReportInfo();
                int reportId = _rSMainService.RSMains.FirstOrDefault(c => c.TaskId == taskId).ReportId;

                switch (reportId)
                {
                    case 1:
                        generatedReportInfo = await GetPatentListGeneratedReportInfo(taskId, actionId, reportId);
                        break;
                    case 5:
                        generatedReportInfo = await GetTrademarkListGeneratedReportInfo(taskId, actionId, reportId);
                        break;
                    case 6:
                        generatedReportInfo = await GetMatterListGeneratedReportInfo(taskId, actionId, reportId);
                        break;
                    default:
                        generatedReportInfo = await GetDueDateListGeneratedReportInfo(taskId, actionId, reportId);
                        break;
                }

                string outputFormat = generatedReportInfo.reportFormat == 0 ? "pdf" : generatedReportInfo.reportFormat == 1 ? "excel" : generatedReportInfo.reportFormat == 2 ? "word" : "pdf";
                generatedReportInfo.fileName = GetExportFileName(generatedReportInfo.fileName, generatedReportInfo.sortOrder, outputFormat);
                
                //Prepare and save file report
                //var filePathName = ReportFolder(generatedReportInfo.fileName);
                //using (FileStream outputFileStream = new FileStream(filePathName, FileMode.Create))
                //{
                //    generatedReportInfo.fsr.FileStream.CopyTo(outputFileStream);
                //}

                var rsAction = _rsActionService.GetRSActionById(actionId);
                var rsActionType = _rsActionService.RSActionTypes.FirstOrDefault(c => c.ActionTypeId == rsAction.ActionTypeId);
                if (rsActionType.Name.Equals("Email"))
                {
                    _emailSender.To = GetAddresses(rsAction.EmailTo);
                    _emailSender.Cc = GetAddresses(rsAction.EmailCopyTo);
                    Attachment attachment = new Attachment(generatedReportInfo.fsr.FileStream, generatedReportInfo.fileName);
                    var sendResult = await _emailSender.SendEmailAsync(rsAction.EmailSubject ?? "", rsAction.EmailBody ?? "", attachment);
                    //EmailSenderResult sendResult = new EmailSenderResult { Success = true };

                    if (!sendResult.Success)
                    {
                        callStatus.Success = false;
                        callStatus.Message = "Email report failed";
                        callStatus.ErrorMessage = callStatus.Message;
                        await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);

                        rSHistory.Status = "Failed";
                        rSHistory.Message = callStatus.Message;
                        rSHistory.EndDateTime = DateTime.Now;
                        rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                        await _rSHistoryService.UpdateRSHistory(rSHistory);
                        return Ok(callStatus);
                    }
                }else if (rsActionType.Name.Equals("FTP Upload"))
                {
                    string PureFileName = generatedReportInfo.fileName;
                    String uploadUrl = String.Format("{0}/{1}", rsAction.FTPAddress, PureFileName);
                    FtpWebRequest request = (FtpWebRequest)WebRequest.Create(uploadUrl);
                    request.Method = WebRequestMethods.Ftp.UploadFile;

                    // This example assumes the FTP site uses anonymous logon.
                    request.Credentials = new NetworkCredential(rsAction.FTPUserID, rsAction.FTPPassword);

                    // Copy the contents of the file to the request stream.
                    Stream fileStream = generatedReportInfo.fsr.FileStream;
                    Stream requestStream = request.GetRequestStream();
                        
                    await fileStream.CopyToAsync(requestStream);
                    FtpWebResponse response = (FtpWebResponse)request.GetResponse();

                    if (response.StatusCode != FtpStatusCode.CommandOK)
                    {
                        callStatus.Success = false;
                        callStatus.Message = "Upload report to FTP Address failed";
                        callStatus.ErrorMessage = response.StatusDescription;
                        await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);

                        rSHistory.Status = "Failed";
                        rSHistory.Message = callStatus.Message;
                        rSHistory.EndDateTime = DateTime.Now;
                        rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;

                        return Ok(callStatus);
                    }
                }

                callStatus.Success = true;
                callStatus.FileName = generatedReportInfo.fileName;
                callStatus.NextRunTime = await GetNextRunTime(taskId);

                if (callStatus.NextRunTime == DateTime.MinValue)
                {
                    callStatus.Success = false;
                    callStatus.Message = "Failed to calculate NextRunTime.";
                    callStatus.ErrorMessage = callStatus.Message;
                    await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);
                    rSHistory.Status = "Failed";
                    rSHistory.Message = callStatus.Message;
                    rSHistory.EndDateTime = DateTime.Now;
                    rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);
                }
                else
                {
                    callStatus.Message = "The operation completed successfully.";
                    await SyncWithCTM(taskId, 2, (int)ctmId, attempts, taskSubType, null);
                    rSHistory.Status = "Success";
                    rSHistory.Message = callStatus.Message;
                    rSHistory.EndDateTime = DateTime.Now;
                    rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);
                }

                return Ok(callStatus);

            } catch (Exception e)
            {
                callStatus.Success = false;
                callStatus.Message = "Software exception occurred on service GenerateReport.";
                callStatus.ErrorMessage = e.Message.ToString();
                callStatus.InnerException = e.InnerException == null ? "" : e.InnerException.ToString();
                await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);

                RSHistory rSHistory = _rSHistoryService.GetRSHistory(callStatus.LogId);
                if (rSHistory != null)
                {
                    rSHistory.Status = "Failed";
                    rSHistory.Message = callStatus.Message;
                    rSHistory.EndDateTime = DateTime.Now;
                    rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);
                }

                return Ok(callStatus);
            }
        }

        private async Task<bool> CheckIfTaskCurrentlyRunning(int taskId, int actionId, int? ctmId, int? attempts, string? taskSubType, WebServiceCallStatus callStatus)
        {
            RSHistory currentHistory = _rSHistoryService.GetRSHistorys(taskId).Where(c=>c.ActionId == actionId).OrderByDescending(c => c.StartDateTime).FirstOrDefault();
            if (currentHistory != null)
            {
                DateTime now = DateTime.Now;
                DateTime startTime = (DateTime)currentHistory.StartDateTime;
                if (startTime.Date == now.Date)
                {
                    if (currentHistory.Status.Equals("Processing"))
                    {
                        callStatus.LogId = currentHistory.LogId;
                        callStatus.Success = false;
                        callStatus.Message = currentHistory.Message;
                        callStatus.ErrorMessage = currentHistory.Message;
                        await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);

                        return true;
                    }
                    else if (currentHistory.Status.Equals("Success")
                        || (currentHistory.Status.Equals("Failed") && currentHistory.Message.Equals("Failed to calculate NextRunTime.")))
                    {
                        callStatus.LogId = currentHistory.LogId;
                        callStatus.NextRunTime = await GetNextRunTime(taskId);
                        if (callStatus.NextRunTime == DateTime.MinValue)
                        {
                            callStatus.Success = false;
                            callStatus.Message = "Failed to calculate NextRunTime.";
                            callStatus.ErrorMessage = callStatus.Message;
                            await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);
                        }
                        else
                        {
                            callStatus.Success = true;
                            callStatus.Message = "The operation completed successfully.";
                            await SyncWithCTM(taskId, 2, (int)ctmId, attempts, taskSubType, null);
                        }

                        return true;
                    }
                }
            }
            return false;
        }

        public async Task<GeneratedReportInfo> GetDueDateListGeneratedReportInfo(int taskId, int actionId, int reportId)
        {
            GeneratedReportInfo result = new GeneratedReportInfo();
            var rsParameters = _rSMainService.GetReportParameters(taskId, actionId, reportId);
            result.fsr = (FileStreamResult)_reportService.GetReport(rsParameters, rsParameters.Rows[0].Field<int>("LayoutFormat") == 1 ? ReportType.SharedDueDateListConcise : ReportType.SharedDueDateList).Result;
            result.fileName = "DueDateList_By_";
            result.sortOrder = await DueDateSortOrderType(rsParameters.Rows[0].Field<int>("SortOrder"));
            result.reportFormat = rsParameters.Rows[0].Field<int>("ReportFormat");

            return result;
        }

        public async Task<GeneratedReportInfo> GetPatentListGeneratedReportInfo(int taskId, int actionId, int reportId)
        {
            GeneratedReportInfo result = new GeneratedReportInfo();
            var rsParameters = _rSMainService.GetReportParameters(taskId, actionId, reportId);
            result.fsr = (FileStreamResult)_reportService.GetReport(rsParameters, ReportType.PatPatentList).Result;
            result.fileName = "PatentList_By_";
            result.sortOrder = await PatentListSortOrderType(rsParameters.Rows[0].Field<int>("SortOrder"));
            result.reportFormat = rsParameters.Rows[0].Field<int>("ReportFormat");

            return result;
        }

        public async Task<GeneratedReportInfo> GetTrademarkListGeneratedReportInfo(int taskId, int actionId, int reportId)
        {
            GeneratedReportInfo result = new GeneratedReportInfo();
            var rsParameters = _rSMainService.GetReportParameters(taskId, actionId, reportId);
            result.fsr = (FileStreamResult)_reportService.GetReport(rsParameters, ReportType.TmkTrademarkList).Result;
            result.fileName = "TrademarkList_By_";
            result.sortOrder = await TrademarkListSortOrderType(rsParameters.Rows[0].Field<int>("SortOrder"));
            result.reportFormat = rsParameters.Rows[0].Field<int>("ReportFormat");

            return result;
        }

        public async Task<GeneratedReportInfo> GetMatterListGeneratedReportInfo(int taskId, int actionId, int reportId)
        {
            GeneratedReportInfo result = new GeneratedReportInfo();
            var rsParameters = _rSMainService.GetReportParameters(taskId, actionId, reportId);
            result.fsr = (FileStreamResult)_reportService.GetReport(rsParameters, ReportType.GMMatterList).Result;
            result.fileName = "MatterList_By_";
            result.sortOrder = await MatterListSortOrderType(rsParameters.Rows[0].Field<int>("SortOrder"));
            result.reportFormat = rsParameters.Rows[0].Field<int>("ReportFormat");

            return result;
        }

        [HttpGet]
        [ActionName("EmailDueDateListReportByAttorney")]
        public async Task<IActionResult> EmailDueDateListReportByAttorney(int taskId, int actionId, int? ctmId, int? attempts, string? taskSubType)
        {
            WebServiceCallStatus callStatus = new WebServiceCallStatus();

            try
            {
                var isRunning = await CheckIfTaskCurrentlyRunning(taskId, actionId, ctmId, attempts, taskSubType, callStatus);
                if (isRunning)
                {
                    return Ok(callStatus);
                }

                callStatus.LogId = RegisterSchedule(taskId, actionId);
                if (callStatus.LogId == 0)
                {
                    callStatus.Success = false;
                    callStatus.Message = "Failed to Register Schedule.";
                    callStatus.ErrorMessage = callStatus.Message;
                    await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);
                    return Ok(callStatus);
                }

                RSHistory rSHistory = _rSHistoryService.GetRSHistory(callStatus.LogId);
                rSHistory.Status = "Processing";
                rSHistory.Message = "Processing";
                await _rSHistoryService.UpdateRSHistory(rSHistory);
                await GenerateDueDateReportByAttorney(taskId, actionId, callStatus);


                if (callStatus.Success)
                {
                    callStatus.NextRunTime = await GetNextRunTime(taskId);
                    if (callStatus.NextRunTime == DateTime.MinValue)
                    {
                        callStatus.Success = false;
                        callStatus.Message = "Failed to calculate NextRunTime.";
                        callStatus.ErrorMessage = callStatus.Message;
                        await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);

                        rSHistory.Status = "Failed";
                        rSHistory.Message = callStatus.Message;
                        rSHistory.EndDateTime = DateTime.Now;
                        rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                        await _rSHistoryService.UpdateRSHistory(rSHistory);
                    }
                    else
                    {
                        callStatus.Message = "The operation completed successfully.";
                        await SyncWithCTM(taskId, 2, (int)ctmId, attempts, taskSubType, null);

                        rSHistory.Status = "Success";
                        rSHistory.Message = callStatus.Message;
                        rSHistory.EndDateTime = DateTime.Now;
                        rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                        await _rSHistoryService.UpdateRSHistory(rSHistory);
                    }
                }

                return Ok(callStatus);

            }
            catch (Exception e)
            {
                callStatus.Message = "Software exception occurred on service EmailReportByAttorney.";
                callStatus.ErrorMessage = e.Message.ToString();
                callStatus.InnerException = e.InnerException == null ? "" : e.InnerException.ToString();

                RSHistory rSHistory = _rSHistoryService.GetRSHistory(callStatus.LogId);
                if (rSHistory != null)
                {
                    rSHistory.Status = "Failed";
                    rSHistory.Message = callStatus.Message;
                    rSHistory.EndDateTime = DateTime.Now;
                    rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);
                }

                return Ok(callStatus);
            }
        }

        private async Task<WebServiceCallStatus> GenerateDueDateReportByAttorney(int taskId, int actionId, WebServiceCallStatus callStatus)
        {
            try
            {
                var defaultSettings = await _defaultSettings.GetSetting();
                int reportId = _rSMainService.RSMains.FirstOrDefault(c => c.TaskId == taskId).ReportId;
                ReportType rdlreportType = ReportType.SharedDueDateList;
                string fileNamePrefix = "";

                //var reportCriteria = _rSMainService.GetReportParameters(taskId, actionId);
                var rsParametersTable = new DataTable();//_rSMainService.GetReportParameters(taskId, actionId, reportId);
                var attorneyList = new List<RSReportAttorney>();//_rSMainService.GetDueDateAttorneys(taskId, actionId);

                switch (reportId)
                {
                    case 1:
                        rsParametersTable = _rSMainService.GetReportParameters(taskId, actionId, reportId);
                        attorneyList = _rSMainService.GetReportAttorneys(taskId, actionId, reportId);
                        rdlreportType = ReportType.PatPatentList;
                        fileNamePrefix = "PatentList_By_";
                        break;
                    case 2:
                        rsParametersTable = _rSMainService.GetReportParameters(taskId, actionId, reportId);
                        attorneyList = _rSMainService.GetReportAttorneys(taskId, actionId, reportId);
                        rdlreportType = (int)rsParametersTable.Rows[0]["LayoutFormat"] == 1 ? ReportType.SharedDueDateListConcise : ReportType.SharedDueDateList;
                        fileNamePrefix = "DueDateList_By_";
                        break;
                    case 5:
                        rsParametersTable = _rSMainService.GetReportParameters(taskId, actionId, reportId);
                        attorneyList = _rSMainService.GetReportAttorneys(taskId, actionId, reportId);
                        rdlreportType = ReportType.TmkTrademarkList;
                        fileNamePrefix = "TrademarkList_By_";
                        break;
                    default:
                        callStatus.Success = false;
                        callStatus.Message = "Can not find the report for reportId " + reportId;
                        callStatus.ErrorMessage = "Can not find the report for reportId " + reportId;
                        callStatus.InnerException = "Can not find the report for reportId " + reportId;

                        RSHistory rsh = _rSHistoryService.GetRSHistory(callStatus.LogId);
                        if (rsh != null)
                        {
                            rsh.Status = "Failed";
                            rsh.Message = callStatus.Message;
                            rsh.EndDateTime = DateTime.Now;
                            rsh.ElapsedTime = rsh.EndDateTime - rsh.StartDateTime;
                            await _rSHistoryService.UpdateRSHistory(rsh);
                        }
                        return callStatus;
                }

                RSHistory rSHistory = _rSHistoryService.GetRSHistory(callStatus.LogId);

                //Return fail if more records than max setting
                if (attorneyList.Count() > defaultSettings.RSMaxRecordCount)
                {
                    callStatus.Success = false;
                    callStatus.Message = "Record count is more than the maximum allowed record count. Adjust the Criteria and/or Date Range in criteria tab.";
                    callStatus.ErrorMessage = callStatus.Message;

                    rSHistory.Status = "Failed";
                    rSHistory.Message = callStatus.Message;
                    rSHistory.EndDateTime = DateTime.Now;
                    rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);

                    return callStatus;
                }

                var distinctAtty = attorneyList.GroupBy(t => t.AttorneyEmail).Select(t => t.First()).ToList();
                foreach (var dr in distinctAtty)
                {
                    rSHistory.Status = "Processing";
                    rSHistory.Message = "Processing Attorney - " + dr.Attorney;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);

                    string attorney = dr.Attorney;
                    string attorneyName = dr.AttorneyName;
                    string email = dr.AttorneyEmail;

                    if (!string.IsNullOrEmpty(attorney) && !string.IsNullOrEmpty(email))
                    {
                        //Generate report
                        rsParametersTable.Rows[0]["Attorney"] = attorney;
                        FileStreamResult fsr = (FileStreamResult)_reportService.GetReport(rsParametersTable, rdlreportType).Result;
                        string fileName = GetExportFileName(fileNamePrefix, "Attorney_" + attorney, (int)rsParametersTable.Rows[0]["ReportFormat"] == 0 ? "pdf" : (int)rsParametersTable.Rows[0]["ReportFormat"] == 1 ? "excel" : (int)rsParametersTable.Rows[0]["ReportFormat"] == 2 ? "word" : "pdf");

                        //Email report to attorney
                        //DO NOT HARD CODE SENDER EMAIL ADDRESS
                        //LEAVE From PROPERTY NULL TO USE SmtpSettings.Sender
                        //_emailSender.From = new MailAddress("NoReply@computerpackages.com");
                        _emailSender.To = GetAddresses(email);
                        _emailSender.Cc = GetAddresses(_emailCopyTo);
                        Attachment attachment = new Attachment(fsr.FileStream, fileName);

                        var sendResult = await _emailSender.SendEmailAsync(_emailSubject, _emailBody, attachment);

                        /////////////////Use For testing to store the report files in \UserFiles\GeneratedReports
                        //EmailSenderResult sendResult = new EmailSenderResult { Success = true };
                        //var filePathName = ReportFolder(fileName);
                        //using (FileStream outputFileStream = new FileStream(filePathName, FileMode.Create))
                        //{
                        //    fsr.FileStream.CopyTo(outputFileStream);
                        //}

                        if (!sendResult.Success)
                        {
                            callStatus.Success = false;
                            callStatus.Message = "Email report failed for Attorney \"" + attorney + "\".";
                            callStatus.ErrorMessage = callStatus.Message;

                            rSHistory.Status = "Failed";
                            rSHistory.Message = callStatus.Message;
                            rSHistory.EndDateTime = DateTime.Now;
                            rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                            await _rSHistoryService.UpdateRSHistory(rSHistory);

                            return callStatus;
                        }
                    }
                }
                callStatus.Success = true;
                return callStatus;
            }
            catch (Exception e)
            {
                callStatus.Success = false;
                callStatus.Message = "GenerateReportByAttorney failed.";
                callStatus.ErrorMessage = e.Message.ToString();
                callStatus.InnerException = e.InnerException == null ? "" : e.InnerException.ToString();

                RSHistory rSHistory = _rSHistoryService.GetRSHistory(callStatus.LogId);
                if (rSHistory != null)
                {
                    rSHistory.Status = "Failed";
                    rSHistory.Message = callStatus.Message;
                    rSHistory.EndDateTime = DateTime.Now;
                    rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);
                }

                return callStatus;
            }
        }

        private int RegisterSchedule(int taskId, int actionId)
        {
            RSAction rsAction = _rsActionService.GetRSActionById(actionId);
            _emailSubject = rsAction.EmailSubject;
            _emailBody = rsAction.EmailBody;
            _emailCopyTo = rsAction.EmailCopyTo;

            RSMain main = _rSMainService.GetRSMainById(taskId);
            RSHistoryView history = new RSHistoryView(main, actionId);
            RSReportType reportType = _rSMainService.RSReportTypes.FirstOrDefault(c => c.ReportId == main.ReportId);
            if (reportType == null)
            {
                return 0;
            }
            history.ReportName = reportType.ReportName;
            RSFrequencyType frequencyType = _rSMainService.RSFrequencyTypes.FirstOrDefault(c => c.FreqTypeId == main.FreqTypeId);
            if (frequencyType == null)
            {
                return 0;
            }
            history.Frequency = frequencyType.Frequency;

            bool success = _rSHistoryService.AddRSHistory(history);


            return history.LogId;
        }

        protected List<MailAddress> GetAddresses(string? addresses)
        {
            var newAddresses = new List<MailAddress>();

            if (addresses == null)
                return newAddresses;

            addresses = addresses.Replace(",", ";");
            foreach (var address in addresses.Split(new[] { ";" }, StringSplitOptions.RemoveEmptyEntries))
            {
                if (!string.IsNullOrEmpty(address.Trim()))
                    newAddresses.Add(new MailAddress(address));
            }
            return newAddresses;
        }

        private Task<DateTime> GetNextRunTime(int taskId)
        {
            RSMain main = _rSMainService.GetRSMainById(taskId);


            switch (main.FreqTypeId)
            {
                case 1:
                    return Task.FromResult(GetNextRunTimeDaily((DateTime)main.TaskStartDateTime));
                case 2:
                    return Task.FromResult(GetNextRuntimeWeekly((DateTime)main.TaskStartDateTime, main));
                case 3:
                    return Task.FromResult(GetNextRunTimeMonthly((DateTime)main.TaskStartDateTime, main.DayOfMonth));
            };
            return Task.FromResult(DateTime.MinValue);
        }

        //NOTE: The computed NextRunTime will be wrong if CTM time and Web Server time is not in sync or the difference is huge.
        private DateTime GetNextRunTimeDaily(DateTime taskStartDateTime)
        {
            TimeSpan startTime = taskStartDateTime.TimeOfDay;
            DateTime today = DateTime.Now;
            int result = DateTime.Compare(taskStartDateTime, today);
            if (result > 0)
            {
                //TaskStartDateTime is later than currentDateTime 
                return taskStartDateTime;
            }
            else
            {
                //Combine current Date with user selected start time
                DateTime nextRunTime = today.Date + startTime;
                result = DateTime.Compare(nextRunTime, today);
                if (result > 0)
                {
                    //nextRunTime is later than currentDateTime  
                    return nextRunTime;
                }
                else
                {
                    //Return a day later since nextRunTime is earlier or same than currentDateTime
                    return nextRunTime.AddDays(1);
                }
            }
        }

        //NOTE: The computed NextRunTime will be wrong if CTM time and Web Server time is not in sync or the difference is huge.
        private DateTime GetNextRuntimeWeekly(DateTime taskStartDateTime, RSMain main)
        {
            DateTime today = DateTime.Now;
            DayOfWeek dayOfTheWeek = today.DayOfWeek;
            int counter = 0;
            return GetNextRunTimeByWeeklyRecursive(main, taskStartDateTime, dayOfTheWeek, counter);
        }

        private DateTime GetNextRunTimeByWeeklyRecursive(RSMain main, DateTime taskStartDateTime, DayOfWeek day, int counter)
        {
            if (counter > 14) return DateTime.MinValue;

            bool RunOnSunday = (bool)main.Sun;
            bool RunOnMonday = (bool)main.Mon;
            bool RunOnTuesday = (bool)main.Tue;
            bool RunOnWednesday = (bool)main.Wed;
            bool RunOnThursday = (bool)main.Thu;
            bool RunOnFriday = (bool)main.Fri;
            bool RunOnSaturday = (bool)main.Sat;

            DateTime today = DateTime.Now;

            DayOfWeek dayOfTheWeek = today.DayOfWeek;
            TimeSpan taskStartTime = taskStartDateTime.TimeOfDay;
            DateTime tempTaskStartDateTime;
            DateTime nextRunDateTime;
            bool futureNextRunDateTime;

            int result = DateTime.Compare(taskStartDateTime, today);
            if (result > 0)
            {
                tempTaskStartDateTime = taskStartDateTime; //TaskStartDateTime later than current date
            }
            else
            {
                tempTaskStartDateTime = today; //TaskStartDateTime is earlier than current date
            }

            nextRunDateTime = tempTaskStartDateTime.AddDays(counter).Date + taskStartTime;
            result = DateTime.Compare(nextRunDateTime, tempTaskStartDateTime);
            if (result >= 0)
            {
                futureNextRunDateTime = true; //NextRunDateTIme same or later than tempTaskStartDateTime
            }
            else
            {
                futureNextRunDateTime = false; //NextRunDateTime is earlier than tempTaskStartDateTime
            }

            switch (day)
            {
                case DayOfWeek.Sunday:
                    if (RunOnSunday)
                    {
                        //If NextRunDateTime is later than current time then return NextRunDateTime 
                        if (futureNextRunDateTime) return nextRunDateTime;
                        //Next day is check then add 1 Day to nextRunDateTime
                        if (RunOnMonday) return nextRunDateTime.AddDays(1);
                    }
                    //Continue search for the next checked day
                    return GetNextRunTimeByWeeklyRecursive(main, taskStartDateTime, DayOfWeek.Monday, counter + 1);

                case DayOfWeek.Monday:
                    if (RunOnMonday)
                    {
                        //If NextRunDateTime is later than current time then return NextRunDateTime 
                        if (futureNextRunDateTime) return nextRunDateTime;
                        //Next day is check then add 1 Day to nextRunDateTime
                        if (RunOnTuesday) return nextRunDateTime.AddDays(1);
                    }
                    //Continue search for the next checked day
                    return GetNextRunTimeByWeeklyRecursive(main, taskStartDateTime, DayOfWeek.Tuesday, counter + 1);

                case DayOfWeek.Tuesday:
                    if (RunOnTuesday)
                    {
                        //If NextRunDateTime is later than current time then return NextRunDateTime 
                        if (futureNextRunDateTime) return nextRunDateTime;
                        //Next day is check then add 1 Day to nextRunDateTime
                        if (RunOnWednesday) return nextRunDateTime.AddDays(1);
                    }
                    //Continue search for the next checked day
                    return GetNextRunTimeByWeeklyRecursive(main, taskStartDateTime, DayOfWeek.Wednesday, counter + 1);

                case DayOfWeek.Wednesday:
                    if (RunOnWednesday)
                    {
                        //If NextRunDateTime is later than current time then return NextRunDateTime 
                        if (futureNextRunDateTime) return nextRunDateTime;
                        //Next day is check then add 1 Day to nextRunDateTime
                        if (RunOnThursday) return nextRunDateTime.AddDays(1);
                    }
                    //Continue search for the next checked day
                    return GetNextRunTimeByWeeklyRecursive(main, taskStartDateTime, DayOfWeek.Thursday, counter + 1);

                case DayOfWeek.Thursday:
                    if (RunOnThursday)
                    {
                        //If NextRunDateTime is later than current time then return NextRunDateTime 
                        if (futureNextRunDateTime) return nextRunDateTime;
                        //Next day is check then add 1 Day to nextRunDateTime
                        if (RunOnFriday) return nextRunDateTime.AddDays(1);
                    }
                    //Continue search for the next checked day
                    return GetNextRunTimeByWeeklyRecursive(main, taskStartDateTime, DayOfWeek.Friday, counter + 1);

                case DayOfWeek.Friday:
                    if (RunOnFriday)
                    {
                        //If NextRunDateTime is later than current time then return NextRunDateTime 
                        if (futureNextRunDateTime) return nextRunDateTime;
                        //Next day is check then add 1 Day to nextRunDateTime
                        if (RunOnSaturday) return nextRunDateTime.AddDays(1);
                    }
                    //Continue search for the next checked day
                    return GetNextRunTimeByWeeklyRecursive(main, taskStartDateTime, DayOfWeek.Saturday, counter + 1);

                case DayOfWeek.Saturday:
                    if (RunOnSaturday)
                    {
                        //If NextRunDateTime is later than current time then return NextRunDateTime 
                        if (futureNextRunDateTime) return nextRunDateTime;
                        //Next day is check then add 1 Day to nextRunDateTime
                        if (RunOnSunday) return nextRunDateTime.AddDays(1);
                    }
                    //Continue search for the next checked day
                    return GetNextRunTimeByWeeklyRecursive(main, taskStartDateTime, DayOfWeek.Sunday, counter + 1);

            }

            return DateTime.MinValue;
        }

        //NOTE: The computed NextRunTime will be wrong if CTM time and Web Server time is not in sync or the difference is huge.
        private DateTime GetNextRunTimeMonthly(DateTime taskStartDateTime, string dayOfMonthString)
        {
            DateTime dayOfMonthDate = new DateTime(DateTime.Today.Year, DateTime.Today.Month, GetNextRunTimeMonthlyDay(dayOfMonthString, DateTime.Today));
            TimeSpan startTime = taskStartDateTime.TimeOfDay;

            int result = DateTime.Compare(dayOfMonthDate, taskStartDateTime);

            if (result >= 0 && DateTime.Compare(dayOfMonthDate.Add(startTime), DateTime.Now) > 0)
            {
                //Day of the Month is later than TaskStartDateTime 
                return dayOfMonthDate.Add(startTime);
            }
            else
            {
                //Day of the Month is earlier or same than TaskStartDateTime
                DateTime nextRunTime = dayOfMonthDate.Date + startTime;
                result = DateTime.Compare(nextRunTime, DateTime.Now);
                if (result > 0)
                {
                    //nextRunTime is later than currentDateTime  
                    return nextRunTime;
                }
                else
                {
                    //Return a month later since nextRunTime is earlier or same than currentDateTime
                    nextRunTime = nextRunTime.AddMonths(1);
                    nextRunTime = nextRunTime.AddDays(GetNextRunTimeMonthlyDay(dayOfMonthString, nextRunTime)-nextRunTime.Day);
                    return nextRunTime;
                }
            }
        }

        private int GetNextRunTimeMonthlyDay(string dayOfMonthString, DateTime taskStartDateTime)
        {
            switch (dayOfMonthString.ToUpper())
            {
                case "FIRST":
                    return 1;
                case "15TH":
                    return 15;
                case "LAST":
                    return DateTime.DaysInMonth(taskStartDateTime.Year, taskStartDateTime.Month);
                default:
                    return 0;
            }
        }

        private string GetExportFileName(string exportFileName, string sortOrder, string outputFormat)
        {
            var localDate = DateTime.Now.ToString("dd-MMM-yyyy-hh-mm-ss-fff", CultureInfo.InvariantCulture);
            return exportFileName + sortOrder + "_" + localDate + GetOutputFormatExtension(outputFormat);
        }

        private string GetOutputFormatExtension(string outputFormat)
        {
            switch (outputFormat) {
                case "pdf":
                    return ".pdf";
                case "word":
                    return ".docx";
                case "excel":
                    return ".xlsx";
                default:
                    return ".pdf";
            }
        }

        private string ReportFolder(string strFileName = "")
        {
            //var defaultSettings = _defaultSettings.GetSetting().Result;
            string strRet = "";
            string strPathName = Path.Combine(_hostingEnvironment.ContentRootPath, "UserFiles/GeneratedReports");
            //string strPathName = Path.Combine("//prdeus2websa01.file.core.windows.net/webdata31/WebFiles", defaultSettings.RSCTMClientName, "UserFiles/GeneratedReports");

            try
            {
                if (!Directory.Exists(strPathName))
                {
                    Directory.CreateDirectory(strPathName);
                }
                else if (!string.IsNullOrEmpty(strFileName) && System.IO.File.Exists(strPathName + "/" + strFileName) && System.IO.File.GetCreationTime(strPathName + "/" + strFileName) < DateTime.Now.AddSeconds(-30))
                {
                    System.IO.File.Delete(strPathName + "/" + strFileName);
                }
                strRet = strPathName + "/" + strFileName;
            }
            catch (Exception e)
            {
                var error = e.Message;
            }
            return strRet;
        }

        private async Task<string> DueDateSortOrderType(int sortOrder)
        {
            var defaultSettings = await _defaultSettings.GetSetting();
            switch (sortOrder)
            {
                case 1:
                    return "Due Date";
                case 2:
                    return "Attorney";
                case 3:
                    return defaultSettings.LabelClient;
                case 4:
                    return "Calendar";
                case 5:
                    return "Attorney Email";
                case 6:
                    return "Title";
                case 7:
                    return "Agent";
                default:
                    return "Due Date";
            }
        }

        private async Task<string> PatentListSortOrderType(int sortOrder)
        {
            var defaultSettings = await _defaultSettings.GetSetting();
            switch (sortOrder)
            {
                case 1:
                    return "Case Number";
                case 2:
                    return "Country";
                case 3:
                    return defaultSettings.LabelClient;
                case 4:
                    return defaultSettings.LabelOwner;
                case 5:
                    return "Inventor";
                case 6:
                    return "Attorney";
                default:
                    return "Case Number";
            }
        }

        private async Task<string> TrademarkListSortOrderType(int sortOrder)
        {
            var defaultSettings = await _defaultSettings.GetSetting();
            switch (sortOrder)
            {
                case 1:
                    return "Trademark";
                case 2:
                    return "Country";
                case 3:
                    return defaultSettings.LabelClient;
                case 4:
                    return defaultSettings.LabelOwner;
                case 5:
                    return "Attorney";
                default:
                    return "Trademark";
            }
        }

        private async Task<string> MatterListSortOrderType(int sortOrder)
        {
            var defaultSettings = await _defaultSettings.GetSetting();
            switch (sortOrder)
            {
                case 1:
                    return "Case Number";
                case 2:
                    return defaultSettings.LabelClient;
                case 3:
                    return "Matter Type";
                default:
                    return "Case Number";
            }
        }

        public class GeneratedReportInfo
        {
            public FileStreamResult fsr { get; set; }
            public string fileName { get; set; }
            public string sortOrder { get; set; }
            public int reportFormat { get; set; }
        }

        #region delegation
        [HttpGet]
        [ActionName("EmailDelegateReport")]
        public async Task<IActionResult> EmailDelegateReport(int taskId, int actionId, int? ctmId, int? attempts, string? taskSubType)
        {
            WebServiceCallStatus callStatus = new WebServiceCallStatus();

            try
            {
                var isRunning = await CheckIfTaskCurrentlyRunning(taskId, actionId, ctmId, attempts, taskSubType, callStatus);
                if (isRunning)
                {
                    return Ok(callStatus);
                }

                callStatus.LogId = RegisterSchedule(taskId, actionId);
                if (callStatus.LogId == 0)
                {
                    callStatus.Success = false;
                    callStatus.Message = "Failed to Register Schedule.";
                    callStatus.ErrorMessage = callStatus.Message;
                    await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);
                    return Ok(callStatus);
                }

                RSHistory rSHistory = _rSHistoryService.GetRSHistory(callStatus.LogId);
                rSHistory.Status = "Processing";
                rSHistory.Message = "Processing";
                await _rSHistoryService.UpdateRSHistory(rSHistory);
                await GenerateDelegationReport(taskId, actionId, callStatus);


                if (callStatus.Success)
                {
                    // todo: update times.
                    //var defaultSettings = await _defaultSettings.GetSetting();
                    //DelegationParameter parameter = new DelegationParameter()
                    //{
                    //    ReportFormat = defaultSettings.DelegationReportFormat,
                    //    PrintActionDueRemarks = defaultSettings.DelegationReportPrintActionDueRemarks,
                    //    PrintDueDateRemarks = defaultSettings.DelegationReportPrintDueDateRemarks,
                    //    PrintRemarks = defaultSettings.DelegationReportPrintRemarks,
                    //    PrintGoods = defaultSettings.DelegationReportPrintGoods,
                    //    PrintImage = defaultSettings.DelegationReportPrintImage,
                    //    PrintImageDetail = defaultSettings.DelegationReportPrintImageDetail,
                    //    PrintInventors = defaultSettings.DelegationReportPrintInventors,
                    //    ActiveSwitch = defaultSettings.DelegationReportActiveSwitch,
                    //    DeDocketInstructionOnly = defaultSettings.DelegationReportPrintDeDocketInstruction,
                    //    PrintSystems = defaultSettings.DelegationReportPrintSystems,
                    //    StartDateAdjustment = defaultSettings.DelegationStartDateAdjustment,
                    //};
                    //_delegationService.UpdateNotificationSent(parameter);

                    //next run time
                    //var defaultSettings = await _defaultSettings.GetSetting();
                    //string time = defaultSettings.DelegationReportSendingTime;
                    //if (time == null)
                    //    time = "0:0 AM";
                    //int hours = int.Parse(time.Substring(0, time.IndexOf(":"))) + (time.Substring(time.Length - 2).ToLower().Equals("pm") ? 12 : 0);
                    //int minutes = int.Parse(time.Substring(time.IndexOf(":") + 1, time.Length - time.IndexOf(":") - 4));

                    //DateTime nextRunningTime = DateTime.Now.Date;
                    //nextRunningTime = nextRunningTime.AddDays(1);
                    //nextRunningTime = nextRunningTime.AddHours(hours);
                    //nextRunningTime = nextRunningTime.AddMinutes(minutes);

                    callStatus.NextRunTime = await GetNextRunTime(taskId);
                    if (callStatus.NextRunTime == DateTime.MinValue)
                    {
                        callStatus.Success = false;
                        callStatus.Message = "Failed to calculate NextRunTime.";
                        callStatus.ErrorMessage = callStatus.Message;
                        await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);

                        rSHistory.Status = "Failed";
                        rSHistory.Message = callStatus.Message;
                        rSHistory.EndDateTime = DateTime.Now;
                        rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                        await _rSHistoryService.UpdateRSHistory(rSHistory);
                    }
                    else
                    {
                        callStatus.Message = "The operation completed successfully.";
                        await SyncWithCTM(taskId, 2, (int)ctmId, attempts, taskSubType, null);
                        rSHistory.Status = "Success";
                        rSHistory.Message = callStatus.Message;
                        rSHistory.EndDateTime = DateTime.Now;
                        rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                        await _rSHistoryService.UpdateRSHistory(rSHistory);
                    }                    
                }

                return Ok(callStatus);

            }
            catch (Exception e)
            {
                callStatus.Message = "Software exception occurred on service EmailDueDateListReportByAttorney.";
                callStatus.ErrorMessage = e.Message.ToString();
                callStatus.InnerException = e.InnerException == null ? "" : e.InnerException.ToString();
                await SyncWithCTM(taskId, 3, (int)ctmId, attempts, taskSubType, callStatus.ErrorMessage);

                RSHistory rSHistory = _rSHistoryService.GetRSHistory(callStatus.LogId);
                if (rSHistory != null)
                {
                    rSHistory.Status = "Failed";
                    rSHistory.Message = callStatus.Message;
                    rSHistory.EndDateTime = DateTime.Now;
                    rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);
                }

                return Ok(callStatus);
            }
        }

        private async Task<WebServiceCallStatus> GenerateDelegationReport(int taskId, int actionId, WebServiceCallStatus callStatus)
        {
            try
            {
                var defaultSettings = await _defaultSettings.GetSetting();
                DelegationParameter parameter = new DelegationParameter()
                {
                    ReportFormat = defaultSettings.DelegationReportFormat,
                    PrintActionDueRemarks = defaultSettings.DelegationReportPrintActionDueRemarks,
                    PrintDueDateRemarks = defaultSettings.DelegationReportPrintDueDateRemarks,
                    PrintRemarks = defaultSettings.DelegationReportPrintRemarks,
                    PrintGoods = defaultSettings.DelegationReportPrintGoods,
                    PrintImage = defaultSettings.DelegationReportPrintImage,
                    PrintImageDetail = defaultSettings.DelegationReportPrintImageDetail,
                    PrintInventors = defaultSettings.DelegationReportPrintInventors,
                    ActiveSwitch = defaultSettings.DelegationReportActiveSwitch,
                    DeDocketInstructionOnly = defaultSettings.DelegationReportPrintDeDocketInstruction,
                    PrintSystems = defaultSettings.DelegationReportPrintSystems,
                    StartDateAdjustment = defaultSettings.DelegationStartDateAdjustment,
                    ReminderToDateAdjustment = defaultSettings.DelegationReminderDateAdjustment,
                    TaskId = taskId,
                };

                var userList = _delegationService.GetDelegateUsers(parameter);
                RSHistory rSHistory = _rSHistoryService.GetRSHistory(callStatus.LogId);

                foreach (var dr in userList)
                {
                    rSHistory.Status = "Processing";
                    rSHistory.Message = "Processing User - " + dr.Email;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);

                    string userId = dr.UserID;
                    string email = dr.Email;

                    if (!string.IsNullOrEmpty(userId) && !string.IsNullOrEmpty(email))
                    {
                        //Generate report
                        parameter.UserID = userId;
                        FileStreamResult fsr = (FileStreamResult)_reportService.GetReport(parameter, ReportType.SharedDueDateDelegationReport).Result;
                        string fileName = GetExportFileName("DelegationReport", "", parameter.ReportFormat == 0 ? "pdf" : parameter.ReportFormat == 1 ? "excel" : parameter.ReportFormat == 2 ? "word" : "pdf");

                        //Email report to attorney
                        //DO NOT HARD CODE SENDER EMAIL ADDRESS
                        //LEAVE From PROPERTY NULL TO USE SmtpSettings.Sender
                        //_emailSender.From = new MailAddress("NoReply@computerpackages.com");
                        _emailSender.To = GetAddresses(email);
                        Attachment attachment = new Attachment(fsr.FileStream, fileName);
                        //var sendResult = await _emailSender.SendEmailAsync(_emailSubject, _emailBody, attachment);
                        EmailSenderResult sendResult = new EmailSenderResult { Success = true };
                        if (!sendResult.Success)
                        {
                            callStatus.Success = false;
                            callStatus.Message = "Email report failed for user \"" + email + "\".";
                            callStatus.ErrorMessage = callStatus.Message;

                            rSHistory.Status = "Failed";
                            rSHistory.Message = callStatus.Message;
                            rSHistory.EndDateTime = DateTime.Now;
                            rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                            await _rSHistoryService.UpdateRSHistory(rSHistory);

                            return callStatus;
                        }
                    }
                }
                callStatus.Success = true;
                return callStatus;
            }
            catch (Exception e)
            {
                callStatus.Success = false;
                callStatus.Message = "GenerateDelegationReport failed.";
                callStatus.ErrorMessage = e.Message.ToString();
                callStatus.InnerException = e.InnerException == null ? "" : e.InnerException.ToString();

                RSHistory rSHistory = _rSHistoryService.GetRSHistory(callStatus.LogId);
                if (rSHistory != null)
                {
                    rSHistory.Status = "Failed";
                    rSHistory.Message = callStatus.Message;
                    rSHistory.EndDateTime = DateTime.Now;
                    rSHistory.ElapsedTime = rSHistory.EndDateTime - rSHistory.StartDateTime;
                    await _rSHistoryService.UpdateRSHistory(rSHistory);
                }

                return callStatus;
            }
        }
        #endregion delegation

        private async Task<bool> SyncWithCTM(int taskId, int ctmActionId, int? ctmId, int? attempts, string? taskSubType, string? errorMessage)
        {
            if (taskSubType == "B")
            {
                if(ctmActionId == 1)
                    return _rSCTMService.SyncWithCTM((int)ctmId, ctmActionId, null, null);
                else if(ctmActionId == 2)
                    return _rSCTMService.SyncWithCTM((int)ctmId, ctmActionId, await GetNextRunTime(taskId), errorMessage);
                else
                    return _rSCTMService.SyncWithCTM((int)ctmId, ctmActionId, (int)attempts < 4 ? (DateTime?)(DateTime.Now + TimeSpan.FromMinutes(15)) : await GetNextRunTime(taskId), errorMessage);
            }
                
            return true;
        }

        #region AMS Reminder
        private async Task<IQueryable<AMSDue>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> instructables)
        {
            return await _amsReminderViewModelService.AddCriteria(mainSearchFilters, _amsDueService.PortfolioReviewList, User.IsAMSIntegrated());
        }

        private async Task<List<AMSReminderValidContactsViewModel>> GetValidContacts(IQueryable<AMSDue> amsDue)
        {
            return await _amsReminderViewModelService.GetValidContacts(amsDue, User.IsAMSIntegrated());
        }

        private async Task<IQueryable<AMSDue>> GetAMSDueWithValidContacts(List<AMSReminderValidContactsViewModel> validContacts, IQueryable<AMSDue> instructables)
        {
            return await _amsReminderViewModelService.GetAMSDueWithValidContacts(validContacts, instructables, User.IsAMSIntegrated());
        }

        private async Task SaveClientLastReminderDate(int remId, DateTime remDate)
        {
            await _amsDueService.SaveClientLastReminderDate(remId, remDate);
        }

        private async Task SendReminderWithRemId(int remId, string token, string senderEmail, string senderName)
        {
            var amsSettings = await _amsSettings.GetSetting();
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
                        //var result = await _emailSender.SendEmailAsync(recipient.Email, emailMessage.Subject, emailMessage.Body);
                        var result = new EmailSenderResult() { Success=true };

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
                                var newPassword = string.Empty;
                                var requireChangePassword = false;

                                try
                                {
                                    newPassword = await _userAccountService.CreateDecisionMakerUser(
                                        amsSettings.IsSendRemindersToAttorney ? CPiUserType.Attorney : CPiUserType.ContactPerson,
                                        SystemType.AMS,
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

        private async Task<string> GenerateReport(AMSReminderReportCriteriaViewModel criteria)
        {
            try
            {
                FileStreamResult fsr = (FileStreamResult)(await _reportService.GetReport(criteria, ReportType.AMSReminder));

                var attyPrefix = string.IsNullOrEmpty(criteria.Attorney) ? "" : $"_{criteria.Attorney}";
                var fileName = $"PatentRenewalList_{criteria.Client}{attyPrefix}.pdf".AppendTimeStamp();
                var fullPath = Path.Combine(_hostingEnvironment.GetAMSLogFolder(), fileName);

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

        protected async Task LogError(int remId, string message, bool ignore = false)
        {
            await _amsReminderLogService.SaveError(new RemLogError<AMSDue, AMSRemLogDue>() { RemId = remId, Message = message });

            if (!ignore)
                throw new ApplicationException(message);
        }
        #endregion
    }

    public class WebServiceCallStatus
    {
        public WebServiceCallStatus()
        {
            Success = false;
            Message = String.Empty;
            FileName = String.Empty;
            NextRunTime = DateTime.MinValue;
        }
        public bool Success { get; set; }
        public string FileName { get; set; }
        public int LogId { get; set; }
        public DateTime NextRunTime { get; set; }
        public string Message { get; set; }
        public string ErrorMessage { get; set; }
        public string InnerException { get; set; }
    }
}
