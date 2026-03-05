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
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.AMS.Helpers;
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

namespace R10.Web.Areas.AMS.Controllers
{
    //[Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.CanAccessSystem)]
    public class PortfolioReviewController : PortfolioReviewBaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IEmailSender _emailSender;
        private readonly IEmailTemplateService _emailTemplateService;
        private readonly INotificationSettingManager _settingsManager;

        public PortfolioReviewController(
            IAuthorizationService authService,
            IAMSDueService amsDueService, 
            IAMSInstructionViewModelService amsInstructionViewModelService,
            IEmailSender emailSender,
            IEmailTemplateService emailTemplateService,
            ISystemSettings<AMSSetting> amsSettings,
            IStringLocalizer<SharedResource> localizer,
            INotificationSettingManager settingsManager,
            ExportHelper exportHelper,
            IReportService reportService,
            IReportParameterService reportParametersService) : base (amsDueService, amsInstructionViewModelService, localizer, exportHelper, reportService, reportParametersService, amsSettings)
        {
            _authService = authService;
            _emailSender = emailSender;
            _emailTemplateService = emailTemplateService;
            _settingsManager = settingsManager;
        }

        public async Task<IActionResult> Index()
        {
            //redirect decision makers to IPDecisionCentral
            if (User.ShowIPDecisionCentral())
                return RedirectToAction("AMS", "IPDecisionCentral", new { area = "" });

            var amsSettings = await _amsSettings.GetSetting();
            var model = new AMSInstructionPageViewModel()
            {
                Page = PageType.Search,
                PageId = "amsPortfolioReviewSearch",
                Title = _localizer["Portfolio Review"].ToString(),
                CanAddRecord = false, 
                CanSendInstruction = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.DecisionMaker)).Succeeded,
                HasSavedCriteria = false,
                IsDecisionManagementUser = await _amsDueService.IsDecisionManagementUser()
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
            public async Task<IActionResult> Index(List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new AMSInstructionPageViewModel()
            {
                Page = PageType.Search,
                PageId = "amsPortfolioReviewSearch",
                Title = _localizer["Portfolio Review"].ToString(),
                CanAddRecord = false, 
                CanSendInstruction = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.DecisionMaker)).Succeeded,
                HasSavedCriteria = false,
                IsDecisionManagementUser = await _amsDueService.IsDecisionManagementUser()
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
            var amsSettings = await _amsSettings.GetSetting();
            var model = new AMSInstructionPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "amsPortfolioReview",
                Title = _localizer["Portfolio Review"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.DecisionMaker)).Succeeded,
                HasSavedCriteria = false,
                DefaultSort = GetDefaultSort(amsSettings.PortfolioHasFamilyLayout),
                IsDecisionManagementUser = await _amsDueService.IsDecisionManagementUser()
            };

            return PartialView("Index", model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        [HttpPost]
        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, AMSInstructionDataSourceRequest instructionRequest, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var amsSettings = await _amsSettings.GetSetting();
                var familyLayout = amsSettings.PortfolioHasFamilyLayout;

                var page = request.Page;
                var pageSize = request.PageSize <= 0 ? 20 : request.PageSize;
                var sort = GetDefaultSort(familyLayout);
                var mapper = User.GetAMSMapperConfig(new AMSMapperOptions(amsSettings.HasDecisionMgt, await _amsDueService.IsDecisionManagementUser(), await _amsDueService.GetUserEntityId(), User.HasRespOfficeFilter(SystemType.AMS), await _amsDueService.IsPatentScoreOn()));

                if (request.Sorts.Any())
                    sort = request.Sorts.FirstOrDefault();

                //Can't use family layout if not sorted by CaseNumber
                if (sort.Member != "CaseNumber")
                    familyLayout = false;

                var total = instructionRequest.Total;
                var ids = new List<AMSInstructionIdentifier>();

                if (instructionRequest.Ids != null && instructionRequest.Ids.Any())
                    ids = instructionRequest.Ids.Select(i => new AMSInstructionIdentifier() { DueId = i[0], Instructable = (i[1] == 1) }).ToList();

                IEnumerable<AMSInstructionIdentifier> instructionIds = new List<AMSInstructionIdentifier>();

                //Service Fee option
                var includeServiceFee = mainSearchFilters.GetServiceFeeOption(amsSettings.HasServiceFee);

                //Moving between pages will use instructionRequest.Ids to get page data
                //Resorting will get new ids refreshing the search results
                if (!instructionRequest.IsPaging || !ids.Any() || total < ids.Count())
                {
                    var includeFamily = familyLayout && amsSettings.PortfolioIncludeFamily;
                    var amsDue = await _amsInstructionViewModelService.AddCriteria(mainSearchFilters, _amsDueService.PortfolioReviewList, User.IsAMSIntegrated());

                    instructionIds = await _amsInstructionViewModelService.GetInstructionIds(amsDue, mapper, sort, includeFamily, includeServiceFee);
                    total = instructionIds.Count();
                    ids = instructionIds.Skip((page - 1) * pageSize).Take(pageSize).ToList();
                }

                var data = await _amsInstructionViewModelService.CreateViewModel<AMSInstructionViewModel>(ids, mapper, sort, includeServiceFee);

                var result = new //CPiDataSourceResult()
                {
                    Data = data,
                    Total = total,
                    Ids = instructionIds.Select(i => new int[] { i.DueId, i.Instructable ? 1 : 0 }).ToArray(),
                    FamilyLayout = familyLayout
                };

                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<List<LocalizedMailAddress>> GetNotificationRecipients()
        {
            return await _settingsManager.GetAMSInstructionNotificationRecipients();
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult>  SendNotification(AMSInstructionNotification data, bool isClearedInstruction = false)
        {
            //todo: setting if notification is enabled
            var amsSettings = await _amsSettings.GetSetting();
            var result = new EmailSenderResult();
            var recipients = await GetNotificationRecipients();

            if (recipients.Count > 0)
            {
                //group email by locale
                var localeErrors = new List<string>();
                foreach (var locale in recipients.Select(m => m.Locale).Distinct().ToList())
                {
                    var emailType = string.IsNullOrEmpty(data.ClientInstruction) ? amsSettings.ClearedInstructionNotification : amsSettings.InstructionNotification;
                    var emailMessage = await _emailTemplateService.GetEmailMessage(emailType, locale,
                        new AMSInstructionNotification()
                        {
                            SenderEmail = User.GetEmail(),
                            SenderName = User.GetFullName(),
                            ClientCode = data.ClientCode,
                            CaseNumber = data.CaseNumber,
                            Country = data.Country,
                            AnnuityDueDate = data.AnnuityDueDate,
                            ClientInstruction = data.ClientInstruction,
                            CallToAction = "View Instructions",
                            CallToActionUrl = Url.AMSInstructionPageLink(Request.Scheme),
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

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CheckGraceDate(int dueId, AMSInstructionNotification data)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var amsDue = _amsDueService.InGracePeriodList.Where(d => d.DueID == dueId);
            if (!await amsDue.AnyAsync())
                return Ok();

            var result = new EmailSenderResult();
            var recipients = await GetNotificationRecipients();

            if (recipients.Count > 0)
            {
                //group email by locale
                var localeErrors = new List<string>();
                foreach (var locale in recipients.Select(m => m.Locale).Distinct().ToList())
                {
                    var emailMessage = await _emailTemplateService.GetEmailMessage(amsSettings.InstructionGraceDateWarning, locale, new AMSInstructionNotification()
                    {
                        SenderEmail = User.GetEmail(),
                        SenderName = User.GetFullName(),
                        ClientCode = data.ClientCode,
                        CaseNumber = data.CaseNumber,
                        Country = data.Country,
                        AnnuityDueDate = data.AnnuityDueDate,
                        ClientInstruction = data.ClientInstruction,
                        CallToAction = "View Instructions",
                        CallToActionUrl = Url.AMSInstructionPageLink(Request.Scheme),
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
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveInstructionRemarks(int dueId, string remarks, string tStamp)
        {
            var result = await _amsDueService.SaveInstructionRemarks(dueId, remarks, Convert.FromBase64String(tStamp ?? ""), User.GetUserName());
            return Json(new { tStamp = result, message = _localizer["Remarks has been saved successfully."].ToString() });
        }
    }
}