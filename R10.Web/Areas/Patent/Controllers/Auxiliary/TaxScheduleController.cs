using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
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

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessAuxiliary)]
    public class TaxScheduleController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatTaxBase> _viewModelService;
        private readonly IParentEntityService<PatTaxBase, PatTaxYear> _taxBaseService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "patTaxScheduleDetail";

        public TaxScheduleController(
            IAuthorizationService authService,
            IViewModelService<PatTaxBase> viewModelService,
            IParentEntityService<PatTaxBase, PatTaxYear> taxBaseService,
            IReportService reportService,
            IStringLocalizer<SharedResource> localizer)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _taxBaseService = taxBaseService;
            _localizer = localizer;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patTaxScheduleSearch",
                Title = _localizer["Tax Schedule Search"].ToString(),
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
                PageId = "patTaxScheduleSearchResults",
                Title = _localizer["Tax Schedule Search Results"].ToString(),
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
                var patTaxBases = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await CreateViewModelForGrid(request, patTaxBases);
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
                Title = _localizer["Tax Schedule Detail"].ToString(),
                RecordId = detail.TaxBID,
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
            ViewBag.DownloadName = "Tax Schedule Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel patTaxSchedulePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patTaxSchedulePrintModel, ReportType.PatTaxSchedulePrintScreen).Result;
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
                Title = _localizer["New Tax Schedule"].ToString(),
                RecordId = detail.TaxBID,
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
            var entity = await _taxBaseService.GetByIdAsync(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _taxBaseService.Delete(entity);

            return Ok();
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatTaxBase patTaxBase)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(patTaxBase, patTaxBase.TaxBID);

                if (patTaxBase.TaxBID > 0)
                    await _taxBaseService.Update(patTaxBase);
                else
                    await _taxBaseService.Add(patTaxBase);

                return Json(patTaxBase.TaxBID);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var patTaxBase = await _taxBaseService.GetByIdAsync(id);
            if (patTaxBase == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = patTaxBase.CreatedBy, dateCreated = patTaxBase.DateCreated, updatedBy = patTaxBase.UpdatedBy, lastUpdate = patTaxBase.LastUpdate, tStamp = patTaxBase.tStamp });
        }

        private async Task<DetailPageViewModel<PatTaxScheduleDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatTaxScheduleDetailViewModel>();
            viewModel.Detail = await _taxBaseService.QueryableList.ProjectTo<PatTaxScheduleDetailViewModel>().SingleOrDefaultAsync(m => m.TaxBID == id);

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentAuxiliarySecurityPolicies();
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

        private async Task<DetailPageViewModel<PatTaxScheduleDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatTaxScheduleDetailViewModel>();
            viewModel.Detail = new PatTaxScheduleDetailViewModel();

            viewModel.AddPatentAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        private async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<PatTaxBase> tbs)
        {
            var model = tbs.ProjectTo<PatTaxScheduleSearchResultViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(tb => tb.TaxSchedule);

            var ids = await model.Select(tb => tb.TaxBID).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        public async Task<IActionResult> TaxesYearRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _taxBaseService.ChildService.QueryableList.Where(p => p.TaxBID == id).ProjectTo<PatTaxYearViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> TaxesYearUpdate(int taxBId, 
            [Bind(Prefix = "updated")]IEnumerable<PatTaxYear> updated,
            [Bind(Prefix = "new")]IEnumerable<PatTaxYear> added, 
            [Bind(Prefix = "deleted")]IEnumerable<PatTaxYear> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _taxBaseService.ChildService.Update(taxBId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                _localizer["Tax Year has been saved successfully."].ToString() :
                _localizer["Tax Years have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryCanDelete)]
        public async Task<IActionResult> TaxesYearDelete([Bind(Prefix = "deleted")] PatTaxYear deleted)
        {
            if (deleted.TaxYID > 0)
            {
                await _taxBaseService.ChildService.Update(deleted.TaxBID, User.GetUserName(), new List<PatTaxYear>(), new List<PatTaxYear>(), new List<PatTaxYear>() { deleted });
                return Ok(new { success = _localizer["Tax Year has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_taxBaseService.QueryableList, request, property, text, filterType, requiredRelation);
        }
    }
}