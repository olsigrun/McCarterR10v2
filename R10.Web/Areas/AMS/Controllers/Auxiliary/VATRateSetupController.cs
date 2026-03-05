using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.AMS;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Controllers.Auxiliary
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.CanAccessVATRateSetup)]
    public class VATRateSetupController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<AMSVATRate> _viewModelService;
        private readonly IAMSVATRateService _auxService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "amsVATRateSetupDetail";

        public VATRateSetupController(IAuthorizationService authService, 
            IViewModelService<AMSVATRate> viewModelService, 
            IAMSVATRateService auxService, 
            IStringLocalizer<SharedResource> localizer, 
            IReportService reportService)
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
                PageId = "amsVATRateSetupSearch",
                Title = _localizer["VAT Rate Setup Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                PageId = "amsVATRateSetupSearchResults",
                Title = _localizer["VAT Rate Setup Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                var queryable = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid<AMSVATRateSetupViewModel>(request, queryable, "Country", "VATRateId");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<AMSVATRateSetupViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<AMSVATRateSetupViewModel>
            {
                Detail = await _auxService.QueryableList
                                        .Where(s => s.VATRateId == id)
                                        .ProjectTo<AMSVATRateSetupViewModel>()
                                        .SingleOrDefaultAsync()
            };

            if (viewModel.Detail != null)
            {
                viewModel.AddAMSAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                //TODO: PRINT SCREEN REPORT
                viewModel.CanPrintRecord = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.EditScreenUrl = this.Url.Action("Detail", new { id = id });
                viewModel.SearchScreenUrl = this.Url.Action("Index");
            }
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

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["VAT Rate Setup Detail"].ToString(),
                RecordId = detail.VATRateId,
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

        private async Task<DetailPageViewModel<AMSVATRateSetupViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<AMSVATRateSetupViewModel>
            {
                Detail = new AMSVATRateSetupViewModel()
            };

            viewModel.AddAMSAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        [Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryModify)]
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
                Title = _localizer["New VAT Rate Setup"].ToString(),
                RecordId = detail.VATRateId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] AMSVATRate vatRate)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(vatRate, vatRate.VATRateId);

                if (vatRate.VATRateId > 0)
                    await _auxService.Update(vatRate);
                else
                    await _auxService.Add(vatRate);

                return Json(vatRate.VATRateId);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryCanDelete)]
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

        //TODO: PRINT SCREEN REPORT
        //[HttpGet]
        //public IActionResult Print()
        //{
        //    ViewBag.Url = Url.Action("Print");
        //    ViewBag.DownloadName = "VAT Rate Setup Print Screen";
        //    return View();
        //}

        //[HttpPost]
        //public IActionResult Print([FromBody] PrintViewModel model)
        //{
        //    if (ModelState.IsValid)
        //    {
        //        return _reportService.GetReport(model, ReportType.amsVATRateSetupPrintScreen).Result;
        //    }

        //    return BadRequest("Unhandled error.");
        //}

        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (!string.IsNullOrEmpty(id))
            {
                var entity = await _viewModelService.GetEntityByCode("Country", id);
                if (entity == null)
                    //return new RecordDoesNotExistResult();
                    return RedirectToAction(nameof(Add), new { fromSearch = true, name = id });
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.VATRateId, singleRecord = true, fromSearch = true });
            }
            else
            {
                return RedirectToAction(nameof(Add), new { fromSearch = true });
            }
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetVATCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "Country", "VATName" }, requiredRelation);
        }
    }
}
