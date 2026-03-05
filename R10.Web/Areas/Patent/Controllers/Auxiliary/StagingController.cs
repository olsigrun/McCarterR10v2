using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessGermanRemuneration)]
    public class StaggeringController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatIRStaggering> _viewModelService;
        private readonly IEntityService<PatIRStaggering> _auxService;
        private readonly IChildEntityService<PatIRStaggering, PatIRStaggeringDetail> _staggeringDetailService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "patIRStaggeringDetail";

        public StaggeringController(
            IAuthorizationService authService,
            IViewModelService<PatIRStaggering> viewModelService,
            IEntityService<PatIRStaggering> auxService,
            IChildEntityService<PatIRStaggering, PatIRStaggeringDetail> staggeringDetailService,
            IStringLocalizer<SharedResource> localizer,
            IReportService reportService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _auxService = auxService;
            _staggeringDetailService = staggeringDetailService;
            _localizer = localizer;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patIRStaggeringSearch",
                Title = _localizer["Staggering Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.GermanRemunerationModify)).Succeeded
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
                PageId = "patIRStaggeringSearchResults",
                Title = _localizer["Staggering Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.GermanRemunerationModify)).Succeeded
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
                var patIRStaggerings = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, patIRStaggerings, "Year", "StaggeringId");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<PatIRStaggering>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatIRStaggering>
            {
                Detail = await GetById(id)
            };

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.EditScreenUrl = this.Url.Action("Detail", new { id = id }); // $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
            }
            return viewModel;
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false)
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                if (Request.IsAjax())
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction("Index");
            }

            PatIRStaggering detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Staggering Detail"].ToString(),
                RecordId = detail.StaggeringId,
                SingleRecord = singleRecord || !Request.IsAjax(),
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

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }

        private async Task<DetailPageViewModel<PatIRStaggering>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatIRStaggering>
            {
                Detail = new PatIRStaggering()
            };

            viewModel.AddPatentAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        [Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationModify)]
        public async Task<IActionResult> Add(bool fromSearch = false)
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            var page = await PrepareAddScreen();
            if (page.Detail == null)
                return RedirectToAction("Index");

            PatIRStaggering detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer["New Staggering"].ToString(),
                RecordId = detail.StaggeringId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatIRStaggering staggering)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(staggering, staggering.StaggeringId);

                if (staggering.StaggeringId > 0)
                    await _auxService.Update(staggering);
                else
                    await _auxService.Add(staggering);

                return Json(staggering.StaggeringId);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var entity = await GetById(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _auxService.Delete(entity);

            return Ok();
        }

        private async Task<PatIRStaggering> GetById(int id)
        {
            return await _auxService.QueryableList.SingleOrDefaultAsync((c => c.StaggeringId == id));
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Staggering Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(viewModel, ReportType.PatIRStaggingPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetStaggeringList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "StaggeringId", "Year"}, requiredRelation);
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (!string.IsNullOrEmpty(id))
            {
                var entity = await _viewModelService.GetEntityByCode("StaggeringId", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.StaggeringId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true });
        }

        public IActionResult StaggeringDetailsRead([DataSourceRequest] DataSourceRequest request, int StaggeringId)
        {
            var details = _staggeringDetailService.QueryableList.Where(d => d.StaggeringId == StaggeringId).ToList();
            return Json(details.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationModify)]
        public async Task<IActionResult> StaggeringDetailsUpdate([DataSourceRequest] DataSourceRequest request, int StaggeringId, [Bind(Prefix = "updated")] IList<PatIRStaggeringDetail> updated,
            [Bind(Prefix = "new")] IList<PatIRStaggeringDetail> added, [Bind(Prefix = "deleted")] IList<PatIRStaggeringDetail> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.GermanRemunerationCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            await _staggeringDetailService.Update(StaggeringId, User.GetUserName(),
                    updated,
                    added,
                    deleted
                    );
            var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                  _localizer["Staggering Detail has been saved successfully."].ToString() :
                  _localizer["Staggering Details have been saved successfully"].ToString();
            return Ok(new { success = success });

        }


        [Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationCanDelete)]
        public async Task<IActionResult> StaggeringDetailsDelete([Bind(Prefix = "deleted")] PatIRStaggeringDetail deleted)
        {
            if (deleted.DetailId > 0)
            {
                await _staggeringDetailService.Update(deleted.StaggeringId, User.GetUserName(), new List<PatIRStaggeringDetail>(), new List<PatIRStaggeringDetail>(), new List<PatIRStaggeringDetail>() { deleted });
                return Ok(new { success = _localizer["Staggering Detail has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        //[Authorize(Policy = PatentAuthorizationPolicy.RemunerationModify)]
        //public async Task<IActionResult> GridReorder(int id, int newIndex)
        //{
        //    await _staggeringDetailService.Reorder(id, User.GetUserName(), newIndex);
        //    return Ok(new { success = _localizer["Inventor has been updated successfully."].ToString() });
        //}
    }
}
