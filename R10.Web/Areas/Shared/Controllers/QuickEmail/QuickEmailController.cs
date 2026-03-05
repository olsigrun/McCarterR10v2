using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Net.Http.Headers;
using Newtonsoft.Json;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Shared;
using R10.Core.Entities.Documents;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net.Mail;
using System.Reflection;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using R10.Web.Extensions;
using System.Text.RegularExpressions;
using Microsoft.Extensions.Localization;
using System.Globalization;
using Microsoft.AspNetCore.Builder;
using Microsoft.Extensions.Options;
using R10.Core.Queries.Shared;
using R10.Web.Services.DocumentStorage;
using R10.Core.Identity;
using R10.Core.Interfaces.Shared;
using System.Security.Claims;
using R10.Web.Areas.AMS.Helpers;
using R10.Core.Interfaces.Patent;
using OpenIddict.Validation.AspNetCore;
using R10.Web.Areas.Patent.ViewModels;
using System.Text;
using System.Web;
using System.Net;
using R10.Web.Services;
using R10.Web.Services.SharePoint;
using R10.Core.Services.Shared;
using DocumentFormat.OpenXml.Office.CustomUI;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using ActiveQueryBuilder.Web.Server.Models;
using System.Data;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Filters;
using R10.Web.Services.iManage;
//using Microsoft.Graph;
//using MsgKit;

namespace R10.Web.Areas.Shared.Controllers
{
    [Area("Shared"), Authorize(AuthenticationSchemes = AuthSchemes)]
    public class QuickEmailController : BaseController
    {
        private readonly IEmailSender _emailSender;
        private readonly IOuickEmailViewModelService _viewModelService;
        private readonly IQuickEmailService _service;
        private readonly IStringLocalizer<QuickEmailResource> _localizer;
        private readonly IMapper _mapper;
        private readonly IDocumentHelper _documentHelper;
        private IOptions<RequestLocalizationOptions> _locOptions;
        private readonly INotificationSettingManager _userSettingManager;
        private readonly IDocumentService _docService;
        private readonly IDocsOutService _docsOutService;
        private readonly ISystemSettings<DefaultSetting> _settings;
        private readonly ICountryApplicationService _applicationService;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IGMMatterService _gmMatterService;
        private readonly ISharePointService _sharePointService;
        private readonly ISharePointViewModelService _sharePointViewModelService;
        private readonly GraphSettings _graphSettings;
        private readonly ICPiUserGroupManager _userGroupManager;
        private readonly IHostingEnvironment _hostingEnvironment;
        private readonly IiManageClientFactory _iManageClientFactory;

        private const string AuthSchemes = "Identity.Application" + "," + OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme;

        public QuickEmailController(IEmailSender emailSender,
            IMapper mapper,
            IOuickEmailViewModelService viewModelService, IQuickEmailService service,
            IStringLocalizer<QuickEmailResource> localizer,
            IDocumentHelper documentHelper,
            IOptions<RequestLocalizationOptions> locOptions,
            INotificationSettingManager userSettingManager,
            IDocumentService docService,
            IDocsOutService docsOutService,
            ISystemSettings<DefaultSetting> settings,
            ICountryApplicationService applicationService,
            ITmkTrademarkService trademarkService,
            IGMMatterService gmMatterService, ISharePointViewModelService sharePointViewModelService,
            ISharePointService sharePointService, IOptions<GraphSettings> graphSettings,
            ICPiUserGroupManager userGroupManager,
            IHostingEnvironment hostingEnvironment,
            IiManageClientFactory iManageClientFactory)
        {
            _emailSender = emailSender;
            _viewModelService = viewModelService;
            _localizer = localizer;
            _service = service;
            _mapper = mapper;
            _documentHelper = documentHelper;
            _locOptions = locOptions;
            _userSettingManager = userSettingManager;
            _docService = docService;
            _docsOutService = docsOutService;
            _settings = settings;
            _applicationService = applicationService;
            _trademarkService = trademarkService;
            _gmMatterService = gmMatterService;
            _sharePointService = sharePointService;
            _sharePointViewModelService = sharePointViewModelService;
            _graphSettings = graphSettings.Value;
            _userGroupManager = userGroupManager;
            _hostingEnvironment = hostingEnvironment;
            _iManageClientFactory = iManageClientFactory;
        }

        public async Task<IActionResult> Email(string jsonQEParam)
        {
            var qeParam = JsonConvert.DeserializeObject<QuickEmailScreenParameterViewModel>(jsonQEParam);
            var parameter = new QuickEmailParameterViewModel
            {
                SystemType = qeParam.SystemType,
                ScreenCode = qeParam.ScreenCode,
                ParentScreenName = qeParam.ParentScreenName,
                ParentKey = qeParam.ParentKey,
                ParentId = qeParam.ParentId,
                LogParentKey = qeParam.LogParentKey,
                LogParentId = qeParam.LogParentId,
                ParentTable = qeParam.ParentTable,
                IncludeImages = qeParam.IncludeImages,
                RoleLink = qeParam.RoleLink,
                QESetupId = qeParam.QESetupId,
                StrId = qeParam.StrId,
                ImageParentId = qeParam.ImageParent > 0 ? qeParam.ImageParent : qeParam.ParentId,
                SharePointDocLibrary = qeParam.SharePointDocLibrary,
                SharePointDocLibraryFolder = qeParam.SharePointDocLibraryFolder,
                SharePointRecKey = qeParam.SharePointRecKey
            };

            var viewModel = await GetDefaultOrFirstQuickEmail(parameter);
            if (viewModel == null)
                return BadRequest(_localizer["Email template not found."].Value);

            viewModel.AutoAttachImages = qeParam.AutoAttachImages;
            viewModel.ImageParentId = parameter.ImageParentId;
            viewModel.LogParentId = qeParam.ImageParent;
            viewModel.OptOutSetting = qeParam.QuickEmailOptOutSetting;

            var doNotEmailList = await _userSettingManager.GetDoNotSendQuickEmailList(viewModel.OptOutSetting, Convert.ToChar(qeParam.SystemType));

            viewModel.To = GetStringAddresses(viewModel.To, doNotEmailList);
            if (!string.IsNullOrEmpty(qeParam.EmailTo))
            {
                viewModel.To = viewModel.To + (string.IsNullOrEmpty(viewModel.To) ? "" : ";") + qeParam.EmailTo;
            }

            viewModel.CopyTo = GetStringAddresses(viewModel.CopyTo, doNotEmailList);
            viewModel.Bcc = GetStringAddresses(viewModel.Bcc, doNotEmailList);
            viewModel.ReplyToAddress = GetStringAddresses(viewModel.ReplyToAddress, doNotEmailList);

            var settings = await _settings.GetSetting();
            var systemName = QuickEmailHelper.GetSystem(qeParam.SystemType);
            if (qeParam.SendImmediately)
            {
                if (viewModel.AutoAttachImages)
                {
                    switch (settings.DocumentStorage)
                    {
                        case DocumentStorageOptions.SharePoint:
                            if (await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                            {
                                var spDocs = await GetImagesForWorkflowSharePoint(viewModel.SharePointDocLibrary, viewModel.SharePointDocLibraryFolder, viewModel.SharePointRecKey);
                                var images = _mapper.Map<List<AttachedFileDTO>>(spDocs);
                                viewModel.Images = JsonConvert.SerializeObject(images);
                            }
                            break;

                        case DocumentStorageOptions.iManage:
                            using (var client = await _iManageClientFactory.GetClient(true))
                            {
                                if (client != null)
                                {
                                    var workflowImages = await GetImagesForWorkflowiManage(client, qeParam);
                                    var attachedFiles = _mapper.Map<List<AttachedFileDTO>>(workflowImages);
                                    viewModel.Images = JsonConvert.SerializeObject(attachedFiles);
                                }
                            }
                            break;

                        default:
                            var result = (await GetExistImages(viewModel.DataSourceID, viewModel.ImageParentId, systemName)).Where(i => (i.IncludeInWorkflow ?? false) || (qeParam.FileNames != null && qeParam.FileNames.Split('~').Any(f => i.FilePath.ToLower().Contains(f.ToLower())))).Select(i => new { i.FileId, FileName = i.FilePath, Thumbnail = i.ThumbnailPath, FileTitle = i.ImageTitle }).ToList();
                            viewModel.Images = JsonConvert.SerializeObject(result);
                            break;
                    }
                }
                viewModel.ParentKey = qeParam.ParentKey;
                return await SendEmail(viewModel);
            }
            else
            {
                if (qeParam.FileNames != null)
                {
                    viewModel.AutoAttachFileNames = qeParam.FileNames;
                    viewModel.DisplayImages = true;
                }
                else if (viewModel.AutoAttachImages) {
                    string[]? result = null;

                    switch (settings.DocumentStorage)
                    {
                        case DocumentStorageOptions.SharePoint:
                            if (await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                            {
                                var spDocs = await GetImagesForWorkflowSharePoint(viewModel.SharePointDocLibrary, viewModel.SharePointDocLibraryFolder, viewModel.SharePointRecKey);
                                result = spDocs.Select(d => d.FilePath ?? "").ToArray();
                            }
                            break;

                        case DocumentStorageOptions.iManage:
                            using (var client = await _iManageClientFactory.GetClient(true))
                            {
                                if (client != null)
                                {
                                    var workflowImages = await GetImagesForWorkflowiManage(client, qeParam);
                                    result = workflowImages.Select(d => d.ItemId ?? "").ToArray();
                                }
                            }
                            break;

                        default:
                            result = (await GetExistImages(viewModel.DataSourceID, viewModel.ImageParentId, systemName)).Where(i => i.IncludeInWorkflow ?? false).Select(i => i.FilePath ?? "").ToArray();
                            break;
                    }

                    if (result !=null && result.Length > 0) {
                        viewModel.AutoAttachFileNames = String.Join("~", result);
                        viewModel.DisplayImages = true;
                    }
                }
                return PartialView("_QuickEmail", viewModel);
            }

        }

        public async Task<IActionResult> EmailFromLog(int logId)
        {
            var viewModel = await GetQuickEmailFromLog(logId);
            if (viewModel == null)
                return BadRequest(_localizer["Email Log record not found."].Value);

            return PartialView("_QuickEmail", viewModel);
        }

        public async Task<IActionResult> GetQuickEmail(int qeSetupId, string systemType, string parentKey, int parentId, string parentTable, string screenName, string roleLink, string? docLibrary, string? docLibraryFolder, string? recKey,string? screenCode)
        {
            var viewModel = await GetDetails(qeSetupId, parentKey, parentId, parentTable, systemType, roleLink, docLibrary,docLibraryFolder, recKey);
            if (viewModel != null)
                viewModel.ScreenCode = screenCode;

            return Json(viewModel);
        }

        //Use to auto-send multiple emails
        //public async Task<IActionResult> SendQuickEmail(int qeSetupId, string systemType, string parentKey, int parentId, string parentTable, string screenName, string roleLink, bool sendImmediately, bool includeAttachments = false, bool includeImages = false, QuickEmailOptOutSetting quickEmailOptOutSetting = QuickEmailOptOutSetting.None)
        //{
        //    var viewModel = await GetDetails(qeSetupId, parentKey, parentId, parentTable, systemType, roleLink, includeImages);
        //    viewModel.AutoAttachImages = includeAttachments;
        //    viewModel.OptOutSetting = quickEmailOptOutSetting;
        //    if (viewModel == null)
        //    {
        //        return BadRequest(_localizer["Email template not found."].Value);
        //    }
        //    else if (sendImmediately)
        //    {
        //        if (viewModel.AutoAttachImages)
        //        {
        //            var systemName = QuickEmailHelper.GetSystem(systemType);
        //            var result = (await GetExistImages(viewModel.DataSourceID, parentId, systemName)).Select(i => new { i.FileId, FileName = i.FilePath, Thumbnail = i.ThumbnailPath, FileTitle = i.ImageTitle }).ToList();
        //            viewModel.Images = JsonConvert.SerializeObject(result);
        //        }
        //        viewModel.ParentKey = parentKey;
        //        return await SendEmail(viewModel);
        //    }
        //    else
        //    {
        //        return PartialView("_QuickEmail", viewModel);
        //    }
        //}

        [HttpPost]
        public async Task<IActionResult> EmptyQuickEmail(string? emailSubject = "", string? emailBody = "")
        {
            var viewModel = new QuickEmailDetailViewModel()
            {
                TemplateName = "EmptyQuickEmail",
                ParentScreenName = ScreenName.NotSet,
                ParentId = 0,
                Log = false,
                ImageParentId = 0,
                IncludeImages = false,
                DisplayImages = false,
                AutoAttachImages = false,
                ShowAttachments = false,
                LogId = 0,
                HasNonAscii = false,
                OptOutSetting = QuickEmailOptOutSetting.None,
                FromAddress = GetFromAddress(false, null),
                ReplyToAddress = GetReplyToAddress(false, null),
                Subject = emailSubject,
                Body = emailBody,
                Bcc = await GetCopyToSelfAddress()
            };

            return PartialView("_EmptyQuickEmail", viewModel);
        }

        [HttpPost]
        public async Task<IActionResult> SendEmptyEmail(QuickEmailDetailViewModel viewModel)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }
            //var doNotEmailList = await _userSettingManager.GetDoNotSendQuickEmailList(viewModel.OptOutSetting, Convert.ToChar(SystemType.Patent ?? ""));           
            var doNotEmailList = new List<string>();

            if (string.IsNullOrEmpty(viewModel.To))
                viewModel.To = User.Identity.Name;

            if (!string.IsNullOrEmpty(viewModel.FromAddress))
                _emailSender.From = new MailAddress(viewModel.FromAddress);

            _emailSender.To = GetAddresses(viewModel.To, doNotEmailList);
            _emailSender.Cc = GetAddresses(viewModel.CopyTo, doNotEmailList);
            _emailSender.Bcc = GetAddresses(viewModel.Bcc, doNotEmailList);
            _emailSender.ReplyTo = GetAddresses(viewModel.ReplyToAddress, doNotEmailList);
            //await AttachImages(viewModel.SystemType, viewModel.Images);
            await AttachFiles(viewModel.Files);
            //await AttachPreviousAttachments(viewModel.SystemType, viewModel.Attachments); //from QE log

            if (_emailSender.To.Any())
            {
                var result = await _emailSender.SendEmailAsync(viewModel.Subject, viewModel.Body);

                //if (result.Success)
                //    await ProcessAfterSend(viewModel);

                // delete selected images and uploaded files in users Temporary folder
                DeleteAttachedFiles();

                return Json(result);
            }
            return Ok();
        }

