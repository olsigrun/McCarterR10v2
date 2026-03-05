using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Models.PageViewModels;
using R10.Web.Extensions;
using R10.Web.Areas.Shared.ViewModels;
using Kendo.Mvc.UI;
using R10.Web.Extensions.ActionResults;
using R10.Core.Helpers;
using R10.Web.Areas.DMS.ViewModels;
using Microsoft.EntityFrameworkCore;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using R10.Core.Entities.PatClearance;
using R10.Web.Areas.PatClearance.ViewModels;
using Newtonsoft.Json;

namespace R10.Web.Areas.PatClearance.Controllers.Review
{
    [Area("PatClearance"), Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessReview)]
    public class ReviewController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IPacClearanceService _clearanceService;
        private readonly IPacReviewViewModelService _reviewViewModelService;
        private readonly IClientService _clientService;
        private readonly IAttorneyService _attorneyService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        public ReviewController(
            IAuthorizationService authService,
            IPacClearanceService clearanceService,
            IPacReviewViewModelService reviewViewModelService,
            IClientService clientService,
            IAttorneyService attorneyService,
            IStringLocalizer<SharedResource> localizer,
            IReportService reportService
            )
        {
            _authService = authService;
            _clearanceService = clearanceService;
            _reviewViewModelService = reviewViewModelService;
            _clientService = clientService;
            _attorneyService = attorneyService;
            _localizer = localizer;
            _reportService = reportService;
        }

        private IQueryable<PacClearance> ClearancesForReview => _clearanceService.ForReviewList;


        public async Task<IActionResult> Index()
        {
            //redirect decision makers to IPDecisionCentral
            if (User.ShowIPDecisionCentral())
                return RedirectToAction("PatClearance", "IPDecisionCentral", new { area = "" });

            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "pacReview",
                Title = _localizer["Clearance Review"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = false,
                //IsReviewer = (await _clearanceService.GetUserReviewerId(User.GetEntityFilterType())) > 0,
                //IsFullModify = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded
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
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "pacReviewResults",
                Title = _localizer["Clearance Review"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = false,
                //IsReviewer = (await _clearanceService.GetUserReviewerId(User.GetEntityFilterType())) > 0,
                //IsFullModify = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded,
                //Ratings = await _ratingService.QueryableList.Select(r => new DMSRatingViewModel()
                //{
                //    RatingId = r.RatingId,
                //    Rating = r.Rating,
                //    RatingValue = r.RatingValue
                //}).OrderBy(r => r.RatingValue).ToListAsync()
            };
            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var userReviewerType = User.GetEntityFilterType();
                //var userReviewerId = await _clearanceService.GetUserReviewerId(userReviewerType);
                var userReviewerId = 0;
                var disclosures = _reviewViewModelService.AddCriteria(this.ClearancesForReview, mainSearchFilters, userReviewerType, userReviewerId);
                var result = await _reviewViewModelService.CreateViewModelForGrid(request, disclosures, userReviewerType, userReviewerId);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks(int pacId, string remarks, string tStamp)
        {           
            var clearance = new PacClearance()
            {
                PacId = pacId,
                Remarks = remarks,
                tStamp = Convert.FromBase64String(tStamp)
            };
            UpdateEntityStamps(clearance, pacId);
            var result = await _clearanceService.UpdateRemarks(clearance);
            return Json(new { tStamp = result, message = _localizer["Remarks has been saved successfully."].ToString() });
        }


        [ValidateAntiForgeryToken]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> EditStatus(string clearanceStatus)
        {            
            ViewData.Model = clearanceStatus;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_ComboBoxClearanceStatus",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveStatus(int pacId, string clearanceStatus, string remarks, string tStamp)
        {            
            var clearance = new PacClearance()
            {
                PacId = pacId,
                ClearanceStatus = clearanceStatus,
                tStamp = Convert.FromBase64String(tStamp)
            };
            UpdateEntityStamps(clearance, pacId);

            var result = await _clearanceService.UpdateStatus(clearance, remarks);

            //CHECK WORKFLOW TO SEND AUTO-EMAIL
            var workFlowActions = await _clearanceService.CheckWorkflowAction(pacId, "status");
            var qeSetupIds = new List<(int qeSetupId, bool canPreview)>();
            if (workFlowActions.Count > 0)
            {
                foreach (var act in workFlowActions)
                {
                    if (act.ActionTypeId == (int)WorkflowActionType.SendEmail)
                    {
                        qeSetupIds.Add((act.ActionValueId, act.Preview));
                    }
                }
            }

            return Json(new { tStamp = result, qeSetupIds = JsonConvert.SerializeObject(qeSetupIds), message = _localizer["Recommendation has been saved successfully."].ToString() });
        }

        public async Task<IActionResult> EmailStatusChange(int pacId, int qeSetupId, bool sendImmediately)
        {
            return RedirectToAction("SendQuickEmail", "QuickEmail", new {
                area = "Shared", qeSetupId = qeSetupId, systemType = "E", parentKey = "PacId", parentId = pacId,
                parentTable = "PAC", screenName = "PatClearance", roleLink = $"PAC,{pacId}", sendImmediately = sendImmediately
            });
        }

        [ValidateAntiForgeryToken]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> GetStatusHistory(int pacId)
        {            
            ViewData.Model = pacId;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_GridStatusHistory",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Clearance Review Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] DMSReviewPrintViewModel dmsReviewPrintModel)
        {
            if (ModelState.IsValid)
            {
                //return _reportService.GetReport(dmsReviewPrintModel, ReportType.DMSDisclosurePrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        public async Task<IActionResult> StatusHistoryGridRead([DataSourceRequest] DataSourceRequest request, int pacId)
        {
            var result = await _clearanceService.GetStatusHistory(pacId).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ClearancesForReview, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ClearancesForReview.Select(s => new ClientListViewModel { ClientID = s.Client.ClientID, ClientCode = s.Client.ClientCode, ClientName = s.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ClearancesForReview.Select(s => new AttorneyListViewModel { AttorneyID = s.Attorney.AttorneyID, AttorneyCode = s.Attorney.AttorneyCode, AttorneyName = s.Attorney.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }
    }
}