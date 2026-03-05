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

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessAuxiliary)]
    public class IndicatorController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatIndicator> _viewModelService;
        private readonly IEntityService<PatIndicator> _auxService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "patIndicatorDetail";

        public IndicatorController(IAuthorizationService authService, IViewModelService<PatIndicator> viewModelService, IEntityService<PatIndicator> auxService,
            IReportService reportService, IStringLocalizer<SharedResource> localizer)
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
                PageId = "patIndicatorSearch",
                Title = _localizer["Indicator Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                PageId = "patIndicatorSearchResults",
                Title = _localizer["Indicator Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                var patIndicators = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, patIndicators,  "Indicator", "IndicatorId");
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
                var entity = await _viewModelService.GetEntityByCode("Indicator", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.Indicator, singleRecord = true, fromSearch = true });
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
                Title = _localizer["Indicator Detail"].ToString(),
                RecordId = detail.IndicatorId,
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
            ViewBag.DownloadName = "Indicator Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel patIndicatorPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patIndicatorPrintModel, ReportType.PatIndicatorPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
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
                Title = _localizer["New Indicator"].ToString(),
                RecordId = detail.IndicatorId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var entity = await _auxService.GetByIdAsync(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            //only cpi admins can delete cpi indicators
            if (!User.IsSuper() && entity.CPIIndicator)
                return BadRequest(_localizer["CPI Indicator cannot be deleted."].ToString());

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _auxService.Delete(entity);

            return Ok();
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatIndicator patIndicator)
        {
            if (ModelState.IsValid)
            {
                //only cpi admins can edit cpi indicators
                if (patIndicator.IndicatorId > 0 && !User.IsSuper() && await _auxService.QueryableList.AnyAsync(i => i.IndicatorId == patIndicator.IndicatorId && i.CPIIndicator))
                    return BadRequest(_localizer["CPI Indicator cannot be edited."].ToString());

                UpdateEntityStamps(patIndicator, patIndicator.IndicatorId);

                if (patIndicator.IndicatorId > 0)
                    await _auxService.Update(patIndicator);
                else
                    await _auxService.Add(patIndicator);

                return Json(patIndicator.IndicatorId);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var patIndicator = await _auxService.GetByIdAsync(id);
            if (patIndicator == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = patIndicator.CreatedBy, dateCreated = patIndicator.DateCreated, updatedBy = patIndicator.UpdatedBy, lastUpdate = patIndicator.LastUpdate, tStamp = patIndicator.tStamp });
        }

        //NOT USED
        //public IActionResult GetIndicatorsList(string textProperty, string text, FilterType filterType, string requiredRelation = "")
        //{
        //    var indicators = _repository.QueryableList;
        //    indicators = QueryHelper.BuildCriteria(indicators, textProperty, text, filterType, requiredRelation);
        //    var list = indicators.Select(i => new { Indicator = i.Indicator, Description = i.Description }).OrderBy(c => c.Indicator).ToList();
        //    return Json(list);
        //}

        private async Task<DetailPageViewModel<PatIndicator>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatIndicator>();
            viewModel.Detail = await _auxService.QueryableList.SingleOrDefaultAsync(i => i.IndicatorId == id);

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                //only cpi admins can edit and delete cpi indicators
                if (!User.IsSuper() && viewModel.Detail.CPIIndicator)
                {
                    viewModel.CanEditRecord = false;
                    viewModel.CanDeleteRecord = false;
                }

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;
            }
            return viewModel;
        }

        private async Task<DetailPageViewModel<PatIndicator>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatIndicator>();
            viewModel.Detail = new PatIndicator();

            viewModel.AddPatentAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

    }
}





