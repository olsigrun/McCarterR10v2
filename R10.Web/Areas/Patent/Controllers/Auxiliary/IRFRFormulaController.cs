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
    public class IRFRFormulaController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatIRFRRemunerationFormula> _viewModelService;
        private readonly IEntityService<PatIRFRRemunerationType> _auxFRRemunerationTypeService;
        private readonly IEntityService<PatIRFRRemunerationFormula> _auxService;
        private readonly IEntityService<PatIRFRRemunerationFormulaFactor> _iRFRFormulaFactorService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "patIRFRRemunerationFormulaDetail";

        public IRFRFormulaController(
            IAuthorizationService authService,
            IViewModelService<PatIRFRRemunerationFormula> viewModelService,
            IEntityService<PatIRFRRemunerationType> auxFRRemunerationTypeService,
            IEntityService<PatIRFRRemunerationFormula> auxService,
            IEntityService<PatIRFRRemunerationFormulaFactor> iRFRFormulaFactorService,
            IStringLocalizer<SharedResource> localizer,
            IReportService reportService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _auxFRRemunerationTypeService = auxFRRemunerationTypeService;
            _auxService = auxService;
            _iRFRFormulaFactorService = iRFRFormulaFactorService;
            _localizer = localizer;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patIRFRRemunerationFormula",
                Title = _localizer["Remuneration Setting Search"].ToString(),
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
                PageId = "patIRFRRemunerationFormulaSearchResults",
                Title = _localizer["Remuneration Setting Search Results"].ToString(),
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
                var patFRIRRemunerationFormulas = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, patFRIRRemunerationFormulas, "Name", "FormulaId");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<PatIRFRRemunerationFormula>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatIRFRRemunerationFormula>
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

            ViewBag.Factors = await _iRFRFormulaFactorService.QueryableList.ToListAsync();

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

            PatIRFRRemunerationFormula detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Remuneration Setting Detail"].ToString(),
                RecordId = detail.FormulaId,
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

        private async Task<DetailPageViewModel<PatIRFRRemunerationFormula>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatIRFRRemunerationFormula>
            {
                Detail = new PatIRFRRemunerationFormula()
            };

            viewModel.AddPatentAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            ViewBag.Factors = await _iRFRFormulaFactorService.QueryableList.ToListAsync();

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

            PatIRFRRemunerationFormula detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer["New Remuneration Setting"].ToString(),
                RecordId = detail.FormulaId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FrenchRemunerationModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatIRFRRemunerationFormula formula)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(formula, formula.FormulaId);

                if (formula.FormulaId > 0)
                    await _auxService.Update(formula);
                else
                    await _auxService.Add(formula);

                return Json(formula.FormulaId);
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

        private async Task<PatIRFRRemunerationFormula> GetById(int id)
        {
            return await _auxService.QueryableList.SingleOrDefaultAsync((c => c.FormulaId == id));
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Remuneration Setting Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel patIRFRFormulaPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patIRFRFormulaPrintModel, ReportType.PatIRFRRemunerationSettingsPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetFormulaList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "FormulaId", "Name" }, requiredRelation);
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (!string.IsNullOrEmpty(id))
            {
                var entity = await _viewModelService.GetEntityByCode("FormulaId", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.FormulaId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true });
        }

        public async Task<IActionResult> GetRemunerationTypeList(string property, string text, FilterType filterType)
        {
            var remunerationTypes = _auxFRRemunerationTypeService.QueryableList;

            return Json(await remunerationTypes.Select(c => new { RemunerationType = c.RemunerationType }).OrderBy(c => c.RemunerationType).Distinct().ToListAsync());
        }
    }
}
