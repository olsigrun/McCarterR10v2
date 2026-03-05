using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.DMS;
using R10.Core.Interfaces;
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
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class RecommendationController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<DMSRecommendation> _viewModelService;
        private readonly IEntityService<DMSRecommendation> _auxService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "dmsRecommendationDetail";

        public RecommendationController(IAuthorizationService authService, IViewModelService<DMSRecommendation> viewModelService, IEntityService<DMSRecommendation> auxService,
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
                PageId = "dmsRecommendationSearch",
                Title = _localizer["Recommendation Search"].ToString(),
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
                PageId = "dmsRecommendationSearchResults",
                Title = _localizer["Recommendation Search Results"].ToString(),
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
                var recommendations = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, recommendations, "Recommendation", "RecommendationId");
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
                var entity = await _viewModelService.GetEntityByCode("Recommendation", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.RecommendationId, singleRecord = true, fromSearch = true });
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
                Title = _localizer["Recommendation Detail"].ToString(),
                RecordId = detail.RecommendationId,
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
            ViewBag.DownloadName = "Recommendation Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel dmsRecommendationPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(dmsRecommendationPrintModel, ReportType.DMSRecommendationPrintScreen).Result;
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
                Title = _localizer["New Recommendation"].ToString(),
                RecordId = detail.RecommendationId,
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
        public async Task<IActionResult> Save([FromBody] DMSRecommendation recommendation)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(recommendation, recommendation.RecommendationId);

                if (recommendation.RecommendationId > 0)
                    await _auxService.Update(recommendation);
                else
                    await _auxService.Add(recommendation);

                return Json(recommendation.RecommendationId);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var recommendation = await _auxService.GetByIdAsync(id);
            if (recommendation == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = recommendation.CreatedBy, dateCreated = recommendation.DateCreated, updatedBy = recommendation.UpdatedBy, lastUpdate = recommendation.LastUpdate, tStamp = recommendation.tStamp });
        }

        

        private async Task<DetailPageViewModel<DMSRecommendation>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<DMSRecommendation>();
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

        private async Task<DetailPageViewModel<DMSRecommendation>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<DMSRecommendation>();
            viewModel.Detail = new DMSRecommendation();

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

        [Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
        public async Task<IActionResult> GetRecommendationList()
        {
            var recommendation = await _auxService.QueryableList.Select(r => new { Recommendation = r.Recommendation, Description = r.Description }).OrderBy(r => r.Recommendation).ToListAsync();
            return Json(recommendation);
        }

        // below for review/deletion
        //public async Task<IActionResult> GetRecommendationList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        //{
        //    return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "Recommendation", "Description" }, requiredRelation);
        //}

        //public async Task<IActionResult> GetRecomByGenInvention(int genInvention = 0)
        //{
        //    // activeswitch: 0=inactive, 1=active, 2=all
        //    var recommendations = _auxService.QueryableList;
        //    if (genInvention != 2)
        //    {
        //        bool isGenInvention = (genInvention == 1);
        //        recommendations = recommendations.Where(s => s.GenInvention == isGenInvention);
        //    }
        //    var list = await recommendations.Select(s => new { Recommendation = s.Recommendation }).OrderBy(s => s.Recommendation).ToListAsync();
        //    return Json(list);
        //}
    }
}