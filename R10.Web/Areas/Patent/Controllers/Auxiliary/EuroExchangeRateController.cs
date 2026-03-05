using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.Extensions;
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
using R10.Web.Services;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessGermanRemuneration)]
    public class EuroExchangeRateController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatIREuroExchangeRate> _viewModelService;
        private readonly IEntityService<PatIREuroExchangeRate> _auxService;
        private readonly IChildEntityService<PatIREuroExchangeRate, PatIREuroExchangeRateYearly> _yearlyService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "patIREuroExchangeRateDetail";

        public EuroExchangeRateController(
            IAuthorizationService authService,
            IViewModelService<PatIREuroExchangeRate> viewModelService,
            IEntityService<PatIREuroExchangeRate> auxService,
            IChildEntityService<PatIREuroExchangeRate, PatIREuroExchangeRateYearly> yearlyService,
            IStringLocalizer<SharedResource> localizer,
            IReportService reportService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _auxService = auxService;
            _yearlyService = yearlyService;
            _localizer = localizer;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patIREuroExchangeRateSearch",
                Title = _localizer["Euro Exchange Rate Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.GermanRemunerationModify)).Succeeded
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
                PageId = "patIREuroExchangeRateSearchResults",
                Title = _localizer["Euro Exchange Rate Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.GermanRemunerationModify)).Succeeded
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
                var patIREuroExchangeRates = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, patIREuroExchangeRates, "CurrencyType", "ExchangeId");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<PatIREuroExchangeRate>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatIREuroExchangeRate>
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

            PatIREuroExchangeRate detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Euro Exchange Rate Detail"].ToString(),
                RecordId = detail.ExchangeId,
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

        private async Task<DetailPageViewModel<PatIREuroExchangeRate>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatIREuroExchangeRate>
            {
                Detail = new PatIREuroExchangeRate()
            };

            viewModel.AddPatentAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        [Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationModify)]
        public async Task<IActionResult> Add(bool fromSearch = false, string currencyType = "")
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            var page = await PrepareAddScreen();
            if (page.Detail == null)
                return RedirectToAction("Index");

            if (!string.IsNullOrEmpty(currencyType))
            {
                page.Detail.CurrencyType = currencyType;
            }

            PatIREuroExchangeRate detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer["New Exchange Rate"].ToString(),
                RecordId = detail.ExchangeId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatIREuroExchangeRate exchangeRate)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(exchangeRate, exchangeRate.ExchangeId);

                if (exchangeRate.ExchangeId > 0)
                    await _auxService.Update(exchangeRate);
                else
                    await _auxService.Add(exchangeRate);

                return Json(exchangeRate.ExchangeId);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationCanDelete)]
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

        private async Task<PatIREuroExchangeRate> GetById(int id)
        {
            return await _auxService.QueryableList.SingleOrDefaultAsync((c => c.ExchangeId == id));
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Exchange Rate Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel criteria)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(criteria, ReportType.PatIRExchangeRatePrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetEuroExchangeRateList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "ExchangeId", "CurrencyType", "ExchangeRate" }, requiredRelation);
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (!string.IsNullOrEmpty(id))
            {
                var entity = await _viewModelService.GetEntityByCode("ExchangeId", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.ExchangeId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true });
        }

        [HttpGet()]
        public IActionResult DetailLinkCT(string currencyType)
        {
            if (!string.IsNullOrEmpty(currencyType))
            {
                var entity = _auxService.QueryableList.FirstOrDefault(c=>c.CurrencyType== currencyType);
                if (entity == null)
                    return RedirectToAction(nameof(Add), new { fromSearch = true, currencyType=currencyType });
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.ExchangeId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true });
        }

        public IActionResult YearlyExchangeRatesRead([DataSourceRequest] DataSourceRequest request, int ExchangeId)
        {
            var details = _yearlyService.QueryableList.Where(d => d.ExchangeId == ExchangeId).ToList();
            return Json(details.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationModify)]
        public async Task<IActionResult> YearlyExchangeRatesUpdate([DataSourceRequest] DataSourceRequest request, int ExchangeId, [Bind(Prefix = "updated")] IList<PatIREuroExchangeRateYearly> updated,
            [Bind(Prefix = "new")] IList<PatIREuroExchangeRateYearly> added, [Bind(Prefix = "deleted")] IList<PatIREuroExchangeRateYearly> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.GermanRemunerationCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            await _yearlyService.Update(ExchangeId, User.GetUserName(),
                    updated,
                    added,
                    deleted
                    );
            var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                  _localizer["Exchange Rate has been saved successfully."].ToString() :
                  _localizer["Exchange Rates have been saved successfully"].ToString();
            return Ok(new { success = success });

        }


        [Authorize(Policy = PatentAuthorizationPolicy.GermanRemunerationCanDelete)]
        public async Task<IActionResult> YearlyExchangeRatesDelete([Bind(Prefix = "deleted")] PatIREuroExchangeRateYearly deleted)
        {
            if (deleted.YearlyId > 0)
            {
                await _yearlyService.Update(deleted.ExchangeId, User.GetUserName(), new List<PatIREuroExchangeRateYearly>(), new List<PatIREuroExchangeRateYearly>(), new List<PatIREuroExchangeRateYearly>() { deleted });
                return Ok(new { success = _localizer["Exchange Rate has been deleted successfully."].ToString() });
            }
            return Ok();
        }
    }
}
