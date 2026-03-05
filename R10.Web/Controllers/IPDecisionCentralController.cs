using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R10.Web.Security;
using R10.Core.Helpers;
using R10.Core.Entities;
using R10.Core.Interfaces;
using R10.Web.Interfaces;
using Microsoft.Extensions.Localization;
using R10.Web.Models;
using R10.Web.Areas;
using R10.Web.Models.PageViewModels;
using R10.Web.Extensions;
using R10.Web.Filters;
using R10.Web.Areas.AMS.ViewModels;
using R10.Core.Entities.AMS;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Interfaces.ForeignFiling;
using R10.Web.Areas.RMS.ViewModels;
using R10.Core.Entities.RMS;
using R10.Core.Interfaces.RMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Core.Entities.DMS;
using R10.Core.Interfaces.DMS;
using R10.Web.Helpers;
using Microsoft.EntityFrameworkCore;
using Kendo.Mvc;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Newtonsoft.Json;
using R10.Core.Identity;
using R10.Web.Areas.Shared.ViewModels;
using R10.Core.Entities.Patent;
using R10.Core.Services.Shared;
using R10.Core.Entities.Trademark;

namespace R10.Web.Controllers
{
    [Authorize(Policy = SharedAuthorizationPolicy.DecisionMaker)]
    public class IPDecisionCentralController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        private readonly IAMSDueService _amsDueService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        private readonly IFFDueService _ffDueService;
        private readonly ISystemSettings<FFSetting> _ffSettings;

        private readonly IRMSDueService _rmsDueService;
        private readonly ISystemSettings<RMSSetting> _rmsSettings;

        private readonly IDisclosureService _disclosureService;
        private readonly IEntityService<DMSRating> _ratingService;

        private readonly ICPiUserPermissionManager _permissionManager;
        private readonly IReminderLogService<PatDueDate, FFRemLogDue> _ffReminderLogService;
        private readonly IReminderLogService<TmkDueDate, RMSRemLogDue> _rmsReminderLogService;

        public IPDecisionCentralController(
            IAuthorizationService authService,
            IStringLocalizer<SharedResource> localizer,
            IAMSDueService amsDueService,
            ISystemSettings<AMSSetting> amsSettings,
            IFFDueService ffDueService,
            ISystemSettings<FFSetting> ffSettings,
            IRMSDueService rmsDueService,
            ISystemSettings<RMSSetting> rmsSettings,
            IDisclosureService disclosureService,
            IEntityService<DMSRating> ratingService,
            ICPiUserPermissionManager permissionManager,
            IReminderLogService<PatDueDate, FFRemLogDue> ffReminderLogService,
            IReminderLogService<TmkDueDate, RMSRemLogDue> rmsReminderLogService)
        {
            _authService = authService;
            _localizer = localizer;
            _amsDueService = amsDueService;
            _amsSettings = amsSettings;
            _ffDueService = ffDueService;
            _ffSettings = ffSettings;
            _rmsDueService = rmsDueService;
            _rmsSettings = rmsSettings;
            _disclosureService = disclosureService;
            _ratingService = ratingService;
            _permissionManager = permissionManager;
            _ffReminderLogService = ffReminderLogService;
            _rmsReminderLogService = rmsReminderLogService;
        }

        [HttpGet]
        public async Task<IActionResult> Index()
        {
            if (User.IsInSystem(SystemType.ForeignFiling))
                return RedirectToAction("ForeignFiling");

            if (User.IsInSystem(SystemType.PatClearance))
                return RedirectToAction("PatClearance");

            if (User.IsInSystem(SystemType.AMS))
                return RedirectToAction("AMS");

            if (User.IsInSystem(SystemType.DMS))
                return RedirectToAction("DMS");

            if (User.IsInSystem(SystemType.RMS))
                return RedirectToAction("RMS");

            if (User.IsInSystem(SystemType.SearchRequest))
                return RedirectToAction("SearchRequest");

            if ((await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessCostEstimator)).Succeeded)
                return RedirectToAction("CostEstimator");

