using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services;

namespace R10.Web.Areas.AMS.Controllers.Auxiliary
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.CanAccessAuxiliary)]
    public class AreaController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatArea> _viewModelService;
        private readonly IParentEntityService<PatArea,PatAreaCountry> _patAreaService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "patAreaDetail";

        public AreaController(
            IAuthorizationService authService, 
            IViewModelService<PatArea> viewModelService, 
            IParentEntityService<PatArea, PatAreaCountry> patAreaService,
            IStringLocalizer<SharedResource> localizer,
            IMapper mapper,
            IReportService reportService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _patAreaService = patAreaService;
            _localizer = localizer;
            _mapper = mapper;
            _reportService = reportService;
        }
        
        [Authorize(Policy = AMSAuthorizationPolicy.IsStandalone)]
        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patAreaSearch",
                Title = _localizer["Area Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.AuxiliaryModify)).Succeeded
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        [Authorize(Policy = AMSAuthorizationPolicy.IsStandalone)]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "patAreaSearchResults",
                Title = _localizer["Area Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.AuxiliaryModify)).Succeeded
            };

            return PartialView("Index", model);
        }

        [HttpGet]
        [Authorize(Policy = AMSAuthorizationPolicy.IsStandalone)]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var areas = _patAreaService.QueryableList;
                if (mainSearchFilters.Count > 0)
                {
                    var country = mainSearchFilters.FirstOrDefault(f => f.Property == "Country");
                    if (country != null)
                    {
                        areas = areas.Where(w => w.PatAreaCountries.Any(a => EF.Functions.Like(a.AreaCountry.Country, country.Value)));
                        mainSearchFilters.Remove(country);
                    }

                    var countryName = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryName");
                    if (countryName != null)
                    {
                        areas = areas.Where(w => w.PatAreaCountries.Any(a => EF.Functions.Like(a.AreaCountry.CountryName, countryName.Value)));
                        mainSearchFilters.Remove(countryName);
                    }
                }
                areas = _viewModelService.AddCriteria(areas, mainSearchFilters);

                var result = await _viewModelService.CreateViewModelForGrid(request, areas, "Area", "AreaID");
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

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Area Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel patAreaPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patAreaPrintModel, ReportType.PatAreaPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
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
                Title = _localizer["New Area"].ToString(),
                RecordId = detail.AreaID,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var entity = await _patAreaService.GetByIdAsync(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _patAreaService.Delete(entity);

            return Ok();
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatArea patArea)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(patArea, patArea.AreaID);

                if (patArea.AreaID > 0)
                    await _patAreaService.Update(patArea);
                else
                    await _patAreaService.Add(patArea);

                return Json(patArea.AreaID);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var patArea = await _patAreaService.GetByIdAsync(id);
            if (patArea == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = patArea.CreatedBy, dateCreated = patArea.DateCreated, updatedBy = patArea.UpdatedBy, lastUpdate = patArea.LastUpdate, tStamp = patArea.tStamp });
        }

        public async Task<IActionResult> GetAreasWithCountryApplications(string property, string text, FilterType filterType)
        {
             var areas = _patAreaService.QueryableList.Where(a => a.PatAreaCountries.Any(ac=>ac.AreaCountry.CountryApplications.Any()));
            var result = await QueryHelper.GetPicklistDataAsync(areas, property, text, filterType);
            return Json(result);
        }

        private async Task<DetailPageViewModel<PatArea>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatArea>();
            viewModel.Detail = await _patAreaService.GetByIdAsync(id);

            if (viewModel.Detail != null)
            {
                viewModel.AddAMSAuxiliarySecurityPolicies();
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

        private async Task<DetailPageViewModel<PatArea>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatArea>();
            viewModel.Detail = new PatArea();

            viewModel.AddAMSAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        public async Task<IActionResult> CountriesRead([DataSourceRequest] DataSourceRequest request, int areaId)
        {
            var result = (await _patAreaService.ChildService.QueryableList.Where(ca => ca.AreaID == areaId).OrderBy(o => o.Country).ProjectTo<CountryAreaViewModel>().ToListAsync()).ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> CountriesUpdate(int areaId,
            [Bind(Prefix = "updated")]IEnumerable<CountryAreaViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<CountryAreaViewModel> added,
            [Bind(Prefix = "deleted")]IEnumerable<CountryAreaViewModel> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.AuxiliaryCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _patAreaService.ChildService.Update(areaId, User.GetUserName(),
                    _mapper.Map<List<PatAreaCountry>>(updated),
                    _mapper.Map<List<PatAreaCountry>>(added),
                    _mapper.Map<List<PatAreaCountry>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                _localizer["Country has been saved successfully."].ToString() :
                _localizer["Countries have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryCanDelete)]
        public async Task<IActionResult> CountryDelete([Bind(Prefix = "deleted")] CountryAreaViewModel deleted)
        {
            if (deleted.AreaCtryId > 0)
            {
                await _patAreaService.ChildService.Update(deleted.AreaID, User.GetUserName(), new List<PatAreaCountry>(), new List<PatAreaCountry>(), new List<PatAreaCountry>() { _mapper.Map<PatAreaCountry>(deleted) });
                return Ok(new { success = _localizer["Country has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_patAreaService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetAreaList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_patAreaService.QueryableList, request, property, text, filterType, new string[] { "AreaID", "Area", "Description" }, requiredRelation);
        }

        [HttpGet()]
        public IActionResult DetailLink(int? id)
        {
            if (User.IsAMSIntegrated())
                return RedirectToAction("DetailLink", "Area", new { Area = "Patent", id = id });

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