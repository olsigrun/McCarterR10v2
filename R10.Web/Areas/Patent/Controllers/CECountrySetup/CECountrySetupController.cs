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
using R10.Core.Entities.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Core.Helpers;
using ActiveQueryBuilder.Core;
using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Mvc.Rendering;
using Newtonsoft.Json;
using R10.Core.Services;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostEstimator)]
    public class CECountrySetupController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatCECountrySetup> _ceCountrySetupViewModelService;
        private readonly IPatCECountrySetupService _ceCountrySetupService;        
        private readonly IParentEntityService<PatCountry, PatAreaCountry> _patCountryService;
        private readonly IStringLocalizer<CostEstimatorResource> _localizer;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IReportService _reportService;
        private readonly IEntityService<PatCostType> _costTypeService;

        private readonly string _dataContainer = "ceCountrySetupDetailsView";

        public CECountrySetupController(
            IAuthorizationService authService,
            IPatCECountrySetupService ceCountrySetupService,            
            IViewModelService<PatCECountrySetup> ceCountrySetupViewModelService,
            IParentEntityService<PatCountry, PatAreaCountry> patCountryService,
            IStringLocalizer<CostEstimatorResource> localizer,
            IReportService reportService,
            ISystemSettings<PatSetting> settings,
            IEntityService<PatCostType> costTypeService
            )
        {
            _authService = authService;
            _ceCountrySetupService = ceCountrySetupService;
            _ceCountrySetupViewModelService = ceCountrySetupViewModelService;            
            _patCountryService = patCountryService;
            _localizer = localizer;
            _settings = settings;
            _reportService = reportService;
            _costTypeService = costTypeService;
        }

        protected IQueryable<PatCECountrySetup> PatCECountrySetups => _ceCountrySetupService.PatCECountrySetups;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "ceCountrySetupSearch",
                Title = _localizer["Country Cost Setup Search"].ToString(),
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
                PageId = "ceCountrySetupSearchResults",
                Title = _localizer["Country Cost Setup Search Results"].ToString(),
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
                var cECountrySetups = this.PatCECountrySetups;
                if (mainSearchFilters.Count > 0)
                {
                    cECountrySetups = AddRelatedDataCriteria(cECountrySetups, mainSearchFilters);
                    cECountrySetups = _ceCountrySetupViewModelService.AddCriteria(cECountrySetups, mainSearchFilters);
                }
                 var result = await CreateViewModelForGrid(request, cECountrySetups);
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
                Title = _localizer["Country Cost Setup Detail"].ToString(),
                RecordId = detail.CECountryId,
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
            ViewBag.DownloadName = "Country Cost Setup Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(viewModel, ReportType.PatCECountryCostSetupPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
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
                Title = _localizer[$"New Country Cost Setup"].ToString(),
                RecordId = detail.CECountryId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        private async Task<DetailPageViewModel<PatCECountrySetupDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatCECountrySetupDetailViewModel>
            {
                Detail = new PatCECountrySetupDetailViewModel()
            };

            viewModel.AddPatentCostEstimatorSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var ceCountrySetup = _ceCountrySetupService.PatCECountrySetups.FirstOrDefault(c => c.CECountryId == id && c.tStamp == Convert.FromBase64String(tStamp));
            if (ceCountrySetup != null)
            {
                await _ceCountrySetupService.DeleteCECountrySetup(ceCountrySetup);
                return Ok();
            }
            else
                return BadRequest(_localizer["Unable to perform operation because the record is no longer on file or has been modified by another user."]);
            
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatCECountrySetup ceCountrySetup)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(ceCountrySetup, ceCountrySetup.CECountryId);

                if (ceCountrySetup.CECountryId > 0)
                {
                    await _ceCountrySetupService.UpdateCECountrySetup(ceCountrySetup);
                }                    
                else
                {
                    await _ceCountrySetupService.AddCECountrySetup(ceCountrySetup);
                    if (!string.IsNullOrEmpty(ceCountrySetup.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<PatCECountrySetupCopyViewModel>(ceCountrySetup.CopyOptions);
                        var userName = User.GetUserName();
                        await _ceCountrySetupService.CopyCECountrySetup(copyOptions.CopyCECountryId, ceCountrySetup.CECountryId, userName,
                            copyOptions.CopyCosts);
                    }
                }                    

                return Json(ceCountrySetup.CECountryId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var ceCountrySetup = await GetById(id);
            if (ceCountrySetup == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = ceCountrySetup.CreatedBy, dateCreated = ceCountrySetup.DateCreated, updatedBy = ceCountrySetup.UpdatedBy, lastUpdate = ceCountrySetup.LastUpdate, tStamp = ceCountrySetup.tStamp });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_ceCountrySetupService.PatCECountrySetups, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetCountryList(string property, string text, FilterType filterType)
        {
            var countries = _patCountryService.QueryableList;
            countries = countries.Where(c => c.PatCECountrySetups.Any());
            countries = QueryHelper.BuildCriteria(countries, property, text, filterType);
            var list = await countries.Select(c => new { Country = c.Country, CountryName = c.CountryName }).OrderBy(c => c.Country).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetCaseTypeList(string property, string text, FilterType filterType)
        {
            var caseTypes = _ceCountrySetupService.PatCaseTypes.Where(c => c.CaseTypeCECountrySetups.Any());
            caseTypes = QueryHelper.BuildCriteria(caseTypes, property, text, filterType);
            var list = await caseTypes.Select(c => new { CaseType = c.CaseType, Description = c.Description }).OrderBy(c => c.CaseType).ToListAsync();
            return Json(list);
        }        

        private async Task<DetailPageViewModel<PatCECountrySetupDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatCECountrySetupDetailViewModel>
            {
                Detail = await GetById(id)
            };

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentCostEstimatorSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide email buttons
                viewModel.CanEmail = false;                

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
                viewModel.EditScreenUrl = Url.Action("Detail", new { id = id });
                viewModel.SearchScreenUrl = Url.Action("Index");

                var hasCPICost = await _ceCountrySetupService.PatCECountryCosts.AnyAsync(d => d.CECountryId == id && d.CPICost);
                var isCPIAdmin = User.IsSuper();

                viewModel.CanDeleteRecord = viewModel.CanDeleteRecord && (!hasCPICost || isCPIAdmin);
                viewModel.Detail.HasCPICost = hasCPICost;
            }
            return viewModel;
        }

        private async Task<PatCECountrySetupDetailViewModel> GetById(int id)
        {
            var detail = await _ceCountrySetupService.PatCECountrySetups.ProjectTo<PatCECountrySetupDetailViewModel>().FirstOrDefaultAsync(c => c.CECountryId == id);            
            return detail;
        }

        private async Task<bool> CanAddRecord()
        {
            return (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CostEstimatorModify)).Succeeded;
        }

        private IQueryable<PatCECountrySetup> AddRelatedDataCriteria(IQueryable<PatCECountrySetup> ceCountrySetups, List<QueryFilterViewModel> mainSearchFilters)
        {
            var countryName = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryName");
            if (countryName != null)
            {
                ceCountrySetups = ceCountrySetups.Where(c => EF.Functions.Like(c.PatCountry.CountryName, countryName.Value));
                mainSearchFilters.Remove(countryName);
            }
            if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Cost.")) != null)
            {
                var costDescription = mainSearchFilters.FirstOrDefault(f => f.Property == "Cost.Description");                

                if (costDescription != null)
                {
                    ceCountrySetups = ceCountrySetups.Where(c => c.PatCECountryCosts.Any(cc => EF.Functions.Like(cc.Description, costDescription.Value)));
                    mainSearchFilters.Remove(costDescription);
                }
            }

            return ceCountrySetups;
        }

        private async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<PatCECountrySetup> ceCountrySetups)
        {
            var model = ceCountrySetups.ProjectTo<PatCECountrySetupSearchViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(c => c.CountryName).ThenBy(c => c.CaseType).ThenBy(c => c.EntityStatus);

            var ids = await model.Select(c => c.CECountryId).ToArrayAsync();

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
            var countrySetup = await GetById(id);

            var viewModel = new PatCECountrySetupCopyViewModel
                            {
                                CopyCECountryId = id,
                                Country = countrySetup.Country,
                                CaseType = countrySetup.CaseType,
                                EntityStatus = countrySetup.EntityStatus,
                                CurrencyType = countrySetup.CurrencyType,
                                CopyCosts = true
                            };

            return PartialView("_Copy", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditCopied([FromBody] PatCECountrySetupCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var countrySetup = await GetById(copy.CopyCECountryId); //make sure that user has permission to this record
            if (countrySetup == null)
                return BadRequest();

            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");

        }

        private async Task ExtractCopyParams(DetailPageViewModel<PatCECountrySetupDetailViewModel> page)
        {
            var settings = await _settings.GetSetting();
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<PatCECountrySetupCopyViewModel>(copyOptionsString);

            var source = await GetById(copyOptions.CopyCECountryId);

            page.Detail = new PatCECountrySetupDetailViewModel();
            page.Detail.CECountryId = 0;
            page.Detail.Country = copyOptions.Country;
            page.Detail.CaseType = copyOptions.CaseType;
            page.Detail.EntityStatus = copyOptions.EntityStatus;
            page.Detail.CurrencyType = copyOptions.CurrencyType;
        }

        #region Cost Estimator Guide

        public async Task<IActionResult> CountryCostRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var countryCostList = await _ceCountrySetupService.PatCECountryCosts
                .Where(t => t.CECountryId == parentId)
                .OrderBy(t => t.OrderOfEntry)
                .ToListAsync();

            foreach (var guide in countryCostList)
            {
                guide.DataTypeDisplay = guide.DataType.GetDisplayName();
            }

            return Json(countryCostList.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> CountryCostUpdate([DataSourceRequest] DataSourceRequest request, PatCECountryCost countryCost, bool isUpdate, int parentId )
        {    
            if (parentId != 0)
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                IEnumerable<PatCECountryCost> added = Enumerable.Empty<PatCECountryCost>();
                IEnumerable<PatCECountryCost> updated = Enumerable.Empty<PatCECountryCost>();
                IEnumerable<PatCECountryCost> deleted = Enumerable.Empty<PatCECountryCost>();
                
                UpdateEntityStamps(countryCost, countryCost.CostId);
                if (isUpdate)
                {                    
                    updated = new List<PatCECountryCost>() { countryCost };
                }
                else
                {
                    added = new List<PatCECountryCost>() { countryCost };
                }

                await _ceCountrySetupService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Cost has been saved successfully."].ToString() :
                    _localizer["Costs have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorCanDelete)]
        public async Task<IActionResult> CountryCostDelete([DataSourceRequest] DataSourceRequest request, PatCECountryCost deleted)
        {            
            if (deleted.CECountryId > 0)
            {
                await _ceCountrySetupService.UpdateChild(deleted.CECountryId, User.GetUserName(), new List<PatCECountryCost>(), new List<PatCECountryCost>(), new List<PatCECountryCost>() { deleted });
                return Ok(new { success = _localizer["Cost has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> CountryCostReorder(int id, int newIndex)
        {
            await _ceCountrySetupService.ReorderCECountryCost(id, User.GetUserName(), newIndex);

            return Ok(new { success = _localizer["Entry has been updated successfully."].ToString() });
        }            

        #region Cost Estimator Guide Child

        public async Task<IActionResult> CostChildRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var costChildList = await _ceCountrySetupService.PatCECountryCostChildren
                .Where(t => t.CostId == parentId)
                .OrderBy(t => t.COrderOfEntry)
                .ToListAsync();

            foreach (var child in costChildList)
            {
                child.CDataTypeDisplay = child.CDataType.GetDisplayName();
            }

            return Json(costChildList.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> CostChildUpdate([DataSourceRequest] DataSourceRequest request, PatCECountryCostChild costChild, bool isUpdate, int parentId)
        {
            if (parentId != 0)
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                IEnumerable<PatCECountryCostChild> added = Enumerable.Empty<PatCECountryCostChild>();
                IEnumerable<PatCECountryCostChild> updated = Enumerable.Empty<PatCECountryCostChild>();
                IEnumerable<PatCECountryCostChild> deleted = Enumerable.Empty<PatCECountryCostChild>();

                UpdateEntityStamps(costChild, costChild.CCId);
                
                if (isUpdate)
                {
                    updated = new List<PatCECountryCostChild>() { costChild };
                }
                else
                {
                    //Only allow 2 numeric children costs with same description under Boolean parent question
                    if (costChild.CDataType == CECostDataType.Numeric)
                    {
                        var counter = await _ceCountrySetupService.PatCECountryCostChildren
                                            .Where(d => d.CostId == parentId && d.CDescription == costChild.CDescription && d.CDataType == CECostDataType.Numeric).CountAsync();
                        if (counter > 1)
                        {
                            throw new Exception(_localizer["Cannot have more than 2 Numeric sub costs with the same question"]);
                        }
                    }                    

                    costChild.CostId = parentId;
                    added = new List<PatCECountryCostChild>() { costChild };
                }

                await _ceCountrySetupService.UpdateCostChild(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Cost Child has been saved successfully."].ToString() :
                    _localizer["Cost Children have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorCanDelete)]
        public async Task<IActionResult> CostChildDelete([DataSourceRequest] DataSourceRequest request, PatCECountryCostChild deleted)
        {
            if (deleted.CCId > 0)
            {
                await _ceCountrySetupService.UpdateCostChild(deleted.CostId, User.GetUserName(), new List<PatCECountryCostChild>(), new List<PatCECountryCostChild>(), new List<PatCECountryCostChild>() { deleted });
                return Ok(new { success = _localizer["Cost Child has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> CostChildReorder(int id, int newIndex)
        {
            await _ceCountrySetupService.ReorderCECostChild(id, User.GetUserName(), newIndex);

            return Ok(new { success = _localizer["Entry has been updated successfully."].ToString() });
        }

        #endregion

        public IActionResult GetDataTypeList(string property, string text, FilterType filterType, string dataSource, CECostDataType? parentDataType = null)
        {
            var result = new List<SelectListItem>();
            foreach (int i in Enum.GetValues(typeof(CECostDataType)))
            {
                var dataType = (CECostDataType)i;

                //Hide date option temporary for Cost Setup
                if (dataType == CECostDataType.Date)
                    continue;

                //Limit Data Type selection for child cost
                if (dataSource == "costchild")
                {
                    //If parent cost has DataType of Selection, only allows String for child
                    if (parentDataType == CECostDataType.Selection && dataType != CECostDataType.String)
                        continue;
                    else if (parentDataType == CECostDataType.Boolean && dataType != CECostDataType.Boolean && dataType != CECostDataType.Numeric)
                        continue;
                    else if (parentDataType == CECostDataType.NumericRange && dataType != CECostDataType.NumericRange)
                        continue;
                }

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
            return await GetPicklistData(_costTypeService.QueryableList.Where(d => d.UseInCE), request, property, text, filterType, new string[] { "CostTypeID", "CostType", "Description", "DefaultCost" }, requiredRelation);
        }
        #endregion

        public IActionResult GetEntityStatusList()
        {
            var entityStatusList = new List<SelectListItem>
            {
                new SelectListItem()
                {
                    Text = "",
                    Value =""
                },
                new SelectListItem()
                {
                    Text = "LE",
                    Value ="LE"
                },
                new SelectListItem()
                {
                    Text = "SE",
                    Value ="SE"
                },
                new SelectListItem()
                {
                    Text = "ME",
                    Value ="ME"
                }
            };
            return Json(entityStatusList);
        }

    }
}