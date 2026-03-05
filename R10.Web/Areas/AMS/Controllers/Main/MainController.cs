using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Core.Entities.Shared;
using Newtonsoft.Json;

namespace R10.Web.Areas.AMS.Controllers.Main
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
    public class MainController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IAMSMainService _amsMainService;
        private readonly IAMSMainViewModelService _amsMainViewModelService;
        private readonly IMultipleEntityService<PatOwnerApp> _patOwnerAppService;
        private readonly IMultipleEntityService<PatInventorApp> _patInventorAppService;
        private readonly IParentEntityService<PatTaxBase, PatTaxYear> _taxBaseService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "amsMainDetail";

        public MainController(
            IAuthorizationService authService,
            IAMSMainService amsMainService,
            IAMSMainViewModelService amsMainViewModelService,
            IMultipleEntityService<PatOwnerApp> patOwnerAppService,
            IMultipleEntityService<PatInventorApp> patInventorAppService,
            IParentEntityService<PatTaxBase, PatTaxYear> taxBaseService,
            IStringLocalizer<SharedResource> localizer,
            ISystemSettings<AMSSetting> amsSettings,
            IReportService reportService
            )
        {
            _authService = authService;
            _amsMainService = amsMainService;
            _amsMainViewModelService = amsMainViewModelService;
            _patOwnerAppService = patOwnerAppService;
            _patInventorAppService = patInventorAppService;
            _taxBaseService = taxBaseService;
            _localizer = localizer;
            _amsSettings = amsSettings;
            _reportService = reportService;
        }

        protected IQueryable<AMSMain> AMSMain => _amsMainService.QueryableList;
        public IActionResult Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "amsMainSearch",
                Title = _localizer["Annuity Search"].ToString(),
                CanAddRecord = false,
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
        public IActionResult Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "amsMainSearchResults",
                Title = _localizer["Annuity Search Results"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }
        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var ams = await _amsMainViewModelService.AddCriteria(mainSearchFilters, AMSMain, User.IsAMSIntegrated());
                var result = await _amsMainViewModelService.CreateViewModelForGrid(request, ams, User.GetAMSMapperConfig());
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<AMSMainDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<AMSMainDetailViewModel>();
            viewModel.Detail = await _amsMainViewModelService.CreateViewModel<AMSMainDetailViewModel>(id, User.GetAMSMapperConfig());

            if (viewModel.Detail != null)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.AMS);
                viewModel.AddAMSSecurityPolicies(hasRespOfficeFilter);
                if (hasRespOfficeFilter)
                {
                    await viewModel.ApplyDetailPagePermission(User, viewModel.Detail.CPIClientCode, _authService);
                }
                else
                {
                    await viewModel.ApplyDetailPagePermission(User, _authService);
                }

                var isAMSIntegrated = User.IsAMSIntegrated();

                var productPermission = new DetailPagePermission();
                if (await _amsMainService.IsProductsOn())
                {
                    //readon-only if isAMSIntegrated
                    //var canModifyProducts = (await _authService.AuthorizeAsync(User, isAMSIntegrated ? PatentAuthorizationPolicy.ProductsModify: AMSAuthorizationPolicy.ProductsModify)).Succeeded;
                    var canModifyProducts = isAMSIntegrated ? false : (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.ProductsModify)).Succeeded;

                    productPermission.CanAddRecord = canModifyProducts;
                    productPermission.CanEditRecord = canModifyProducts;
                    productPermission.CanDeleteRecord = isAMSIntegrated ? false : (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.ProductsCanDelete)).Succeeded; ;
                }
                ViewBag.ProductPermission = productPermission;

                var licenseePermission =  new DetailPagePermission();
                if (await _amsMainService.IsLicenseesOn())
                {
                    //readon-only if isAMSIntegrated
                    //if (isAMSIntegrated)
                    //{
                    //    var hasPatRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
                    //    licenseePermission.AddPatentSecurityPolicies(hasPatRespOfficeFilter);
                    //    if (hasPatRespOfficeFilter)
                    //        await licenseePermission.ApplyDetailPagePermission(User, viewModel.Detail.CountryApplicationRespOffice, _authService);
                    //    else
                    //        await licenseePermission.ApplyDetailPagePermission(User, _authService);
                    //}
                    //else
                    if (!isAMSIntegrated)
                    {
                        licenseePermission.AddAMSSecurityPolicies(hasRespOfficeFilter);
                        if (hasRespOfficeFilter)
                            await licenseePermission.ApplyDetailPagePermission(User, viewModel.Detail.CPIClientCode, _authService);
                        else
                            await licenseePermission.ApplyDetailPagePermission(User, _authService);
                    }
                }
                ViewBag.LicenseePermission = licenseePermission;

                //hide copy button
                viewModel.CanCopyRecord = false;
                viewModel.CanAddRecord = false;
                viewModel.CanDeleteRecord = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{id}";
                viewModel.Container = _dataContainer;

                //search screen and delete confirmation urls
                viewModel.SearchScreenUrl = Url.Action("Index");
                //viewModel.DeleteConfirmationUrl = Url.DeleteConfirmWithCodeLink();
            }
            return viewModel;
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                Guard.Against.NoRecordPermission(!Request.IsAjax());
                return RedirectToAction("Index");
            }

            var detail = page.Detail;
            detail.AllowTaxScheduleEdit = _amsMainService.AllowTaxScheduleEdit(detail.Country);
            detail.IsDataOverride = await _amsMainService.IsDataOverride();

            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Annuity Detail"].ToString(),
                RecordId = id,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail,
                BeforeSubmit = "amsMainPage.getTaxSchedChangeReason"
            };

            if (Request.IsAjax())
            {
                if (!singleRecord && !fromSearch)
                    model.Page = PageType.DetailContent;

                return PartialView("Index", model);
            }

            return View("Index", model);
        }

        [HttpGet()]
        public IActionResult DetailLink(int id)
        {
            if (id > 0)
            {
                return RedirectToAction(nameof(Detail), new { id = id, singleRecord = true, fromSearch = true });
            }
            else
            {
                return RedirectToAction("Index");
            }
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] AMSMainDetailViewModel viewModel)
        {
            Guard.Against.UnAuthorizedAccess(viewModel.AnnID > 0);

            if (ModelState.IsValid)
            {
                var amsMain = _amsMainViewModelService.ConvertViewModelToAMSMain(viewModel);
                UpdateEntityStamps(amsMain, amsMain.AnnID);
                await _amsMainService.Update(amsMain, viewModel.TaxSchedChangeReason);

                return Json(amsMain.AnnID);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [ValidateAntiForgeryToken]
        public Microsoft.AspNetCore.Mvc.PartialViewResult GetTaxScheduleHistory(int annId)
        {
            ViewData.Model = annId;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_TaxScheduleHistory",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Annuities Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] AMSMainPrintScreenCriteriaViewModel amsMainPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(amsMainPrintModel, ReportType.AMSMainDetailPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        public async Task<IActionResult> GetTaxScheduleHistoryData([DataSourceRequest] DataSourceRequest request, int id)
        {
            var model = await _amsMainService.GetTaxScheduleHistory(id);
            return Json(model.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(AMSMain, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(AMSMain.ProjectTo<ClientListViewModel>(User.GetAMSMapperConfig()), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetClientNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            if (User.IsAMSIntegrated())
                return await GetPicklistData(AMSMain.Select(m => new ClientListViewModel { ClientName = m.CountryApplication == null ? m.Client.ClientName : m.CountryApplication.Invention.Client.ClientName }), request, property, text, filterType, requiredRelation, false);

            return await GetPicklistData(AMSMain.Select(m => new ClientListViewModel { ClientName = m.Client.ClientName }), request, property, text, filterType, requiredRelation, false);

            //return await GetPicklistData(AMSMain.ProjectTo<ClientListViewModel>(User.GetAMSMapperConfig()), request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetClientRefList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var list = AMSMain.ProjectTo<ClientRefListViewModel>(await _amsSettings.GetSetting(), User.GetAMSMapperConfig());
            return await GetPicklistData(list, request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAgentList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(AMSMain.ProjectTo<AgentListViewModel>(User.GetAMSMapperConfig()), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAgentNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            if (User.IsAMSIntegrated())
                return await GetPicklistData(AMSMain.Select(m => new AgentListViewModel { AgentName = m.CountryApplication == null ? m.Agent.AgentName : m.CountryApplication.Agent.AgentName }), request, property, text, filterType, requiredRelation, false);

            return await GetPicklistData(AMSMain.Select(m => new AgentListViewModel { AgentName = m.Agent.AgentName }), request, property, text, filterType, requiredRelation, false);

            //return await GetPicklistData(AMSMain.ProjectTo<AgentListViewModel>(User.GetAMSMapperConfig()), request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(AMSMain.ProjectTo<AttorneyListViewModel>(User.GetAMSMapperConfig()), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAttorneyNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            if (User.IsAMSIntegrated())
                return await GetPicklistData(AMSMain.Select(m => new AttorneyListViewModel { AttorneyName = m.CountryApplication == null ? m.Attorney.AttorneyName : m.CountryApplication.Invention.Attorney1.AttorneyName }), request, property, text, filterType, requiredRelation, false);

            return await GetPicklistData(AMSMain.Select(m => new AttorneyListViewModel { AttorneyName = m.Attorney.AttorneyName }), request, property, text, filterType, requiredRelation, false);

            //return await GetPicklistData(AMSMain.ProjectTo<AttorneyListViewModel>(User.GetAMSMapperConfig()), request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetOwnerNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            if (!User.IsAMSIntegrated())
                return await GetPicklistData(request, property, text, filterType, requiredRelation);

            //TODO: USE QUERYABLELIST WITHOUT ENTITY FILTER
            var appOwners = _patOwnerAppService.QueryableListWithEntityFilter.Where(o => o.CountryApplication.AMSMain.AnnID != null).Select(o => new { CPIOwner = o.Owner.OwnerName }).Distinct();
            var amsOwners = AMSMain.Where(m => m.CountryApplication == null).Select(o => new { CPIOwner = o.CPIOwner }).Distinct();
            var list = appOwners.Union(amsOwners);

            return await GetPicklistData(list, request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetInventorNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            if (!User.IsAMSIntegrated())
                return await GetPicklistData(request, property, text, filterType, requiredRelation);

            //TODO: USE QUERYABLELIST WITHOUT ENTITY FILTER
            var appInventors = _patInventorAppService.QueryableListWithEntityFilter.Where(i => i.CountryApplication.AMSMain.AnnID != null).Select(i => new { CPIInventors = Convert.ToString(i.InventorAppInventor.Inventor) }).Distinct();
            var amsInventors = AMSMain.Where(m => m.CountryApplication == null).Select(i => new { CPIInventors = Convert.ToString(i.CPIInventors) }).Distinct();
            var list = appInventors.Union(amsInventors);

            return await GetPicklistData(list, request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(AMSMain.ProjectTo<CountryLookupViewModel>(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCPITitleList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            if (User.IsAMSIntegrated())
                return await GetPicklistData(AMSMain.Select(m => new { CPITitle = m.CountryApplication == null ? m.CPITitle : m.CountryApplication.AppTitle }), request, property, text, filterType, requiredRelation, false);

            return await GetPicklistData(request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetUSTaxScheduleList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_taxBaseService.QueryableList.Select(t => new { CPITaxSchedule = t.TaxSchedule }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> Email(int id)
        {
            var cpiClientCode = await _amsMainService.QueryableList.Where(m => m.AnnID == id).Select(m => m.CPIClientCode).FirstOrDefaultAsync();
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.AMS);
            var canEmail = !string.IsNullOrEmpty(cpiClientCode) && (User.IsAdmin() || !(hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, cpiClientCode, AMSAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.LimitedRead)).Succeeded));

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.AMS,
                ScreenCode = "AMS-QEMail",
                ParentScreenName = ScreenName.AmsMain,
                ParentKey = "AnnId",
                ParentId = id,
                RoleLink = id.ToString()
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "A", screenCode = "AMS-QEMail", parentScreenName = ScreenName.AmsMain, parentId = id, parentKey = "AnnId", roleLink = id }); //, parentTable = "PI", includeImages = true, roleLink = $"PI,{id}" });
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var invention = await _amsMainService.GetByIdAsync(id);
            if (invention == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = invention.CreatedBy, dateCreated = invention.DateCreated, updatedBy = invention.UpdatedBy, lastUpdate = invention.LastUpdate, tStamp = invention.tStamp });
        }
    }
}