using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.GeneralMatter;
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
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessAuxiliary)]
    public class AreaController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<GMArea> _viewModelService;
        private readonly IParentEntityService<GMArea, GMAreaCountry> _gmAreaService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "gmAreaDetail";

        public AreaController(
            IAuthorizationService authService, 
            IViewModelService<GMArea> viewModelService,
            IParentEntityService<GMArea, GMAreaCountry> gmAreaService,
            IStringLocalizer<SharedResource> localizer,
            IMapper mapper,
            IReportService reportService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _gmAreaService = gmAreaService;
            _localizer = localizer;
            _mapper = mapper;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "gmAreaSearch",
                Title = _localizer["Area Search"].ToString(),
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
                PageId = "gmAreaSearchResults",
                Title = _localizer["Area Search Results"].ToString(),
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
                var areas = _gmAreaService.QueryableList;
                if (mainSearchFilters.Count > 0)
                {
                    var country = mainSearchFilters.FirstOrDefault(f => f.Property == "Country");
                    if (country != null)
                    {
                        areas = areas.Where(w => w.GMAreaCountries.Any(a => EF.Functions.Like(a.GMCountry.Country, country.Value)));
                        mainSearchFilters.Remove(country);
                    }

                    var countryName = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryName");
                    if (countryName != null)
                    {
                        areas = areas.Where(w => w.GMAreaCountries.Any(a => EF.Functions.Like(a.GMCountry.CountryName, countryName.Value)));
                        mainSearchFilters.Remove(countryName);
                    }
                }
                areas = _viewModelService.AddCriteria(areas, mainSearchFilters);

                var result = await _viewModelService.CreateViewModelForGrid(request, areas, "Area", "AreaID");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<GMArea>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<GMArea>();

            viewModel.Detail = await _gmAreaService.GetByIdAsync(id);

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

            GMArea detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Area Detail"].ToString(),
                RecordId = detail.AreaID,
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

        private async Task<DetailPageViewModel<GMArea>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<GMArea>();
            viewModel.Detail = new GMArea();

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

            GMArea detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer["New Area"].ToString(),
                RecordId = detail.AreaID,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] GMArea area)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(area, area.AreaID);

                if (area.AreaID > 0)
                    await _gmAreaService.Update(area);
                else
                    await _gmAreaService.Add(area);

                return Json(area.AreaID);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.AuxiliaryCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var entity = await _gmAreaService.GetByIdAsync(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _gmAreaService.Delete(entity);

            return Ok();
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Area Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel gmAreaPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(gmAreaPrintModel, ReportType.GMAreaPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        public async Task<IActionResult> CountriesRead([DataSourceRequest] DataSourceRequest request, int areaId)
        {
            var result = (await _gmAreaService.ChildService.QueryableList.Where(ca => ca.AreaID == areaId).OrderBy(o => o.Country).ProjectTo<CountryAreaViewModel>().ToListAsync()).ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> CountriesUpdate(int areaId,
            [Bind(Prefix = "updated")]IEnumerable<CountryAreaViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<CountryAreaViewModel> added,
            [Bind(Prefix = "deleted")]IEnumerable<CountryAreaViewModel> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.AuxiliaryCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _gmAreaService.ChildService.Update(areaId, User.GetUserName(),
                    _mapper.Map<List<GMAreaCountry>>(updated),
                    _mapper.Map<List<GMAreaCountry>>(added),
                    _mapper.Map<List<GMAreaCountry>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                _localizer["Country has been saved successfully."].ToString() :
                _localizer["Countries have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.AuxiliaryCanDelete)]
        public async Task<IActionResult> CountryDelete([Bind(Prefix = "deleted")] CountryAreaViewModel deleted)
        {
            if (deleted.AreaCtryId > 0)
            {
                await _gmAreaService.ChildService.Update(deleted.AreaID, User.GetUserName(), new List<GMAreaCountry>(), new List<GMAreaCountry>(), new List<GMAreaCountry>() { _mapper.Map<GMAreaCountry>(deleted) });
                return Ok(new { success = _localizer["Country has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var entity = await _gmAreaService.GetByIdAsync(id);
            if (entity == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = entity.CreatedBy, dateCreated = entity.DateCreated, updatedBy = entity.UpdatedBy, lastUpdate = entity.LastUpdate, tStamp = entity.tStamp });
        }

        //search screen
        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_gmAreaService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetAreaList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_gmAreaService.QueryableList, request, property, text, filterType, new string[] { "AreaID", "Area", "Description" }, requiredRelation);
        }

        [HttpGet()]
        public IActionResult DetailLink(int? id)
        {
            if (id > 0)
            {
                return RedirectToAction(nameof(Detail), new { id = id, singleRecord = true, fromSearch = true });
            }
            else
            {
                return RedirectToAction(nameof(Add), new { fromSearch = true });
            }
        }
    }
}
