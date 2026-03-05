using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Trademark.Services;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessAuxiliary)]
    public class CostTypeController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<TmkCostType> _viewModelService;
        private readonly IEntityService<TmkCostType> _auxService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly IParentEntityService<TmkCostType, TmkBudgetManagement> _parentEntityService;
        private readonly IEntityService<TmkBudgetManagement> _auxCriteriaService;
        private readonly TmkBudgetManagementService _budgetManagementService;
        private readonly ISystemSettings<TmkSetting> _tmkSettings;
        private readonly IMapper _mapper;

        private readonly string _dataContainer = "TmkCostTypeDetail";

        public CostTypeController(
            IAuthorizationService authService, 
            IViewModelService<TmkCostType> viewModelService,
            IEntityService<TmkCostType> auxService,
            IReportService reportService,
            IStringLocalizer<SharedResource> localizer,
            IParentEntityService<TmkCostType, TmkBudgetManagement> parentEntityService,
            IEntityService<TmkBudgetManagement> auxCriteriaService,
            ICostTrackingService<TmkCostTrack> costTrackingService,
            ISystemSettings<TmkSetting> tmkSettings,
            IMapper mapper
            )
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _auxService = auxService;
            _reportService = reportService;
            _localizer = localizer;
            _parentEntityService = parentEntityService;
            _auxCriteriaService = auxCriteriaService;
            _tmkSettings = tmkSettings;
            _mapper = mapper;

            _budgetManagementService = new TmkBudgetManagementService(costTrackingService);
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "TmkCostTypeSearch",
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
                PageId = "TmkCostTypeSearchResults",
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
                var patCountries = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, patCountries,"CostType", "CostTypeID");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<TmkCostType> GetById(int id)
        {
            return await _auxService.QueryableList.SingleOrDefaultAsync((c => c.CostTypeId == id));
        }

        private async Task<DetailPageViewModel<TmkCostType>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<TmkCostType>
            {
                Detail = await GetById(id)
            };

            if (viewModel.Detail != null)
            {
                viewModel.AddTrademarkAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //override to allow cost tracking user
                var costTrackingAuxModify = CostTrackingAuxiliaryModify();
                viewModel.CanAddRecord = viewModel.CanAddRecord || costTrackingAuxModify;
                viewModel.CanEditRecord = viewModel.CanEditRecord || costTrackingAuxModify;
                viewModel.CanDeleteRecord = viewModel.CanDeleteRecord || costTrackingAuxModify;

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.EditScreenUrl = Url.Action("Detail", new { id = id });
                viewModel.SearchScreenUrl = Url.Action("Index");
            }
            return viewModel;
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (!String.IsNullOrEmpty(id))
            {
                var entity = await _viewModelService.GetEntityByCode("CostType", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.CostTypeId, singleRecord = true, fromSearch = true });
            }
            else
            {
                return RedirectToAction(nameof(Add), new { fromSearch = true });
            }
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
                Title = _localizer["Cost Type Detail"].ToString(),
                RecordId = detail.CostTypeId,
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

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Cost Type Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel tmkCostTypePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(tmkCostTypePrintModel, ReportType.TmkCostTypePrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        private async Task<DetailPageViewModel<TmkCostType>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<TmkCostType>
            {
                Detail = new TmkCostType()
            };

            viewModel.AddTrademarkAuxiliarySecurityPolicies();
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

        //allow tmk cost tracking user
        //[Authorize(Policy = TrademarkAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> Add(bool fromSearch = false)
        {
            if (!(await CanModify()))
                return Forbid();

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
                Title = _localizer["New Cost Type"].ToString(),
                RecordId = detail.CostTypeId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        //allow tmk cost tracking user
        //[HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] TmkCostType costType)
        {
            if (!(await CanModify()))
                return Forbid();

            if (ModelState.IsValid)
            {
                UpdateEntityStamps(costType, costType.CostTypeId);

                if (costType.CostTypeId > 0)
                    await _auxService.Update(costType);
                else
                    await _auxService.Add(costType);

                return Json(costType.CostTypeId);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        //allow tmk cost tracking user
        //[HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            if (!(await CanDelete()))
                return Forbid();

            var entity = await GetById(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _auxService.Delete(entity);

            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetCostTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "CostTypeId", "CostType", "Description", "DefaultCost" }, requiredRelation);
        }

        public IActionResult BudgetManagementsRead([DataSourceRequest] DataSourceRequest request, int CostTypeID)
        {
            var costType = _auxService.QueryableList.FirstOrDefault(d => d.CostTypeId == CostTypeID);
            if (costType == null) return BadRequest("Can not find the Cost Type");
            var BudgetManagements = _auxCriteriaService.QueryableList.Where(c => c.CostType.Equals(costType.CostType)).OrderByDescending(o => o.FromDate);
            var result = BudgetManagements.ProjectTo<TmkBudgetManagementViewModel>();

            var resultList = new List<TmkBudgetManagementViewModel>();
            foreach (TmkBudgetManagementViewModel criteria in result)
            {
                criteria.RealCost = _budgetManagementService.GetRealCost(costType, criteria);
                criteria.RemainingAmount = criteria.ForecastCost - criteria.RealCost;
                resultList.Add(criteria);
            }
            return Json(resultList.ToDataSourceResult(request));
        }

        //allow tmk cost tracking user
        //[Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> BudgetManagementsUpdate([DataSourceRequest] DataSourceRequest request, int CostTypeID, [Bind(Prefix = "updated")] IList<TmkBudgetManagementViewModel> updated,
            [Bind(Prefix = "new")] IList<TmkBudgetManagementViewModel> added, [Bind(Prefix = "deleted")] IList<TmkBudgetManagementViewModel> deleted)
        {
            if (deleted.Any() && !(await CanDelete()))
                return Forbid();

            if (!(await CanModify()))
                return Forbid();

            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            var costType = _auxService.QueryableList.FirstOrDefault(d => d.CostTypeId == CostTypeID);
            if (costType == null) return BadRequest("Can not find the Cost Type");
            await _parentEntityService.ChildService.Update(costType.CostType, User.GetUserName(),
                                _mapper.Map<List<TmkBudgetManagement>>(updated),
                                _mapper.Map<List<TmkBudgetManagement>>(added),
                                _mapper.Map<List<TmkBudgetManagement>>(deleted)
                                ); var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                  _localizer["Budget Management Criteria has been saved successfully."].ToString() :
                  _localizer["Budget Management Criteria have been saved successfully"].ToString();
            return Ok(new { success = success });

        }

        //allow tmk cost tracking user
        //[Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> BudgetManagementsDelete([Bind(Prefix = "deleted")] TmkBudgetManagement deleted)
        {
            if (!(await CanDelete()))
                return Forbid();

            if (deleted.BMId > 0)
            {
                await _parentEntityService.ChildService.Update(deleted.CostType, User.GetUserName(), new List<TmkBudgetManagement>(), new List<TmkBudgetManagement>(), new List<TmkBudgetManagement>() { deleted });
                return Ok(new { success = _localizer["Budget Management Criteria has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GenerateNextPeriod(TmkBudgetManagementViewModel data)
        {
            var criteria = _auxCriteriaService.QueryableList.FirstOrDefault(c => c.BMId == data.BMId);
            var viewModel = new TmkBudgetManagementGenerateViewModel(data);
            viewModel.FromDate = criteria.ToDate.AddDays(1);
            viewModel.ToDate = viewModel.FromDate.AddDays((criteria.ToDate - criteria.FromDate).TotalDays);
            viewModel.IncreasePercentage = (await _tmkSettings.GetSetting()).BudgetManagementIncreaseRate;
            viewModel.ThisForecastCost = (1 + viewModel.IncreasePercentage / 100) * viewModel.ForecastCost;
            return PartialView("_GenerateNextPeriod", viewModel);
        }

        public async Task<IActionResult> BudgetManagementSave(TmkBudgetManagementGenerateViewModel viewModel)
        {
            if (!(await CanModify()))
                return Forbid();

            var fromCriteria = _auxCriteriaService.QueryableList.FirstOrDefault(c => c.BMId == viewModel.BMId);

            if (_auxCriteriaService.QueryableList.Any(c => c.CostType == viewModel.CostType && c.Country == viewModel.Country && c.CaseType == viewModel.CaseType && c.FromDate == viewModel.FromDate && c.ToDate == viewModel.ToDate && c.ForecastCost == viewModel.ThisForecastCost && c.CurrencyType == viewModel.CurrencyType))
                return BadRequest(_localizer["The Budget Criteria already exist."].ToString());

            TmkBudgetManagement criteria = new TmkBudgetManagement()
            {
                CostType = fromCriteria.CostType,
                Country = fromCriteria.Country,
                CaseType = fromCriteria.CaseType,
                FromDate = viewModel.FromDate,
                ToDate = viewModel.ToDate,
                ForecastCost = viewModel.ThisForecastCost,
                CurrencyType = fromCriteria.CurrencyType,
                CreatedBy = User.GetUserName(),
                DateCreated = DateTime.Now,
                UpdatedBy = User.GetUserName(),
                LastUpdate = DateTime.Now,
            };

            await _parentEntityService.ChildService.Update(viewModel.CostType, User.GetUserName(), new List<TmkBudgetManagement>(), new List<TmkBudgetManagement>() { criteria }, new List<TmkBudgetManagement>());
            return Ok(new { success = _localizer["Budget Management Criteria has been generated successfully."].ToString() });
        }

        private async Task<bool> CanModify()
        {
            return (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.AuxiliaryModify)).Succeeded || CostTrackingAuxiliaryModify();
        }

        private async Task<bool> CanDelete()
        {
            return (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.AuxiliaryCanDelete)).Succeeded || CostTrackingAuxiliaryModify();
        }

        private bool CostTrackingAuxiliaryModify()
        {
            return User.IsInRoles(SystemType.Trademark, CPiPermissions.CostTrackingAuxiliaryModify);
        }
    }
}