            if ((await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CanAccessCostEstimator)).Succeeded)
                return RedirectToAction("TmkCostEstimator");

            return View();
        }

        [HttpGet]
        [Authorize(Policy = DMSAuthorizationPolicy.CanAccessReview)]
        public async Task<IActionResult> DMS()
        {
            var model = new DMSReviewPageViewModel()
            {
                PageId = IpdcNavPages.DisclosureReview,
                Title = _localizer["Disclosure Review"].ToString(),
                PartialViewName = "_DmsReview",
                CanAddRecord = false,
                HasSavedCriteria = false,
                IsReviewer = (await _disclosureService.GetUserReviewerId(User.GetEntityFilterType())) > 0,
                IsFullModify = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded,
                Ratings = await _ratingService.QueryableList.Select(r => new DMSRatingViewModel()
                {
                    RatingId = r.RatingId,
                    Rating = r.Rating,
                    RatingValue = r.RatingValue
                }).OrderBy(r => r.RatingValue).ToListAsync()
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        [HttpGet]
        [Authorize(Policy = ForeignFilingAuthorizationPolicy.CanAccessSystem)]
        public async Task<IActionResult> ForeignFiling(int remId)
        {
            var ffSettings = await _ffSettings.GetSetting();
            var model = new InstructionPageViewModel()
            {
                PageId = IpdcNavPages.ForeignFilingPortfolioReview,
                Title = _localizer["Foreign Filing Review"].ToString(),
                PartialViewName = "_FfReview",
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, ForeignFilingAuthorizationPolicy.DecisionMaker)).Succeeded,
                HasSavedCriteria = false,
                DefaultSort = new SortDescriptor() { Member = "DueDate", SortDirection = ListSortDirection.Ascending },
                InstructionTypes = await _ffDueService.TicklerActionInstrxTypes.ProjectTo<FFInstructionTypeActionDueViewModel>().ToListAsync()
            };

            if (remId > 0)
            {
                var mainSearchFilters = new List<QueryFilterViewModel>();
                var email = User.GetEmail().ToLower();
                if (User.GetUserType() == CPiUserType.ContactPerson)
                {
                    var entityFilter = await _permissionManager.UserEntityFilter(CPiEntityType.ContactPerson, User.GetUserIdentifier()).FirstOrDefaultAsync();
                    if (entityFilter != null && !string.IsNullOrEmpty(entityFilter.Email))
                        email = entityFilter.Email;
                }

                var remLog = await _ffReminderLogService.RemLogs.Where(l => l.RemId == remId && (User.IsSuper() || l.RemLogEmails.Any(e => e.Email.ToLower() == email))).FirstOrDefaultAsync();
                if (remLog != null)
                    mainSearchFilters = JsonConvert.DeserializeObject<List<QueryFilterViewModel>>(remLog.Filter);

                foreach (var filter in mainSearchFilters)
                {
                    ViewData[filter.Property] = filter.Value;
                }
            }

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        [HttpGet]
        [Authorize(Policy = AMSAuthorizationPolicy.CanAccessSystem)]
        public async Task<IActionResult> AMS()
        {
            var amsSettings = await _amsSettings.GetSetting();
            var model = new AMSInstructionPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = IpdcNavPages.AnnuityPortfolioReview,
                Title = _localizer["Annuity Portfolio Review"].ToString(),
                PartialViewName = "_AmsReview",
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.DecisionMaker)).Succeeded,
                HasSavedCriteria = false,
                DefaultSort = new SortDescriptor() { Member = amsSettings.PortfolioHasFamilyLayout ? "CaseNumber" : "AnnuityDueDate", SortDirection = ListSortDirection.Ascending },
                IsDecisionManagementUser = await _amsDueService.IsDecisionManagementUser()
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        [HttpGet]
        [Authorize(Policy = RMSAuthorizationPolicy.CanAccessSystem)]
        public async Task<IActionResult> RMS(int remId)
        {
            var model = new RMSInstructionPageViewModel()
            {
                PageId = IpdcNavPages.TrademarkRenewalPortfolioReview,
                Title = _localizer["Trademark Renewal Review"].ToString(),
                PartialViewName = "_RmsReview",
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.DecisionMaker)).Succeeded,
                HasSavedCriteria = false,
                DefaultSort = new SortDescriptor() { Member = "DueDate", SortDirection = ListSortDirection.Ascending },
                IsDecisionManagementUser = false, //TODO: DECISION MANAGEMENT ?? await _rmsDueService.IsDecisionManagementUser()
                InstructionTypes = await _rmsDueService.TicklerActionInstrxTypes.ProjectTo<RMSInstructionTypeActionDueViewModel>().ToListAsync()
            };

            if (remId > 0)
            {
                var mainSearchFilters = new List<QueryFilterViewModel>();
                var email = User.GetEmail().ToLower();
                if (User.GetUserType() == CPiUserType.ContactPerson)
                {
                    var entityFilter = await _permissionManager.UserEntityFilter(CPiEntityType.ContactPerson, User.GetUserIdentifier()).FirstOrDefaultAsync();
                    if (entityFilter != null && !string.IsNullOrEmpty(entityFilter.Email))
                        email = entityFilter.Email;
                }

                var remLog = await _rmsReminderLogService.RemLogs.Where(l => l.RemId == remId && (User.IsSuper() || l.RemLogEmails.Any(e => e.Email.ToLower() == email))).FirstOrDefaultAsync();
                if (remLog != null)
                    mainSearchFilters = JsonConvert.DeserializeObject<List<QueryFilterViewModel>>(remLog.Filter);

                foreach (var filter in mainSearchFilters)
                {
                    ViewData[filter.Property] = filter.Value;
                }
            }

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        [HttpGet]
        [Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessReview)]
        public IActionResult PatClearance()
        {
            var model = new PageViewModel()
            {
                //Page = PageType.SearchResults,
                //PageId = "pacReviewResults",
                PageId = IpdcNavPages.PatentClearanceReview,
                Title = _localizer["Clearance Review"].ToString(),
                PartialViewName = "_PatClearance",
                CanAddRecord = false,
                HasSavedCriteria = false
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        [HttpGet]
        [Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessReview)]
        public IActionResult SearchRequest()
        {
            var model = new PageViewModel()
            {
                PageId = IpdcNavPages.TrademarkSearchRequestReview,
                Title = _localizer["Search Request Review"].ToString(),
                PartialViewName = "_TmkReview",
                CanAddRecord = false,
                HasSavedCriteria = false,
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        [HttpGet]
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostEstimator)]
        public async Task<IActionResult> CostEstimator()
        {
            var model = new PageViewModel()
            {
                PageId = IpdcNavPages.CostEstimator,
                Title = _localizer["Patent Cost Estimator"].ToString(),
                PartialViewName = "_CostEstimator",
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CostEstimatorModify)).Succeeded,
                HasSavedCriteria = false,
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        [HttpGet]
        [Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessCostEstimator)]
        public async Task<IActionResult> TmkCostEstimator()
        {
            var model = new PageViewModel()
            {
                PageId = IpdcNavPages.TrademarkCostEstimator,
                Title = _localizer["Trademark Cost Estimator"].ToString(),
                PartialViewName = "_TmkCostEstimator",
                CanAddRecord = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CostEstimatorModify)).Succeeded,
                HasSavedCriteria = false,
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }
    }

    public static class IpdcNavPages
    {
        public static string Home => "ipdcHomePage";
        public static string DisclosureReview => "dmsDisclosureReviewResults";
        public static string ForeignFilingPortfolioReview => "foreignFilingPortfolioReview";
        public static string AnnuityPortfolioReview => "amsPortfolioReview";
        public static string TrademarkRenewalPortfolioReview => "rmsPortfolioReview";
        public static string PatentClearanceReview => "patClearanceReview";
        public static string TrademarkSearchRequestReview => "tmkSearchRequestReview";
        public static string CostEstimator => "costEstimator";
        public static string TrademarkCostEstimator => "tmkCostEstimator";
    }
}
