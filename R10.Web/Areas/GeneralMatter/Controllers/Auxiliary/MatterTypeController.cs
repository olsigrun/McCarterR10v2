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
using R10.Core.Entities.GeneralMatter;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessAuxiliary)]
    public class MatterTypeController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IEntityService<GMMatterType> _auxService;
        private readonly IViewModelService<GMMatterType> _viewModelService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "gmMatterTypeDetail";

        public MatterTypeController(
            IAuthorizationService authService,
            IEntityService<GMMatterType> auxService,
            IViewModelService<GMMatterType> viewModelService,
            IReportService reportService,
            IStringLocalizer<SharedResource> localizer)
        {
            _authService = authService;
            _auxService = auxService;
            _viewModelService = viewModelService;
            _localizer = localizer;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "gmMatterTypeSearch",
                Title = _localizer["Matter Type Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                PageId = "gmMatterTypeSearchResults",
                Title = _localizer["Matter Type Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                var matterTypes = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, matterTypes, "MatterType", "MatterTypeID");
                return Json(result);
            }

            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<GMMatterType>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<GMMatterType>();

            viewModel.Detail = await _auxService.GetByIdAsync(id);

            if (viewModel.Detail != null)
            {
                viewModel.AddGeneralmatterAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
            }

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

            GMMatterType detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Matter Type Detail"].ToString(),
                RecordId = detail.MatterTypeID,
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

        private async Task<DetailPageViewModel<GMMatterType>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<GMMatterType>();
            viewModel.Detail = new GMMatterType();

            viewModel.AddGeneralmatterAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> Add(bool fromSearch = false)
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            var page = await PrepareAddScreen();
            if (page.Detail == null)
                return RedirectToAction("Index");

            GMMatterType detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer["New Matter Type"].ToString(),
                RecordId = detail.MatterTypeID,
                //SingleRecord = singleRecord || !Request.IsAjax(),
                //ActiveTab = tab,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] GMMatterType matterType)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(matterType, matterType.MatterTypeID);
                
                if (matterType.MatterTypeID > 0)
                    await _auxService.Update(matterType);
                else
                    await _auxService.Add(matterType);

                return Json(matterType.MatterTypeID);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.AuxiliaryCanDelete)]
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

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Matter Type Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel gmMatterTypePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(gmMatterTypePrintModel, ReportType.GMMatterTypePrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        //search screen
        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        //lookup from gm
        public async Task<IActionResult> GetMatterTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "MatterTypeID", "MatterType", "Description" }, requiredRelation);
        }

        //zoom from gm
        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (id != null && id.Length > 0)
            {
                var entity = await _viewModelService.GetEntityByCode("MatterType", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.MatterTypeID, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true });
        }

        public async Task<IActionResult> GetActiveMatterTypeList()
        {
            var caseTypes = _auxService.QueryableList.Where(c => c.GMMatters.Any(tmk => tmk.GMMatterStatus.ActiveSwitch == true));
            var list = await caseTypes.Select(c => new { MatterTypeID = c.MatterTypeID, MatterType = c.MatterType, Description = c.Description }).OrderBy(c => c.MatterType).ToListAsync();

            return Json(list);
        }
    }
}