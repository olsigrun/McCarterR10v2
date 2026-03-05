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
using R10.Core.Interfaces.Trademark;
using R10.Web.Models.DashboardViewModels;
using R10.Web.Areas.Trademark.Services;
using Newtonsoft.Json;
using R10.Web.Areas.ForeignFiling.ViewModels;
using Microsoft.Graph;
using R10.Core.Entities.Trademark;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessCostEstimator)]
    public class CostEstimatorController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<TmkCostEstimator> _costEstimatorViewModelService;
        private readonly ITmkCostEstimatorService _costEstimatorService;        
        private readonly IParentEntityService<TmkCountry, TmkAreaCountry> _tmkCountryService;
        private readonly IChildEntityService<TmkCostEstimator, TmkCostEstimatorCountry> _costEstCountryService;
        private readonly IStringLocalizer<CostEstimatorResource> _localizer;
        private readonly ISystemSettings<TmkSetting> _settings;
        private readonly IReportService _reportService;
        private readonly ITmkTrademarkService _tmkTrademarkService;
        private readonly IEntityService<TmkBudgetManagement> _budgetManagementAuxService;
        private readonly IEntityService<TmkCostType> _costTypeService;
        private readonly TmkBudgetManagementService _budgetManagementService;
        private readonly ITmkCECountrySetupService _ceCountrySetupService;
        private readonly IParentEntityService<TmkCEFee, TmkCEFeeDetail> _ceFeeService;
        private readonly IDueDateService<TmkActionDue, TmkDueDate> _dueDateService;
        private readonly IClientService _clientService;

        private readonly string _dataContainer = "costEstimatorDetailsView";

        public CostEstimatorController(
            IAuthorizationService authService,
            ITmkCostEstimatorService costEstimatorService,            
            IViewModelService<TmkCostEstimator> costEstimatorViewModelService,
            IParentEntityService<TmkCountry, TmkAreaCountry> tmkCountryService,
            IChildEntityService<TmkCostEstimator, TmkCostEstimatorCountry> costEstCountryService,
            IStringLocalizer<CostEstimatorResource> localizer,
            IReportService reportService,
            ISystemSettings<TmkSetting> settings,
            ITmkTrademarkService tmkTrademarkService,
            IEntityService<TmkBudgetManagement> budgetManagementAuxService,
            IEntityService<TmkCostType> costTypeService,
            ICostTrackingService<TmkCostTrack> costTrackingService,
            ITmkCECountrySetupService ceCountrySetupService,
            IParentEntityService<TmkCEFee, TmkCEFeeDetail> ceFeeService,
            IDueDateService<TmkActionDue, TmkDueDate> dueDateService,
            IClientService clientService
            )
        {
            _authService = authService;
            _costEstimatorService = costEstimatorService;
            _costEstimatorViewModelService = costEstimatorViewModelService;            
            _tmkCountryService = tmkCountryService;
            _costEstCountryService = costEstCountryService;
            _localizer = localizer;
            _settings = settings;
            _reportService = reportService;
            _tmkTrademarkService = tmkTrademarkService;
            _budgetManagementAuxService = budgetManagementAuxService;
            _costTypeService = costTypeService;

            _budgetManagementService = new TmkBudgetManagementService(costTrackingService);

            _ceCountrySetupService = ceCountrySetupService;
            _ceFeeService = ceFeeService;

            _dueDateService = dueDateService;
            _clientService = clientService;
        }

        public async Task<IActionResult> Index()
        {
            ////redirect decision makers to IPDecisionCentral
            //if (User.ShowIPDecisionCentral())
            //    return RedirectToAction("CostEstimator", "IPDecisionCentral", new { area = "" });

            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "costEstimatorSearch",
                Title = _localizer["Cost Estimator Search"].ToString(),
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
                PageId = "costEstimatorSearchResults",
                Title = _localizer["Cost Estimator Search Results"].ToString(),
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
                var costEstimators = this.TmkCostEstimators;
                if (mainSearchFilters.Count > 0)
                {
                    costEstimators = AddRelatedDataCriteria(costEstimators, mainSearchFilters);
                    costEstimators = _costEstimatorViewModelService.AddCriteria(costEstimators, mainSearchFilters);
                }
                 var result = await CreateViewModelForGrid(request, costEstimators);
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
        public IActionResult DetailLink(int? id, int? ddId = null)
        {
            if (id > 0)
            {
                return RedirectToAction(nameof(Detail), new { id = id, singleRecord = true, fromSearch = true });
            }
            else
            {
                return RedirectToAction(nameof(Add), new { fromSearch = true, ddId = ddId });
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
                Title = _localizer["Cost Estimator Detail"].ToString(),
                RecordId = detail.KeyId,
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
            ViewBag.DownloadName = "Cost Estimator Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] TmkCostEstimatorPrintViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(viewModel, ReportType.TmkCECostEstimatorPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> Add(bool fromSearch = false, int? ddId = null)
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
            detail.DDId = ddId;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer[$"New Cost Estimator"].ToString(),
                RecordId = detail.KeyId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch,
                AfterInsert = "tmkCostEstimatorPage.afterInsert"
            };

            return PartialView("Index", model);
        }

        private async Task<DetailPageViewModel<TmkCostEstimatorDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<TmkCostEstimatorDetailViewModel>
            {
                Detail = new TmkCostEstimatorDetailViewModel()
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
            var costEstimator = _costEstimatorService.TmkCostEstimators.FirstOrDefault(c => c.KeyId == id && c.tStamp == Convert.FromBase64String(tStamp));
            if (costEstimator != null)
            {
                await _costEstimatorService.Delete(costEstimator);
                return Ok();
            }
            else
                return BadRequest(_localizer["Unable to perform operation because the record is no longer on file or has been modified by another user."]);
            
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] TmkCostEstimator costEstimator)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(costEstimator, costEstimator.KeyId);
                var isNewRec = false;
                if (costEstimator.KeyId > 0)
                    await _costEstimatorService.Update(costEstimator);
                else
                {
                    await _costEstimatorService.Add(costEstimator);
                    isNewRec = true;
                    if (!string.IsNullOrEmpty(costEstimator.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<TmkCostEstimatorCopyViewModel>(costEstimator.CopyOptions);
                        var userName = User.GetUserName();
                        await _costEstimatorService.CopyCostEstimator(copyOptions.CopyKeyId, costEstimator.KeyId, userName,
                            copyOptions.CopyCountries, copyOptions.CopyAnswers);
                        isNewRec = false;
                    }
                }                    

                return Json(new { id = costEstimator.KeyId, isNewRec = isNewRec });
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorRemarksOnly)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] TmkCostEstimator costEstimator)
        {
            UpdateEntityStamps(costEstimator, costEstimator.KeyId);
            await _costEstimatorService.UpdateRemarks(costEstimator);
            return Json(costEstimator.KeyId);           
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var costEstimator = await GetById(id);
            if (costEstimator == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = costEstimator.CreatedBy, dateCreated = costEstimator.DateCreated, updatedBy = costEstimator.UpdatedBy, lastUpdate = costEstimator.LastUpdate, tStamp = costEstimator.tStamp });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_costEstimatorService.TmkCostEstimators, request, property, text, filterType, requiredRelation);
        }
                            
        
        protected IQueryable<TmkCostEstimator> TmkCostEstimators => _costEstimatorService.TmkCostEstimators;

        private async Task<DetailPageViewModel<TmkCostEstimatorDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<TmkCostEstimatorDetailViewModel>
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

                //var estimateCosts = await GetAllCosts(id);
                var estimateCosts = await _costEstimatorService.GetEstimatedCosts(id);

                var totalEstimateCost = estimateCosts.Sum(d => d.EstimatedCost);

                var culture = Thread.CurrentThread.CurrentCulture.Name;
                //viewModel.Detail.TotalCostEstimate = ((decimal)totalEstimateCost).FormatToDisplay(culture);
                viewModel.Detail.TotalCostEstimate = ((decimal)totalEstimateCost).ToString("N0");
                viewModel.Detail.CountryCosts = estimateCosts.Select(d => new ChartDTO()
                                                                {
                                                                    Category = d.Country,
                                                                    Group = d.CountryName,
                                                                    //Color = ((decimal)d.EstimatedCost).FormatToDisplay(culture),
                                                                    Color = ((decimal)d.EstimatedCost).ToString("N0"),
                                                                    Value = (decimal)d.EstimatedCost
                                                                }).ToList();
            }
            return viewModel;
        }

        private async Task<TmkCostEstimatorDetailViewModel> GetById(int id)
        {
            var detail = await _costEstimatorService.TmkCostEstimators.ProjectTo<TmkCostEstimatorDetailViewModel>().FirstOrDefaultAsync(c => c.KeyId == id);            
            return detail;
        }

        private async Task<bool> CanAddRecord()
        {
            return (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CostEstimatorModify)).Succeeded;
        }

        private IQueryable<TmkCostEstimator> AddRelatedDataCriteria(IQueryable<TmkCostEstimator> costEstimators, List<QueryFilterViewModel> mainSearchFilters)
        {
            //var countryName = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryName");
            //if (countryName != null)
            //{
            //    costEstimators = costEstimators.Where(c => EF.Functions.Like(c.TmkCountry.CountryName, countryName.Value));
            //    mainSearchFilters.Remove(countryName);
            //}

            return costEstimators;
        }

        private async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<TmkCostEstimator> costEstimators)
        {
            var model = costEstimators.ProjectTo<TmkCostEstimatorSearchViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(c => c.Name);

            var ids = await model.Select(c => c.KeyId).ToArrayAsync();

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
            var costEstimator = await GetById(id);

            var viewModel = new TmkCostEstimatorCopyViewModel
            {
                CopyKeyId = id,
                CostEstimatorName = costEstimator.Name,
                CopyCountries = true,
                CopyAnswers = true
            };

            return PartialView("_Copy", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditCopied([FromBody] TmkCostEstimatorCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var costEstimator = await GetById(copy.CopyKeyId); 
            if (costEstimator == null)
                return BadRequest();

            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");

        }

        private async Task ExtractCopyParams(DetailPageViewModel<TmkCostEstimatorDetailViewModel> page)
        {
            var settings = await _settings.GetSetting();
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<TmkCostEstimatorCopyViewModel>(copyOptionsString);

            var source = await GetById(copyOptions.CopyKeyId);

            page.Detail = new TmkCostEstimatorDetailViewModel();
            page.Detail.KeyId = 0;
            page.Detail.Name = copyOptions.CostEstimatorName;            
            page.Detail.ApplicationType = source.ApplicationType;
        }

        #region Misc.
        public async Task<IActionResult> GetBaseTrademarkList([DataSourceRequest] DataSourceRequest request)
        {
            var data = await _costEstimatorService.TmkCostEstimatorBaseTmks.Select(d => new { d.TmkId, d.CaseNumber, d.Country, d.SubCase, d.TrademarkName, d.TrademarkStatus, d.ParentFilDate}).OrderBy(t => t.TrademarkName).ThenBy(t => t.CaseNumber).ThenBy(t => t.Country).ThenBy(t => t.SubCase).ToDataSourceResultAsync(request);

            return Json(data);
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.CostEstimatorModify)]
        [ValidateAntiForgeryToken]
        public async Task<PartialViewResult> GetCountries(int id, string countrySource)
        {
            //Popup Countries only show Country names that haven't been added yet;
            //When saving - use the IsDefault from Country Setup to select the countries;
            //User can change Country Setup record by updating the case type column;

            //Get Application Type
            //0 = Trademark; 1 = Madrid Protocol
            var costEstimator = await _costEstimatorService.QueryableList.AsNoTracking().Where(d => d.KeyId == id).FirstOrDefaultAsync();

            //Get added Country Ids
            var addedCECountryIds = await _costEstCountryService.QueryableList.Where(d => d.KeyId == id).Select(d => d.CECountryId).ToListAsync();

            //Get available countries from Country Setup
            var countryList = _ceCountrySetupService.TmkCECountrySetups
                                                            .Select(d => new { d.CECountryId, d.Country, d.TmkCountry.CountryName, d.CaseType, d.IsDefault })
                                                            .AsEnumerable()
                                                            .Where(d => !addedCECountryIds.Any() || !addedCECountryIds.Contains(d.CECountryId))
                                                            .ToList();

            var model = new CECountryListViewModel();

            model.CountrySource = countrySource;
            var filteredCountryList = countryList.Where(c =>
                                        (countrySource == "All" &&
                                            (costEstimator.ApplicationType == 0 && c.CaseType != "MPR")
                                                || (costEstimator.ApplicationType == 1 && c.CaseType == "MPR")
                                        )                                        
                                    ).ToList();

            //Add default countries where IsDefault is checked - first priority
            model.CountryList = filteredCountryList.Where(c => c.IsDefault)
                                        .Select(c => new CECopyCountry()
                                        {
                                            CECountryId = c.CECountryId,
                                            Country = c.Country,
                                            CountryName = c.CountryName
                                        })
                                        .Distinct()
                                        .ToList();

            //Get countries where IsDefault is unchecked - second priority if first is empty
            model.CountryList.AddRange(filteredCountryList.Where(c => !c.IsDefault && !model.CountryList.Any(t => t.Country == c.Country)
                                        )                                        
                                        .GroupBy(grp => new { grp.Country, grp.CountryName })
                                        .Select(d => d.OrderBy(o => o.Country).ThenBy(o => o.CaseType).First())
                                        .Select(c => new CECopyCountry()
                                        {
                                            CECountryId = c.CECountryId,
                                            Country = c.Country,
                                            CountryName = c.CountryName
                                        })
                                        .Distinct()
                                        .ToList());

            model.CountryRangeList = await GetCountryRanges();

            model.CountryList = model.CountryList.OrderBy(o => o.Country).ToList();

            ViewData.Model = model;
            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_Countries",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        private async Task<List<CECopyCountryRange>> GetCountryRanges()
        {
            var settings = await _settings.GetSetting();
            var rangeSetting = settings.CountryCopyRanges.Split("~|~");                                                       //      A|A|AZZZZ~|~B|B|BZZZZ~|~C|C|CZZZZZ
            var countryRanges = new List<CECopyCountryRange>();

            foreach (var settingItem in rangeSetting)
            {
                string[] values = settingItem.Split("|");
                if (values.Count() == 3)
                {
                    countryRanges.Add(new CECopyCountryRange { RangeLabel = values[0], CountryStart = values[1], CountryEnd = values[2] });
                }
            }
            return countryRanges;
        }

        public async Task<IActionResult> GetCountriesMap(int keyId)
        {
            var data = new List<WorldwideCoverageViewModel>();
            try
            {
                data = await _costEstCountryService.QueryableList
                    .Where(d => d.KeyId == keyId)                    
                    .Select(d => new WorldwideCoverageViewModel()
                    {
                        Longitude = (double)(d.TmkCountry.Longitude == null ? 0 : d.TmkCountry.Longitude),
                        Latitude = (double)(d.TmkCountry.Latitude == null ? 0 : d.TmkCountry.Latitude),
                        Country = d.TmkCountry.Country,
                        CountryName = d.TmkCountry.CountryName,
                        Value = 1,
                        Location = new decimal[] { (decimal)(d.TmkCountry.Latitude == null ? 0 : d.TmkCountry.Latitude), (decimal)(d.TmkCountry.Longitude == null ? 0 : d.TmkCountry.Longitude) }
                    }).ToListAsync();

                return Json(data);
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IActionResult> EstimatedCostsGridRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            //var data = await GetAllCosts(id);
            var data = await _costEstimatorService.GetEstimatedCosts(id);
            return Json(data.ToDataSourceResult(request));
        }
                
        public async Task<IActionResult> GetEstimateCosts(int id)
        {
            var settings = await _settings.GetSetting();

            var currencyFormat = settings.WidgetCurrencyFormat.Split("|")[0];
            var currencyString = settings.WidgetCurrencyFormat.Split("|")[1];

            //var data = await GetAllCosts(id);
            var data = await _costEstimatorService.GetEstimatedCosts(id);

            var totalCostEstimate = (decimal)(data.Sum(d => d.EstimatedCost));
            var culture = Thread.CurrentThread.CurrentCulture.Name;
            
            var result = data.Select(d => new ChartDTO() { Category = d.Country + ": " + currencyFormat + ((decimal)d.EstimatedCost).ToString("N0") }).ToList();

            var costEstimator = await _costEstimatorService.GetByIdAsync(id);
            if (totalCostEstimate != costEstimator.EstimatedCost)
            {
                costEstimator.EstimatedCost = totalCostEstimate;
                await _costEstimatorService.Update(costEstimator);

                var countries = await _costEstCountryService.QueryableList.Where(d => d.KeyId == id).ToListAsync();
                foreach (var country in data)
                {
                    var ceCountry = countries.Where(d => d.Country == country.Country).FirstOrDefault();
                    if (ceCountry != null)
                        ceCountry.EstimatedCost = (decimal)country.EstimatedCost;
                }
                await _costEstCountryService.Update(id, User.GetUserName(), countries, new List<TmkCostEstimatorCountry>(), new List<TmkCostEstimatorCountry>());
            }            

            return Ok(new { totalCostEstimate = totalCostEstimate, countryCosts = JsonConvert.SerializeObject(result) });
        }
                
        public async Task<IActionResult> GetCountryCostBarChart([DataSourceRequest] DataSourceRequest request, int id, bool showBudget)
        {
            //var data = await GetAllCosts(id);
            var data = await _costEstimatorService.GetEstimatedCosts(id);

            var projectedFilingDate = await _costEstimatorService.QueryableList.AsNoTracking()
                                            .Where(d => d.KeyId == id)
                                            .Select(d => d.ProjectedFilDate)
                                            .FirstOrDefaultAsync();

            var countries = await _costEstCountryService.QueryableList.Where(d => d.KeyId == id).Select(d => new { d.Country, d.CaseType }).ToListAsync();

            var result = data.Join(countries, data => data.Country, ctry => ctry.Country, (data, ctry) => new { data, ctry })
                .Select(d => new ChartViewModel()
                {
                    Category = _localizer["Cost Estimate"],
                    Group = d.data.Country,
                    Color = d.data.CountryName,
                    Name = d.ctry.CaseType,
                    Value = (decimal)d.data.EstimatedCost
                }).ToList();

            var settings = await _settings.GetSetting();
            if (showBudget && settings.IsBudgetManagementOn)
            {
                var costType = _costTypeService.QueryableList.FirstOrDefault(d => d.CostType.Contains("filing"));
                if (costType != null)
                {
                    var budgetManagements = _budgetManagementAuxService.QueryableList.Where(d => d.CostType.Equals(costType.CostType));
                    var countryBudgets = budgetManagements.ProjectTo<TmkBudgetManagementViewModel>();
                    var budgetList = new List<TmkBudgetManagementViewModel>();
                    foreach (TmkBudgetManagementViewModel criteria in countryBudgets)
                    {
                        criteria.RealCost = _budgetManagementService.GetRealCost(costType, criteria);
                        criteria.RemainingAmount = criteria.ForecastCost - criteria.RealCost;
                        budgetList.Add(criteria);
                    }

                    budgetList = budgetList.Where(d => result.Any(r => r.Group == d.Country
                                                                    && (string.IsNullOrEmpty(d.CaseType) || (r.Name == d.CaseType)))
                                                && (projectedFilingDate != null && ((DateTime)projectedFilingDate).Date >= d.FromDate.Date && ((DateTime)projectedFilingDate).Date <= d.ToDate.Date)
                                            )
                                            .ToList();

                    var budgetData = new List<ChartViewModel>();
                    foreach (var country in result.Where(d => budgetList.Any(b => b.Country == d.Group && (string.IsNullOrEmpty(b.CaseType) || (d.Name == b.CaseType)))))
                    {
                        budgetData.Add(new ChartViewModel()
                        {
                            Category = _localizer["Budget"],
                            Group = country.Group,
                            Color = country.Color,
                            Name = country.Name,
                            Value = budgetList.Where(d => d.Country == country.Group).Select(d => d.RemainingAmount).FirstOrDefault()
                        });
                    }
                    if (budgetData.Count > 0)
                    {
                        result.AddRange(budgetData);
                    }
                }
            }

            return Json(result);
        }

        public async Task<IActionResult> GetClientDesCountry(int keyId, int clientId = 0)
        {
            var desCountries = new List<string?>();
            var costEstimator = await _costEstimatorService.GetByIdAsync(keyId);
            if (costEstimator != null)
            {
                //From Contact-Client
                if (clientId > 0)
                {
                    desCountries = await _clientService.ClearanceQueryableList
                                                .Where(d => d.ClientID == clientId)
                                                .Select(d => d.ClientDesignatedCountries.Where(c => c.SystemType == "T").Select(c => c.DesCtry).ToList())
                                                .FirstOrDefaultAsync();
                }
                //From base trademark
                else if (costEstimator.TmkId > 0)
                {
                    desCountries = await _tmkTrademarkService.TmkTrademarks
                                                .Where(d => d.TmkId == costEstimator.TmkId)
                                                .Select(d => d.Client.ClientDesignatedCountries.Where(c => c.SystemType == "T").Select(c => c.DesCtry).ToList())
                                                .FirstOrDefaultAsync();
                }
                //From RMS
                else if (costEstimator.DDId > 0)
                {
                    desCountries = await _dueDateService.QueryableList
                                                .Where(d => d.DDId == costEstimator.DDId)
                                                .Select(d => d.TmkActionDue.TmkTrademark.Client.ClientDesignatedCountries.Where(c => c.SystemType == "P").Select(c => c.DesCtry).ToList())
                                                .FirstOrDefaultAsync();
                }
            }
            return Json(desCountries);
        }

        #endregion
    }
}