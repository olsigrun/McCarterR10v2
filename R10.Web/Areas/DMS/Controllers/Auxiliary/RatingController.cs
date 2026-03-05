using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.DMS;
using R10.Core.Interfaces;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessAuxiliary)]
    public class RatingController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<DMSRating> _viewModelService;
        private readonly IEntityService<DMSRating> _auxService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "dmsRatingDetail";

        public RatingController(IAuthorizationService authService, IViewModelService<DMSRating> viewModelService, IEntityService<DMSRating> auxService,
            IStringLocalizer<SharedResource> localizer, IReportService reportService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _auxService = auxService;
            _localizer = localizer;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "dmsRatingSearch",
                Title = _localizer["Rating Scheme Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.AuxiliaryModify)).Succeeded
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "dmsRatingSearchResults",
                Title = _localizer["Rating Scheme Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.AuxiliaryModify)).Succeeded
            };

            return PartialView("Index", model);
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
                var ratings = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, ratings, "RatingValue",  "RatingId");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (id != null && id.Length > 0)
            {
                var entity = await _viewModelService.GetEntityByCode("Rating", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.RatingId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true });
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                if (Request.IsAjax())
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction("Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Rating Scheme Detail"].ToString(),
                RecordId = detail.RatingId,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail
            };

            if (Request.IsAjax())
            {
                if (!singleRecord && !fromSearch)
                    model.Page = PageType.DetailContent;

                return PartialView("Index", model);
            }

            return View("Index", model);
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Rating Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel dmsRatingPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(dmsRatingPrintModel, ReportType.DMSRatingPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = DMSAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> Add(bool fromSearch = false)
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            var page = await PrepareAddScreen();
            if (page.Detail == null)
                return RedirectToAction("Index");

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer["New Rating Scheme"].ToString(),
                RecordId = detail.RatingId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.AuxiliaryCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var entity = await _auxService.GetByIdAsync(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _auxService.Delete(entity);

            return Ok();
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] DMSRating rating)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(rating, rating.RatingId);

                if (rating.RatingId > 0)
                    await _auxService.Update(rating);
                else
                    await _auxService.Add(rating);

                return Json(rating.RatingId);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var rating = await _auxService.GetByIdAsync(id);
            if (rating == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = rating.CreatedBy, dateCreated = rating.DateCreated, updatedBy = rating.UpdatedBy, lastUpdate = rating.LastUpdate, tStamp = rating.tStamp });
        }

        public async Task<IActionResult> GetRatingByCreateInvention(int createInvention = 0)                // is this used?????
        {
            var ratings = _auxService.QueryableList;
            if (createInvention != 2)
            {
                bool isCreateInvention = (createInvention == 1);
                ratings = ratings.Where(s => s.AddInvention == isCreateInvention);
            }
            var list = await ratings.Select(s => new { Rating = s.Rating }).OrderBy(s => s.Rating).ToListAsync();
            return Json(list);
        }

        private async Task<DetailPageViewModel<DMSRating>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<DMSRating>();
            viewModel.Detail = await _auxService.GetByIdAsync(id);

            if (viewModel.Detail != null)
            {
                viewModel.AddDMSAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;
            }
            return viewModel;
        }

        private async Task<DetailPageViewModel<DMSRating>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<DMSRating>();
            viewModel.Detail = new DMSRating();

            viewModel.AddDMSAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetRatingList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "Rating", "Description" }, requiredRelation);
        }

        //todo: use GetRatingList for consistency
        public async Task<IActionResult> GetRatingList(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var ratings = _auxService.QueryableList;
            ratings = QueryHelper.BuildCriteria(ratings, property, text, filterType, requiredRelation);
            var list = await ratings.Select(s => new { RatingValue = s.RatingValue, Rating = s.Rating}).OrderBy(s => s.RatingValue).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetRatingValueList(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var ratings = _auxService.QueryableList;
            //ratings = QueryHelper.BuildCriteria(ratings, property, text, filterType, requiredRelation);
            var list = await ratings.Select(s => new { RatingValue = s.RatingValue }).OrderBy(s => s.RatingValue).ToListAsync();
            return Json(list);
        }

        // returns parameters for rating object in js
        public IActionResult GetRatingCaption()
        {
            var caption = new RatingCaptionViewModel()
            {
                MaxRating = 0,
                RatingStep = 0
            };
            var ratings = _auxService.QueryableList;
            caption.RatingCaptions = ratings.Select(s => new RatingCaption { RatingValue = s.RatingValue, Rating = s.Rating }).OrderBy(s => s.RatingValue).ToList();

            var count = caption.RatingCaptions.Count();
            if (count > 0)
            { 
                caption.MaxRating = caption.RatingCaptions.ElementAt(count - 1).RatingValue;
                caption.RatingCount = (int) Math.Ceiling(caption.MaxRating);
            }

            if (count > 1)
            {
                var firstElt = caption.RatingCaptions.ElementAt(0).RatingValue;
                var secondElt = caption.RatingCaptions.ElementAt(1).RatingValue;
                caption.RatingStep = Math.Abs(firstElt - secondElt);
            }
            return Json(caption);
        }
    }
}