using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Patent;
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
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessFrenchRemuneration)]
    public class IRFRFormulaFactorController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatIRFRRemunerationFormulaFactor> _viewModelService;
        private readonly IEntityService<PatIRFRRemunerationFormulaFactor> _auxService;
        private readonly IEntityService<PatIRFRRemunerationValuationMatrix> _iRFRValuationMatrixService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "patIRFRRemunerationFormulaFactorDetail";

        public IRFRFormulaFactorController(
            IAuthorizationService authService,
            IViewModelService<PatIRFRRemunerationFormulaFactor> viewModelService,
            IEntityService<PatIRFRRemunerationFormulaFactor> auxService,
            IEntityService<PatIRFRRemunerationValuationMatrix> iRFRValuationMatrixService,
            IStringLocalizer<SharedResource> localizer,
            IReportService reportService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _auxService = auxService;
            _iRFRValuationMatrixService = iRFRValuationMatrixService;
            _localizer = localizer;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patIRFRRemunerationFormulaFactor",
                Title = _localizer["Formula Factor Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FrenchRemunerationModify)).Succeeded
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
                PageId = "patIRFRRemunerationFormulaFactorSearchResults",
                Title = _localizer["Formula Factor Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FrenchRemunerationModify)).Succeeded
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
                var patIRFRRemunerationFormulaFactors = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, patIRFRRemunerationFormulaFactors, "Variable", "FactorId");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<PatIRFRRemunerationFormulaFactor>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatIRFRRemunerationFormulaFactor>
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

            ViewBag.Matrixes = await _iRFRValuationMatrixService.QueryableList.Where(c => c.ActiveSwitch).ToListAsync();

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

            PatIRFRRemunerationFormulaFactor detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Formula Factor Detail"].ToString(),
                RecordId = detail.FactorId,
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

        private async Task<DetailPageViewModel<PatIRFRRemunerationFormulaFactor>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatIRFRRemunerationFormulaFactor>
            {
                Detail = new PatIRFRRemunerationFormulaFactor()
            };

            viewModel.AddPatentAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            ViewBag.Matrixes = await _iRFRValuationMatrixService.QueryableList.Where(c => c.ActiveSwitch).ToListAsync();


            return viewModel;
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FrenchRemunerationModify)]
        public async Task<IActionResult> Add(bool fromSearch = false)
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            var page = await PrepareAddScreen();
            if (page.Detail == null)
                return RedirectToAction("Index");

            PatIRFRRemunerationFormulaFactor detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer["New Formula Factor"].ToString(),
                RecordId = detail.FactorId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FrenchRemunerationModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatIRFRRemunerationFormulaFactor formulaFactor)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(formulaFactor, formulaFactor.FactorId);

                if (formulaFactor.FactorId > 0)
                    await _auxService.Update(formulaFactor);
                else
                    await _auxService.Add(formulaFactor);

                return Json(formulaFactor.FactorId);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FrenchRemunerationCanDelete)]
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

        private async Task<PatIRFRRemunerationFormulaFactor> GetById(int id)
        {
            return await _auxService.QueryableList.SingleOrDefaultAsync((c => c.FactorId == id));
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Formula Factor Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel patIRFRFormulaFactorPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patIRFRFormulaFactorPrintModel, ReportType.PatIRFRFormulaFactorPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetFormulaFactorList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "FactorId", "Name" }, requiredRelation);
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (!string.IsNullOrEmpty(id))
            {
                var entity = await _viewModelService.GetEntityByCode("FactorId", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.FactorId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true });
        }

        public async Task<IActionResult> GetFormulaFactorNameList(string property, string text, FilterType filterType)
        {
            var formulaFactors = _auxService.QueryableList;

            return Json(await formulaFactors.Select(c => new { FactorId = c.FactorId, FormulaFactor = c.Name }).OrderBy(c => c.FormulaFactor).Distinct().ToListAsync());
        }
    }
}
