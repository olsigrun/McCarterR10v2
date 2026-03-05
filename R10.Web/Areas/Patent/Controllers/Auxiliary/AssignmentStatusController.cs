using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessAuxiliary)]
    public class AssignmentStatusController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatAssignmentStatus> _viewModelService;
        private readonly IEntityService<PatAssignmentStatus> _auxService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "patAssignmentStatusDetail";

        public AssignmentStatusController(IAuthorizationService authService, IViewModelService<PatAssignmentStatus> viewModelService, IEntityService<PatAssignmentStatus> auxService,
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
                PageId = "patAssignmentStatusSearch",
                Title = _localizer["Assignment Status Search"].ToString(),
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
                PageId = "patAssignmentStatusSearchResults",
                Title = _localizer["Assignment Status Search Results"].ToString(),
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
                var statuses = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, statuses, "AssignmentStatus", "AssignmentStatusID");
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
                var entity = await _viewModelService.GetEntityByCode("AssignmentStatus", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.AssignmentStatusID, singleRecord = true, fromSearch = true });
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
                Title = _localizer["Assignment Status Detail"].ToString(),
                RecordId = detail.AssignmentStatusID,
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
            ViewBag.DownloadName = "Assignment Status Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel patAssignmentStatusPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patAssignmentStatusPrintModel, ReportType.PatAssignmentStatusPrintScreen).Result;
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
                Title = _localizer["New Assignment Status"].ToString(),
                RecordId = detail.AssignmentStatusID,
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

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _auxService.Delete(entity);

            return Ok();
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatAssignmentStatus patAssignmentStatus)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(patAssignmentStatus, patAssignmentStatus.AssignmentStatusID);

                if (patAssignmentStatus.AssignmentStatusID > 0)
                    await _auxService.Update(patAssignmentStatus);
                else
                    await _auxService.Add(patAssignmentStatus);

                return Json(patAssignmentStatus.AssignmentStatusID);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var patAssignmentStatus = await _auxService.GetByIdAsync(id);
            if (patAssignmentStatus == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = patAssignmentStatus.CreatedBy, dateCreated = patAssignmentStatus.DateCreated, updatedBy = patAssignmentStatus.UpdatedBy, lastUpdate = patAssignmentStatus.LastUpdate, tStamp = patAssignmentStatus.tStamp });
        }

        private async Task<DetailPageViewModel<PatAssignmentStatus>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatAssignmentStatus>();
            viewModel.Detail = await _auxService.GetByIdAsync(id);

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

        private async Task<DetailPageViewModel<PatAssignmentStatus>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatAssignmentStatus>();
            viewModel.Detail = new PatAssignmentStatus();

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

        public async Task<IActionResult> GetAssignmentStatusList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "AssignmentStatus", "Description" }, requiredRelation);
        }

        //todo: use GetAssignmentStatusList for consistency
        public IActionResult GetStatusList(string textProperty, string text, FilterType filterType, string requiredRelation = "")
        {
            var statuses = _auxService.QueryableList;
            statuses = QueryHelper.BuildCriteria(statuses, textProperty, text, filterType, requiredRelation);
            var list = statuses.Select(s => new { Status = s.AssignmentStatus, Description = s.Description }).OrderBy(s => s.Status).ToList();
            return Json(list);
        }
    }
}