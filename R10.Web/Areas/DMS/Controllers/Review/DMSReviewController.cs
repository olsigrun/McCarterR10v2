using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R9.Core;
using R9.Core.DTOs;
using R9.Core.Helpers;
using R9.Core.Interfaces.DMS;
using R9.Web.Areas.DMS.ViewModels;
using R9.Web.Security;
using System.Security.Claims;
using System.Threading.Tasks;
using System.Linq;
using R9.Core.Entities.DMS;
using System.Collections.Generic;
using R9.Core.Exceptions;
using R9.Web.Models;
using AutoMapper;
using R9.Core.Interfaces;

namespace R9.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSReviewController : BaseController
    {
        private readonly IDMSReviewService _reviewerService;
        private readonly IDisclosureService _disclosureService;
        private readonly IMapper _mapper;
        private readonly ISystemSettings<DMSSetting> _settings;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public DMSReviewController(
                IDMSReviewService reviewerService,
                IDisclosureService disclosureService,
                IMapper mapper,
                ISystemSettings<DMSSetting> settings,
                IStringLocalizer<SharedResource> localizer
                )
        {
            _reviewerService = reviewerService;
            _disclosureService = disclosureService;
            _mapper = mapper;
            _settings = settings;
            _localizer = localizer;
        }

        public IActionResult Index()
        {
            return View();
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, DMSReviewSearchParam searchCriteria)
        {
            searchCriteria.UserId = User.FindFirst(ClaimTypes.NameIdentifier).Value;
            var result = await _reviewerService.GetReviews(searchCriteria);

            // compute which rows are editable by the current user
            //TODO: Use IAuthorizationService for flexibility
            bool isModifyRole = User.IsInRoles("DMS", new List<string>() { "Modify", "NoDelete"});
            //TODO: Use IAuthorizationService for flexibility
            bool isReviewerRole = User.IsInRole("DMSReviewer");
            if (isModifyRole)
                result.ForEach(vm => vm.CanEditRecommendation = true);
            else if (isReviewerRole)
                result.ForEach(vm => vm.CanEditRecommendation = vm.IsDefaultReviewer && vm.RatingValue > 0);

            return Json(result.ToDataSourceResult(request));
        }

        //------------------------- save recommendation: modify, nodelete, default reviewer
        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRecommendation(DMSRecomUpdateDTO param)
        {
            bool canChangeRecommendation = await CanChangeRecommendation(param.DMSReviewerId);
            if (!canChangeRecommendation)
            {
                Guard.Against.NoFieldPermission(canChangeRecommendation, "Disclosure Recommendation");
                return RedirectToAction("Index");
            }

            // save recommendation
            UpdateEntityStamps(param, param.DMSId);
            await _disclosureService.UpdateRecommendation(param);

            // check if new to send email, and if it is auto-email
            var sendEmail = await _reviewerService.IsSendEmailOnRecommendation(param.Recommendation);
            var isAutoEmail = false;
            if (sendEmail)
            { 
                var settings = await _settings.GetSetting();
                isAutoEmail = settings.IsAutoEmailReviewOn;
            }

            var success = _localizer["Recommendation has been saved successfully."].ToString();
            return Ok(new { success = success, sendEmail = sendEmail, isAutoEmail = isAutoEmail });
        }

        public async Task<IActionResult> EmailRecommendation(int dmsId, int dmsReviewerId)
        {
            bool canEmail = await CanChangeRecommendation(dmsReviewerId);
            if (!canEmail)
            {
                Guard.Against.NoRecordPermission(canEmail);
                return RedirectToAction("Index");
            }

            var settings = await _settings.GetSetting();
            var isAutoEmail = settings.IsAutoEmailReviewOn;

            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "D", screenCode = "Dms-QEmail-Review", parentScreenName = ScreenName.DmsReview,
                                                                    parentKey = "DMSId", parentId = dmsId, parentTable = "D", includeImages = true, sendImmediately = isAutoEmail});
        }


        private async Task<bool> CanChangeRecommendation(int dmsReviewerId)
        {
            //TODO: Use IAuthorizationService for flexibility
            //      Use CPiPermissions.FullModify?
            bool canChangeRecommendation = User.IsInRoles("DMS", new List<string>() { "Modify", "NoDelete" });
            if (!canChangeRecommendation)
            {
                //TODO: Use IAuthorizationService for flexibility
                canChangeRecommendation = User.IsInRole("DMSReviewer");
                if (canChangeRecommendation)
                    canChangeRecommendation = await _reviewerService.IsDefaultReviewerWithRating(dmsReviewerId, User.FindFirst(ClaimTypes.NameIdentifier).Value);
            }
            return canChangeRecommendation;
        }


        //------------------------- all can see below
        public async Task<IActionResult> ShowReviewerRatings(int id)
        {
            var header = await _disclosureService.QueryableList.ProjectTo<DMSReviewerRatingsHeaderViewModel>().FirstOrDefaultAsync(d => d.DMSId == id);
            return PartialView("_ReviewerRatings", header);
        }

        public async Task<IActionResult> ReviewerRatingGridRead([DataSourceRequest] DataSourceRequest request, int dmsId)           // disclosure screen - reviewer tab
        {
            //var result = await _reviewerService.GetReviewersById(dmsId);
            var result = await _reviewerService.QueryableList.Where(r => r.DMSId == dmsId).ProjectTo<DMSReviewerViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> ShowRecommendationHistory(int id)
        {
            var header = await _disclosureService.QueryableList.ProjectTo<DMSReviewPopupHeaderViewModel>().FirstOrDefaultAsync(d => d.DMSId == id);
            return PartialView ("_RecommendationHistory", header);
        }

        public async Task<IActionResult> RecommendationHistoryGridRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = await _reviewerService.DMSRecommendationsHistory.OrderByDescending(h => h.LogID)
                .ProjectTo<DMSRecommendationHistoryViewModel>().Where(h => h.DMSId == dmsId).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> ShowStatusHistory(int id)
        {
            var header = await _disclosureService.QueryableList.ProjectTo<DMSReviewPopupHeaderViewModel>().FirstOrDefaultAsync(d => d.DMSId == id);
            return PartialView("_StatusHistory", header);
        }

        public async Task<IActionResult> StatusHistoryGridRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = await _reviewerService.DMSDisclosureStatusesHistory.OrderByDescending(h => h.LogID)
                .ProjectTo<DMSStatusHistoryViewModel>().Where(h => h.DMSId == dmsId).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        //------------------------- show & edit main remarks: fullmodify (modify, nodelete, reviewer) + remarksonly
        // show main remarks
        //[Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        //public async Task<IActionResult> ShowEditRemarksModify(int id)
        //{
        //    return await ShowEditRemarks(id);
        //}
        //[Authorize(Policy = DMSAuthorizationPolicy.RemarksOnlyModify)]
        //public async Task<IActionResult> ShowEditRemarksRemarksOnly(int id)
        //{
        //    return await ShowEditRemarks(id);
        //}
     
        public async Task<IActionResult> ShowEditRemarks(int id)
        {
            bool  canChangeRemarks = CanChangeRemarks();
            if (!canChangeRemarks)
            {
                Guard.Against.NoRecordPermission(canChangeRemarks);
                return RedirectToAction("Index");
            }

            var header = await _disclosureService.QueryableList.ProjectTo<DMSEditRemarksViewModel>().FirstOrDefaultAsync(d => d.DMSId == id);
            return PartialView("_EditRemarks", header);
        }

        private bool CanChangeRemarks()
        {
            //TODO: Use IAuthorizationService for flexibility
            return User.IsInRoles("DMS", new List<string>() { "Reviewer", "Modify", "RemarksOnly", "NoDelete" });
        }

        // save main remarks
        //[HttpPost, Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        //[ValidateAntiForgeryToken]
        //public async Task<IActionResult> EditRemarksSaveModify(Disclosure disclosure)
        //{
        //    return await EditRemarksSave(disclosure);
        //}
        //[HttpPost, Authorize(Policy = DMSAuthorizationPolicy.RemarksOnlyModify)]
        //[ValidateAntiForgeryToken]
        //public async Task<IActionResult> EditRemarksSaveRemarksOnly(Disclosure disclosure)
        //{
        //    return await EditRemarksSave(disclosure);
        //}

        public async Task<IActionResult> EditRemarksSave(Disclosure disclosure)
        {
            bool canChangeRemarks = CanChangeRemarks();
            if (!canChangeRemarks)
            {
                Guard.Against.NoRecordPermission(canChangeRemarks);
                return RedirectToAction("Index");
            }


            base.UpdateEntityStamps(disclosure, disclosure.DMSId);
            await _disclosureService.UpdateRemarks(disclosure);

            var success = _localizer["Disclosure Remarks has been saved successfully."].ToString();
            return Ok(new { success = success });

        }


        //------------------------- only reviewer can edit rating & rating remarks
        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.Reviewer)]              
        [ValidateAntiForgeryToken]
        public IActionResult ShowEditReviewerRemarks(DMSEditReviewerRemarksViewModel model)
        {
            return PartialView("_EditReviewerRemarks", model);
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.Reviewer)]              
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditReviewerRemarksSave(DMSReviewer reviewer)
        {
            base.UpdateEntityStamps(reviewer, reviewer.DMSReviewerId);
            await _reviewerService.UpdateReviewerRemarks(reviewer);

            var success = _localizer["Reviewer Rating has been saved successfully."].ToString();
            return Ok(new { success = success });
        }

    }
}
