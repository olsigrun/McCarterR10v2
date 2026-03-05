using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessAuxiliary)]
    public class TrademarkStatusController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<TmkTrademarkStatus> _viewModelService;
        private readonly IEntityService<TmkTrademarkStatus> _auxService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "tmkTrademarkStatusDetail";

        public TrademarkStatusController(
            IAuthorizationService authService, 
            IViewModelService<TmkTrademarkStatus> viewModelService,
            IEntityService<TmkTrademarkStatus> auxService,
            IReportService reportService,
            IStringLocalizer<SharedResource> localizer)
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
                PageId = "tmkTrademarkStatusSearch",
                Title = _localizer["Trademark Status Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                PageId = "tmkTrademarkStatusSearchResults",
                Title = _localizer["Trademark Status Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                var statuses = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, statuses, "TrademarkStatus", "TrademarkStatusId");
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
                var entity = await _viewModelService.GetEntityByCode("TrademarkStatus", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.TrademarkStatusId, singleRecord = true, fromSearch = true });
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
                Title = _localizer["Trademark Status Detail"].ToString(),
                RecordId = detail.TrademarkStatusId,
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
            ViewBag.DownloadName = "Trademark Status Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel tmkTrademarkStatusPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(tmkTrademarkStatusPrintModel, ReportType.TmkTrademarkStatusPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.AuxiliaryModify)]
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
                Title = _localizer["New Trademark Status"].ToString(),
                RecordId = detail.TrademarkStatusId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.AuxiliaryCanDelete)]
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

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] TmkTrademarkStatus trademarkStatus)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(trademarkStatus, trademarkStatus.TrademarkStatusId);

                if (trademarkStatus.TrademarkStatusId > 0)
                    await _auxService.Update(trademarkStatus);
                else
                    await _auxService.Add(trademarkStatus);

                return Json(trademarkStatus.TrademarkStatusId);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var trademarkStatus = await _auxService.GetByIdAsync(id);
            if (trademarkStatus == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = trademarkStatus.CreatedBy, dateCreated = trademarkStatus.DateCreated, updatedBy = trademarkStatus.UpdatedBy, lastUpdate = trademarkStatus.LastUpdate, tStamp = trademarkStatus.tStamp });
        }

        public async Task<IActionResult> GetStatusBySwitch(int activeSwitch = 0)
        {
            // activeswitch: 0=inactive, 1=active, 2=all
            var statuses = _auxService.QueryableList;
            if (activeSwitch != 2)
            {
                bool isActive = (activeSwitch == 1);
                statuses = statuses.Where(s => s.ActiveSwitch == isActive);
            }
            var list = await statuses.Select(s => new { TrademarkStatusId = s.TrademarkStatusId, TrademarkStatus = s.TrademarkStatus }).OrderBy(s => s.TrademarkStatus).ToListAsync();
            return Json(list);
        }

        private async Task<DetailPageViewModel<TmkTrademarkStatus>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<TmkTrademarkStatus>();
            viewModel.Detail = await _auxService.GetByIdAsync(id);

            if (viewModel.Detail != null)
            {
                viewModel.AddTrademarkAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;
                viewModel.CanDeleteRecord = viewModel.CanDeleteRecord && !viewModel.Detail.CPITmkStatus;
                viewModel.CanEditRecord = viewModel.CanEditRecord && !viewModel.Detail.CPITmkStatus;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;
            }
            return viewModel;
        }

        private async Task<DetailPageViewModel<TmkTrademarkStatus>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<TmkTrademarkStatus>();
            viewModel.Detail = new TmkTrademarkStatus();

            viewModel.AddTrademarkAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", bool selectProperty = true)
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation, selectProperty);
        }

        public async Task<IActionResult> GetTrademarkStatusList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "TrademarkStatus", "Description" }, requiredRelation);
        }

        //todo: use GetTrademarkStatusList for consistency
        //public async Task<IActionResult> GetStatusList(string property, string text, FilterType filterType, string requiredRelation = "")
        //{
        //    var statuses = _repository.QueryableList;
        //    statuses = QueryHelper.BuildCriteria(statuses, property, text, filterType, requiredRelation);
        //    var list = await statuses.Select(s => new { TrademarkStatus = s.TrademarkStatus, Description = s.Description }).OrderBy(s => s.TrademarkStatus).ToListAsync();
        //    return Json(list);
        //}
    }
}