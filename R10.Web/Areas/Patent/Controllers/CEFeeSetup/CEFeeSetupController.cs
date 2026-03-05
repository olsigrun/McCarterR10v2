using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Kendo.Mvc.Extensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Security;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using AutoMapper.QueryableExtensions;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Core.Helpers;
using ActiveQueryBuilder.Core;
using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Mvc.Rendering;
using Newtonsoft.Json;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostEstimator)]
    public class CEFeeSetupController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatCEFee> _viewModelService;
        private readonly IParentEntityService<PatCEFee, PatCEFeeDetail> _feeService;
        private readonly IEntityService<PatCaseType> _patCaseTypeService;
        private readonly IStringLocalizer<CostEstimatorResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "ceFeeSetupDetail";

        public CEFeeSetupController(
            IAuthorizationService authService, 
            IViewModelService<PatCEFee> viewModelService,
            IParentEntityService<PatCEFee, PatCEFeeDetail> feeService,
            IEntityService<PatCaseType> patCaseTypeService,
            IStringLocalizer<CostEstimatorResource> localizer,
            IReportService reportService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _feeService = feeService;
            _patCaseTypeService = patCaseTypeService;
            _localizer = localizer;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "ceFeeSetupSearch",
                Title = _localizer["Fee Setup Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CostEstimatorModify)).Succeeded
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
                PageId = "ceFeeSetupSearchResults",
                Title = _localizer["Fee Setup Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CostEstimatorModify)).Succeeded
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
                var ceFees = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, ceFees, "CEFeeSetupName", "FeeSetupId");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<PatCEFee>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatCEFee>();
            viewModel.Detail = await _feeService.QueryableList.SingleOrDefaultAsync(m => m.FeeSetupId == id);

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentCostEstimatorSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                //hide print button
                viewModel.CanPrintRecord = true;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;
            }
            return viewModel;
        }

        private async Task<DetailPageViewModel<PatCEFee>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatCEFee>();
            viewModel.Detail = new PatCEFee();

            viewModel.AddPatentCostEstimatorSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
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
                Title = _localizer["Fee Setup Detail"].ToString(),
                RecordId = detail.FeeSetupId,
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

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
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
                Title = _localizer["New Fee Setup"].ToString(),
                RecordId = detail.FeeSetupId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatCEFee ceFee)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(ceFee, ceFee.FeeSetupId);

                if (ceFee.FeeSetupId > 0)
                    await _feeService.Update(ceFee);
                else
                    await _feeService.Add(ceFee);

                return Json(ceFee.FeeSetupId);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var entity = await _feeService.GetByIdAsync(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _feeService.Delete(entity);

            return Ok();
        }


        #region Fee Detail
        public async Task<IActionResult> FeeDetailRead([DataSourceRequest] DataSourceRequest request, int feeSetupId)
        {           
            var result = await _feeService.ChildService.QueryableList.Where(p => p.FeeSetupId == feeSetupId).ToListAsync();
            return Json(result.ToDataSourceResult(request));            
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> FeeDetailUpdate(int feeSetupId,
            [Bind(Prefix = "updated")] IEnumerable<PatCEFeeDetail> updated,
            [Bind(Prefix = "new")] IEnumerable<PatCEFeeDetail> added,
            [Bind(Prefix = "deleted")] IEnumerable<PatCEFeeDetail> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CostEstimatorCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                foreach(var item in updated)
                {
                    item.EntityStatus = String.IsNullOrEmpty(item.EntityStatus) ? "" : item.EntityStatus;
                }
                foreach (var item in added)
                {
                    item.EntityStatus = String.IsNullOrEmpty(item.EntityStatus) ? "" : item.EntityStatus;
                }

                await _feeService.ChildService.Update(feeSetupId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                _localizer["Fee Detail has been saved successfully."].ToString() :
                _localizer["Fee Details have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorCanDelete)]
        public async Task<IActionResult> FeeDetailDelete([Bind(Prefix = "deleted")] PatCEFeeDetail deleted)
        {
            if (deleted.FeeDetailId > 0)
            {
                await _feeService.ChildService.Update(deleted.FeeSetupId, User.GetUserName(), new List<PatCEFeeDetail>(), new List<PatCEFeeDetail>(), new List<PatCEFeeDetail>() { deleted });
                return Ok(new { success = _localizer["Fee Detail has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        #endregion

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var ceFee = await _feeService.GetByIdAsync(id);
            if (ceFee == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = ceFee.CreatedBy, dateCreated = ceFee.DateCreated, updatedBy = ceFee.UpdatedBy, lastUpdate = ceFee.LastUpdate, tStamp = ceFee.tStamp });
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (!string.IsNullOrEmpty(id))
            {
                var entity = await _viewModelService.GetEntityByCode("CEFeeSetupName", id);
                if (entity == null)
                    //return new RecordDoesNotExistResult();
                    return RedirectToAction(nameof(Add), new { fromSearch = true, name = id });
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.FeeSetupId, singleRecord = true, fromSearch = true });
            }
            else
            {
                return RedirectToAction(nameof(Add), new { fromSearch = true });
            }
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_feeService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetFeeSetupList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_feeService.QueryableList, request, property, text, filterType, new string[] { "CEFeeSetupName", "Description" }, requiredRelation);
        }

        public async Task<IActionResult> GetCaseTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_patCaseTypeService.QueryableList, request, property, text, filterType, new string[] { "CaseType", "Description" }, requiredRelation);
        }

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Fee Setup Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(viewModel, ReportType.PatCEFeeSetupPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }
    }
}
