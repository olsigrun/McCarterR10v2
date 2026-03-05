using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.GeneralMatter.Services;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Core.Entities;

namespace R10.Web.Areas.GeneralMatter.Controllers.Auxiliary
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessAuxiliary)]
    public class CostTypeController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IEntityService<GMCostType> _auxService;
        private readonly IViewModelService<GMCostType> _viewModelService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly IParentEntityService<GMCostType, GMBudgetManagement> _parentEntityService;
        private readonly IEntityService<GMBudgetManagement> _auxCriteriaService;
        private readonly GMBudgetManagementService _budgetManagementService;
        private readonly ISystemSettings<GMSetting> _gmSettings;
        private readonly IMapper _mapper;

        private readonly string _dataContainer = "gmCostTypeDetail";

        public CostTypeController(
            IAuthorizationService authService,
            IEntityService<GMCostType> auxService,
            IViewModelService<GMCostType> viewModelService,
            IReportService reportService,
            IStringLocalizer<SharedResource> localizer,
            IParentEntityService<GMCostType, GMBudgetManagement> parentEntityService,
            IEntityService<GMBudgetManagement> auxCriteriaService,
            ICostTrackingService<GMCostTrack> costTrackingService,
            ISystemSettings<GMSetting> gmSettings,
            IMapper mapper)
        {
            _authService = authService;
            _auxService = auxService;
            _viewModelService = viewModelService;
            _reportService = reportService;
            _localizer = localizer;

            _parentEntityService = parentEntityService;
            _auxCriteriaService = auxCriteriaService;
            _gmSettings = gmSettings;
            _mapper = mapper;

            _budgetManagementService = new GMBudgetManagementService(costTrackingService);
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "gmCostTypeSearch",
                Title = _localizer["Cost Type Search"].ToString(),
                CanAddRecord = await CanModify()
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
                PageId = "gmCostTypeSearchResults",
                Title = _localizer["Cost Type Search Results"].ToString(),
                CanAddRecord = await CanModify()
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
                var costTypes = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, costTypes, "CostType", "CostTypeID");
                return Json(result);
            }

            return new JsonBadRequest(new { errors = ModelState.Errors() });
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

            GMCostType detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Cost Type Detail"].ToString(),
                RecordId = detail.CostTypeID,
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

        private async Task<DetailPageViewModel<GMCostType>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<GMCostType>();

            viewModel.Detail = await _auxService.GetByIdAsync(id);

            if (viewModel.Detail != null)
            {
                viewModel.AddGeneralmatterAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //override to allow cost tracking user
                var costTrackingAuxModify = CostTrackingAuxiliaryModify();
                viewModel.CanAddRecord = viewModel.CanAddRecord || costTrackingAuxModify;
                viewModel.CanEditRecord = viewModel.CanEditRecord || costTrackingAuxModify;
                viewModel.CanDeleteRecord = viewModel.CanDeleteRecord || costTrackingAuxModify;

                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
            }

            return viewModel;
        }

        private async Task<DetailPageViewModel<GMCostType>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<GMCostType>();
            viewModel.Detail = new GMCostType();

            viewModel.AddGeneralmatterAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            //override to allow cost tracking user
            var costTrackingAuxModify = CostTrackingAuxiliaryModify();
            viewModel.CanAddRecord = viewModel.CanAddRecord || costTrackingAuxModify;
            viewModel.CanEditRecord = viewModel.CanEditRecord || costTrackingAuxModify;
            viewModel.CanDeleteRecord = viewModel.CanDeleteRecord || costTrackingAuxModify;

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        //allow gm cost tracking user
        //[Authorize(Policy = GeneralMatterAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> Add(bool fromSearch = false)
        {
            if (!(await CanModify()))
                return Forbid();

            if (!Request.IsAjax())
                return RedirectToAction("Index");

            var page = await PrepareAddScreen();
            if (page.Detail == null)
                return RedirectToAction("Index");

            GMCostType detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer["New Cost Type"].ToString(),
                RecordId = detail.CostTypeID,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        //allow gm cost tracking user
        //[HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] GMCostType costType)
        {
            if (!(await CanModify()))
                return Forbid();

            if (ModelState.IsValid)
            {
                UpdateEntityStamps(costType, costType.CostTypeID);

                if (costType.CostTypeID > 0)
                    await _auxService.Update(costType);
                else
                    await _auxService.Add(costType);

                return Json(costType.CostTypeID);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        //allow gm cost tracking user
        //[HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            if (!(await CanDelete()))
                return Forbid();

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
            ViewBag.DownloadName = "Cost Type Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel gmCostTypePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(gmCostTypePrintModel, ReportType.GMCostTypePrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        //search screen
        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetCostTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "CostTypeID", "CostType", "Description", "DefaultCost" }, requiredRelation);
        }

        public async Task<IActionResult> DetailLink(string id)
        {
            if (id != null && id.Length > 0)
            {
                var entity = await _viewModelService.GetEntityByCode("CostType", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.CostTypeID, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true });
        }

        public IActionResult BudgetManagementsRead([DataSourceRequest] DataSourceRequest request, int CostTypeID)
        {
            var costType = _auxService.QueryableList.FirstOrDefault(d => d.CostTypeID == CostTypeID);
            if (costType == null) return BadRequest("Can not find the Cost Type");
            var BudgetManagements = _auxCriteriaService.QueryableList.Where(c => c.CostType.Equals(costType.CostType)).OrderByDescending(o => o.FromDate);
            var result = BudgetManagements.ProjectTo<GMBudgetManagementViewModel>();

            var resultList = new List<GMBudgetManagementViewModel>();
            foreach (GMBudgetManagementViewModel criteria in result)
            {
                criteria.RealCost = _budgetManagementService.GetRealCost(costType, criteria);
                criteria.RemainingAmount = criteria.ForecastCost - criteria.RealCost;
                resultList.Add(criteria);
            }
            return Json(resultList.ToDataSourceResult(request));
        }

        //allow gm cost tracking user
        //[Authorize(Policy = GeneralMatterAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> BudgetManagementsUpdate([DataSourceRequest] DataSourceRequest request, int CostTypeID, [Bind(Prefix = "updated")] IList<GMBudgetManagementViewModel> updated,
            [Bind(Prefix = "new")] IList<GMBudgetManagementViewModel> added, [Bind(Prefix = "deleted")] IList<GMBudgetManagementViewModel> deleted)
        {
            //no delete validation
            if (deleted.Any() && !(await CanDelete()))
                return Forbid("Not authorized.");

            if (!(await CanModify()))
                return Forbid();

            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            var costType = _auxService.QueryableList.FirstOrDefault(d => d.CostTypeID == CostTypeID);
            if (costType == null) return BadRequest("Can not find the Cost Type");
            await _parentEntityService.ChildService.Update(costType.CostType, User.GetUserName(),
                                _mapper.Map<List<GMBudgetManagement>>(updated),
                                _mapper.Map<List<GMBudgetManagement>>(added),
                                _mapper.Map<List<GMBudgetManagement>>(deleted)
                                ); var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                  _localizer["Budget Management Criteria has been saved successfully."].ToString() :
                  _localizer["Budget Management Criteria have been saved successfully"].ToString();
            return Ok(new { success = success });

        }


        //allow gm cost tracking user
        //[Authorize(Policy = GeneralMatterAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> BudgetManagementsDelete([Bind(Prefix = "deleted")] GMBudgetManagement deleted)
        {
            if (!(await CanDelete()))
                return Forbid();

            if (deleted.BMId > 0)
            {
                await _parentEntityService.ChildService.Update(deleted.CostType, User.GetUserName(), new List<GMBudgetManagement>(), new List<GMBudgetManagement>(), new List<GMBudgetManagement>() { deleted });
                return Ok(new { success = _localizer["Budget Management Criteria has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GenerateNextPeriod(GMBudgetManagementViewModel data)
        {
            var criteria = _auxCriteriaService.QueryableList.FirstOrDefault(c => c.BMId == data.BMId);
            var viewModel = new GMBudgetManagementGenerateViewModel(data);
            viewModel.FromDate = criteria.ToDate.AddDays(1);
            viewModel.ToDate = viewModel.FromDate.AddDays((criteria.ToDate - criteria.FromDate).TotalDays);
            viewModel.IncreasePercentage = (await _gmSettings.GetSetting()).BudgetManagementIncreaseRate;
            viewModel.ThisForecastCost = (1 + viewModel.IncreasePercentage / 100) * viewModel.ForecastCost;
            return PartialView("_GenerateNextPeriod", viewModel);
        }

        public async Task<IActionResult> BudgetManagementSave(GMBudgetManagementGenerateViewModel viewModel)
        {
            if (!(await CanModify()))
                return Forbid();

            var fromCriteria = _auxCriteriaService.QueryableList.FirstOrDefault(c => c.BMId == viewModel.BMId);

            if (_auxCriteriaService.QueryableList.Any(c => c.CostType == viewModel.CostType && c.Country == viewModel.Country && c.MatterType == viewModel.MatterType && c.FromDate == viewModel.FromDate && c.ToDate == viewModel.ToDate && c.ForecastCost == viewModel.ThisForecastCost && c.CurrencyType == viewModel.CurrencyType))
                return BadRequest(_localizer["The Budget Criteria already exist."].ToString());

            GMBudgetManagement criteria = new GMBudgetManagement()
            {
                CostType = fromCriteria.CostType,
                Country = fromCriteria.Country,
                MatterType = fromCriteria.MatterType,
                FromDate = viewModel.FromDate,
                ToDate = viewModel.ToDate,
                ForecastCost = viewModel.ThisForecastCost,
                CurrencyType = fromCriteria.CurrencyType,
                CreatedBy = User.GetUserName(),
                DateCreated = DateTime.Now,
                UpdatedBy = User.GetUserName(),
                LastUpdate = DateTime.Now,
            };

            await _parentEntityService.ChildService.Update(viewModel.CostType, User.GetUserName(), new List<GMBudgetManagement>(), new List<GMBudgetManagement>() { criteria }, new List<GMBudgetManagement>());
            return Ok(new { success = _localizer["Budget Management Criteria has been generated successfully."].ToString() });
        }

        private async Task<bool> CanModify()
        {
            return (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.AuxiliaryModify)).Succeeded || CostTrackingAuxiliaryModify();
        }

        private async Task<bool> CanDelete()
        {
            return (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.AuxiliaryCanDelete)).Succeeded || CostTrackingAuxiliaryModify();
        }

        private bool CostTrackingAuxiliaryModify()
        {
            return User.IsInRoles(SystemType.GeneralMatter, CPiPermissions.CostTrackingAuxiliaryModify);
        }
    }
}