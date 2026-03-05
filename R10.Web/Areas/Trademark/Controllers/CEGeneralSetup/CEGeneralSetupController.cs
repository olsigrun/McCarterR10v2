using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Kendo.Mvc.Extensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Security;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using AutoMapper.QueryableExtensions;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities.Trademark;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Core.Helpers;
using ActiveQueryBuilder.Core;
using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Mvc.Rendering;
using Newtonsoft.Json;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessCostEstimator)]
    public class CEGeneralSetupController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<TmkCEGeneralSetup> _ceGeneralSetupViewModelService;
        private readonly ITmkCEGeneralSetupService _ceGeneralSetupService;        
        private readonly IStringLocalizer<CostEstimatorResource> _localizer;
        private readonly ISystemSettings<TmkSetting> _settings;
        private readonly IReportService _reportService;
        private readonly IEntityService<TmkCostType> _costTypeService;

        private readonly string _dataContainer = "ceGeneralSetupDetailsView";

        public CEGeneralSetupController(
            IAuthorizationService authService,
            ITmkCEGeneralSetupService ceGeneralSetupService,            
            IViewModelService<TmkCEGeneralSetup> ceGeneralSetupViewModelService,
            IStringLocalizer<CostEstimatorResource> localizer,
            IReportService reportService,
            ISystemSettings<TmkSetting> settings,
            IEntityService<TmkCostType> costTypeService
            )
        {
            _authService = authService;
            _ceGeneralSetupService = ceGeneralSetupService;
            _ceGeneralSetupViewModelService = ceGeneralSetupViewModelService;            
            _localizer = localizer;
            _settings = settings;
            _reportService = reportService;
            _costTypeService = costTypeService;
        }

        protected IQueryable<TmkCEGeneralSetup> TmkCEGeneralSetups => _ceGeneralSetupService.TmkCEGeneralSetups;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "ceGeneralSetupSearch",
                Title = _localizer["General Cost Setup Search"].ToString(),
                CanAddRecord = await CanAddRecord()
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
                PageId = "ceGeneralSetupSearchResults",
                Title = _localizer["General Cost Setup Search Results"].ToString(),
                CanAddRecord = await CanAddRecord()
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
                var cEGeneralSetups = this.TmkCEGeneralSetups;
                if (mainSearchFilters.Count > 0)
                {
                    //cEGeneralSetups = AddRelatedDataCriteria(cEGeneralSetups, mainSearchFilters);
                    cEGeneralSetups = _ceGeneralSetupViewModelService.AddCriteria(cEGeneralSetups, mainSearchFilters);
                }
                 var result = await CreateViewModelForGrid(request, cEGeneralSetups);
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
                
        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                return RedirectToAction("Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["General Cost Setup Detail"].ToString(),
                RecordId = detail.CEGeneralId,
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
            ViewBag.DownloadName = "General Cost Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(viewModel, ReportType.TmkCEGeneralCostSetupPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> Add(bool fromSearch = false)
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            var page = await PrepareAddScreen();
            if (page.Detail == null)
                return RedirectToAction("Index");

            if (TempData["CopyOptions"] != null)
            {                
                await ExtractCopyParams(page);
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer[$"New General Cost Setup"].ToString(),
                RecordId = detail.CEGeneralId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        private async Task<DetailPageViewModel<TmkCEGeneralSetupDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<TmkCEGeneralSetupDetailViewModel>
            {
                Detail = new TmkCEGeneralSetupDetailViewModel()
            };

            viewModel.AddTrademarkCostEstimatorSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var ceGeneralSetup = _ceGeneralSetupService.TmkCEGeneralSetups.FirstOrDefault(c => c.CEGeneralId == id && c.tStamp == Convert.FromBase64String(tStamp));
            if (ceGeneralSetup != null)
            {
                await _ceGeneralSetupService.DeleteCEGeneralSetup(ceGeneralSetup);
                return Ok();
            }
            else
                return BadRequest(_localizer["Unable to perform operation because the record is no longer on file or has been modified by another user."]);
            
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] TmkCEGeneralSetup ceGeneralSetup)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(ceGeneralSetup, ceGeneralSetup.CEGeneralId);

                if (ceGeneralSetup.CEGeneralId > 0)
                {
                    await _ceGeneralSetupService.UpdateCEGeneralSetup(ceGeneralSetup);
                }                    
                else
                {
                    await _ceGeneralSetupService.AddCEGeneralSetup(ceGeneralSetup);
                    if (!string.IsNullOrEmpty(ceGeneralSetup.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<TmkCEGeneralSetupCopyViewModel>(ceGeneralSetup.CopyOptions);
                        var userName = User.GetUserName();
                        await _ceGeneralSetupService.CopyCEGeneralSetup(copyOptions.CopyCEGeneralId, ceGeneralSetup.CEGeneralId, userName,
                            copyOptions.CopyCosts);
                    }
                }                    

                return Json(ceGeneralSetup.CEGeneralId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var ceGeneralSetup = await GetById(id);
            if (ceGeneralSetup == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = ceGeneralSetup.CreatedBy, dateCreated = ceGeneralSetup.DateCreated, updatedBy = ceGeneralSetup.UpdatedBy, lastUpdate = ceGeneralSetup.LastUpdate, tStamp = ceGeneralSetup.tStamp });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_ceGeneralSetupService.TmkCEGeneralSetups, request, property, text, filterType, requiredRelation);
        }
       
        private async Task<DetailPageViewModel<TmkCEGeneralSetupDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<TmkCEGeneralSetupDetailViewModel>
            {
                Detail = await GetById(id)
            };

            if (viewModel.Detail != null)
            {
                viewModel.AddTrademarkCostEstimatorSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide email buttons
                viewModel.CanEmail = false;                

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
                viewModel.EditScreenUrl = Url.Action("Detail", new { id = id });
                viewModel.SearchScreenUrl = Url.Action("Index");
            }
            return viewModel;
        }

        private async Task<TmkCEGeneralSetupDetailViewModel> GetById(int id)
        {
            var detail = await _ceGeneralSetupService.TmkCEGeneralSetups.ProjectTo<TmkCEGeneralSetupDetailViewModel>().FirstOrDefaultAsync(c => c.CEGeneralId == id);            
            return detail;
        }

        private async Task<bool> CanAddRecord()
        {
            return (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CostEstimatorModify)).Succeeded;
        }

        //private IQueryable<TmkCEGeneralSetup> AddRelatedDataCriteria(IQueryable<TmkCEGeneralSetup> ceGeneralSetups, List<QueryFilterViewModel> mainSearchFilters)
        //{
        //    var countryName = mainSearchFilters.FirstOrDefault(f => f.Property == "GeneralName");
        //    if (countryName != null)
        //    {
        //        ceGeneralSetups = ceGeneralSetups.Where(c => EF.Functions.Like(c.TmkGeneral.GeneralName, countryName.Value));
        //        mainSearchFilters.Remove(countryName);
        //    }

        //    return ceGeneralSetups;
        //}

        private async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<TmkCEGeneralSetup> ceGeneralSetups)
        {
            var model = ceGeneralSetups.ProjectTo<TmkCEGeneralSetupSearchViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(c => c.CostSetup).ThenBy(c => c.Description);

            var ids = await model.Select(c => c.CEGeneralId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        [HttpGet()]
        public async Task<IActionResult> Copy(int id)
        {
            var settings = await _settings.GetSetting();
            var generalSetup = await GetById(id);

            var viewModel = new TmkCEGeneralSetupCopyViewModel
                            {
                                CopyCEGeneralId = id,
                                CostSetup = generalSetup.CostSetup,                                
                                CopyCosts = true
                            };

            return PartialView("_Copy", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditCopied([FromBody] TmkCEGeneralSetupCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var generalSetup = await GetById(copy.CopyCEGeneralId); //make sure that user has permission to this record
            if (generalSetup == null)
                return BadRequest();

            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");

        }

        private async Task ExtractCopyParams(DetailPageViewModel<TmkCEGeneralSetupDetailViewModel> page)
        {
            var settings = await _settings.GetSetting();
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<TmkCEGeneralSetupCopyViewModel>(copyOptionsString);

            var source = await GetById(copyOptions.CopyCEGeneralId);

            page.Detail = new TmkCEGeneralSetupDetailViewModel();
            page.Detail.CEGeneralId = 0;
            page.Detail.CostSetup = copyOptions.CostSetup;            
        }

        public async Task<IActionResult> GetGeneralSetupList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_ceGeneralSetupService.TmkCEGeneralSetups, request, property, text, filterType, new string[] { "CEGeneralId", "CostSetup", "Description" }, requiredRelation);
        }

        #region Cost Estimator Guide

        public async Task<IActionResult> GeneralCostRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var generalCostList = await _ceGeneralSetupService.TmkCEGeneralCosts
                .Where(t => t.CEGeneralId == parentId)
                .OrderBy(t => t.OrderOfEntry)
                .ToListAsync();

            foreach (var guide in generalCostList)
            {
                guide.DataTypeDisplay = guide.DataType.GetDisplayName();
            }

            return Json(generalCostList.ToDataSourceResult(request));
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> GeneralCostUpdate([DataSourceRequest] DataSourceRequest request, TmkCEGeneralCost generalCost, bool isUpdate, int parentId )
        {    
            if (parentId != 0)
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                IEnumerable<TmkCEGeneralCost> added = Enumerable.Empty<TmkCEGeneralCost>();
                IEnumerable<TmkCEGeneralCost> updated = Enumerable.Empty<TmkCEGeneralCost>();
                IEnumerable<TmkCEGeneralCost> deleted = Enumerable.Empty<TmkCEGeneralCost>();
                
                UpdateEntityStamps(generalCost, generalCost.CostId);
                if (isUpdate)
                {                    
                    updated = new List<TmkCEGeneralCost>() { generalCost };
                }
                else
                {
                    added = new List<TmkCEGeneralCost>() { generalCost };
                }

                await _ceGeneralSetupService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Cost has been saved successfully."].ToString() :
                    _localizer["Costs have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorCanDelete)]
        public async Task<IActionResult> GeneralCostDelete([DataSourceRequest] DataSourceRequest request, TmkCEGeneralCost deleted)
        {            
            if (deleted.CEGeneralId > 0)
            {
                await _ceGeneralSetupService.UpdateChild(deleted.CEGeneralId, User.GetUserName(), new List<TmkCEGeneralCost>(), new List<TmkCEGeneralCost>(), new List<TmkCEGeneralCost>() { deleted });
                return Ok(new { success = _localizer["Cost has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> GeneralCostReorder(int id, int newIndex)
        {
            await _ceGeneralSetupService.ReorderCEGeneralCost(id, User.GetUserName(), newIndex);

            return Ok(new { success = _localizer["Entry has been updated successfully."].ToString() });
        }

        public IActionResult GetDataTypeList(string property, string text, FilterType filterType)
        {
            var result = new List<SelectListItem>();
            foreach (int i in Enum.GetValues(typeof(TmkCECostDataType)))
            {
                var dataType = (TmkCECostDataType)i;

                //Hide options temporary for General Cost Setup
                if (dataType == TmkCECostDataType.Date || dataType == TmkCECostDataType.Selection || dataType == TmkCECostDataType.NumericRange)
                    continue;

                DisplayAttribute[] attributes = (DisplayAttribute[])dataType
                   .GetType()
                   .GetField(dataType.ToString())
                   .GetCustomAttributes(typeof(DisplayAttribute), false);
                if (attributes.Length > 0)
                {
                    result.Add(new SelectListItem { Text = attributes[0].Name, Value = i.ToString() });
                }
            }
            return Json(result);
        }

        public async Task<IActionResult> GetCostTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_costTypeService.QueryableList.Where(d => d.UseInCE), request, property, text, filterType, new string[] { "CostTypeId", "CostType", "Description", "DefaultCost" }, requiredRelation);
        }
        #endregion

    }
}