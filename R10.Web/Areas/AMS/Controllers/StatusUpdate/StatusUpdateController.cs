using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities.AMS;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Areas.AMS.Helpers;

namespace R10.Web.Areas.AMS.Controllers
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
    public class StatusUpdateController : BaseController
    {
        private readonly IAMSStatusChangeLogService _statusChangeLogService;
        private readonly IAMSStatusUpdateViewModelService _statusUpdateViewModelService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public StatusUpdateController(
            IAMSStatusChangeLogService statusChangeLogService,
            IAMSStatusUpdateViewModelService statusUpdateViewModelService,
            IStringLocalizer<SharedResource> localizer
            )
        {
            _statusChangeLogService = statusChangeLogService;
            _statusUpdateViewModelService = statusUpdateViewModelService;
            _localizer = localizer;
        }

        private IQueryable<AMSStatusChangeLog> StatusUpdateList => _statusChangeLogService.AMSStatusUpdateList;

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public IActionResult Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "amsStatusUpdateSearch",
                Title = _localizer["Status Update"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = false
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        [HttpGet()]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "amsStatusUpdateSearchResults",
                Title = _localizer["Status Update"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = false
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var statusChangeLogs = _statusUpdateViewModelService.AddCriteria(mainSearchFilters, StatusUpdateList);
                var result = await _statusUpdateViewModelService.CreateViewModelForGrid(request, statusChangeLogs, _statusChangeLogService.GetNewStatus, User.GetAMSMapperConfig());
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveOption(int id, bool processFlag, string tStamp)
        {
            var result = await _statusChangeLogService.SaveProcessFlag(id, processFlag, Convert.FromBase64String(tStamp), User.GetUserName());
            return Json(new { tStamp = result, message = _localizer["Record has been saved successfully."].ToString() });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks(int id, string remarks, string tStamp)
        {
            var result = await _statusChangeLogService.SaveRemarks(id, remarks, Convert.FromBase64String(tStamp), User.GetUserName());
            return Json(new { tStamp = result, message = _localizer["Remarks has been saved successfully."].ToString() });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> UpdateStatus(AMSStatusChangeLog updated)
        {
            updated.UpdatedBy = User.GetUserName();
            updated.LastUpdate = DateTime.Now;

            await _statusChangeLogService.UpdateStatus(updated);
            return Json(new { message = _localizer["Record has been processed successfully."].Value });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> ProcessUpdates(List<AMSStatusChangeLog> updated)
        {
            foreach(var statusChangeLog in updated)
            {
                statusChangeLog.UpdatedBy = User.GetUserName();
                statusChangeLog.LastUpdate = DateTime.Now;

                await _statusChangeLogService.UpdateStatus(statusChangeLog);
            }
            return Json(new { message = _localizer["Records have been processed successfully."].Value });
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(StatusUpdateList.ProjectTo<ClientListViewModel>(User.GetAMSMapperConfig()).Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(StatusUpdateList.ProjectTo<AttorneyListViewModel>(User.GetAMSMapperConfig()), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAgentList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(StatusUpdateList.ProjectTo<AgentListViewModel>(User.GetAMSMapperConfig()), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(StatusUpdateList.ProjectTo<CountryLookupViewModel>(User.GetAMSMapperConfig()), request, property, text, filterType, requiredRelation, false);
        }
    }
}
