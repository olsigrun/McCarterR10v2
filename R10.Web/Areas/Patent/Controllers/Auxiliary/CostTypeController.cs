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
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.Services;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessAuxiliary)]
    public class CostTypeController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatCostType> _viewModelService;
        private readonly IEntityService<PatCostType> _auxService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;
        private readonly IParentEntityService<PatCostType, PatBudgetManagement> _parentEntityService;
        private readonly IEntityService<PatBudgetManagement> _auxCriteriaService;
        private readonly PatBudgetManagementService _budgetManagementService;
        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly IMapper _mapper;

        private readonly string _dataContainer = "patCostTypeDetail";

        public CostTypeController(
            IAuthorizationService authService, 
            IViewModelService<PatCostType> viewModelService,
            IEntityService<PatCostType> auxService,
            IReportService reportService,
            IStringLocalizer<SharedResource> localizer,
            IParentEntityService<PatCostType, PatBudgetManagement> parentEntityService,
            IEntityService<PatBudgetManagement> auxCriteriaService,
            ICostTrackingService<PatCostTrack> costTrackingService,
            ISystemSettings<PatSetting> patSettings,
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
            _patSettings = patSettings;
            _mapper = mapper;

            _budgetManagementService = new PatBudgetManagementService(costTrackingService);
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patCostTypeSearch",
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
                PageId = "patCostTypeSearchResults",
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

        private async Task<PatCostType> GetById(int id)
        {
            return await _auxService.QueryableList.SingleOrDefaultAsync((c => c.CostTypeID == id));
        }

        private async Task<DetailPageViewModel<PatCostType>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatCostType>
            {
                Detail = await GetById(id)
            };

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentAuxiliarySecurityPolicies();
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
                    return RedirectToAction(nameof(Detail), new { id = entity.CostTypeID, singleRecord = true, fromSearch = true });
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
                RecordId = detail.CostTypeID,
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
        public IActionResult Print([FromBody] PrintViewModel patCostTypePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patCostTypePrintModel, ReportType.PatCostTypePrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        private async Task<DetailPageViewModel<PatCostType>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatCostType>
            {
                Detail = new PatCostType()
            };

            viewModel.AddPatentAuxiliarySecurityPolicies();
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

        //allow pat cost tracking user
        //[Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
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
                RecordId = detail.CostTypeID,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        //allow pat cost tracking user
        //[HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatCostType costType)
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

        //allow pat cost tracking user
        //[HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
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
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "CostTypeID", "CostType", "Description","DefaultCost" }, requiredRelation);
        }

        public IActionResult BudgetManagementsRead([DataSourceRequest] DataSourceRequest request, int CostTypeID)
        {
            var costType = _auxService.QueryableList.FirstOrDefault(d => d.CostTypeID == CostTypeID);
            if (costType == null) return BadRequest("Can not find the Cost Type");
            var BudgetManagements = _auxCriteriaService.QueryableList.Where(c => c.CostType.Equals(costType.CostType)).OrderByDescending(o => o.FromDate);
            var result = BudgetManagements.ProjectTo<PatBudgetManagementViewModel>();

            var resultList = new List<PatBudgetManagementViewModel>();
            foreach (PatBudgetManagementViewModel criteria in result)
            {
                criteria.RealCost = _budgetManagementService.GetRealCost(costType, criteria);
                criteria.RemainingAmount = criteria.ForecastCost - criteria.RealCost;
                resultList.Add(criteria);
            }
            return Json(resultList.ToDataSourceResult(request));
        }

        //allow pat cost tracking user
        //[Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> BudgetManagementsUpdate([DataSourceRequest] DataSourceRequest request, int CostTypeID, [Bind(Prefix = "updated")] IList<PatBudgetManagementViewModel> updated,
            [Bind(Prefix = "new")] IList<PatBudgetManagementViewModel> added, [Bind(Prefix = "deleted")] IList<PatBudgetManagementViewModel> deleted)
        {
            if (deleted.Any() && !(await CanDelete()))
                return Forbid();

            if (!(await CanModify()))
                return Forbid();

            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            var costType = _auxService.QueryableList.FirstOrDefault(d => d.CostTypeID == CostTypeID);
            if (costType == null) return BadRequest("Can not find the Cost Type");
            await _parentEntityService.ChildService.Update(costType.CostType, User.GetUserName(),
                    _mapper.Map<List<PatBudgetManagement>>(updated),
                    _mapper.Map<List<PatBudgetManagement>>(added),
                    _mapper.Map<List<PatBudgetManagement>>(deleted)
                    );
            var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                  _localizer["Budget Management Criteria has been saved successfully."].ToString() :
                  _localizer["Budget Management Criteria have been saved successfully"].ToString();
            return Ok(new { success = success });

        }


        //allow pat cost tracking user
        //[Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> BudgetManagementsDelete([Bind(Prefix = "deleted")] PatBudgetManagement deleted)
        {
            if (!(await CanDelete()))
                return Forbid();

            if (deleted.BMId > 0)
            {
                await _parentEntityService.ChildService.Update(deleted.CostType, User.GetUserName(), new List<PatBudgetManagement>(), new List<PatBudgetManagement>(), new List<PatBudgetManagement>() { deleted });
                return Ok(new { success = _localizer["Budget Management Criteria has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GenerateNextPeriod(PatBudgetManagementViewModel data)
        {
            var criteria = _auxCriteriaService.QueryableList.FirstOrDefault(c => c.BMId == data.BMId);
            var viewModel = new PatBudgetManagementGenerateViewModel(data);
            viewModel.FromDate = criteria.ToDate.AddDays(1);
            viewModel.ToDate = viewModel.FromDate.AddDays((criteria.ToDate - criteria.FromDate).TotalDays);
            viewModel.IncreasePercentage = (await _patSettings.GetSetting()).BudgetManagementIncreaseRate;
            viewModel.ThisForecastCost = (1 + viewModel.IncreasePercentage / 100) * viewModel.ForecastCost;
            return PartialView("_GenerateNextPeriod", viewModel);
        }

        public async Task<IActionResult> BudgetManagementSave(PatBudgetManagementGenerateViewModel viewModel)
        {
            if (!(await CanModify()))
                return Forbid();

            var fromCriteria = _auxCriteriaService.QueryableList.FirstOrDefault(c => c.BMId == viewModel.BMId);

            if (_auxCriteriaService.QueryableList.Any(c => c.CostType == viewModel.CostType && c.Country == viewModel.Country && c.CaseType == viewModel.CaseType && c.FromDate == viewModel.FromDate && c.ToDate == viewModel.ToDate && c.ForecastCost == viewModel.ThisForecastCost && c.CurrencyType == viewModel.CurrencyType))
                return BadRequest(_localizer["The Budget Criteria already exist."].ToString());

            PatBudgetManagement criteria = new PatBudgetManagement()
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

            await _parentEntityService.ChildService.Update(viewModel.CostType, User.GetUserName(), new List<PatBudgetManagement>(), new List<PatBudgetManagement>() { criteria }, new List<PatBudgetManagement>());
            return Ok(new { success = _localizer["Budget Management Criteria has been generated successfully."].ToString() });
        }

        private async Task<bool> CanModify()
        {
            return (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryModify)).Succeeded || CostTrackingAuxiliaryModify();
        }

        private async Task<bool> CanDelete()
        {
            return (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryCanDelete)).Succeeded || CostTrackingAuxiliaryModify();
        }

        private bool CostTrackingAuxiliaryModify()
        {
            return User.IsInRoles(SystemType.Patent, CPiPermissions.CostTrackingAuxiliaryModify);
        }
    }
}