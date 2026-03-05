using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities.Trademark;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Entities;
using R10.Web.Services;
using Microsoft.EntityFrameworkCore;
using Newtonsoft.Json;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Shared;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkConflictController : BaseController
    {

        protected readonly ITmkConflictService _conflictService;
        private readonly IAuthorizationService _authService;
        private readonly ITmkConflictViewModelService _conflictViewModelService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "conflictDetail";

        public TmkConflictController(
                ITmkConflictService conflictService,
                IAuthorizationService authService,
                ITmkConflictViewModelService conflictViewModelService,
                IReportService reportService,
                IStringLocalizer<SharedResource> localizer
                )
        {
            _conflictService = conflictService;
            _authService = authService;
            _conflictViewModelService = conflictViewModelService;
            _localizer = localizer;
            _reportService = reportService;
        }

        protected IQueryable<TmkConflict> TmkConflicts => _conflictService.TmkConflicts;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "TmkConflictSearch",
                Title = _localizer["Conflict/Opposition Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }


        [HttpGet()]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "tmkConflictSearchResults",
                Title = _localizer["Conflict/Opposition Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var conflicts = _conflictViewModelService.AddCriteria(mainSearchFilters, TmkConflicts);
                var result = await _conflictViewModelService.CreateViewModelForGrid(request, conflicts);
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
            var page = await PrepareEditScreen(TmkConflicts, id);
            if (page.Detail == null)
            {
                Guard.Against.NoRecordPermission(!Request.IsAjax());
                return RedirectToAction("Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Conflict/Opposition Detail"].ToString(),
                RecordId = id,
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
            ViewBag.DownloadName = "Conflict Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] TmkConflictPrintViewModel tmkConflictPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(tmkConflictPrintModel, ReportType.TmkConflictPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add(bool fromSearch = false, int parentId = 0)
        {
            //if (!Request.IsAjax())
            //    return RedirectToAction("Index");

            var page = await PrepareAddScreen(parentId);
            if (page.Detail == null)
                return RedirectToAction("Index");

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,    //container name
                Title = _localizer["New Conflict"].ToString(),
                RecordId = detail.ConflictId,
                //SingleRecord = singleRecord || !Request.IsAjax(),
                //ActiveTab = tab,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        public async Task<IActionResult> Email(int id)
        {
            var conflict = await _conflictViewModelService.CreateViewModelForDetailScreen(id);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            var canEmail = User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, conflict.RespOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = "Conf-QEmail",
                ParentScreenName = ScreenName.TmkConflict,
                ParentKey = "ConflictId",
                ParentId = id,
                ParentTable = "T",
                IncludeImages = false,
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "T", screenCode = "Conf-QEmail", parentScreenName = ScreenName.TmkConflict, parentKey = "CostTrackId", parentId = id, parentTable = "T", includeImages = true });
        }

        //standardize method signature to simplify ajax call
        [Authorize(Policy = TrademarkAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            await _conflictService.DeleteConflict(new TmkConflict { ConflictId = id, tStamp = System.Convert.FromBase64String(tStamp) });
            return Ok();
        }


        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] TmkConflictDetailViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                var conflict = _conflictViewModelService.ConvertViewModelToConflict(viewModel);
                UpdateEntityStamps(conflict, conflict.ConflictId);

                if (conflict.ConflictId > 0)
                    await _conflictService.UpdateConflict(conflict);
                else
                    await _conflictService.AddConflict(conflict);

                return Json(conflict.ConflictId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.RemarksOnlyModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] TmkConflictDetailViewModel viewModel)
        {
            var conflict = await _conflictService.GetByIdAsync(viewModel.ConflictId);
            if (conflict != null)
            {
                conflict.Remarks = viewModel.Remarks;
                conflict.tStamp = viewModel.tStamp;
                UpdateEntityStamps(conflict, conflict.ConflictId);

                await _conflictService.UpdateConflict(conflict);
                return Json(conflict.ConflictId);
            }
            return new NoRecordFoundResult();
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var tmkConflict = await _conflictService.GetByIdAsync(id);
            if (tmkConflict == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = tmkConflict.CreatedBy, dateCreated = tmkConflict.DateCreated, updatedBy = tmkConflict.UpdatedBy, lastUpdate = tmkConflict.LastUpdate, tStamp = tmkConflict.tStamp });
        }

        public async Task<IActionResult> UpdateRecordStamps(int id)
        {
            var tmkConflict = await _conflictService.GetByIdAsync(id);
            if (tmkConflict != null)
            {
                tmkConflict.UpdatedBy = User.GetUserName();
                tmkConflict.LastUpdate = DateTime.Now;
                await _conflictService.UpdateConflict(tmkConflict);
            }

            return Ok();
        }

        private async Task<DetailPageViewModel<TmkConflictDetailViewModel>> PrepareAddScreen(int parentId)
        {
            var viewModel = new DetailPageViewModel<TmkConflictDetailViewModel>();
            viewModel.Detail = await _conflictViewModelService.CreateViewModelForDetailScreen(0);

            if (parentId > 0)
            {
                var detail = await _conflictViewModelService.TmkInfo.Where(ca => ca.TmkId == parentId).ProjectTo<TmkConflictDetailViewModel>().SingleOrDefaultAsync();
                if (detail != null)
                {
                    viewModel.Detail = detail;
                }
            }

            viewModel.AddTrademarkSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        private async Task<DetailPageViewModel<TmkConflictDetailViewModel>> PrepareEditScreen(IQueryable<TmkConflict> conflicts, int id)
        {
            var viewModel = new DetailPageViewModel<TmkConflictDetailViewModel>();
            viewModel.Detail = await _conflictViewModelService.CreateViewModelForDetailScreen(id);

            if (viewModel.Detail != null)
            {
                viewModel.AddTrademarkSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy button
                viewModel.CanCopyRecord = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{id}";
                viewModel.Container = _dataContainer;

                //search screen and delete confirmation urls
                viewModel.SearchScreenUrl = Url.Action("Index");
                viewModel.DeleteConfirmationUrl = Url.DeleteConfirmWithCodeLink();
            }
            return viewModel;
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> CaseNumberSearchValueMapper(string value)
        {
            var result = await _conflictViewModelService.CaseNumberSearchValueMapper(TmkConflicts, value);
            return Json(result);
        }

        public async Task<IActionResult> GetTmkInfo(string caseNumber, string country, string subCase)
        {

            if (string.IsNullOrEmpty(subCase))
                subCase = "";

            var trademarks = await _conflictViewModelService.GetTmkInfoList(caseNumber, country, subCase);
            return Json(trademarks);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(TmkConflicts, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetCaseTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(TmkConflicts.Select(c => new { CaseType = c.TmkTrademark.CaseType }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetTrademarkNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(TmkConflicts.Select(c => new { TrademarkName = c.TmkTrademark.TrademarkName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var countries = TmkConflicts.Select(c => new { Country = c.Country, CountryName = c.TmkCountry.CountryName });
            return await GetPicklistData(countries, request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetTmkCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", string caseNumber = "")
        {
            var countries = _conflictViewModelService.TmkInfo.Where(ca => ca.CaseNumber == caseNumber).ProjectTo<CountryLookupViewModel>();
            return await GetPicklistData(countries, request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetTmkSubCaseList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", string caseNumber = "", string country = "")
        {
            return await GetPicklistData(_conflictViewModelService.TmkInfo.Where(ca => ca.CaseNumber == caseNumber && ca.Country == country), request, property, text, filterType, requiredRelation, true);
        }

        //------------------------------------------------------------
        #region Conflict Grid on Trademark screen
        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int tmkId)
        {
            var result = (await _conflictService.GetByParentIdAsync(tmkId)).ToDataSourceResult(request);
            return Json(result);
        }
        #endregion

        //zoom from trademark
        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id, int parentId)
        {
            if (id > 0)
            {
                var tmkConflict = await _conflictService.GetByIdAsync(id);
                if (tmkConflict == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = tmkConflict.ConflictId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true, parentId = parentId });
        }
    }
}
