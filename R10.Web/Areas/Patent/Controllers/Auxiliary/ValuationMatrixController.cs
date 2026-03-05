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
using R10.Web.Areas.Patent.ViewModels;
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
    public class ValuationMatrixController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatIRRemunerationValuationMatrix> _viewModelService;
        private readonly IEntityService<PatIRRemunerationValuationMatrixType> _auxValuationMatrixTypeService;
        private readonly IEntityService<PatIRRemunerationValuationMatrix> _auxService;
        private readonly IChildEntityService<PatIRRemunerationValuationMatrix, PatIRRemunerationValuationMatrixCriteria> _criteriaService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "patIRRemunerationValuationMatrixDetail";

        public ValuationMatrixController(
            IAuthorizationService authService,
            IViewModelService<PatIRRemunerationValuationMatrix> viewModelService,
            IEntityService<PatIRRemunerationValuationMatrixType> auxValuationMatrixTypeService,
            IEntityService<PatIRRemunerationValuationMatrix> auxService,
            IChildEntityService<PatIRRemunerationValuationMatrix, PatIRRemunerationValuationMatrixCriteria> criteriaService,
            IStringLocalizer<SharedResource> localizer,
            IReportService reportService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _auxValuationMatrixTypeService = auxValuationMatrixTypeService;
            _auxService = auxService;
            _criteriaService = criteriaService;
            _localizer = localizer;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patIRRemunerationValuationMatrix",
                Title = _localizer["Valuation Matrix Search"].ToString(),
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
                PageId = "patIRRemunerationValuationMatrixSearchResults",
                Title = _localizer["Valuation Matrix Search Results"].ToString(),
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
                var patIRRemunerationValuationMatrixes = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, patIRRemunerationValuationMatrixes, "Variable", "MatrixId");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<PatIRRemunerationValuationMatrix>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatIRRemunerationValuationMatrix>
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
            var matrixType = _auxValuationMatrixTypeService.QueryableList.FirstOrDefault(c => c.MatrixType.Equals(viewModel.Detail.MatrixType));
            ViewBag.AvaliableMatrixOptions = matrixType.AvaliableMatrixOptions;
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

            PatIRRemunerationValuationMatrix detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Valuation Matrix Detail"].ToString(),
                RecordId = detail.MatrixId,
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

        private async Task<DetailPageViewModel<PatIRRemunerationValuationMatrix>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatIRRemunerationValuationMatrix>
            {
                Detail = new PatIRRemunerationValuationMatrix()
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

            PatIRRemunerationValuationMatrix detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer["New Valuation Matrix"].ToString(),
                RecordId = detail.MatrixId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatIRRemunerationValuationMatrix valuationMatrix)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(valuationMatrix, valuationMatrix.MatrixId);

                if (valuationMatrix.MatrixId > 0)
                    await _auxService.Update(valuationMatrix);
                else
                    await _auxService.Add(valuationMatrix);

                return Json(valuationMatrix.MatrixId);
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

        private async Task<PatIRRemunerationValuationMatrix> GetById(int id)
        {
            return await _auxService.QueryableList.SingleOrDefaultAsync((c => c.MatrixId == id));
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Valuation Matrix Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel patIRValuationMatrixPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patIRValuationMatrixPrintModel, ReportType.PatIRValuationMatrixPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetValuationMatrixList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "MatrixId", "Description", "Name" }, requiredRelation);
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (!string.IsNullOrEmpty(id))
            {
                var entity = await _viewModelService.GetEntityByCode("MatrixId", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.MatrixId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true });
        }

        public async Task<IActionResult> GetMatrixTypeList(string property, string text, FilterType filterType)
        {
            var matrixTypes = _auxValuationMatrixTypeService.QueryableList;

            return Json(await matrixTypes.Select(c => new { MatrixTypeId = c.MatrixTypeId, MatrixType = c.MatrixType }).OrderBy(c => c.MatrixType).Distinct().ToListAsync());
        }

        public IActionResult MatrixCriteriasRead([DataSourceRequest] DataSourceRequest request, int MatirxId)
        {
            var criterias = _criteriaService.QueryableList.Where(d => d.MatrixId == MatirxId).ToList();
            return Json(criterias.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationModify)]
        public async Task<IActionResult> MatrixCriteriasUpdate([DataSourceRequest] DataSourceRequest request, int MatrixId, [Bind(Prefix = "updated")] IList<PatIRRemunerationValuationMatrixCriteria> updated,
            [Bind(Prefix = "new")] IList<PatIRRemunerationValuationMatrixCriteria> added, [Bind(Prefix = "deleted")] IList<PatIRRemunerationValuationMatrixCriteria> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.GermanRemunerationCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            await _criteriaService.Update(MatrixId, User.GetUserName(),
                    updated,
                    added,
                    deleted
                    );
            var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                  _localizer["Matrix Criteria has been saved successfully."].ToString() :
                  _localizer["Matrix Criteria have been saved successfully"].ToString();
            return Ok(new { success = success });

        }


        [Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationCanDelete)]
        public async Task<IActionResult> MatrixCriteriasDelete([Bind(Prefix = "deleted")] PatIRRemunerationValuationMatrixCriteria deleted)
        {
            if (deleted.MatrixId > 0)
            {
                await _criteriaService.Update(deleted.MatrixId, User.GetUserName(), new List<PatIRRemunerationValuationMatrixCriteria>(), new List<PatIRRemunerationValuationMatrixCriteria>(), new List<PatIRRemunerationValuationMatrixCriteria>() { deleted });
                return Ok(new { success = _localizer["Matrix Criteria has been deleted successfully."].ToString() });
            }
            return Ok();
        }
    }
}
