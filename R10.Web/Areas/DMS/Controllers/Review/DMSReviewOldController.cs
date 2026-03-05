using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R9.Core.Entities.DMS;
using R9.Core.Helpers;
using R9.Core.Interfaces;
using R9.Core.Interfaces.DMS;
using R9.Core.Queries.DMS;
using R9.Web.Areas.DMS.ViewModels;
using R9.Web.Extensions;
using R9.Web.Extensions.ActionResults;
using R9.Web.Helpers;
using R9.Web.Interfaces;
using R9.Web.Security;
using System;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;

namespace R9.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSReviewOldController : BaseController
    {
        private readonly IDMSReviewViewModelService _viewModelService;
        private readonly IDMSReviewService_old _dmsReviewService;
        private readonly IDisclosureService _disclosureService;
        private readonly IAsyncRepository<DMSReviewer> _dmsReviewerRepository;
        private readonly IAsyncRepository<DMSRating> _dmsRatingRepository;
        private readonly IAsyncRepository<DMSRecommendation> _dmsRecommendationRepository;

        public DMSReviewOldController(IDMSReviewViewModelService viewModelService,
                                    IDMSReviewService_old dmsReviewService, IDisclosureService disclosureService,
                                    IAsyncRepository<DMSReviewer> dmsReviewerRepository, IAsyncRepository<DMSRating> dmsRatingRepository,
                                    IAsyncRepository<DMSRecommendation> dmsRecommendationRepository)
        {
            _viewModelService = viewModelService;
            _dmsReviewService = dmsReviewService;
            _disclosureService = disclosureService;
            _dmsReviewerRepository = dmsReviewerRepository;
            _dmsRatingRepository = dmsRatingRepository;
            _dmsRecommendationRepository = dmsRecommendationRepository;
        }

        public IActionResult Index()
        {
            return View("Index");
        }

        public IActionResult ReviewRead([DataSourceRequest] DataSourceRequest request, DisclosureReviewSearchCriteriaViewModel_orig searchCriteria)
        {
            searchCriteria.UserId = User.FindFirst(ClaimTypes.NameIdentifier).Value;
            searchCriteria.UserType = Convert.ToInt32(User.GetUserType());
            var result = _viewModelService.GetDisclosures(searchCriteria).ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> EditRecommendation([DataSourceRequest] DataSourceRequest request, int id)
        {
            if (id == 0)
            {
                return NotFound();
            }

            var model = await GetDisclosure(id);
            return PartialView("_EditRecommendation", model);
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> EditRating([DataSourceRequest] DataSourceRequest request, int id)
        {
            if (id == 0)
            {
                return NotFound();
            }

            var userId = User.FindFirst(ClaimTypes.NameIdentifier).Value;
            var model = await GetReviewerRating(id, userId);
            return PartialView("_EditRating", model);
        }
        
        public async Task<IActionResult> DiscStatusHistoryRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = (await _viewModelService.GetDisclosureStatusHistory(dmsId)).ToDataSourceResult(request);
            return Json(result);
        }

        public async Task<IActionResult> RecommendationsHistoryRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = (await _viewModelService.GetRecommendationsHistory(dmsId)).ToDataSourceResult(request);
            return Json(result);
        }

        //public async Task<IActionResult> ReviewersRatingRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        //{
        //    var result = (await _viewModelService.GetReviewersRating(dmsId)).ToDataSourceResult(request);
        //    return Json(result);
        //}

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> EditRemarks([DataSourceRequest] DataSourceRequest request, int id)
        {
            if (id == 0)
            {
                return NotFound();
            }

            var model = await GetDisclosure(id);
            return PartialView("_EditRemarks", model);
        }

        public async Task<IActionResult> ShowReviewersRating([DataSourceRequest] DataSourceRequest request, int id)
        {
            if (id == 0)
            {
                return NotFound();
            }
            
            var model = await GetDisclosure(id);
            return PartialView("_ReviewersRating", model);
        }

        public async Task<IActionResult> ShowStatusHistory([DataSourceRequest] DataSourceRequest request, int id)
        {
            if (id == 0)
            {
                return NotFound();
            }

            var model = await GetDisclosure(id);
            return PartialView("_DisclosureStatusHistory", model);
        }

        public async Task<IActionResult> ShowRecommendationHistory([DataSourceRequest] DataSourceRequest request, int id)
        {
            if (id == 0)
            {
                return NotFound();
            }

            var model = await GetDisclosure(id);
            return PartialView("_RecommendationHistory", model);
        }
               
        public async Task<IActionResult> GetPicklistData(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var disclosures = _disclosureService.Disclosures;
            var result = await QueryHelper.GetPicklistDataAsync(disclosures, property, text, filterType, requiredRelation);
            return Json(result);
        }

        public async Task<IActionResult> GetRatingsList(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var ratings = _dmsRatingRepository.QueryableList;
            ratings = QueryHelper.BuildCriteria(ratings, property, text, filterType, requiredRelation);
            var list = await ratings.Select(r => new { r.RatingId, r.Rating, r.Description }).OrderBy(r => r.RatingId).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetRecommendationsList(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var recommendations = _dmsRecommendationRepository.QueryableList;
            recommendations = QueryHelper.BuildCriteria(recommendations, property, text, filterType, requiredRelation);
            var list = await recommendations.Select(r => new { r.RecommendationId, r.Recommendation, r.Description }).OrderBy(r => r.RecommendationId).ToListAsync();
            return Json(list);
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] DisclosureView viewModel)
        {
            if (ModelState.IsValid)
            {
                var disclosure = await _disclosureService.GetByIdAsync(viewModel.DMSId);
                if (disclosure != null)
                {
                    disclosure.Remarks = viewModel.Remarks;
                    disclosure.tStamp = viewModel.tStamp;
                    UpdateEntityStamps(disclosure, disclosure.DMSId);

                    await _disclosureService.UpdateDisclosure(disclosure);
                    return Json(disclosure.DMSId);
                }
                return new NoRecordFoundResult();
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRating([FromBody] DMSReviewerViewModel_old viewModel)
        {
            if (ModelState.IsValid)
            {
                var dmsReviewer = await _dmsReviewerRepository.GetByIdAsync(viewModel.ReviewerDMSID);
                if (dmsReviewer != null)
                {
                    dmsReviewer.RatingId = viewModel.RatingID;
                    dmsReviewer.Remarks = viewModel.Remarks;
                    dmsReviewer.tStamp = viewModel.tStamp;
                    UpdateEntityStamps(dmsReviewer, dmsReviewer.DMSReviewerId);

                    await _dmsReviewerRepository.UpdateAsync(dmsReviewer);
                    return Json(dmsReviewer.DMSReviewerId);
                }
                return new NoRecordFoundResult();
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRecommendation([FromBody] DisclosureView viewModel)
        {
            if (ModelState.IsValid)
            {
                var disclosure = await _disclosureService.GetByIdAsync(viewModel.DMSId);
                if (disclosure != null)
                {
                    disclosure.Recommendation = viewModel.Recommendation;
                    disclosure.tStamp = viewModel.tStamp;
                    UpdateEntityStamps(disclosure, disclosure.DMSId);

                    await _disclosureService.UpdateDisclosure(disclosure);
                    return Json(disclosure.DMSId);
                }
                return new NoRecordFoundResult();
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        private async Task<DisclosureView> GetDisclosure(int id)
        {
            var disclosure = await _dmsReviewService.GetDisclosure(id);
            return disclosure;
        }

        private async Task<DMSReviewerViewModel_old> GetReviewerRating(int dmsId, string userId)
        {
            return await _viewModelService.GetReviewerRating(dmsId, userId);
        }

        private async Task<DMSReviewer> GetReviewersRating(int dmsId)
        {
            //var rating = await _dmsReviewerRepository.QueryableList.Where(r => r.DMSId == dmsId).Include(r => r.ReviewerRating).FirstOrDefaultAsync();
            var rating = await _dmsReviewerRepository.QueryableList.Where(r => r.DMSId == dmsId).FirstOrDefaultAsync();
            return rating;
        }

    }  
}