        //patent search
        [HttpPost]
        public async Task<IActionResult> SendQuickEmails([FromBody] QuickEmailMultipleCriteriaViewModel criteria)
        {
            foreach (var item in criteria.SearchIdsToSend)
            {
                var viewModel = await GetDetails(item.QESetupId, criteria.ParentKey, item.Id, criteria.ParentTable, criteria.SystemType, "");
                if (viewModel != null)
                {
                    viewModel.To = item.To;
                    viewModel.CopyTo = item.Cc;
                    //viewModel.FromAddress = null;
                    viewModel.FromAddress = "no-reply@computerpackages.com";
                    viewModel.Log = false;

                    if (!string.IsNullOrEmpty(viewModel.To))
                    {
                        viewModel.Body = ReplaceMergeFields(viewModel.Body, item.AdditionalData, viewModel.LanguageCulture);
                        await SendEmail(viewModel);
                    }
                }
            }
            return Ok();
        }

        //patent watch
        [HttpPost]
        public async Task<IActionResult> SendQuickEmailForPW([FromBody] QuickEmailForPatentWatchViewModel criteria)
        {
            var data = new { SearchDate = DateTime.Now, WatchUpdates = criteria.Updates };
            var viewModel = await GetBasicDetails(SystemTypeCode.Patent, "PatWatch-QEmail", data);
            if (viewModel != null)
            {
                viewModel.To = criteria.EmailTo;
                //viewModel.FromAddress = null;
                viewModel.FromAddress = "no-reply@computerpackages.com";
                viewModel.Log = false;
                viewModel.OptOutSetting = QuickEmailOptOutSetting.PatentWatch;
                await SendEmail(viewModel);
            }
            return Ok();
        }

        //RTS Update workflow
        [HttpPost]
        public async Task<IActionResult> SendQuickEmailsForRTSUpdateWF([FromBody] List<RTSUpdateWorkflowViewModel> updates)
        {
            var parentKey = "AppId";
            var parentTable = "PC";

            foreach (var rec in updates)
            {
                var roleLink = $"PI,{rec.InvId}|PC,{rec.AppId}";
                var viewModel = await GetDetails(rec.QESetupId, parentKey, rec.AppId, parentTable, SystemTypeCode.Patent, roleLink, "","","",rec.AutoAttachImages);
                if (viewModel != null)
                {
                    viewModel.FromAddress = "no-reply@computerpackages.com";
                    viewModel.Log = true;

                    if (!string.IsNullOrEmpty(viewModel.To))
                    {
                        await SendEmail(viewModel);
                    }
                }
            }

            return Ok();
        }

        //RTS Auto Docket workflow
        [HttpPost]
        public async Task<IActionResult> SendQuickEmailsForRTSAutoDocketWF([FromBody] List<RTSAutoDocketActionWorkflowViewModel> emailWorkFlows)
        {
            var parentKey = "ActId";
            var parentTable = "PatAct";

            foreach (var rec in emailWorkFlows)
            {
                var roleLink = $"PI,{rec.InvId}|PC,{rec.AppId}|PatAct,{rec.ActId}";
                var viewModel = await GetDetails(rec.QESetupId, parentKey, rec.ActId, parentTable, SystemTypeCode.Patent, roleLink, "","","",rec.AutoAttachImages);
                if (viewModel != null)
                {
                    viewModel.FromAddress = "no-reply@computerpackages.com";
                    viewModel.ScreenCode = "Act";
                    viewModel.Log = true;

                    if (!string.IsNullOrEmpty(viewModel.To))
                    {
                        await SendEmail(viewModel);
                    }
                }
            }

            return Ok();
        }

        //TL Auto Docket workflow
        [HttpPost]
        public async Task<IActionResult> SendQuickEmailsForTLAutoDocketWF([FromBody] List<TLAutoDocketActionWorkflowViewModel> emailWorkFlows)
        {
            var parentKey = "ActId";
            var parentTable = "TMAct";

            foreach (var rec in emailWorkFlows)
            {
                var roleLink = $"TM,{rec.TmkId}|TMAct,{rec.ActId}";
                var viewModel = await GetDetails(rec.QESetupId, parentKey, rec.ActId, parentTable, SystemTypeCode.Trademark, roleLink, "", "", "", rec.AutoAttachImages);
                if (viewModel != null)
                {
                    viewModel.FromAddress = "no-reply@computerpackages.com";
                    viewModel.ScreenCode = "Act";
                    viewModel.Log = true;

                    if (!string.IsNullOrEmpty(viewModel.To))
                    {
                        await SendEmail(viewModel);
                    }
                }
            }

            return Ok();
        }


        [HttpPost]
        public async Task<IActionResult> SendEmail(QuickEmailDetailViewModel viewModel)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }
            var doNotEmailList = await _userSettingManager.GetDoNotSendQuickEmailList(viewModel.OptOutSetting, Convert.ToChar(viewModel.SystemType ?? ""));

            if (string.IsNullOrEmpty(viewModel.To))
                viewModel.To = User.Identity?.Name;

            if (!string.IsNullOrEmpty(viewModel.FromAddress))
                _emailSender.From = new MailAddress(viewModel.FromAddress);

            _emailSender.To = GetAddresses(viewModel.To, doNotEmailList);
            _emailSender.Cc = GetAddresses(viewModel.CopyTo, doNotEmailList);
            _emailSender.Bcc = GetAddresses(viewModel.Bcc, doNotEmailList);
            _emailSender.ReplyTo = GetAddresses(viewModel.ReplyToAddress, doNotEmailList);
            await AttachImages(viewModel);
            await AttachFiles(viewModel.Files);
            await AttachPreviousAttachments(viewModel); //from QE log

