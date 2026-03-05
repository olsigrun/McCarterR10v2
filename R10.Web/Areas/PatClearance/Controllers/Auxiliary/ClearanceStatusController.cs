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
using R10.Core.Entities.PatClearance;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Core.Helpers;

namespace R10.Web.Areas.PatClearance.Controllers
{
    [Area("PatClearance"), Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
    public class ClearanceStatusController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PacClearanceStatus> _viewModelService;
        private readonly IEntityService<PacClearanceStatus> _auxService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "PacClearanceStatusDetail";

        public ClearanceStatusController(
            IAuthorizationService authService,
            IViewModelService<PacClearanceStatus> viewModelService,
            IEntityService<PacClearanceStatus> auxService,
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
                PageId = "PacClearanceStatusSearch",
                Title = _localizer["Clearance Status Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                PageId = "PacClearanceStatusSearchResults",
                Title = _localizer["Clearance Status Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                var result = await _viewModelService.CreateViewModelForGrid(request, statuses, "ClearanceStatus", "ClearanceStatusId");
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
                var entity = await _viewModelService.GetEntityByCode("ClearanceStatus", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.ClearanceStatusId, singleRecord = true, fromSearch = true });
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
                Title = _localizer["Clearance Status Detail"].ToString(),
                RecordId = detail.ClearanceStatusId,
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
            ViewBag.DownloadName = "Clearance Status Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel PacClearanceStatusPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(PacClearanceStatusPrintModel, ReportType.PacClearanceStatusPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.AuxiliaryModify)]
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
                Title = _localizer["New Clearance Status"].ToString(),
                RecordId = detail.ClearanceStatusId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = PatentClearanceAuthorizationPolicy.AuxiliaryCanDelete)]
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

        [HttpPost, Authorize(Policy = PatentClearanceAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PacClearanceStatus clearanceStatus)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(clearanceStatus, clearanceStatus.ClearanceStatusId);

                if (clearanceStatus.ClearanceStatusId > 0)
                    await _auxService.Update(clearanceStatus);
                else
                    await _auxService.Add(clearanceStatus);

                return Json(clearanceStatus.ClearanceStatusId);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var clearanceStatus = await _auxService.GetByIdAsync(id);
            if (clearanceStatus == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = clearanceStatus.CreatedBy, dateCreated = clearanceStatus.DateCreated, updatedBy = clearanceStatus.UpdatedBy, lastUpdate = clearanceStatus.LastUpdate, tStamp = clearanceStatus.tStamp });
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
            var list = await statuses.Select(s => new { ClearanceStatusId = s.ClearanceStatusId, ClearanceStatus = s.ClearanceStatus }).OrderBy(s => s.ClearanceStatus).ToListAsync();
            return Json(list);
        }

        private async Task<DetailPageViewModel<PacClearanceStatus>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PacClearanceStatus>();
            viewModel.Detail = await _auxService.GetByIdAsync(id);

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentClearanceAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                //Lock record if status is CPI Disc Status, only allow super admin
                if (viewModel.Detail.CPIStatus && !User.IsSuper()) viewModel.CanEditRecord = viewModel.CanDeleteRecord = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;
            }
            return viewModel;
        }

        private async Task<DetailPageViewModel<PacClearanceStatus>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PacClearanceStatus>();
            viewModel.Detail = new PacClearanceStatus();

            viewModel.AddPatentClearanceAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetClearanceStatusList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "ClearanceStatus", "Description" }, requiredRelation);
        }

    }
}