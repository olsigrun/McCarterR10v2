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
using R10.Core.Helpers;
using R10.Core.Interfaces.DMS;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessAuxiliary)]
    public class DisclosureStatusController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<DMSDisclosureStatus> _viewModelService;
        private readonly IEntityService<DMSDisclosureStatus> _auxService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;
        private readonly IDisclosureService _disclosureService;
        

        private readonly string _dataContainer = "dmsDisclosureStatusDetail";

        public DisclosureStatusController(IAuthorizationService authService, 
            IViewModelService<DMSDisclosureStatus> viewModelService, 
            IEntityService<DMSDisclosureStatus> auxService,
            IStringLocalizer<SharedResource> localizer, 
            IReportService reportService,
            IDisclosureService disclosureService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _auxService = auxService;
            _localizer = localizer;
            _reportService = reportService;
            _disclosureService = disclosureService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "dmsDisclosureStatusSearch",
                Title = _localizer["Disclosure Status Search"].ToString(),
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
                PageId = "dmsDisclosureStatusSearchResults",
                Title = _localizer["Disclosure Status Search Results"].ToString(),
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
                var statuses = _viewModelService.AddCriteria(_disclosureService.DisclosureStatuses, mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, statuses, "DisclosureStatus", "DisclosureStatusId");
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
                var entity = await _viewModelService.GetEntityByCode("DisclosureStatus", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.DisclosureStatusId, singleRecord = true, fromSearch = true });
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
                Title = _localizer["Disclosure Status Detail"].ToString(),
                RecordId = detail.DisclosureStatusId,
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
            ViewBag.DownloadName = "Disclosure Status Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel dmsDisclosureStatusPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(dmsDisclosureStatusPrintModel, ReportType.DMSDisclosureStatusPrintScreen).Result;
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
                Title = _localizer["New Disclosure Status"].ToString(),
                RecordId = detail.DisclosureStatusId,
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
        public async Task<IActionResult> Save([FromBody] DMSDisclosureStatus disclosureStatus)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(disclosureStatus, disclosureStatus.DisclosureStatusId);

                if (disclosureStatus.DisclosureStatusId > 0)
                    await _auxService.Update(disclosureStatus);
                else
                    await _auxService.Add(disclosureStatus);

                return Json(disclosureStatus.DisclosureStatusId);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var disclosureStatus = await _auxService.GetByIdAsync(id);
            if (disclosureStatus == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = disclosureStatus.CreatedBy, dateCreated = disclosureStatus.DateCreated, updatedBy = disclosureStatus.UpdatedBy, lastUpdate = disclosureStatus.LastUpdate, tStamp = disclosureStatus.tStamp });
        }

        public async Task<IActionResult> GetStatusByLock(int lockRecord = 0)
        {
            // activeswitch: 0=inactive, 1=active, 2=all
            var statuses = _disclosureService.DisclosureStatuses;
            if (lockRecord != 2)
            {
                bool isLocked = (lockRecord == 1);
                //statuses = statuses.Where(s => s.LockRecord == isLocked);
            }
            var list = await statuses.Select(s => new { DisclosureStatus = s.DisclosureStatus }).OrderBy(s => s.DisclosureStatus).ToListAsync();
            return Json(list);
        }

        private async Task<DetailPageViewModel<DMSDisclosureStatus>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<DMSDisclosureStatus>();
            viewModel.Detail = await _auxService.GetByIdAsync(id);

            if (viewModel.Detail != null)
            {
                viewModel.AddDMSAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                //Lock record if status is CPI Disc Status, only allow super admin
                if (viewModel.Detail.CPIDiscStatus && !User.IsSuper()) viewModel.CanEditRecord = viewModel.CanDeleteRecord = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;
            }
            return viewModel;
        }

        private async Task<DetailPageViewModel<DMSDisclosureStatus>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<DMSDisclosureStatus>();
            viewModel.Detail = new DMSDisclosureStatus();

            viewModel.AddDMSAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_disclosureService.DisclosureStatuses, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetDisclosureStatusList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_disclosureService.DisclosureStatuses, request, property, text, filterType, new string[] { "DisclosureStatus", "Description" }, requiredRelation);
        }

        public async Task<IActionResult> GetDisclosureEditableStatusList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            //var list = _auxService.QueryableList.Where(s => s.CanEdit || s.CanRevertToEdit);
            var list = _disclosureService.DisclosureStatuses;
            return await GetPicklistData(list, request, property, text, filterType, new string[] { "DisclosureStatus", "Description" }, requiredRelation);
        }

        ////todo: use GetDisclosureStatusList for consistency
        //public async Task<IActionResult> GetDisclosureStatusList(string property, string text, FilterType filterType, string requiredRelation = "")
        //{
        //    var statuses = _auxService.QueryableList;
        //    statuses = QueryHelper.BuildCriteria(statuses, property, text, filterType, requiredRelation);
        //    var list = await statuses.Select(s => new { DisclosureStatus = s.DisclosureStatus, Description = s.Description }).OrderBy(s => s.DisclosureStatus).ToListAsync();
        //    return Json(list);
        //}
    }
}