            if (_emailSender.To.Any())
            {
                var result = await _emailSender.SendEmailAsync(viewModel.Subject ?? "", viewModel.Body ?? "");

                if (result.Success)
                    await ProcessAfterSend(viewModel);

                // delete selected images and uploaded files in users Temporary folder
                DeleteAttachedFiles();

                return Json(result);
            }
            return Ok();
            //return BadRequest(_localizer["To recipient is empty."].Value);
        }

        public async Task<int> LogEmail(QuickEmailDetailViewModel viewModel)
        {
            var genDate = DateTime.Now;
            var systemType = viewModel.SystemType ?? "";
            var systemTypeName = QuickEmailHelper.GetSystem(systemType);
            var qeLog = new QELog
            {
                SystemType = systemType,
                SystemTypeName = systemTypeName,
                QESetupId = viewModel.QESetupID,
                TemplateName = await GetTemplateName(viewModel.QESetupID),
                ScreenId = viewModel.ScreenId,
                DataKey = viewModel.LogParentKey != null ? viewModel.LogParentKey : viewModel.ParentKey,
                DataKeyValue = viewModel.LogParentId != null && viewModel.LogParentId > 0 ? (int)viewModel.LogParentId : viewModel.ParentId,
                To = viewModel.To,
                Cc = viewModel.CopyTo,
                From = viewModel.FromAddress,
                ReplyTo = viewModel.ReplyToAddress,
                Bcc = viewModel.Bcc,
                Subject = viewModel.Subject,
                Body = viewModel.Body,
                GenBy = User.GetUserName(),
                GenDate = genDate,
                RoleLink = viewModel.RoleLink,
                DataSourceID = viewModel.DataSourceID,
                ImageParentId = viewModel.ImageParentId,
                ScreenCode = viewModel.ScreenCode,
                SharePointDocLibrary = viewModel.SharePointDocLibrary,
                SharePointDocLibraryFolder = viewModel.SharePointDocLibraryFolder,
                SharePointRecKey = viewModel.SharePointRecKey
            };

            if (!string.IsNullOrEmpty(viewModel.Attachments) && viewModel.Attachments != "[]")
                qeLog.Attachments = viewModel.Attachments; //from QE log
            else
                qeLog.Attachments = await GetAttachments(viewModel, qeLog); //new email

            var message = new MsgEmailModel
            {
                From = _emailSender.From,
                To = _emailSender.To,
                Cc = _emailSender.Cc,
                Bcc = _emailSender.Bcc,
                ReplyTo = _emailSender.ReplyTo,
                Subject = viewModel.Subject ?? "",
                Body = viewModel.Body ?? "",
                SentDate = genDate,
                IsHtml = true,
                Attachments = _emailSender.Attachments
            };

            var settings = await _settings.GetSetting();

            if (settings.DocumentStorage == DocumentStorageOptions.SharePoint && settings.IsSharePointLoggingOn)
            {
                var email = _documentHelper.CreateMsgFile(message);
                var fileName = $"{DateTime.Now:yyyy-MM-dd-hhmmsstt}-{User.GetUserIdentifier()}.msg";
                using (var stream = new MemoryStream())
                {
                    email.Save(stream);

                    var sharePointSystemFolder = _sharePointViewModelService.GetDocLibraryFromSystemTypeCode(systemType);
                    var folders = new List<string> { sharePointSystemFolder };
                    stream.Position = 0;

                    //var graphClient = _sharePointService.GetGraphClient();
                    var graphClient = _sharePointService.GetGraphClientByClientCredentials();
                    var result = await graphClient.UploadSiteFile(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.QELog, folders, stream, fileName);
                    qeLog.ItemId = result.DriveItemId;
                }
            }
            else
            {
                var documentHeader = new DocumentStorageHeader
                {
                    SystemType = systemType.ToUpper(),                                      // global search consistency
                    ScreenCode = _documentHelper.DataKeyToScreenCode(qeLog.DataKey ?? ""),  // global search consistency
                    DocumentType = DocumentLogType.EmailLog,
                    //DataKey= qeLog.DataKey,                                               // replaced with ScreenCode
                    ParentId = qeLog.DataKeyValue.ToString()
                };
                qeLog.QEFile = _documentHelper.SaveEmailToMsgFile(message, systemTypeName, documentHeader);
            }

            await _service.AddLogAsync(qeLog);
            return qeLog.LogID;
        }

        public async Task ProcessAfterSend(QuickEmailDetailViewModel viewModel)
        {
            if (viewModel.Log)
                await LogEmail(viewModel);

            switch (viewModel.ParentScreenName)
            {
                case ScreenName.PatActionDelegation:
                    await _applicationService.MarkDelegationasEmailed(viewModel.ParentId);
                    break;

                case ScreenName.TmkActionDelegation:
                    await _trademarkService.MarkDelegationasEmailed(viewModel.ParentId);
                    break;

                case ScreenName.GmActionDelegation:
                    await _gmMatterService.MarkDelegationasEmailed(viewModel.ParentId);
                    break;

                case ScreenName.PatCountryApplication:
                    await _applicationService.GenerateWorkflowFromEmailSent(viewModel.ParentId, viewModel.QESetupID);
                    break;

                case ScreenName.PatActionDue:
                    await _applicationService.GenerateWorkflowFromActionEmailSent(viewModel.ParentId, viewModel.QESetupID);
                    break;

                case ScreenName.TmkTrademark:
                    await _trademarkService.GenerateWorkflowFromEmailSent(viewModel.ParentId, viewModel.QESetupID);
                    break;

                case ScreenName.TmkActionDue:
                    await _trademarkService.GenerateWorkflowFromActionEmailSent(viewModel.ParentId, viewModel.QESetupID);
                    break;

                case ScreenName.GmMatter:
                    await _gmMatterService.GenerateWorkflowFromEmailSent(viewModel.ParentId, viewModel.QESetupID);
                    break;

                case ScreenName.GmActionDue:
                    await _gmMatterService.GenerateWorkflowFromActionEmailSent(viewModel.ParentId, viewModel.QESetupID);
                    break;

            }
        }

        public async Task<IActionResult> RecipientRead([DataSourceRequest] DataSourceRequest request, int qeSetupId, string roleLink, char systemType)
        {
            var result = (await GetRecipients(qeSetupId, roleLink, systemType)).ToDataSourceResult(request);
            return Json(result);
        }
        public async Task<IActionResult> ImageRead([DataSourceRequest] DataSourceRequest request, int dataSourceId, int parentId, string systemType, bool autoAttachImages, string fileNames = null)
        {
            var systemName = QuickEmailHelper.GetSystem(systemType);
            // get images that exist in the server
            var images = await GetExistImages(dataSourceId, parentId, systemName);
            images = images.Where(i => fileNames == null || fileNames.Length == 0 || (i.FilePath != null && fileNames.Split('~').Any(f => i.FilePath.ToLower().Contains(f.ToLower())))).ToList();

            images.ForEach(i => i.Send = autoAttachImages);
            var result = images.ToDataSourceResult(request);
            return Json(result);
        }


        [iManageAuthorizationFilter()]
        public async Task<IActionResult> ImageReadIManage([DataSourceRequest] DataSourceRequest request, string? parentKey, int parentId, string? systemType, bool autoAttachImages, string? fileNames)
        {
            var images = new List<QuickEmailImageLinkViewModel>();

            if (string.IsNullOrEmpty(systemType) || string.IsNullOrEmpty(parentKey) || parentId == 0)
                return BadRequest();

            //get folder setup
            var docFolder = await _docService.DocFolders.FirstOrDefaultAsync(f => f.SystemType == systemType && f.DataKey == parentKey && f.DataKeyValue == parentId);
            if (docFolder != null && !string.IsNullOrEmpty(docFolder.StorageRootContainerId))
            {
                using (var client = await _iManageClientFactory.GetClient())
                {
                    var documents = await client.GetDocuments(docFolder.StorageRootContainerId, true);

                    images = documents.Select(d => new QuickEmailImageLinkViewModel()
                    {
                        ItemId = d.Id,
                        ImageTitle = d.GetFileName(),
                        FilePath = d.GetFileName(),
                        IconClass = d.GetIcon(),
                        ThumbnailFile = d.IsImage() ? Url.Action("Download", "iManageWork", new { area = "", id = d.Id }) : "", //thumbnail url
                        ThumbnailPath = Url.Action("Open", "iManageWork", new { area = "", id = d.Id })      //view url
                    }).ToList();
                }
            }

            //fileNames are iManage doc ids
            images = images.Where(i => string.IsNullOrEmpty(fileNames) || (!string.IsNullOrEmpty(i.ItemId) && fileNames.Split('~').Any( f => f.Equals(i.ItemId, StringComparison.OrdinalIgnoreCase)))).ToList();

            images.ForEach(i => i.Send = autoAttachImages);
            var result = images.ToDataSourceResult(request);
            return Json(result);
        }

        protected async Task<List<QuickEmailImageLinkViewModel>> GetImagesForWorkflowiManage(iManageClient client, QuickEmailScreenParameterViewModel qeParams)
        {
            var workflowImages = new List<QuickEmailImageLinkViewModel>();
            var docFolder = await _docService.DocFolders.FirstOrDefaultAsync(f => f.SystemType == qeParams.SystemType && f.DataKey == qeParams.ParentKey && f.DataKeyValue == qeParams.ParentId);
            if (docFolder != null && !string.IsNullOrEmpty(docFolder.StorageRootContainerId))
            {
                var iManageDocs = await client.GetDocuments(docFolder.StorageRootContainerId, true);
                workflowImages = (await _viewModelService.GetImagesByFolderId(docFolder.FolderId))
                                    .Where(i => (i.IncludeInWorkflow ?? false) && iManageDocs.Any(d => d.Id == i.ItemId) &&
                                    //fileNames are iManage doc ids
                                    (!string.IsNullOrEmpty(qeParams.FileNames) && qeParams.FileNames.Split('~').Any(f => f.Equals(i.ItemId, StringComparison.OrdinalIgnoreCase)))).ToList();
            }
            return workflowImages;
        }


        [SharePointAuthorizationFilter]
        public async Task<IActionResult> ImageReadSharePoint([DataSourceRequest] DataSourceRequest request, string docLibrary, string docLibraryFolder, string recKey, bool autoAttachImages, string fileNames = null)
        {
            var graphClient = _sharePointService.GetGraphClient();
            var documents = new List<SharePointGraphDriveItemViewModel>();

            var settings = await _settings.GetSetting();

            if (settings.IsSharePointIntegrationByMetadataOn)
            {
                documents = await graphClient.GetSiteDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, docLibrary, docLibraryFolder, recKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
            }
            else {
                var folders = SharePointViewModelService.GetDocumentFolders(docLibraryFolder, recKey);
                documents = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, docLibrary, folders);

            }

            documents = documents.Where(d => !d.DriveItem.Name.ToLower().EndsWith(".url") &&
                                        (fileNames == null || fileNames.Length == 0 || fileNames.Split('~').Any(f => d.DriveItem.Name.ToLower().Contains(f.ToLower())))
                                        ).ToList();

            var canViewPublicOnly = await _viewModelService.IsUserRestrictedFromPrivateDocuments();
            if (canViewPublicOnly)
            {
                documents = documents.Where(d => !(d.DriveItem.ListItem.Fields.AdditionalData != null && 
                                                 d.DriveItem.ListItem.Fields.AdditionalData.ContainsKey("IsPrivate") &&
                                                 Convert.ToBoolean(d.DriveItem.ListItem.Fields.AdditionalData["IsPrivate"].ToString())) ||
                             d.DriveItem.CreatedBy.User.AdditionalData["email"]== User.GetEmail().ToLower()
                         ).ToList();
            }

            var docIcons = await _docService.DocIcons.ToListAsync();
            var images = new List<QuickEmailImageLinkViewModel>();

            foreach (var d in documents)
            {
                var image = new QuickEmailImageLinkViewModel
                {
                    ItemId = d.DriveItem.Id,
                    ImageTitle = d.DriveItem.Name,
                    FilePath = d.DriveItem.Name,
                    ThumbnailFile = "",
                    SharePointDocLibrary = docLibrary
                };
                var file = d.DriveItem.Name.Split(".");
                if (file.Length > 1)
                {
                    var icon = docIcons.FirstOrDefault(i => i.FileExt.ToLower() == file[file.Length - 1].ToLower());
                    if (icon != null)
                    {
                        image.IconClass = icon.IconClass;
                    }
                }
                images.Add(image);

            }


            images.ForEach(i => i.Send = autoAttachImages);
            var result = images.ToDataSourceResult(request);
            return Json(result);
        }

        protected async Task<List<QuickEmailImageLinkViewModel>> GetImagesForWorkflowSharePoint(string docLibrary, string docLibraryFolder, string recKey)
        {
            var images = new List<QuickEmailImageLinkViewModel>();
            var folders = SharePointViewModelService.GetDocumentFolders(docLibraryFolder, recKey);
            var graphClient = _sharePointService.GetGraphClient();
            var documents = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, docLibrary, folders);

            var canViewPublicOnly = await _viewModelService.IsUserRestrictedFromPrivateDocuments();
            if (canViewPublicOnly)
            {
                documents = documents.Where(d => !(d.DriveItem.ListItem.Fields.AdditionalData != null &&
                                                 d.DriveItem.ListItem.Fields.AdditionalData.ContainsKey("IsPrivate") &&
                                                 Convert.ToBoolean(d.DriveItem.ListItem.Fields.AdditionalData["IsPrivate"].ToString())) ||
                             d.DriveItem.CreatedBy.User.AdditionalData["email"] == User.GetEmail().ToLower()
                         ).ToList();
            }

            foreach (var doc in documents) {
                if (doc.DriveItem.ListItem.Fields != null && doc.DriveItem.ListItem.Fields.AdditionalData != null) {
                    var includeInWorkflow = false;
                    var fields = doc.DriveItem.ListItem.Fields.AdditionalData.ToDictionary(kvp => kvp.Key, kvp => kvp.Value);
                    if (fields.ContainsKey("IncludeInWorkflow"))
                        includeInWorkflow = Convert.ToBoolean(fields.GetValueOrDefault("IncludeInWorkflow").ToString());

                    if (includeInWorkflow) {
                        var image = new QuickEmailImageLinkViewModel
                        {
                            ItemId = doc.DriveItem.Id,
                            ImageTitle = doc.DriveItem.Name,
                            FilePath = doc.DriveItem.Name,
                            ThumbnailFile = "",
                            SharePointDocLibrary = docLibrary,
                            Send = false
                        };
                        images.Add(image);
                    }
                }
            }
            return images;
        }


        public async Task<IActionResult> AttachmentRead([DataSourceRequest] DataSourceRequest request, int logId)
        {
            var qeLog = await _docsOutService.GetQELogByIdAsync(logId);

            if (qeLog != null && qeLog.Attachments != "[]")
            {
                var images = JsonConvert.DeserializeObject<List<AttachedFileDTO>>(qeLog.Attachments);

                var docIcons = await _docService.DocIcons.ToListAsync();
                foreach (var item in images) {
                    var icon = docIcons.FirstOrDefault(i => i.FileExt.ToLower() == item.FileName.Split(".")[1].ToLower());
                    if (icon != null)
                    {
                        item.IconClass = icon.IconClass;
                    }
                    item.Send = true;
                }
                var result = images.ToDataSourceResult(request);
                return Json(result);
            }
            return Ok();
        }

        public virtual async Task<IActionResult> GetTemplateNamesList(string textProperty, string text, int screenId, FilterType filterType, string requiredRelation = "")
        {
            var qeMain = _service.GetQeMainByScreenId(screenId);
            qeMain = QueryHelper.BuildCriteria(qeMain, textProperty, text, filterType, requiredRelation);
            var list = await qeMain.Where(l => l.InUse).Select(l => new { QESetUpID = l.QESetupID, TemplateName = l.TemplateName }).OrderBy(l => l.TemplateName).ToListAsync();
            return Json(list);
        }

        public IActionResult DecodeHtml(string html)
        {
            var result = WebUtility.HtmlDecode(html);
            return Content(result);
        }

        public async Task<IActionResult> Download(QuickEmailDetailViewModel message)
        {
            if (message == null)
                return BadRequest("Unable to download quick email.");
                        
            _emailSender.From = new MailAddress(User.GetEmail());
            _emailSender.To = message.To.SplitEmails();
            _emailSender.Cc = message.CopyTo.SplitEmails();
            _emailSender.Bcc = message.Bcc.SplitEmails();

            var hasRecipients = _emailSender.To.Any() || _emailSender.Cc.Any() || _emailSender.Bcc.Any();

            if (!hasRecipients)
                _emailSender.To.Add(new MailAddress(User.GetEmail()));

            if (message.Files?.Count() > 0)
                await AttachFiles(message.Files);

            var path = _hostingEnvironment.GetTemporaryFolder(Guid.NewGuid().ToString());
            var result = await _emailSender.SaveEmail(message.Subject ?? "", HttpUtility.HtmlDecode(message.Body) ?? "", path);

            if (!result.Success)
            {
                DeleteTempFiles(path);
                return BadRequest(result.ErrorMessage);
            }

            var filePath = Directory.GetFiles(path).Single();
            var stream = new MemoryStream();

            using (var reader = new StreamReader(filePath))
            {
                var writer = new StreamWriter(stream);
                var line = "";

                while ((line = reader.ReadLine()) != null)
                {
                    //remove from
                    if (line.StartsWith("X-Sender:") || line.StartsWith("From:"))
                        continue;

                    //remove temp recipient
                    if (!hasRecipients && (line.StartsWith("X-Receiver:") || line.StartsWith("To:")))
                        continue;

                    writer.WriteLine(line);
                }
                writer.Flush();
            }

            //using (var fs = new FileStream(filePath, FileMode.Open, FileAccess.Read))
            //{
            //    fs.CopyTo(stream);
            //}

            DeleteTempFiles(path);

            stream.Position = 0;
            return File(stream, "message/rfc822");
        }

        private void DeleteTempFiles(string path)
        {
            try
            {
                if (Directory.Exists(path))
                    Directory.Delete(path, true);

                DeleteAttachedFiles();
            }
            catch { }
        }

        protected async Task<List<QuickEmailImageLinkViewModel>> GetExistImages(int dataSourceId, int pageId, string systemName)
        {
            var images = new List<QuickEmailImageLinkViewModel>();

            if (pageId == 0 || dataSourceId == 0)
                return images;

            var dataSource = await _service.GetQeDataSourceByIdAsync(dataSourceId);
            if (dataSource != null)
            {
                return await _viewModelService.GetExistImages(dataSource.ImageTableName, pageId, systemName);
            }
            return images;
        }

        protected async Task<QuickEmailDetailViewModel> GetDefaultOrFirstQuickEmail(QuickEmailParameterViewModel parameter)
        {
            QuickEmailDetailViewModel quickEmail = null;
            if (parameter.QESetupId > 0)
                quickEmail = await _viewModelService.GetQuickEmailById((int)parameter.QESetupId);
            else
                quickEmail = await _viewModelService.GetDefaultOrFirstQuickEmail(parameter.SystemType, parameter.ScreenCode);

            if (quickEmail == null)
                return null;

            var culture = _locOptions.Value.SupportedUICultures.FirstOrDefault(c => c.DisplayName == quickEmail.Language);
            quickEmail.LanguageCulture = culture != null ? culture.Name : "en";

            var parentData = await GetParentData(parameter.ParentScreenName,
                new ParentDataStrategyParam
                {
                    Id = parameter.ParentId,
                    StringId = parameter.StrId,
                    ImageParentId = parameter.ImageParentId,
                    SharePointDocLibrary = parameter.SharePointDocLibrary,
                    SharePointDocLibraryFolder = parameter.SharePointDocLibraryFolder,
                    SharePointRecKey = parameter.SharePointRecKey
                });

            var customFieldData = await GetCustomFieldData(quickEmail.DataSourceID, parameter.ParentId);

            quickEmail.ScreenName = await _viewModelService.GetScreenName(parameter.SystemType, parameter.ScreenCode);
            quickEmail.SystemType = parameter.SystemType;
            quickEmail.ScreenCode = parameter.ScreenCode;
            quickEmail.ParentScreenName = parameter.ParentScreenName;
            quickEmail.ParentId = parameter.ParentId;
            quickEmail.LogParentId = parameter.LogParentId;
            quickEmail.ParentKey = parameter.ParentKey;
            quickEmail.LogParentKey = parameter.LogParentKey;
            quickEmail.ParentTable = parameter.ParentTable;
            quickEmail.RoleLink = parameter.RoleLink;
            quickEmail.IncludeImages = parameter.IncludeImages;

            quickEmail.SharePointDocLibrary = parameter.SharePointDocLibrary;
            quickEmail.SharePointDocLibraryFolder = parameter.SharePointDocLibraryFolder;
            quickEmail.SharePointRecKey = parameter.SharePointRecKey;
            quickEmail.DisplayImages = await IsDisplayImages(quickEmail);
            quickEmail.To = parameter.ParentScreenName == ScreenName.PatInventorAppAward ? ((QEPatInventorAppAwardView)parentData).Email : await GenerateEmailAddresses(quickEmail, "To");
            quickEmail.CopyTo = await GenerateEmailAddresses(quickEmail, "Copy to");
            quickEmail.FromAddress = GetFromAddress(quickEmail.FromUseSender, quickEmail.FromAddress);
            quickEmail.ReplyToAddress = GetReplyToAddress(quickEmail.ReplyToUseSender, quickEmail.ReplyToAddress);

            if (customFieldData != null && customFieldData.Count > 0)
            {
                quickEmail.Body = GenerateBody(quickEmail, parentData, customFieldData);
                quickEmail.Subject = GenerateSubject(quickEmail.Subject, parentData, quickEmail.LanguageCulture, customFieldData);
            }
            else
            {
                quickEmail.Body = GenerateBody(quickEmail, parentData);
                quickEmail.Subject = GenerateSubject(quickEmail.Subject, parentData, quickEmail.LanguageCulture);
            }

            if (parameter.ParentScreenName==ScreenName.PatInventionAttyChanged) {
                var attyModifiedData = (QEPatInventionAttyChangedView)parentData;
                BuildInventionAttyChangedRecipients(attyModifiedData, quickEmail);
            }
            else if (parameter.ParentScreenName == ScreenName.TmkTrademarktAttyChanged)
            {
                var attyModifiedData = (QETmkTrademarkAttyChangedView)parentData;
                BuildTrademarkAttyChangedRecipients(attyModifiedData, quickEmail);
            }

            quickEmail.Bcc = await GetCopyToSelfAddress();
            return quickEmail;
        }

        protected void BuildInventionAttyChangedRecipients(QEPatInventionAttyChangedView attyModifiedData,QuickEmailDetailViewModel quickEmail) {

            if (quickEmail.To.Contains("NewAtty") || quickEmail.To.Contains("ModifiedAtty") || quickEmail.CopyTo.Contains("NewAtty") || quickEmail.CopyTo.Contains("ModifiedAtty")) {
                var newAtty = new List<string>();
                var oldAtty = new List<string>();
                if (attyModifiedData.Attorney1 != attyModifiedData.OldAttorney1) { newAtty.Add(attyModifiedData.Attorney1Email); oldAtty.Add(attyModifiedData.OldAttorney1Email); }
                if (attyModifiedData.Attorney2 != attyModifiedData.OldAttorney2) { newAtty.Add(attyModifiedData.Attorney2Email); oldAtty.Add(attyModifiedData.OldAttorney2Email); }
                if (attyModifiedData.Attorney3 != attyModifiedData.OldAttorney3) { newAtty.Add(attyModifiedData.Attorney3Email); oldAtty.Add(attyModifiedData.OldAttorney3Email); }
                if (attyModifiedData.Attorney4 != attyModifiedData.OldAttorney4) { newAtty.Add(attyModifiedData.Attorney4Email); oldAtty.Add(attyModifiedData.OldAttorney4Email); }
                if (attyModifiedData.Attorney5 != attyModifiedData.OldAttorney5) { newAtty.Add(attyModifiedData.Attorney5Email); oldAtty.Add(attyModifiedData.OldAttorney5Email); }

                var newAttyEmails = String.Join(";", newAtty.Distinct());
                var oldAttyEmails = String.Join(";", oldAtty.Distinct());
                quickEmail.To = quickEmail.To.Replace("NewAtty", newAttyEmails);
                quickEmail.To = quickEmail.To.Replace("ModifiedAtty", oldAttyEmails);
                quickEmail.CopyTo = quickEmail.CopyTo.Replace("NewAtty", newAttyEmails);
                quickEmail.CopyTo = quickEmail.CopyTo.Replace("ModifiedAtty", oldAttyEmails);
            }
        }

        protected void BuildTrademarkAttyChangedRecipients(QETmkTrademarkAttyChangedView attyModifiedData, QuickEmailDetailViewModel quickEmail)
        {
            if (quickEmail.To.Contains("NewAtty") || quickEmail.To.Contains("ModifiedAtty") || quickEmail.CopyTo.Contains("NewAtty") || quickEmail.CopyTo.Contains("ModifiedAtty"))
            {
                var newAtty = new List<string>();
                var oldAtty = new List<string>();
                if (attyModifiedData.Attorney1 != attyModifiedData.OldAttorney1) { newAtty.Add(attyModifiedData.Attorney1Email); oldAtty.Add(attyModifiedData.OldAttorney1Email); }
                if (attyModifiedData.Attorney2 != attyModifiedData.OldAttorney2) { newAtty.Add(attyModifiedData.Attorney2Email); oldAtty.Add(attyModifiedData.OldAttorney2Email); }
                if (attyModifiedData.Attorney3 != attyModifiedData.OldAttorney3) { newAtty.Add(attyModifiedData.Attorney3Email); oldAtty.Add(attyModifiedData.OldAttorney3Email); }
                if (attyModifiedData.Attorney4 != attyModifiedData.OldAttorney4) { newAtty.Add(attyModifiedData.Attorney4Email); oldAtty.Add(attyModifiedData.OldAttorney4Email); }
                if (attyModifiedData.Attorney5 != attyModifiedData.OldAttorney5) { newAtty.Add(attyModifiedData.Attorney5Email); oldAtty.Add(attyModifiedData.OldAttorney5Email); }

                var newAttyEmails = String.Join(";", newAtty.Distinct());
                var oldAttyEmails = String.Join(";", oldAtty.Distinct());
                quickEmail.To = quickEmail.To.Replace("NewAtty", newAttyEmails);
                quickEmail.To = quickEmail.To.Replace("ModifiedAtty", oldAttyEmails);
                quickEmail.CopyTo = quickEmail.CopyTo.Replace("NewAtty", newAttyEmails);
                quickEmail.CopyTo = quickEmail.CopyTo.Replace("ModifiedAtty", oldAttyEmails);
            }
        }

        protected async Task<QuickEmailDetailViewModel> GetQuickEmailFromLog(int logId)
        {
            var qeLog = await _docsOutService.GetQELogByIdAsync(logId);
            if (qeLog == null)
                return null;

            var quickEmail = new QuickEmailDetailViewModel();
            quickEmail.Subject = qeLog.Subject;
            quickEmail.Body = qeLog.Body;
            quickEmail.To = qeLog.To;
            quickEmail.CopyTo = qeLog.Cc;
            quickEmail.FromAddress = qeLog.From;
            quickEmail.ReplyToAddress = qeLog.ReplyTo;
            quickEmail.Bcc = qeLog.Bcc;
            quickEmail.SystemType = qeLog.SystemType;
            quickEmail.TemplateName = qeLog.TemplateName;
            quickEmail.QESetupID = qeLog.QESetupId;

            var systemScreen = await _viewModelService.GetSystemScreen(qeLog.ScreenId);
            quickEmail.ScreenName = systemScreen.ScreenName;
            quickEmail.ScreenCode = systemScreen.ScreenCode;
            quickEmail.ScreenId = qeLog.ScreenId;
            quickEmail.RoleLink = qeLog.RoleLink;
            quickEmail.DisplayImages = true;
            quickEmail.ShowAttachments = qeLog.Attachments != "[]";
            quickEmail.DataSourceID = qeLog.DataSourceID;
            quickEmail.ImageParentId = qeLog.ImageParentId;
            quickEmail.LogId = qeLog.LogID;
            quickEmail.ParentKey = qeLog.DataKey;
            quickEmail.ParentId = qeLog.DataKeyValue;
            quickEmail.SharePointDocLibrary = qeLog.SharePointDocLibrary;
            quickEmail.SharePointDocLibraryFolder = qeLog.SharePointDocLibraryFolder;
            quickEmail.SharePointRecKey = qeLog.SharePointRecKey;

            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                quickEmail.DisplayImages = await _sharePointViewModelService.IsAuthenticatedToSharePoint(User);
            }
            return quickEmail;
        }

        protected async Task<QuickEmailDetailViewModel> GetDetails(int qeSetupId, string parentKey, int parentId, string parentTable, string systemType, string roleLink, string? docLibrary="", string? docLibraryFolder="", string? recKey="", bool includeImages = false)
        {
            var quickEmail = await _viewModelService.GetQuickEmailById(qeSetupId);

            if (quickEmail == null)
                return null;

            var culture = _locOptions.Value.SupportedUICultures.FirstOrDefault(c => c.DisplayName == quickEmail.Language);
            quickEmail.LanguageCulture = culture != null ? culture.Name : "en";

            quickEmail.SystemType = systemType;
            quickEmail.ParentKey = parentKey;
            quickEmail.ParentId = parentId;
            quickEmail.ParentTable = parentTable;
            quickEmail.ScreenName = quickEmail.ScreenName;
            quickEmail.RoleLink = roleLink;
            quickEmail.ParentScreenName = QuickEmailHelper.GetParentScreenName(systemType, quickEmail.ScreenName);
            quickEmail.IncludeImages = includeImages;
            quickEmail.DisplayImages = await IsDisplayImages(quickEmail);
            quickEmail.To = await GenerateEmailAddresses(quickEmail, "To");
            quickEmail.CopyTo = await GenerateEmailAddresses(quickEmail, "Copy to");
            quickEmail.FromAddress = GetFromAddress(quickEmail.FromUseSender, quickEmail.FromAddress);
            quickEmail.ReplyToAddress = GetReplyToAddress(quickEmail.ReplyToUseSender, quickEmail.ReplyToAddress);
            var parentData = await GetParentData(quickEmail.ParentScreenName, new ParentDataStrategyParam { Id = quickEmail.ParentId,SharePointDocLibrary=docLibrary,SharePointDocLibraryFolder=docLibraryFolder,SharePointRecKey=recKey });
            var customFieldData = await GetCustomFieldData(quickEmail.DataSourceID, quickEmail.ParentId);

            if (customFieldData != null && customFieldData.Count > 0)
            {
                quickEmail.Body = GenerateBody(quickEmail, parentData, customFieldData);
                quickEmail.Subject = GenerateSubject(quickEmail.Subject, parentData, quickEmail.LanguageCulture, customFieldData);
            }
            else
            {
                quickEmail.Body = GenerateBody(quickEmail, parentData);
                quickEmail.Subject = GenerateSubject(quickEmail.Subject, parentData, quickEmail.LanguageCulture);
            }

            quickEmail.Bcc = await GetCopyToSelfAddress();
            return quickEmail;
        }

        protected async Task<QuickEmailDetailViewModel> GetBasicDetails(string systemType, string screenCode, object data)
        {
            var quickEmail = await _viewModelService.GetDefaultOrFirstQuickEmail(systemType, screenCode);
            if (quickEmail == null)
                return null;

            var culture = _locOptions.Value.SupportedUICultures.FirstOrDefault(c => c.DisplayName == quickEmail.Language);
            quickEmail.LanguageCulture = culture != null ? culture.Name : "en";

            quickEmail.SystemType = systemType;
            quickEmail.ReplyToAddress = GetReplyToAddress(quickEmail.ReplyToUseSender, quickEmail.ReplyToAddress);
            quickEmail.Subject = GenerateSubject(quickEmail.Subject, data, quickEmail.LanguageCulture);
            quickEmail.Body = GenerateBody(quickEmail, data);
            quickEmail.Bcc = await GetCopyToSelfAddress();
            return quickEmail;
        }


        private async Task<string> GetCopyToSelfAddress()
        {
            var userPreferences = await _userSettingManager.GetUserSetting(User.GetUserIdentifier());
            if (userPreferences.QuickEmailCopyToSelf)
                return User.GetEmail();

            return string.Empty;
        }

        protected List<MailAddress> GetAddresses(string? addresses, List<string> doNotEmailList)
        {
            var newAddresses = new List<MailAddress>();

            if (addresses == null)
                return newAddresses;

            addresses = addresses.Replace(",", ";");
            foreach (var address in addresses.Split(new[] { ";" }, StringSplitOptions.RemoveEmptyEntries).Select(e => e.Trim()).Distinct())
            {
                if (!string.IsNullOrEmpty(address) && !doNotEmailList.Any(e => e.IsCaseInsensitiveEqual(address.Trim())))
                    newAddresses.Add(new MailAddress(address));
            }
            return newAddresses;
        }

        protected string GetStringAddresses(string? addresses, List<string> doNotEmailList)
        {
            var newAddresses = new List<string>();

            if (addresses == null)
                return String.Empty;

            addresses = addresses.Replace(",", ";");
            foreach (var address in addresses.Split(new[] { ";" }, StringSplitOptions.RemoveEmptyEntries))
            {
                if (!string.IsNullOrEmpty(address.Trim()) && !doNotEmailList.Any(e => e.IsCaseInsensitiveEqual(address.Trim())))
                    newAddresses.Add(address);
            }
            return String.Join(';', newAddresses);
        }

        protected void DeleteAttachedFiles()
        {
            var path = GetTemporaryFolder();
            DeleteFiles(path);

        }

        protected string GetTemporaryFolder(string fileName = "")
        {
            var user = User.GetUserName();
            var path = Path.Combine(Directory.GetCurrentDirectory(), @"UserFiles\Temporary Folder", user);

            var newFileName = fileName;
            if (newFileName.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0)
            {
                newFileName = GetValidFileName(fileName);
            }
            var fullPath = Path.Combine(path, newFileName);
            var file = new FileInfo(fullPath);

            try
            {
                if (!Directory.Exists(path))
                {
                    System.IO.Directory.CreateDirectory(path);
                }
                else if (file.Exists && System.IO.File.GetCreationTime(fullPath) < DateTime.Now.AddSeconds(-30))
                {
                    System.IO.File.Delete(fullPath);
                }
                else if (file.Exists && System.IO.File.GetCreationTime(fullPath) > DateTime.Now.AddSeconds(-30))
                {
                    if (Directory.Exists(path))
                    {
                        //unable to delete file, use different filename
                        newFileName = GetNextFileName(fullPath);
                        fullPath = Path.Combine(path, newFileName);
                    }
                }
            }
            catch (Exception e)
            {
                if (Directory.Exists(path))
                {
                    //unable to delete file, use different filename
                    newFileName = GetNextFileName(fullPath);
                    fullPath = Path.Combine(path, newFileName);
                }
            }

            return fullPath;
        }

        protected string GetNextFileName(string fullPath)
        {
            var count = 1;
            var fileNameOnly = Path.GetFileNameWithoutExtension(fullPath);
            var extension = Path.GetExtension(fullPath);
            var path = System.IO.Path.GetDirectoryName(fullPath);
            var newFullPath = fullPath;
            do
            {
                var tempFileName = fileNameOnly + " " + count.ToString();
                newFullPath = Path.Combine(path, tempFileName + extension);
                count++;

                try
                {
                    System.IO.File.Delete(newFullPath);
                }
                catch (Exception ex)
                {
                }

            } while (System.IO.File.Exists(newFullPath));

            return newFullPath;
        }

        protected void DeleteFiles(string path)
        {
            try
            {
                var dirInfo = new DirectoryInfo(path);
                if (Directory.Exists(path))
                {
                    foreach (FileInfo file in dirInfo.GetFiles())
                    {
                        file.Delete();
                    }
                    foreach (DirectoryInfo dir in dirInfo.GetDirectories())
                    {
                        dir.Delete(true);
                    }
                }
            }

            //just ignore, possible that file is still in use
            catch (Exception ex) { }

        }

        protected async Task<string> GetTemplateName(int id)
        {
            var quickEmail = await _viewModelService.GetQuickEmailById(id);
            return quickEmail == null ? string.Empty : quickEmail.TemplateName;
        }

        protected async Task<string> GetAttachments(QuickEmailDetailViewModel viewModel, QELog qeLog)
        {
            var attachments = await LogUploadedFiles(viewModel.Files, qeLog);
            var selectedImages = await LogSelectedImages(qeLog, viewModel);

            if (selectedImages.Count > 0)
                attachments.AddRange(selectedImages);

            return JsonConvert.SerializeObject(attachments);
        }

        protected async Task<string> GenerateNewFileName(string oldFileName)
        {
            oldFileName = Path.GetFileName(oldFileName);
            var userName = User.GetUserName();

            var docFile = new DocFile
            {
                FileExt = Path.GetExtension(oldFileName).Replace(".", ""),
                UserFileName = oldFileName,
                CreatedBy = userName,
                DateCreated = DateTime.Now,
                UpdatedBy = userName,
                LastUpdate = DateTime.Now
            };
            await _docService.AddDocFile(docFile);

            var fileId = docFile.FileId;
            var newFileName = fileId.ToString() + Path.GetExtension(oldFileName);
            return newFileName;
        }

        protected async Task<List<QuickEmailRecipientRoleViewModel>> GetRecipients(int qeSetupId, string roleLink, char systemType)
        {
            var doNotEmailList = await _userSettingManager.GetDoNotSendQuickEmailList(QuickEmailOptOutSetting.QuickEmail, systemType);
            var recipients = await _viewModelService.GetRecipients(qeSetupId).ToListAsync();

            var possibleRecipients = new List<QuickEmailRecipientRoleViewModel>();
            var customSources = new List<string> { "tblpuboptions", "custom", "usergroup" };
            //var mainRecipients = recipients.Where(r => r.QERoleSource.SourceSQL != "tblPubOptions" && r.QERoleSource.SourceSQL.ToLower() != "custom").ToList();
            var mainRecipients = recipients.Where(r => !customSources.Contains(r.QERoleSource.SourceSQL.ToLower())).ToList();
            foreach (var recipient in mainRecipients)
            {
                var recipientRoles = await _viewModelService.GetRecipientRole(roleLink, recipient.QERoleSource.SourceSQL);
                foreach (var recipientRole in recipientRoles)
                {
                    if (string.IsNullOrEmpty(recipientRole.EntityEmail) || !doNotEmailList.Any(e => e.IsCaseInsensitiveEqual(recipientRole.EntityEmail.Trim())))
                    {
                        var possibleRecipient = _mapper.Map<QuickEmailRecipientRoleViewModel>(recipientRole);
                        possibleRecipient.SendAs = recipient.SendAs;
                        possibleRecipient.IsDefault = recipient.IsDefault;
                        possibleRecipients.Add(possibleRecipient);
                    }
                }
            }
            var customRecipients = recipients.Where(r => r.QERoleSource.SourceSQL.ToLower() == "custom").ToList();
            foreach (var recipient in customRecipients)
            {
                var possibleRecipient = new QuickEmailRecipientRoleViewModel()
                {
                    EntityCode = _localizer["Custom"].ToString(),
                    EntityEmail = recipient.QERoleSource.RoleName,
                    EntityFullName = _localizer["Custom Email"].ToString(),
                    EntityTitle = _localizer["Custom"].ToString(),
                    IsDefault = recipient.IsDefault,
                    ParentID = 0,
                    ParentTable = "Z",
                    RoleClass = 0,
                    RoleType = "Z",
                    SendAs = recipient.SendAs,
                    TableLevel = 9
                };
                possibleRecipients.Add(possibleRecipient);
            }
            var userGroupRecipients = recipients.Where(r => r.QERoleSource.SourceSQL.ToLower() == "usergroup").ToList();
            foreach (var recipient in userGroupRecipients)
            {
                //Get user detail from group
                var users = await _userGroupManager.CPiUserGroups.Where(d => d.CPiGroup.Name.ToLower() == recipient.QERoleSource.RoleName.ToLower() && d.CPiGroup.IsEnabled)
                                        .Select(d => new QuickEmailRecipientRoleViewModel()
                                        {
                                            EntityCode = d.CPiGroup.Name,
                                            EntityEmail = d.CPiUser.Email,
                                            EntityFullName = d.CPiUser.FullName,
                                            EntityTitle = _localizer["User Group"].ToString(),
                                            IsDefault = recipient.IsDefault,
                                            ParentID = 0,
                                            ParentTable = "UG",
                                            RoleClass = 0,
                                            RoleType = "UG",
                                            SendAs = recipient.SendAs,
                                            TableLevel = 10
                                        }).ToListAsync();
                if (users.Count > 0)
                    possibleRecipients.AddRange(users);
            }

            return possibleRecipients;
        }

        protected string GetValidFileName(string fileName, string fillChar = "_")
        {
            const string pattern = @"[\\\/:\*\?""'<>|]";
            var regex = new System.Text.RegularExpressions.Regex(pattern);
            return regex.Replace(fileName, fillChar);
        }
        private async Task<string> GenerateEmailAddresses(QuickEmailDetailViewModel quickEmail, string sendAs)
        {
            var recipients = await _viewModelService.GetDefaultRecipients(quickEmail.QESetupID, sendAs);
            if (recipients == null)
                return string.Empty;

            var emails = string.Empty;
            var lastChar = string.Empty;
            const string separator = ";";
                        
            var customSources = new List<string> { "tblpuboptions", "custom", "usergroup" };
            //var mainRecipients = recipients.Where(r => r.QERoleSource.SourceSQL != "tblPubOptions" && r.QERoleSource.SourceSQL.ToLower() != "custom").ToList();
            var mainRecipients = recipients.Where(r => !customSources.Contains(r.QERoleSource.SourceSQL.ToLower())).ToList();
            foreach (var recipient in mainRecipients)
            {
                var email = await _viewModelService.GetRecipientEmail(quickEmail.RoleLink, recipient.QERoleSource);
                if (!string.IsNullOrEmpty(email))
                {
                    if (!string.IsNullOrEmpty(emails))
                        lastChar = emails.Substring(emails.Length - 1);

                    if (lastChar == separator)
                        emails = emails + " " + email + ";";
                    else
                        emails = emails + "; " + email + ";";
                }
            }
            var otherRecipients = recipients.Where(r => r.QERoleSource.SourceSQL == "tblPubOptions").FirstOrDefault();
            if (otherRecipients != null)
            {
                var email = (await _settings.GetSetting()).FirmContact;
                if (!string.IsNullOrEmpty(emails))
                    lastChar = emails.Substring(emails.Length - 1);

                if (lastChar == separator)
                    emails = emails + " " + email + ";";
                else
                    emails = emails + "; " + email + ";";
            }
            var customRecipients = recipients.Where(r => r.QERoleSource.SourceSQL.ToLower() == "custom").ToList();
            foreach (var recipient in customRecipients)
            {
                var email = recipient.QERoleSource.RoleName;
                if (!string.IsNullOrEmpty(email))
                {
                    if (!string.IsNullOrEmpty(emails))
                        lastChar = emails.Substring(emails.Length - 1);

                    if (lastChar == separator)
                        emails = emails + " " + email + ";";
                    else
                        emails = emails + "; " + email + ";";
                }
            }
            var userGroupRecipients = recipients.Where(r => r.QERoleSource.SourceSQL.ToLower() == "usergroup").ToList();
            foreach (var recipient in userGroupRecipients)
            {
                //Get user detail from group
                var userEmails = await _userGroupManager.CPiUserGroups.Where(d => d.CPiGroup.Name.ToLower() == recipient.QERoleSource.RoleName.ToLower() && d.CPiGroup.IsEnabled)
                                        .Select(d => d.CPiUser.Email).ToListAsync();
                foreach (var email in userEmails)
                {                    
                    if (!string.IsNullOrEmpty(email))
                    {
                        if (!string.IsNullOrEmpty(emails))
                            lastChar = emails.Substring(emails.Length - 1);

                        if (lastChar == separator)
                            emails = emails + " " + email + ";";
                        else
                            emails = emails + "; " + email + ";";
                    }
                }
            }

            if (string.IsNullOrEmpty(emails))
                return emails;
            else
                return emails.Substring(2);
        }

        private async Task<bool> IsDisplayImages(QuickEmailDetailViewModel viewModel)
        {
            if (viewModel.IncludeImages == false || viewModel.ParentId == 0 || viewModel.DataSourceID == 0)
                return false;

            var settings = await _settings.GetSetting();

            switch(settings.DocumentStorage)
            {
                case DocumentStorageOptions.SharePoint:
                    if (await _sharePointViewModelService.IsAuthenticatedToSharePoint(User))
                    {
                        var graphClient = _sharePointService.GetGraphClient();
                        var result = false;
                        if (settings.IsSharePointIntegrationByMetadataOn)
                        {
                            result = await graphClient.HasDriveItemByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, viewModel.SharePointDocLibrary, viewModel.SharePointDocLibraryFolder, viewModel.SharePointRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                        }
                        else {
                            var folders = SharePointViewModelService.GetDocumentFolders(viewModel.SharePointDocLibraryFolder, viewModel.SharePointRecKey);
                            result = await graphClient.HasDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, viewModel.SharePointDocLibrary, folders);
                        }
                        return result;
                    }
                    break;

                case DocumentStorageOptions.iManage:
                    using (var client = await _iManageClientFactory.GetClient(true))
                    {
                        return (client != null);
                    }

                default:
                    var dataSource = await _service.GetQeDataSourceByIdAsync(viewModel.DataSourceID);
                    if (dataSource != null)
                    {
                        var images = await _viewModelService.GetImages(dataSource.ImageTableName, viewModel.ParentId);
                        if (images.Count > 0)
                        {
                            return true;
                        }
                    }
                    break;
            }
            return false;
        }

        //private List<string> GetSharePointDocumentFolders(string docLibraryFolder, string recKey)
        //{
        //    recKey = recKey.Replace("/", "");
        //    var recKeys = recKey.Split("~").ToList();
        //    var folders = new List<string> { docLibraryFolder };
        //    folders.AddRange(recKeys);
        //    return folders;
        //}

        private async Task<List<AttachedFileDTO>> LogSelectedImages(QELog qeLog, QuickEmailDetailViewModel viewModel)
        {
            var json = viewModel.Images;
            var selectedImagesList = new List<AttachedFileDTO>();

            if (string.IsNullOrEmpty(json) || viewModel.AttachedImages == null)
                return selectedImagesList;

            var images = JsonConvert.DeserializeObject<List<AttachedFileDTO>>(json);
            if (images == null)
                return selectedImagesList;

            //get email attachments from local temp folder
            foreach (var attachment in viewModel.AttachedImages)
            {
                if (System.IO.File.Exists(attachment.Key))
                {
                    var image = images.FirstOrDefault(i => attachment.Value.Equals(i.ItemId ?? (i.FileId ?? ""), StringComparison.OrdinalIgnoreCase));
                    if (image != null)
                    {
                        var fileId = image.FileId;          // 123
                        if (string.IsNullOrEmpty(fileId))
                        {
                            fileId = image.FileName;
                        }

                        var imageTitle = image.FileTitle;   // koala
                        var imagePath = image.FileName;     // 123.jpg
                        var thumbNail = image.Thumbnail == "null" ? "" : image.Thumbnail;    // 123_thumb.jpg; note: JsonConvert.DeserializeObject returns the string "null" instead of the null value

                        var newFileName = "QELog_" + imagePath;
                        var newThumbNail = "";

                        var sourceStream = new MemoryStream();
                        using (var fileStream = System.IO.File.Open(attachment.Key, FileMode.Open))
                        {
                            fileStream.CopyTo(sourceStream);
                        }

                        await _viewModelService.LogEmailImageAttachmentFromStream(qeLog, sourceStream, newFileName, newThumbNail);

                        var attachedFile = new AttachedFileDTO
                        {
                            //FileId = Path.GetFileName(imagePath),
                            FileId = fileId,
                            FileName = newFileName,
                            Thumbnail = thumbNail,
                            FileTitle = imageTitle,
                            ItemId = image.ItemId,
                            SharePointDocLibrary = image.SharePointDocLibrary
                        };

                        selectedImagesList.Add(attachedFile);
                    }
                }
            }

            return selectedImagesList;
        }

        private async Task<List<AttachedFileDTO>> LogUploadedFiles(IEnumerable<IFormFile> files, QELog qeLog)
        {
            var uploadedFiles = new List<AttachedFileDTO>();
            var settings = await _settings.GetSetting();

            if (files == null)
                return uploadedFiles;

            foreach (var file in files)
            {
                var fileName = file.FileName.Trim();

                var newFileName = "";
                var thumbNail = "";

                switch (settings.DocumentStorage)
                {
                    case DocumentStorageOptions.SharePoint:
                        newFileName = fileName;
                        break;

                    case DocumentStorageOptions.iManage:
                        newFileName = fileName;
                        break;

                    default:
                        fileName = fileName.ToLower();
                        newFileName = await GenerateNewFileName(fileName);

                        // create a new copy of thumbnail file if not the default
                        if (ImageHelper.IsImageFile(fileName))
                        {
                            thumbNail = ImageHelper.ComposeThumbnailFileName(newFileName);
                        }
                        break;
                }

                await _viewModelService.LogEmailUploadedAttachment(qeLog, file, newFileName, thumbNail);

                if (string.IsNullOrEmpty(thumbNail))
                {
                    var ext = Path.GetExtension(fileName);
                    if (!string.IsNullOrEmpty(ext))
                        thumbNail = ImageHelper.GetDocumentIcon(ext.Substring(1));
                }

                var attachedFile = new AttachedFileDTO
                {
                    FileId = Path.GetFileName(newFileName),
                    FileName = newFileName,
                    Thumbnail = thumbNail,
                    FileTitle = "Uploaded file",
                    ItemId=qeLog.ItemId,
                    //SharePointDocLibrary=qeLog.SharePointDocLibrary
                    SharePointDocLibrary = SharePointDocLibrary.QELog
                };
                uploadedFiles.Add(attachedFile);
            }
            return uploadedFiles;
        }

        private async Task<object> GetParentData(ScreenName screenName, ParentDataStrategyParam param)
        {
            var context = new ParentDataContext(_viewModelService, screenName, User);
            var data = await context.GetData(screenName, param);
            return data;
        }

        private async Task<List<QEFieldListDTO>> GetCustomFieldData(int dataSourceID, int parentId)
        {
            return await _viewModelService.GetCustomFieldData(dataSourceID, parentId);
        }

        private async Task AttachImages(QuickEmailDetailViewModel viewModel) 
        {
            var systemType = viewModel.SystemType ?? "";
            var json = viewModel.Images;

            if (string.IsNullOrEmpty(json))
                return;

            var images = JsonConvert.DeserializeObject<List<AttachedFileDTO>>(json);

            if (images == null)
                return;

            var settings = await _settings.GetSetting();
            var systemName = QuickEmailHelper.GetSystem(systemType);

            Microsoft.Graph.GraphServiceClient? graphClient = settings.DocumentStorage == DocumentStorageOptions.SharePoint ? _sharePointService.GetGraphClientByClientCredentials() : null;
            iManageClient? iManageClient = settings.DocumentStorage == DocumentStorageOptions.iManage ? await _iManageClientFactory.GetClient(true) : null;

            viewModel.AttachedImages = new Dictionary<string, string>();
            foreach (var image in images)
            {
                var destFile = GetAttachedImageFileName(image);
                Stream? sourceStream = new MemoryStream();

                switch (settings.DocumentStorage)
                {
                    case DocumentStorageOptions.SharePoint:
                        if (graphClient != null && !string.IsNullOrEmpty(image.ItemId))
                            sourceStream = await graphClient.DownloadSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, image.SharePointDocLibrary, image.ItemId);
                        break;

                    case DocumentStorageOptions.iManage:
                        if (iManageClient != null && !string.IsNullOrEmpty(image.ItemId))
                            sourceStream = await iManageClient.GetDocumentAsStream(image.ItemId);
                        break;

                    default:
                        sourceStream = await _viewModelService.ImageToStream(systemName, image.FileName ?? "");
                        break;
                }


                if (sourceStream != null)
                {
                    sourceStream.Position = 0;
                    using (var fileStream = System.IO.File.Create(destFile))
                    {
                        sourceStream.CopyTo(fileStream);
                    }
                }

                // Save attachement filename (destFile) for logging
                // key=AttachmentPath,value=FileId|ItemId
                viewModel.AttachedImages.Add(destFile, image.ItemId ?? (image.FileId ?? ""));

                // Add the file attachment to this email message.
                _emailSender.Attachments.Add(destFile);
            }
        }

        private string GetAttachedImageFileName(AttachedFileDTO image)
        {
            var imageTitle = image.FileTitle;   // koala
            var imagePath = image.FileName;     // 123.jpg
            var extension = Path.GetExtension(imagePath);

            var destFile = "";
            if ((imageTitle ?? "").IndexOfAny(Path.GetInvalidFileNameChars()) < 0)
            {
                //Duplicate extension when using SharePoint because title is same as file name;
                var titleHasExt = !string.IsNullOrEmpty(Path.GetExtension(imageTitle));
                if (titleHasExt)
                    destFile = GetTemporaryFolder(imageTitle);
                else
                    destFile = GetTemporaryFolder(imageTitle + extension);
            }
            else
            {
                destFile = GetTemporaryFolder((imagePath ?? "").Split('.')[0] + extension);
            }

            return destFile;
        }

        private async Task AttachFiles(IEnumerable<IFormFile>? files)
        {
            if (files == null)
                return;

            foreach (var file in files)
            {
                var fileContent = ContentDispositionHeaderValue.Parse(file.ContentDisposition);
                var fileName = GetValidFileName(fileContent.FileName.ToString());
                var fullPath = GetTemporaryFolder(fileName);

                // Save uploaded file to User's temporary folder directory
                await ImageHelper.SaveFile(file, fullPath);

                // Add the file attachment to this email message.
                _emailSender.Attachments.Add(fullPath);
                //AttachFile(fullPath);
            }
        }

        private async Task AttachPreviousAttachments(QuickEmailDetailViewModel viewModel)
        {
            var systemType = viewModel.SystemType;
            var json = viewModel.Attachments;

            if (string.IsNullOrEmpty(json))
                return;

            var images = JsonConvert.DeserializeObject<List<AttachedFileDTO>>(json);
            var systemName = QuickEmailHelper.GetSystem(systemType);

            foreach (var image in images)
            {
                var imageTitle = image.FileTitle;   // koala
                var imagePath = image.FileName;     // 123.jpg
                var extension = Path.GetExtension(imagePath);

                var destFile = GetTemporaryFolder(imagePath.Split('.')[0] + extension);
                await _viewModelService.CopyAttachmentToTemporaryFolder(systemName, imagePath, destFile,image.ItemId, image.SharePointDocLibrary);

                // Add the file attachment to this email message.
                _emailSender.Attachments.Add(destFile);
            }
        }

        private string GetFromAddress(bool useSenderAddress, string? fromAddress)
        {
            try
            {
                var senderAddress = new MailAddress(User.GetEmail(), User.GetFullName());
                if (useSenderAddress)
                {
                    return senderAddress.ToString();
                }
                else
                {
                    if (!string.IsNullOrEmpty(fromAddress))
                        // return user specified from address
                        return fromAddress;
                    else
                        // user didn't specify from address, so return sender email address 
                        return senderAddress.ToString();
                }
            }
            catch (Exception)
            {

                return String.Empty;
            }

        }

        private string GetReplyToAddress(bool useSenderAddress, string replyToAddress)
        {
            if (useSenderAddress)
            {
                return User.Identity.Name;
            }
            else
            {
                if (!string.IsNullOrEmpty(replyToAddress))
                    // return user specified reply-to address
                    return replyToAddress;
                else
                    // user didn't specify reply-to address, so return sender email address 
                    return User.Identity.Name;
            }
        }

        private string GenerateSubject(string subject, object data, string languageCulture)
        {
            if (string.IsNullOrEmpty(subject) || data == null)
                return subject;

            return ReplaceMergeFields(subject, data, languageCulture);
        }

        private string GenerateSubject(string subject, object data, string languageCulture, List<QEFieldListDTO> customFieldData)
        {
            if (string.IsNullOrEmpty(subject) || data == null)
                return subject;
            
            var result = ReplaceMergeFields(subject, data, languageCulture);

            result = ReplaceMerageFieldsWithCustomFields(result, customFieldData, languageCulture);

            return result;
        }

        private string GenerateBody(QuickEmailDetailViewModel quickEmail, object data)
        {
            var body = BuildBody(quickEmail);

            if (string.IsNullOrEmpty(quickEmail.Detail) || data == null)
                return body;

            return ReplaceMergeFields(body, data, quickEmail.LanguageCulture);
        }

        private string GenerateBody(QuickEmailDetailViewModel quickEmail, object data, List<QEFieldListDTO> customFieldData)
        {
            var body = BuildBody(quickEmail);

            if (string.IsNullOrEmpty(quickEmail.Detail) || data == null)
                return body;

            var result = ReplaceMergeFields(body, data, quickEmail.LanguageCulture);
            result = ReplaceMerageFieldsWithCustomFields(result, customFieldData, quickEmail.LanguageCulture);

            return result;
        }

        private string ReplaceMergeFields(string text, object data, string languageCulture)
        {
            Type type = data.GetType();
            PropertyInfo[] properties = type.GetProperties();
            foreach (PropertyInfo property in properties)
            {
                var oldValue = "{{" + property.Name + "}}";
                if (text.Contains(oldValue))
                {
                    var newValue = "";
                    if (property.GetValue(data) != null)
                    {
                        var isDate = property.PropertyType == typeof(DateTime?) || property.PropertyType == typeof(DateTime);
                        if (!isDate)
                        {
                            var isDouble = property.PropertyType == typeof(double);
                            if (isDouble)
                                newValue = ((double)property.GetValue(data)).FormatToDisplay(languageCulture);
                            else
                            {
                                var isDecimal = property.PropertyType == typeof(decimal);
                                if (isDecimal)
                                    newValue = ((decimal)property.GetValue(data)).FormatToDisplay(languageCulture);
                                else
                                {
                                    newValue = property.GetValue(data).ToString();
                                    if (newValue.StartsWith("<table") && !languageCulture.StartsWith("en"))
                                    {
                                        newValue = LocalizeChildTable(newValue, languageCulture);
                                    }
                                }

                            }
                        }
                        else
                            newValue = ((DateTime?)property.GetValue(data)).FormatToDisplay(languageCulture);
                    }

                    text = text.Replace(oldValue, newValue);
                }
            }

            //Domain Url
            var domainUrl = "{{DomainURL}}";
            if (text.Contains(domainUrl))
            {
                text = text.Replace(domainUrl, Request.Scheme + "://" + Request.Host + Request.PathBase);
            }

            return text;
        }

        private string ReplaceMerageFieldsWithCustomFields(string text, List<QEFieldListDTO> customFieldData, string languageCulture)
        {
            foreach(QEFieldListDTO data in customFieldData)
            {
                var oldValue = "{{" + data.ColumnName + "}}";
                if (text.Contains(oldValue))
                {
                    var newValue = "";
                    if (data.DataType != null)
                    {
                        //var isDate = data.DataType.ToLower().Contains("date");//property.PropertyType == typeof(DateTime?) || property.PropertyType == typeof(DateTime);
                        //TO DO other data type
                        //if (!isDate)
                        //{
                        //    var isDouble = property.PropertyType == typeof(double);
                        //    if (isDouble)
                        //        newValue = ((double)property.GetValue(data)).FormatToDisplay(languageCulture);
                        //    else
                        //    {
                        //        var isDecimal = property.PropertyType == typeof(decimal);
                        //        if (isDecimal)
                        //            newValue = ((decimal)property.GetValue(data)).FormatToDisplay(languageCulture);
                        //        else
                        //        {
                        //            newValue = property.GetValue(data).ToString();
                        //            if (newValue.StartsWith("<table") && !languageCulture.StartsWith("en"))
                        //            {
                        //                newValue = LocalizeChildTable(newValue, languageCulture);
                        //            }
                        //        }

                        //    }
                        //}
                        //else
                        newValue = DateTime.Parse(data.DataValue).ToString("dd-MMM-yyyy", CultureInfo.CreateSpecificCulture(languageCulture));
                    }

                    text = text.Replace(oldValue, newValue);
                }
            }
            return text;
        }

        private string BuildBody(QuickEmailDetailViewModel viewModel)
        {
            var body = string.Empty; //viewModel.Header + "<br/>" + viewModel.Detail + "<br/>" + viewModel.Footer;

            if (viewModel.Header != "")
                body = viewModel.Header + "<br/>";

            if (viewModel.Detail != "")
                body = body + viewModel.Detail + "<br/>";

            if (viewModel.Footer != "")
                body = body + viewModel.Footer;

            return body.Replace("&lt;", "<").Replace("&gt;", ">").Replace("&amp;", "&");
        }



        private string LocalizeChildTable(string data, string languageCulture)
        {
            string body = Regex.Match(data, "<tbody>(.*?)</tbody>").Groups[1].ToString();
            if (!string.IsNullOrEmpty(body))
            {
                var cells = Regex.Matches(body, "<td data-type.*?>(.*?)</td>");
                for (var i = 0; i < cells.Count; i++)
                {
                    var origValue = cells[i].Groups[1].ToString();
                    if (!string.IsNullOrEmpty(origValue))
                    {
                        string newValue;
                        if (cells[i].Groups[0].ToString().Contains("qe-date"))
                        {
                            var date = (DateTime?)Convert.ToDateTime(origValue);
                            newValue = date.FormatToDisplay(languageCulture);
                        }
                        else
                        {
                            var number = (Double)Convert.ToDouble(origValue);
                            newValue = number.FormatToDisplay(languageCulture);
                        }
                        var td = cells[i].Groups[0].ToString().Replace(origValue, newValue);
                        data = data.Replace(cells[i].Groups[0].ToString(), td);
                    }
                }
            }

            //below must follow after above, date and number data conversion must be done first
            //using the default db server format
            var currentCulture = CultureInfo.CurrentCulture;
            CultureInfo.CurrentCulture = new CultureInfo(languageCulture);
            CultureInfo.CurrentUICulture = new CultureInfo(languageCulture);

            string head = Regex.Match(data, "<thead>(.*?)</thead>").Groups[1].ToString();
            if (!string.IsNullOrEmpty(head))
            {
                var cells = Regex.Matches(head, "<td.*?>(.*?)</td>");
                for (var i = 0; i < cells.Count; i++)
                {
                    var label = cells[i].Groups[1].ToString();
                    var localizedLabel = _localizer[label].ToString();
                    var td = cells[i].Groups[0].ToString().Replace(label, localizedLabel);
                    data = data.Replace(cells[i].Groups[0].ToString(), td);
                }
            }

            CultureInfo.CurrentCulture = currentCulture;
            CultureInfo.CurrentUICulture = currentCulture;
            return data;
        }

       
    }


    public interface IParentDataStrategy
    {
        Task<object> GetData(ParentDataStrategyParam param);
    }

    public class ParentDataStrategyParam
    {
        public int Id { get; set; }
        public int ParentId { get; set; }
        public string? StringId { get; set; }
        public int ImageParentId { get; set; }
        public string? SharePointDocLibrary { get; set; }
        public string? SharePointDocLibraryFolder { get; set; }
        public string? SharePointRecKey { get; set; }
    }

    public class PatInventionStrategy : IParentDataStrategy
    {
        protected PatInventionStrategy()
        {
        }
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatInventionStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatInvention(param);
        }
    }

    public class PatInventionAttyChangedStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatInventionAttyChangedStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatInventionAttyChanged(param.Id);
        }
    }

    public class PatCountryApplicationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatCountryApplicationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatCountryApplication(param);
        }
    }

    public class PatCountryAppDeletedStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatCountryAppDeletedStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatCountryAppDeleted(param.Id);
        }
    }

    public class PatInventorAppAwardStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatInventorAppAwardStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatInventorAppAward(param.Id);
        }
    }

    public class PatInventorDMSAwardStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatInventorDMSAwardStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatInventorDMSAward(param.Id);
        }
    }

    public class PatIRLumpSumAwardStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatIRLumpSumAwardStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatIRLumpSumAward(param.Id);
        }
    }

    public class PatIRYearlyAwardStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatIRYearlyAwardStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatIRYearlyAward(param.Id);
        }
    }

    public class PatIRDistributionAwardStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatIRDistributionAwardStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatIRDistributionAward(param.Id);
        }
    }

    public class PatIRFRRemunerationAwardStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatIRFRRemunerationAwardStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatIRFRRemunerationAward(param.Id);
        }
    }

    public class PatCostTrackingStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatCostTrackingStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatCostTracking(param.Id);
        }
    }

    public class PatCostTrackingInvStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatCostTrackingInvStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatCostTrackingInv(param.Id);
        }
    }

    public class PatActionDueStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatActionDue(param.Id);
        }
    }

    public class PatActionDueInvStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueInvStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatActionDueInv(param.Id);
        }
    }

    public class PatActionDueDeletedStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueDeletedStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatActionDueDeleted(param.Id);
        }
    }

    public class PatActionDueInvDeletedStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueInvDeletedStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatActionDueInvDeleted(param.Id);
        }
    }

    public class PatActionDueDateStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueDateStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatActionDueDate(param.Id);
        }
    }

    public class PatActionDueDateInvStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueDateInvStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatActionDueDateInv(param.Id);
        }
    }

    public class PatActionDueDateDedocketStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueDateDedocketStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatActionDueDateDedocket(param.Id);
        }
    }

    public class PatActionDueDateInvDedocketStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueDateInvDedocketStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatActionDueDateInvDedocket(param.Id);
        }
    }

    public class PatActionDueDateDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueDateDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QEPatActionDueDateDelegation(param.Id);
        }
    }

    public class PatActionDueDateInvDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueDateInvDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QEPatActionDueDateInvDelegation(param.Id);
        }
    }

    public class PatActionDueDateDeletedDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueDateDeletedDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QEPatActionDueDateDeletedDelegation(param.Id);
        }
    }

    public class PatActionDueDateInvDeletedDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueDateInvDeletedDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QEPatActionDueDateInvDeletedDelegation(param.Id);
        }
    }

    public class PatActionDueDateReassignedDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueDateReassignedDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QEPatActionDueDateReassignedDelegation(param.Id);
        }
    }

    public class PatActionDueDateInvReassignedDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionDueDateInvReassignedDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QEPatActionDueDateInvReassignedDelegation(param.Id);
        }
    }

    public class TmkTrademarkStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkTrademarkStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkTrademark(param);
        }
    }

    public class TmkCostTrackingStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkCostTrackingStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkCostTracking(param.Id);
        }
    }

    public class TmkActionDueStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkActionDueStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkActionDue(param.Id);
        }
    }

    public class TmkTrademarkDeletedStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkTrademarkDeletedStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkTrademarkDeleted(param.Id);
        }
    }

    public class TmkActionDueDeletedStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkActionDueDeletedStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkActionDueDeleted(param.Id);
        }
    }

    public class TmkActionDueDateStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkActionDueDateStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkActionDueDate(param.Id);
        }
    }

    public class TmkActionDueDateDedocketStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkActionDueDateDedocketStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkActionDueDateDedocket(param.Id);
        }
    }

    public class TmkTrademarkAttyChangedStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkTrademarkAttyChangedStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkTrademarkAttyChanged(param.Id);
        }
    }

    public class TmkConflictStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkConflictStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkConflict(param.Id);
        }
    }

    public class TmkActionDueDateDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkActionDueDateDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QETmkActionDueDateDelegation(param.Id);
        }
    }

    public class TmkActionDueDateReassignedDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkActionDueDateReassignedDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QETmkActionDueDateReassignedDelegation(param.Id);
        }
    }

    public class TmkActionDueDateDeletedDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkActionDueDateDeletedDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QETmkActionDueDateDeletedDelegation(param.Id);
        }
    }

    public class GmMatterStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmMatterStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetGmMatter(param);
        }
    }

    public class GmMatterDeletedStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmMatterDeletedStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetGmMatterDeleted(param.Id);
        }
    }

    public class GmCostTrackingStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmCostTrackingStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetGmCostTracking(param.Id);
        }
    }

    public class GmActionDueStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmActionDueStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetGmActionDue(param.Id);
        }
    }

    public class GmActionDueDeletedStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmActionDueDeletedStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetGmActionDueDeleted(param.Id);
        }
    }

    public class GmActionDueDateStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmActionDueDateStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetGmActionDueDate(param.Id);
        }
    }

    public class GmActionDueDateDedocketStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmActionDueDateDedocketStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetGmActionDueDateDedocket(param.Id);
        }
    }

    public class GmActionDueDateDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmActionDueDateDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QEGmActionDueDateDelegation(param.Id);
        }
    }

    public class GmActionDueDateDeletedDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmActionDueDateDeletedDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QEGmActionDueDateDeletedDelegation(param.Id);
        }
    }

    public class GmActionDueDateReassignedDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmActionDueDateReassignedDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QEGmActionDueDateReassignedDelegation(param.Id);
        }
    }

    public class DmsDisclosureStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public DmsDisclosureStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetDmsDisclosure(param.Id);
        }
    }

    public class DmsDisclosureReviewStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public DmsDisclosureReviewStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetDmsDisclosureReview(param.Id);
        }
    }


    public class DmsReviewStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public DmsReviewStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetDmsDisclosure(param.Id);
        }
    }

    public class DmsActionDueStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public DmsActionDueStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetDmsActionDue(param.Id);
        }
    }

    public class DmsActionDueDateStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public DmsActionDueDateStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetDmsActionDueDate(param.Id);
        }
    }

    public class DmsActionDueDateDelegationStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public DmsActionDueDateDelegationStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.QEDmsActionDueDateDelegation(param.Id);
        }
    }

    public class AmsMainStrategy : IParentDataStrategy
    {
        protected AmsMainStrategy()
        {
        }
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        protected readonly MapperConfiguration _config;
        public AmsMainStrategy(IOuickEmailViewModelService quickEmailViewModelService,
            MapperConfiguration config)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
            _config = config;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetAmsMain(param.Id, _config);
        }
    }

    public class AmsDueStrategy : IParentDataStrategy
    {
        protected AmsDueStrategy()
        {
        }
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        protected readonly MapperConfiguration _config;
        public AmsDueStrategy(IOuickEmailViewModelService quickEmailViewModelService,
            MapperConfiguration config)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
            _config = config;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetAmsDue(param.Id, _config);
        }
    }

    public class TmcClearanceStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmcClearanceStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmcClearance(param.Id);
        }
    }

    public class PatClearanceStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatClearanceStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatClearance(param.Id);
        }
    }

    public class PatSearchStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatSearchStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatSearchNotifyLog(param.Id);
        }
    }

    public class PatCountryAppImageStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatCountryAppImageStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatCountryApplicationImage(param);
        }
    }

    public class TmkTrademarkImageStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkTrademarkImageStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkImage(param);
        }
    }

    public class GmMatterImageStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmMatterImageStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetGmImage(param);
        }
    }

    public class PatActionImageStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionImageStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatActionImage(param);
        }
    }

    public class PatActionInvImageStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatActionInvImageStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatActionInvImage(param);
        }
    }

    public class TmkActionImageStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkActionImageStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkActionImage(param);
        }
    }

    public class GmActionImageStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmActionImageStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetGmActionImage(param);
        }
    }

    public class PatCountryAppDocResponsibleStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatCountryAppDocResponsibleStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatCountryApplicationDocResponsible(param);
        }
    }

    public class PatCountryAppDocResponsibleReassignedStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public PatCountryAppDocResponsibleReassignedStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetPatCountryApplicationDocResponsibleReassigned(param);
        }
    }

    public class TmkTrademarkDocResponsibleStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkTrademarkDocResponsibleStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkTrademarkDocResponsible(param);
        }
    }

    public class TmkTrademarkDocResponsibleReassignedStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public TmkTrademarkDocResponsibleReassignedStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetTmkTrademarkDocResponsibleReassigned(param);
        }
    }

    public class GmMatterDocResponsibleStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmMatterDocResponsibleStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetGmMatterDocResponsible(param);
        }
    }

    public class GmMatterDocResponsibleReassignedStrategy : IParentDataStrategy
    {
        protected readonly IOuickEmailViewModelService _quickEmailViewModelService;
        public GmMatterDocResponsibleReassignedStrategy(IOuickEmailViewModelService quickEmailViewModelService)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
        }

        public async Task<object> GetData(ParentDataStrategyParam param)
        {
            return await _quickEmailViewModelService.GetGmMatterDocResponsibleReassigned(param);
        }
    }

    public class ParentDataContext
    {
        private readonly Dictionary<ScreenName, IParentDataStrategy> _strategies = new Dictionary<ScreenName, IParentDataStrategy>();
        private readonly IOuickEmailViewModelService _quickEmailViewModelService;
        private readonly ClaimsPrincipal _user;

        public ParentDataContext(IOuickEmailViewModelService quickEmailViewModelService, ScreenName screenName, ClaimsPrincipal user)
        {
            _quickEmailViewModelService = quickEmailViewModelService;
            _user = user;

            // add only the class that you need, for efficiency
            if (screenName == ScreenName.PatInvention && !_strategies.ContainsKey(ScreenName.PatInvention))
                _strategies.Add(ScreenName.PatInvention, new PatInventionStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatInventionAttyChanged && !_strategies.ContainsKey(ScreenName.PatInventionAttyChanged))
                _strategies.Add(ScreenName.PatInventionAttyChanged, new PatInventionAttyChangedStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatCountryApplication && !_strategies.ContainsKey(ScreenName.PatCountryApplication))
                _strategies.Add(ScreenName.PatCountryApplication, new PatCountryApplicationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatCountryAppDeleted && !_strategies.ContainsKey(ScreenName.PatCountryAppDeleted))
                _strategies.Add(ScreenName.PatCountryAppDeleted, new PatCountryAppDeletedStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatCostTracking && !_strategies.ContainsKey(ScreenName.PatCostTracking))
                _strategies.Add(ScreenName.PatCostTracking, new PatCostTrackingStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatCostTrackingInv && !_strategies.ContainsKey(ScreenName.PatCostTrackingInv))
                _strategies.Add(ScreenName.PatCostTrackingInv, new PatCostTrackingInvStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionDue && !_strategies.ContainsKey(ScreenName.PatActionDue))
                _strategies.Add(ScreenName.PatActionDue, new PatActionDueStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionDueInv && !_strategies.ContainsKey(ScreenName.PatActionDueInv))
                _strategies.Add(ScreenName.PatActionDueInv, new PatActionDueInvStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionDueDeleted && !_strategies.ContainsKey(ScreenName.PatActionDueDeleted))
                _strategies.Add(ScreenName.PatActionDueDeleted, new PatActionDueDeletedStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionDueInvDeleted && !_strategies.ContainsKey(ScreenName.PatActionDueInvDeleted))
                _strategies.Add(ScreenName.PatActionDueInvDeleted, new PatActionDueInvDeletedStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionDueDate && !_strategies.ContainsKey(ScreenName.PatActionDueDate))
                _strategies.Add(ScreenName.PatActionDueDate, new PatActionDueDateStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionDueDateInv && !_strategies.ContainsKey(ScreenName.PatActionDueDateInv))
                _strategies.Add(ScreenName.PatActionDueDateInv, new PatActionDueDateInvStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionDueDateDedocket && !_strategies.ContainsKey(ScreenName.PatActionDueDateDedocket))
                _strategies.Add(ScreenName.PatActionDueDateDedocket, new PatActionDueDateDedocketStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionDueDateInvDedocket && !_strategies.ContainsKey(ScreenName.PatActionDueDateInvDedocket))
                _strategies.Add(ScreenName.PatActionDueDateInvDedocket, new PatActionDueDateInvDedocketStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionDelegation && !_strategies.ContainsKey(ScreenName.PatActionDelegation))
                _strategies.Add(ScreenName.PatActionDelegation, new PatActionDueDateDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionInvDelegation && !_strategies.ContainsKey(ScreenName.PatActionInvDelegation))
                _strategies.Add(ScreenName.PatActionInvDelegation, new PatActionDueDateInvDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionDeletedDelegation && !_strategies.ContainsKey(ScreenName.PatActionDeletedDelegation))
                _strategies.Add(ScreenName.PatActionDeletedDelegation, new PatActionDueDateDeletedDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionInvDeletedDelegation && !_strategies.ContainsKey(ScreenName.PatActionInvDeletedDelegation))
                _strategies.Add(ScreenName.PatActionInvDeletedDelegation, new PatActionDueDateInvDeletedDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionReassignedDelegation && !_strategies.ContainsKey(ScreenName.PatActionReassignedDelegation))
                _strategies.Add(ScreenName.PatActionReassignedDelegation, new PatActionDueDateReassignedDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatActionInvReassignedDelegation && !_strategies.ContainsKey(ScreenName.PatActionInvReassignedDelegation))
                _strategies.Add(ScreenName.PatActionInvReassignedDelegation, new PatActionDueDateInvReassignedDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatInventorAppAward && !_strategies.ContainsKey(ScreenName.PatInventorAppAward))
                _strategies.Add(ScreenName.PatInventorAppAward, new PatInventorAppAwardStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatInventorDMSAward && !_strategies.ContainsKey(ScreenName.PatInventorDMSAward))
                _strategies.Add(ScreenName.PatInventorDMSAward, new PatInventorDMSAwardStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatRemunerationLumpSumAward && !_strategies.ContainsKey(ScreenName.PatRemunerationLumpSumAward))
                _strategies.Add(ScreenName.PatRemunerationLumpSumAward, new PatIRLumpSumAwardStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatRemunerationYearlyAward && !_strategies.ContainsKey(ScreenName.PatRemunerationYearlyAward))
                _strategies.Add(ScreenName.PatRemunerationYearlyAward, new PatIRYearlyAwardStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatRemunerationDistributionAward && !_strategies.ContainsKey(ScreenName.PatRemunerationDistributionAward))
                _strategies.Add(ScreenName.PatRemunerationDistributionAward, new PatIRDistributionAwardStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatIRFRRemuneration && !_strategies.ContainsKey(ScreenName.PatIRFRRemuneration))
                _strategies.Add(ScreenName.PatIRFRRemuneration, new PatIRFRRemunerationAwardStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkTrademark && !_strategies.ContainsKey(ScreenName.TmkTrademark))
                _strategies.Add(ScreenName.TmkTrademark, new TmkTrademarkStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkCostTracking && !_strategies.ContainsKey(ScreenName.TmkCostTracking))
                _strategies.Add(ScreenName.TmkCostTracking, new TmkCostTrackingStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkActionDue && !_strategies.ContainsKey(ScreenName.TmkActionDue))
                _strategies.Add(ScreenName.TmkActionDue, new TmkActionDueStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkActionDueDeleted && !_strategies.ContainsKey(ScreenName.TmkActionDueDeleted))
                _strategies.Add(ScreenName.TmkActionDueDeleted, new TmkActionDueDeletedStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkTrademarkDeleted && !_strategies.ContainsKey(ScreenName.TmkTrademarkDeleted))
                _strategies.Add(ScreenName.TmkTrademarkDeleted, new TmkTrademarkDeletedStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkActionDueDate && !_strategies.ContainsKey(ScreenName.TmkActionDueDate))
                _strategies.Add(ScreenName.TmkActionDueDate, new TmkActionDueDateStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkActionDueDateDedocket && !_strategies.ContainsKey(ScreenName.TmkActionDueDateDedocket))
                _strategies.Add(ScreenName.TmkActionDueDateDedocket, new TmkActionDueDateDedocketStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkConflict && !_strategies.ContainsKey(ScreenName.TmkConflict))
                _strategies.Add(ScreenName.TmkConflict, new TmkConflictStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkImages && !_strategies.ContainsKey(ScreenName.TmkImages))
                _strategies.Add(ScreenName.TmkImages, new TmkTrademarkImageStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkImagesAct && !_strategies.ContainsKey(ScreenName.TmkImagesAct))
                _strategies.Add(ScreenName.TmkImagesAct, new TmkActionImageStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkTrademarktAttyChanged && !_strategies.ContainsKey(ScreenName.TmkTrademarktAttyChanged))
                _strategies.Add(ScreenName.TmkTrademarktAttyChanged, new TmkTrademarkAttyChangedStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkActionDelegation && !_strategies.ContainsKey(ScreenName.TmkActionDelegation))
                _strategies.Add(ScreenName.TmkActionDelegation, new TmkActionDueDateDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkActionReassignedDelegation && !_strategies.ContainsKey(ScreenName.TmkActionReassignedDelegation))
                _strategies.Add(ScreenName.TmkActionReassignedDelegation, new TmkActionDueDateReassignedDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkActionDeletedDelegation && !_strategies.ContainsKey(ScreenName.TmkActionDeletedDelegation))
                _strategies.Add(ScreenName.TmkActionDeletedDelegation, new TmkActionDueDateDeletedDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GmMatter && !_strategies.ContainsKey(ScreenName.GmMatter))
                _strategies.Add(ScreenName.GmMatter, new GmMatterStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GmMatterDeleted && !_strategies.ContainsKey(ScreenName.GmMatterDeleted))
                _strategies.Add(ScreenName.GmMatterDeleted, new GmMatterDeletedStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GmCostTracking && !_strategies.ContainsKey(ScreenName.GmCostTracking))
                _strategies.Add(ScreenName.GmCostTracking, new GmCostTrackingStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GmActionDue && !_strategies.ContainsKey(ScreenName.GmActionDue))
                _strategies.Add(ScreenName.GmActionDue, new GmActionDueStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GmActionDueDeleted && !_strategies.ContainsKey(ScreenName.GmActionDueDeleted))
                _strategies.Add(ScreenName.GmActionDueDeleted, new GmActionDueDeletedStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GmActionDueDate && !_strategies.ContainsKey(ScreenName.GmActionDueDate))
                _strategies.Add(ScreenName.GmActionDueDate, new GmActionDueDateStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GmActionDueDateDedocket && !_strategies.ContainsKey(ScreenName.GmActionDueDateDedocket))
                _strategies.Add(ScreenName.GmActionDueDateDedocket, new GmActionDueDateDedocketStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GmActionDelegation && !_strategies.ContainsKey(ScreenName.GmActionDelegation))
                _strategies.Add(ScreenName.GmActionDelegation, new GmActionDueDateDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GmActionDeletedDelegation && !_strategies.ContainsKey(ScreenName.GmActionDeletedDelegation))
                _strategies.Add(ScreenName.GmActionDeletedDelegation, new GmActionDueDateDeletedDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GmActionReassignedDelegation && !_strategies.ContainsKey(ScreenName.GmActionReassignedDelegation))
                _strategies.Add(ScreenName.GmActionReassignedDelegation, new GmActionDueDateReassignedDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GMImagesAct && !_strategies.ContainsKey(ScreenName.GMImagesAct))
                _strategies.Add(ScreenName.GMImagesAct, new GmActionImageStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GMImages && !_strategies.ContainsKey(ScreenName.GMImages))
                _strategies.Add(ScreenName.GMImages, new GmMatterImageStrategy(_quickEmailViewModelService));


            else if (screenName == ScreenName.DmsDisclosure && !_strategies.ContainsKey(ScreenName.DmsDisclosure))
                _strategies.Add(ScreenName.DmsDisclosure, new DmsDisclosureStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.DmsSubmit && !_strategies.ContainsKey(ScreenName.DmsReview))
                _strategies.Add(ScreenName.DmsSubmit, new DmsDisclosureStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.DmsReview && !_strategies.ContainsKey(ScreenName.DmsReview))
                _strategies.Add(ScreenName.DmsReview, new DmsDisclosureReviewStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.DmsActionDue && !_strategies.ContainsKey(ScreenName.DmsActionDue))
                _strategies.Add(ScreenName.DmsActionDue, new DmsActionDueStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.DmsActionDueDate && !_strategies.ContainsKey(ScreenName.DmsActionDueDate))
                _strategies.Add(ScreenName.DmsActionDueDate, new DmsActionDueDateStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.DmsActionDelegation && !_strategies.ContainsKey(ScreenName.DmsActionDelegation))
                _strategies.Add(ScreenName.DmsActionDelegation, new DmsActionDueDateDelegationStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmcClearance && !_strategies.ContainsKey(ScreenName.TmcClearance))
                _strategies.Add(ScreenName.TmcClearance, new TmcClearanceStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatClearance && !_strategies.ContainsKey(ScreenName.PatClearance))
                _strategies.Add(ScreenName.PatClearance, new PatClearanceStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatSearch && !_strategies.ContainsKey(ScreenName.PatSearch))
                _strategies.Add(ScreenName.PatSearch, new PatSearchStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatImagesApp && !_strategies.ContainsKey(ScreenName.PatImagesApp))
                _strategies.Add(ScreenName.PatImagesApp, new PatCountryAppImageStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatImagesAct && !_strategies.ContainsKey(ScreenName.PatImagesAct))
                _strategies.Add(ScreenName.PatImagesAct, new PatActionImageStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatImagesActInv && !_strategies.ContainsKey(ScreenName.PatImagesActInv))
                _strategies.Add(ScreenName.PatImagesActInv, new PatActionInvImageStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatDocResponsibleAssigned && !_strategies.ContainsKey(ScreenName.PatDocResponsibleAssigned))
                _strategies.Add(ScreenName.PatDocResponsibleAssigned, new PatCountryAppDocResponsibleStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.PatDocResponsibleReassigned && !_strategies.ContainsKey(ScreenName.PatDocResponsibleReassigned))
                _strategies.Add(ScreenName.PatDocResponsibleReassigned, new PatCountryAppDocResponsibleReassignedStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkDocResponsibleAssigned && !_strategies.ContainsKey(ScreenName.TmkDocResponsibleAssigned))
                _strategies.Add(ScreenName.TmkDocResponsibleAssigned, new TmkTrademarkDocResponsibleStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.TmkDocResponsibleReassigned && !_strategies.ContainsKey(ScreenName.TmkDocResponsibleReassigned))
                _strategies.Add(ScreenName.TmkDocResponsibleReassigned, new TmkTrademarkDocResponsibleReassignedStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GmDocResponsibleAssigned && !_strategies.ContainsKey(ScreenName.GmDocResponsibleAssigned))
                _strategies.Add(ScreenName.GmDocResponsibleAssigned, new GmMatterDocResponsibleStrategy(_quickEmailViewModelService));

            else if (screenName == ScreenName.GmDocResponsibleReassigned && !_strategies.ContainsKey(ScreenName.GmDocResponsibleReassigned))
                _strategies.Add(ScreenName.GmDocResponsibleReassigned, new GmMatterDocResponsibleReassignedStrategy(_quickEmailViewModelService));


            if (screenName == ScreenName.AmsMain && !_strategies.ContainsKey(ScreenName.AmsMain))
                _strategies.Add(ScreenName.AmsMain, new AmsMainStrategy(_quickEmailViewModelService, _user.GetAMSMapperConfig()));

            if (screenName == ScreenName.AmsDue && !_strategies.ContainsKey(ScreenName.AmsDue))
                _strategies.Add(ScreenName.AmsDue, new AmsDueStrategy(_quickEmailViewModelService, _user.GetAMSMapperConfig()));


        }

        public async Task<object> GetData(ScreenName screenName, ParentDataStrategyParam param)
        {
            return await _strategies[screenName].GetData(param);
        }
    }
}