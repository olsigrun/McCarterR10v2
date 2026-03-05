using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Core.Services.Shared;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;

namespace R10.Web.Areas.AMS.Controllers
{
    public abstract class RemindersBaseController : BaseController
    {
        protected readonly IAuthorizationService _authService;
        protected readonly IAMSDueService _amsDueService;
        protected readonly IReminderLogService<AMSDue, AMSRemLogDue> _amsReminderLogService;
        protected readonly ISystemSettings<AMSSetting> _amsSettings;
        protected readonly IStringLocalizer<SharedResource> _localizer;
        protected readonly IReportService _reportService;
        protected readonly IHostingEnvironment _hostingEnvironment;

        public RemindersBaseController(
            IAuthorizationService authService,
            IAMSDueService amsDueService,
            IReminderLogService<AMSDue, AMSRemLogDue> amsReminderLogService,
            ISystemSettings<AMSSetting> amsSettings,
            IStringLocalizer<SharedResource> localizer, 
            IReportService reportService, 
            IHostingEnvironment hostingEnvironment)
        {
            _authService = authService;
            _amsDueService = amsDueService;
            _amsReminderLogService = amsReminderLogService;
            _amsSettings = amsSettings;
            _localizer = localizer;
            _reportService = reportService;
            _hostingEnvironment = hostingEnvironment;
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                //remove token from filters list
                var token = mainSearchFilters.GetToken();

                var amsDue = await AddCriteria(mainSearchFilters, _amsDueService.PortfolioReviewList);
                var result = await CreateViewModelForGrid(request, amsDue);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveReminderOption(int clientContactID, ReminderOption option, bool value, string tStamp)
        {
            var result = await SaveReminderOption(clientContactID, option, value, Convert.FromBase64String(tStamp));
            return Json(new { tStamp = result, message = _localizer["Record has been saved successfully."].ToString() });
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SendReminder(List<QueryFilterViewModel> mainSearchFilters)
        {
            //get web api authorization token for report generation
            var token = mainSearchFilters.GetToken();

            //save search filters for reminder log
            //mainSearchFilters will be empty after AddCriteria call
            var filter = JsonConvert.SerializeObject(mainSearchFilters);
            var amsDue = await AddCriteria(mainSearchFilters, _amsDueService.PortfolioReviewList);
            var validContacts = await GetValidContacts(amsDue);

            if (validContacts.Count == 0)
                return BadRequest(_localizer["No recipients selected."].ToString());

            //save reminder logs
            var remDate = DateTime.Now;
            var amsDueWithValidContacts = await GetAMSDueWithValidContacts(validContacts, amsDue);
            var remId = await _amsReminderLogService.SaveRemLog(amsDueWithValidContacts, remDate, filter, User.GetUserName());

            //send reminders
            await SendReminder(remId, token);

            //update amsdue
            await SaveClientLastReminderDate(remId, remDate);

            return Json(new { message = _localizer["Reminders has been sent successfully."].ToString() });
        }

        //send reminders using reminder logs
        protected abstract Task SendReminder(int remId, string token);

        //viewmodel service abstraction
        protected abstract Task<List<AMSReminderValidContactsViewModel>> GetValidContacts(IQueryable<AMSDue> amsDue);
        protected abstract Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSDue> instructions);
        protected abstract Task<IQueryable<AMSDue>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> instructables);
        protected abstract Task<IQueryable<AMSDue>> GetAMSDueWithValidContacts(List<AMSReminderValidContactsViewModel> validContacts, IQueryable<AMSDue> instructables);
        protected abstract Task<byte[]> SaveReminderOption(int recipientID, ReminderOption option, bool value, byte[] tStamp);
        protected abstract Task SaveClientLastReminderDate(int remId, DateTime remDate);

        protected async Task<string> GenerateReport(AMSReminderReportCriteriaViewModel criteria)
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

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetReport([FromBody] AMSReminderReportCriteriaViewModel criteria)
        {
            var amsSettings = await _amsSettings.GetSetting();
            criteria.Client = amsSettings.IsSendRemindersToAttorney ? "" : criteria.Client;
            criteria.Attorney = amsSettings.IsSendRemindersToAttorney ? criteria.Client : "";
            criteria.ClientRefLabel = amsSettings.LabelClientRef;
            criteria.ShowClientRef = amsSettings.PortfolioHasClientRef;
            criteria.ShowCostToExpiration = amsSettings.PortfolioHasCostToExpiration;
            criteria.IsFamilyLayout = amsSettings.PortfolioHasFamilyLayout;
            try
            {
                return await _reportService.GetReport(criteria, ReportType.AMSReminder);
            }
            catch
            {
                return BadRequest(_reportService.GetErrorMessage());
            }
        }

        protected async Task LogError(int remId, string message, bool ignore = false)
        {
            await _amsReminderLogService.SaveError(new RemLogError<AMSDue, AMSRemLogDue>() { RemId = remId, Message = message });

            if (!ignore)
                throw new ApplicationException(message);
        }
    }
}
