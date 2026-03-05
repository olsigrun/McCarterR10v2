using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using R10.Core.Interfaces;
using Microsoft.EntityFrameworkCore;
using R10.Web.Services;
using R10.Core.Interfaces.DMS;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class InventorController : BaseController
    {
        private readonly IAuthorizationService _authService;
        //private readonly IEntityService<PatInventor> _inventorService;
        private readonly IPatInventorService _inventorService;
        private readonly IViewModelService<PatInventor> _viewModelService;
        private readonly IEntityService<PatInventorAppAward> _awardService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ICountryLookupViewModelService _countryLookupService;
        private readonly IReportService _reportService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IDisclosureService _disclosureService;

        private readonly string _dataContainer = "patInventorDetails";

        public InventorController(IAuthorizationService authService, IPatInventorService inventorService, IViewModelService<PatInventor> viewModelService, IStringLocalizer<SharedResource> localizer, ICountryLookupViewModelService countryLookupService,
            IReportService reportService, IEntityService<PatInventorAppAward> awardService, ISystemSettings<PatSetting> settings, IDisclosureService disclosureService)
        {
            _authService = authService;
            _inventorService = inventorService;
            _viewModelService = viewModelService;
            _localizer = localizer;
            _countryLookupService = countryLookupService;
            _reportService = reportService;
            _awardService = awardService;
            _settings = settings;
            _disclosureService = disclosureService;
        }

        protected IQueryable<PatInventor> Inventors => _inventorService.QueryableList;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patInventorSearch",
                Title = _localizer["Inventor Search"].ToString(),
                CanAddRecord = await CanAddRecord()
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpGet()]
        public IActionResult DetailLink(int? id)
        {
            if (id > 0)
            {
                return RedirectToAction(nameof(Detail), new { id = id, singleRecord = true, fromSearch = true });
            }
            return Ok();
            //else
            //{
            //    return RedirectToAction(nameof(Add), new { fromSearch = true });
            //}
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                Guard.Against.NoRecordPermission(!Request.IsAjax());
                return RedirectToAction("Index");
                //return RedirectToAction("~/Areas/Patent/Controllers/Inventor/Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Inventor Detail"].ToString(),
                RecordId = detail.InventorID,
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
                //return RedirectToAction("~/Areas/Patent/Controllers/Inventor/Detail", new { id = id, singleRecord = singleRecord, fromSearch = fromSearch, tab = tab});
            }

            return View("Index", model);
            //return RedirectToAction("~/Areas/Patent/Controllers/Inventor/Index");
        }

        private async Task<DetailPageViewModel<PatInventorDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatInventorDetailViewModel>();
            viewModel.Detail = await Inventors.ProjectTo<PatInventorDetailViewModel>().FirstOrDefaultAsync(a => a.InventorID == id);

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //do not allow add if user entity filter type is inventor
                //user won't be able to access new record
                //viewModel.CanAddRecord = await CanAddRecord();
                viewModel.CanAddRecord = false;

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                //only aux modify can edit or inventor himself can edit his own record
                var userInventorId = await _disclosureService.GetUserInventorId();
                viewModel.CanEditRecord = ((await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryModify)).Succeeded) || (User.GetEntityFilterType() == CPiEntityType.Inventor && userInventorId == id);
                viewModel.CanSearch = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;
            }
            return viewModel;
        }

        private async Task<bool> CanAddRecord()
        {
            //do not allow add if user entity filter type is inventor
            //user won't be able to access new record
            return (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryModify)).Succeeded &&
                User.GetEntityFilterType() != CPiEntityType.Inventor;
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatInventor inventor)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(inventor, inventor.InventorID);

                if (inventor.InventorID > 0)
                    await _inventorService.Update(inventor);
                else
                    await _inventorService.Add(inventor);

                return Json(inventor.InventorID);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpGet]
        public async Task<IActionResult> Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.IsAwardOn = (await _settings.GetSetting()).IsInventorAwardOn;
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PatInventorPrintViewModel patInventorPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patInventorPrintModel, ReportType.PatInventorPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var countries = _countryLookupService.Countries
                                    .Distinct().OrderBy(property)
                                    .BuildCriteria(property, text, filterType);
            return await GetPicklistData(countries, request);
        }
    }
}