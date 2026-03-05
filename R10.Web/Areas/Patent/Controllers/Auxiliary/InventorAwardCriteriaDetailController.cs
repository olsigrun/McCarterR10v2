using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Core.Entities.ReportScheduler;

namespace R10.Web.Areas.Patent.Controllers.Auxiliary
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessInventorAward)]
    public class InventorAwardCriteriaDetailController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatInventorAwardCriteria> _viewModelService;
        private readonly IEntityService<PatInventorAwardCriteria> _auxService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;
        private readonly IParentEntityService<PatInventorAwardType, PatInventorAwardCriteria> _parentEntityService;
        private readonly IConfiguration _configuration;

        private readonly string _dataContainer = "patInventorAwardCriteriaDetail";

        public InventorAwardCriteriaDetailController(IAuthorizationService authService, IViewModelService<PatInventorAwardCriteria> viewModelService, IEntityService<PatInventorAwardCriteria> auxService,
            IReportService reportService, IStringLocalizer<SharedResource> localizer,
            IParentEntityService<PatInventorAwardType, PatInventorAwardCriteria> parentEntityService
            , IConfiguration configuration)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _auxService = auxService;
            _localizer = localizer;
            _reportService = reportService;
            _parentEntityService = parentEntityService;
            _configuration = configuration;
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessAuxiliary)]
        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patInventorAwardCriteriaSearch",
                Title = _localizer["Inventor Award Criteria Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                PageId = "patInventorAwardCriteriaSearchResults",
                Title = _localizer["Inventor Award Criteria Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                var criterias = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, criterias, "AwardCriteriaId", "AwardCriteriaId");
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

        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (id != null && id.Length > 0)
            {
                var entity = await _viewModelService.GetEntityByCode("AwardCriteriaId", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.AwardCriteriaId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true });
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
                Title = _localizer["Inventor Award Criteria Detail"].ToString(),
                RecordId = detail.AwardCriteriaId,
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
            return View();
        }

        //[HttpPost]
        //public IActionResult Print([FromBody] PrintViewModel patInventorAwardCriteriaPrintModel)
        //{
        //    if (ModelState.IsValid)
        //    {
        //        return _reportService.GetReport(patInventorAwardCriteriaPrintModel, ReportType.PatInventorAwardCriteriaDetailPrintScreen).Result;
        //    }

        //    return BadRequest("Unhandled error.");
        //}

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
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
                Title = _localizer["New Inventor Award Criteria"].ToString(),
                RecordId = detail.AwardCriteriaId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryCanDelete)]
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

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatInventorAwardCriteria inventorAwardCriteria)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(inventorAwardCriteria, inventorAwardCriteria.AwardCriteriaId);

                if (inventorAwardCriteria.AwardCriteriaId > 0)
                    await _auxService.Update(inventorAwardCriteria);
                else
                    await _auxService.Add(inventorAwardCriteria);

                return Json(inventorAwardCriteria.AwardCriteriaId);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var inventorAwardCriteria = await _auxService.GetByIdAsync(id);
            if (inventorAwardCriteria == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = inventorAwardCriteria.CreatedBy, dateCreated = inventorAwardCriteria.DateCreated, updatedBy = inventorAwardCriteria.UpdatedBy, lastUpdate = inventorAwardCriteria.LastUpdate, tStamp = inventorAwardCriteria.tStamp });
        }

        //public async Task<IActionResult> GetStatusBySwitch(int activeSwitch = 0)
        //{
        //    // activeswitch: 0=inactive, 1=active, 2=all
        //    var statuses = _auxService.QueryableList;
        //    if (activeSwitch != 2)
        //    {
        //        bool isActive = (activeSwitch == 1);
        //        statuses = statuses.Where(s => s.ActiveSwitch == isActive);
        //    }
        //    var list = await statuses.Select(s => new { ApplicationStatus = s.ApplicationStatus }).OrderBy(s => s.ApplicationStatus).ToListAsync();
        //    return Json(list);
        //}

        private async Task<DetailPageViewModel<PatInventorAwardCriteria>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatInventorAwardCriteria>();
            viewModel.Detail = await _auxService.GetByIdAsync(id);

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentAuxiliarySecurityPolicies();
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

        private async Task<DetailPageViewModel<PatInventorAwardCriteria>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatInventorAwardCriteria>();
            viewModel.Detail = new PatInventorAwardCriteria();

            viewModel.AddPatentAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        //public async Task<IActionResult> GetInventorAwardCriteriaList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        //{
        //    return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "AwardCriteriaId", "AwardCriteriaId" }, requiredRelation);
        //}

        //todo: use GetApplicationStatusList for consistency
        public IActionResult GetAwardTypeList(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            //var statuses = _auxService.QueryableList;
            //statuses = QueryHelper.BuildCriteria(statuses, property, text, filterType, requiredRelation);
            //var list = await statuses.Select(s => new { ApplicationStatus = s.ApplicationStatus, Description = s.Description }).OrderBy(s => s.ApplicationStatus).ToListAsync();
            //return Json(list);
            var list = new List<AwardTypeClass>();
            AwardTypeClass awardTypeF = new AwardTypeClass() { AwardType = "Filing" };
            AwardTypeClass awardTypeI = new AwardTypeClass() { AwardType = "Issue" };
            AwardTypeClass awardTypeN = new AwardTypeClass() { AwardType = null };
            list.Add(awardTypeN);
            list.Add(awardTypeF);
            list.Add(awardTypeI);
            return Json(list);
        }

        private class AwardTypeClass
        {
            public string AwardType { get; set; }
        }

        public IActionResult InventorAwardCriteriasRead([DataSourceRequest] DataSourceRequest request, int awardTypeId)
        {
            var awardType = _parentEntityService.QueryableList.FirstOrDefault(d => d.AwardTypeId == awardTypeId);
            if (awardType == null) return BadRequest("Can not find the award Type");
            var awardCriterias = _auxService.QueryableList.Where(c => c.AwardTypeId == awardType.AwardTypeId).OrderByDescending(o=>o.EffStartDate);
            var result = awardCriterias.ProjectTo<PatInventorAwardCriteriaViewModel>().ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> InventorAwardCriteriasUpdate([DataSourceRequest] DataSourceRequest request, int awardTypeId, [Bind(Prefix = "updated")] IList<PatInventorAwardCriteria> updated,
            [Bind(Prefix = "new")] IList<PatInventorAwardCriteria> added, [Bind(Prefix = "deleted")] IList<PatInventorAwardCriteria> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            var awardType = _parentEntityService.QueryableList.FirstOrDefault(d => d.AwardTypeId == awardTypeId);
            if (awardType == null) return BadRequest("Can not find the award Type");

            if (awardType.BasedOn.Equals("Submission") || awardType.BasedOn.Equals("Recommendation"))
                added.Each(item => item.Country = "US");//fake country for dms

            if (!ModelState.IsValid && (!(awardType.BasedOn.Equals("Submission") || awardType.BasedOn.Equals("Recommendation")) || ModelState.ErrorCount > 1))//exlude dms country
            {
                if (!(awardType.BasedOn.Equals("Submission") || awardType.BasedOn.Equals("Recommendation")))
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                else
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
            }

            awardType = null;

            added.Each(item => item.AwardTypeId = awardTypeId);
            updated.Each(item => item.AwardTypeId = awardTypeId);
            updated.Each(item => item.PatCountry = null);
            added.Each(item => item.PatInventorAwardType = null);
            updated.Each(item => item.PatInventorAwardType = null);
            await _parentEntityService.ChildService.Update(awardTypeId, User.GetUserName(), updated, added, deleted);
            var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                  _localizer["Inventor Award Criteria has been saved successfully."].ToString() :
                  _localizer["Inventor Award Criteria have been saved successfully"].ToString();
            return Ok(new { success = success });

        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryCanDelete)]
        public async Task<IActionResult> InventorAwardCriteriasDelete([Bind(Prefix = "deleted")] PatInventorAwardCriteria deleted)
        {
            if (deleted.AwardCriteriaId > 0)
            {
                await _parentEntityService.ChildService.Update(deleted.AwardTypeId, User.GetUserName(), new List<PatInventorAwardCriteria>(), new List<PatInventorAwardCriteria>(), new List<PatInventorAwardCriteria>() { deleted });
                return Ok(new { success = _localizer["Inventor Award Criteria has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public IActionResult GenerateForExistingRecords(PatInventorAwardCriteriaViewModel data)
        {
            var criteria = _auxService.QueryableList.FirstOrDefault(c => c.AwardCriteriaId == data.AwardCriteriaId);
            return PartialView("_GenerateForExistingRecords", criteria);
        }

        public IActionResult GenerateInventorAwards(PatInventorAwardCriteria viewModel)
        {
            var criteria = _auxService.QueryableList.FirstOrDefault(c => c.AwardCriteriaId == viewModel.AwardCriteriaId);
            int recordsAdded = 0;
            using (SqlConnection sqlConnection = new SqlConnection(_configuration.GetConnectionString("DefaultConnection")))
            {
                using (SqlCommand cmd = new SqlCommand())
                {
                    cmd.CommandText = "procWebPatInventorAwardsGenerate";
                    cmd.CommandType = System.Data.CommandType.StoredProcedure;
                    cmd.Connection = sqlConnection;
                    cmd.CommandTimeout = 0;

                    SqlParameter param = new SqlParameter();
                    param.ParameterName = "@AwardCriteriaId";
                    param.Value = viewModel.AwardCriteriaId;
                    cmd.Parameters.Add(param);

                    SqlParameter param2 = new SqlParameter();
                    param2.ParameterName = "@UserName";
                    param2.Value = User.GetUserName();
                    cmd.Parameters.Add(param2);

                    sqlConnection.Open();

                    recordsAdded = cmd.ExecuteNonQuery();
                }
            }
            return Ok(new { success = _localizer["Inventor Awards have been generated successfully."].ToString() });
        }

        public IActionResult CriteriaAdd(int awardTypeId)
        {
            var awardType = _parentEntityService.QueryableList.FirstOrDefault(c => c.AwardTypeId == awardTypeId);
            if (awardType != null)
            {
                ViewBag.BasedOn = awardType.BasedOn;
            }
            return PartialView("_CriteriaEntry", new PatInventorAwardCriteria { AwardTypeId = awardTypeId});
        }

        public async Task<IActionResult> CriteriaEdit(int awardCriteriaId)
        {
            var criteria = await _auxService.GetByIdAsync(awardCriteriaId);
            var awardType = _parentEntityService.QueryableList.FirstOrDefault(c => c.AwardTypeId == criteria.AwardTypeId);
            if (awardType != null)
            {
                ViewBag.BasedOn = awardType.BasedOn;
            }
            return PartialView("_CriteriaEntry", criteria);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CriteriaSave([FromBody] PatInventorAwardCriteria criteria)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(criteria, criteria.AwardCriteriaId);
                await _auxService.Update(criteria);
                return Ok();
            }
            return BadRequest(ModelState);
        }
    }
}