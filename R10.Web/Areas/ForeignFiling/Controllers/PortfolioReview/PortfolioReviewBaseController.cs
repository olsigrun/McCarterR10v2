using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.ForeignFiling;
using R10.Web.Areas.ForeignFiling.Helpers;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.Controllers
{
    public class PortfolioReviewBaseController : BaseController
    {
        protected readonly IAuthorizationService _authService;
        protected readonly IFFDueService _dueService;
        protected readonly IFFDueCountryService _dueCountryService;
        protected readonly IStringLocalizer<SharedResource> _localizer;
        protected readonly ExportHelper _exportHelper;
        protected readonly IReportService _reportService;
        protected readonly IReportParameterService _reportParametersService;
        protected readonly ISystemSettings<FFSetting> _ffSettings;
        protected readonly ISystemSettings<PatSetting> _patSettings;

        public PortfolioReviewBaseController(
            IAuthorizationService authService,
            IFFDueService dueService,
            IFFDueCountryService dueCountryService,
            IStringLocalizer<SharedResource> localizer, 
            ExportHelper exportHelper, 
            IReportService reportService, 
            IReportParameterService reportParametersService, 
            ISystemSettings<FFSetting> ffSettings, 
            ISystemSettings<PatSetting> patSettings)
        {
            _authService = authService;
            _dueService = dueService;
            _dueCountryService = dueCountryService;
            _localizer = localizer;
            _exportHelper = exportHelper;
            _reportService = reportService;
            _reportParametersService = reportParametersService;
            _ffSettings = ffSettings;
            _patSettings = patSettings;
        }

        protected bool IsPortfolioReview => ControllerContext.RouteData.Values["controller"].ToString().ToUpper() == "PORTFOLIOREVIEW";
        protected SortDescriptor DefaultSort => new SortDescriptor() { Member = "DueDate", SortDirection = ListSortDirection.Ascending };

        [HttpPost]
        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, InstructionDataSourceRequest instructionRequest, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var ffSettings = await _ffSettings.GetSetting();

                var page = request.Page;
                var pageSize = request.PageSize <= 0 ? 20 : request.PageSize;
                var sort = DefaultSort;

                if (request.Sorts.Any())
                    sort = request.Sorts.FirstOrDefault();

                var total = instructionRequest.Total;
                var instructableIds = new List<int>();

                if (instructionRequest.Ids != null && instructionRequest.Ids.Any())
                    instructableIds = instructionRequest.Ids.ToList();

                IEnumerable<int> dueIds = new List<int>();

                //Service Fee option
                //var includeServiceFee = mainSearchFilters.GetServiceFeeOption(rmsSettings.HasServiceFee);

                //Moving between pages will use instructionRequest.Ids to get page data
                //Resorting will get new ids refreshing the search results
                if (!instructionRequest.IsPaging || !instructableIds.Any() || total < instructableIds.Count())
                {
                    var foreignFilingDue = _dueService.InstructableList.AddCriteria(mainSearchFilters);

                    dueIds = await foreignFilingDue.AddSort(sort).Select(d => d.DDId).ToListAsync();
                    total = dueIds.Count();
                    instructableIds = dueIds.Skip((page - 1) * pageSize).Take(pageSize).ToList();
                }

                var canAccessCostEstimator = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessCostEstimator)).Succeeded;
                var patSettings = await _patSettings.GetSetting();
                var data = await _dueService.InstructableList
                                .Where(d => instructableIds.Any(dueId => dueId == d.DDId))
                                .AddSort(sort)
                                .ProjectTo<InstructionViewModel>(patSettings.GetForeingFilingMapperConfig(), new { userId = canAccessCostEstimator ? User.GetUserIdentifier() : "" })
                                .ToListAsync();

                var result = new CPiDataSourceResult()
                {
                    Data = data,
                    Total = total,
                    Ids = dueIds.ToArray()
                };

                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = ForeignFilingAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveInstruction(int dueId, string instructionType, string reason, string source,
            List<string> ctryEP, List<string> ctryWO, List<string> ctryAll, string tStamp)
        {
            var result = await _dueService.SaveInstruction(dueId, instructionType, reason, source, ctryEP, ctryWO, ctryAll, Convert.FromBase64String(tStamp ?? ""), User.GetUserName());
            return Json(new { dueId = result.DueId, tStamp = result.tStamp, message = _localizer["Instruction has been saved successfully."].ToString() });
        }

        [HttpPost, Authorize(Policy = ForeignFilingAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<PartialViewResult> GetCountries(int ddId, string country, string caseType)
        {
            var dueCountries = await _dueCountryService.QueryableList.Where(c => c.FFDue.DDId == ddId).ToListAsync();
            var generatedCountries = dueCountries.Where(c => (c.GenId ?? 0) > 0).ToList();
            var hasDesCaseType = await _dueCountryService.DesCaseTypeList.AnyAsync(c => c.IntlCode == country && c.CaseType == caseType);
            var model = new CountryListViewModel(country);
            var labelAll = _localizer["All"].ToString();
            var isForeignFiling = await _dueService.IsForeignFiling(ddId);

            if (hasDesCaseType && country != "EP" && country != "WO")
            {
                //ignore other treaties
                hasDesCaseType = false;
            }

            //show All tab for foreign filing due action
            //hide All tab for EP validation
            //hide All tab for WO nationalization
            if (!hasDesCaseType || isForeignFiling)
                model.All = (await _dueCountryService.CountryList.Where(c => c.Country != country)
                                .Select(c => new { Country = c.Country, CountryName = c.CountryName })
                                .ToListAsync()).Select(c =>
                                    new CountryViewModel()
                                    {
                                        Country = c.Country,
                                        CountryName = c.CountryName,
                                        Selected = dueCountries.Any(d => d.Source == "All" && d.Country == c.Country),
                                        Generated = generatedCountries.Any(g => g.Source == "All" && g.Country == c.Country)
                                    }).ToList();

            //show EP tab for foreign filing due action
            //show EP tab for EP validation
            //hide EP tab for WO nationalization
            if (!hasDesCaseType || isForeignFiling || country == "EP")
                model.EP = (await _dueCountryService.DesCaseTypeList.Where(c => c.IntlCode == "EP" && c.CaseType == "PCT")
                                .Select(c => new { Country = c.DesCountry, CountryName = c.ChildCountry.CountryName })
                                .ToListAsync()).Select(c =>
                                    new CountryViewModel()
                                    {
                                        Country = c.Country,
                                        CountryName = c.CountryName,
                                        Selected = dueCountries.Any(d => d.Source == "EP" && d.Country == c.Country),
                                        Generated = generatedCountries.Any(g => g.Source == "EP" && g.Country == c.Country)
                                    }).ToList();

            //show WO tab for foreign filing due action
            //hide WO tab for EP validation
            //show WO tab for WO nationalization
            if (!hasDesCaseType || isForeignFiling || country == "WO") 
                model.WO = (await _dueCountryService.DesCaseTypeList.Where(c => c.IntlCode == "WO" && c.CaseType == "ORD")
                                .Select(c => new { Country = c.DesCountry, CountryName = c.ChildCountry.CountryName })
                                .ToListAsync()).Select(c =>
                                    new CountryViewModel()
                                    {
                                        Country = c.Country,
                                        CountryName = c.CountryName,
                                        Selected = dueCountries.Any(d => d.Source == "WO" && d.Country == c.Country),
                                        Generated = generatedCountries.Any(g => g.Source == "WO" && g.Country == c.Country)
                                    }).ToList();

            //move EP, WO, and US to top
            if (model.All.Any())
            {
                var pos = 0;

                var ep = model.All.Where(c => c.Country == "EP").FirstOrDefault();
                if (ep != null)
                {
                    model.All.Remove(ep);
                    model.All.Insert(pos++, ep);
                }

                var wo = model.All.Where(c => c.Country == "WO").FirstOrDefault();
                if (wo != null)
                {
                    model.All.Remove(wo);
                    model.All.Insert(pos++, wo);
                }

                var us = model.All.Where(c => c.Country == "US").FirstOrDefault();
                if (us != null)
                {
                    model.All.Remove(us);
                    model.All.Insert(pos++, us);
                }
            }

            //disable des countries that were already selected through other actions from same application
            //e.g. foreign filing due wo designation + chapter I or II due - 30mos + national filing due 31mos
            var appId = await _dueService.InstructableList.Where(d => d.DDId == ddId).Select(d => d.PatActionDue.AppId).FirstOrDefaultAsync();
            var disabledCountries = await _dueCountryService.QueryableList.Where(c => c.Source != "All" &&
                                        c.FFDue.PatDueDate.PatActionDue.AppId == appId &&                                
                                        c.FFDue.DDId != ddId &&
                                        c.FFDue.ClientInstrxType.GetCountries).ToListAsync();

            if (disabledCountries.Any(c => c.Source.ToUpper() == "ALL"))
                model.All.ForEach(m => { m.Disabled = disabledCountries.Any(c => c.Country == m.Country && c.Source.ToUpper() == "ALL"); });

            if (disabledCountries.Any(c => c.Source.ToUpper() == "EP"))
                model.EP.ForEach(m => { m.Disabled = disabledCountries.Any(c => c.Country == m.Country && c.Source.ToUpper() == "EP"); });

            if (disabledCountries.Any(c => c.Source.ToUpper() == "WO"))
                model.WO.ForEach(m => { m.Disabled = disabledCountries.Any(c => c.Country == m.Country && c.Source.ToUpper() == "WO"); });


            ViewData["LabelAll"] = labelAll;
            ViewData["DDId"] = ddId;
            ViewData.Model = model;
            return new PartialViewResult()
            {
                ViewName = "_Countries",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [Authorize(Policy = ForeignFilingAuthorizationPolicy.DecisionMaker)]
        public async Task<IActionResult> GetClientDesCountry(int ddId)
        {
            var desCountries = await _dueService.InstructableList.Where(d => d.DDId== ddId).Select(d => d.PatActionDue.CountryApplication.Invention.Client.ClientDesignatedCountries.Where(c => c.SystemType == "P").Select(c => c.DesCtry).ToList()).FirstOrDefaultAsync();
            return Json(desCountries);
        }

        [HttpPost, Authorize(Policy = ForeignFilingAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public PartialViewResult GetInstructionHistory(int dueId, bool showReason)
        {
            ViewData.Model = dueId;
            ViewData["ShowReason"] = showReason;

            return new PartialViewResult()
            {
                ViewName = "_InstructionHistory",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        public async Task<IActionResult> GetInstructionHistoryData([DataSourceRequest] DataSourceRequest request, int id)
        {
            var model = await _dueService.InstrxChangeLogList.Where(l => l.DueId == id)
                                .ProjectTo<InstrxChangeLogViewModel>()
                                .ToListAsync();
            return Json(model.ToDataSourceResult(request));
        }

        [HttpPost, Authorize(Policy = ForeignFilingAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public PartialViewResult GetPatentLicenses(int appId)
        {
            ViewData.Model = appId;

            return new PartialViewResult()
            {
                ViewName = "_PatentLicenses",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [HttpPost, Authorize(Policy = ForeignFilingAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public PartialViewResult GetPatentProducts(int appId)
        {
            ViewData.Model = appId;
            ViewData["ActivePage"] = IsPortfolioReview ? "ffPortfolioReviewPage" : "ffInstructionsPage";

            return new PartialViewResult()
            {
                ViewName = "_PatentProducts",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> ExportToExcel([FromBody] TicklerExportCriteria exportCriteria)
        {
            var ffSettings = await _ffSettings.GetSetting();
            var patSettings = await _patSettings.GetSetting();
            //var mapperOptions = new RMSMapperOptions(rmsSettings.HasDecisionMgt, await _amsDueService.IsDecisionManagementUser(), await _amsDueService.GetUserEntityId(), User.HasRespOfficeFilter(SystemType.RMS));
            //var data = await _amsInstructionViewModelService.CreateViewModelForExport<TicklerExport>(exportCriteria, User.GetRMSMapperConfig(mapperOptions));

            var isProductsOn = patSettings.IsProductsOn;
            var isLicenseesOn = patSettings.IsLicenseesOn;
            var isPatentScoreOn = patSettings.IsPatentScoreOn;
            var dueIds = exportCriteria.Ids.ToList();
            var data = await _dueService.InstructableList
                                .Where(d => exportCriteria.Ids.Contains(d.DDId))
                                .AddSort(exportCriteria.Sort)
                                .ProjectTo<TicklerExport>(patSettings.GetForeingFilingMapperConfig(), new {
                                    rowDelim = ffSettings.ReportExcelRecordDelimiter,
                                    colDelim = ffSettings.ReportExcelFieldDelimiter
                                })
                                .ToListAsync();

            var showClientRef = ffSettings.HasClientRef && (!IsPortfolioReview || ffSettings.PortfolioHasClientRef);
            //var showCostToExpiration = !IsPortfolioReview || rmsSettings.PortfolioHasCostToExpiration;
            var title = IsPortfolioReview ? _localizer["Portfolio Review"].Value : _localizer["Instructions"].Value;
            var excludeColumns = new List<string>();

            if (!showClientRef)
                excludeColumns.Add("ClientRef");

            //if (!showCostToExpiration)
            //    excludeColumns.Add("CostToExpiration");

            if (!isProductsOn)
                excludeColumns.Add("Products");

            if (!isLicenseesOn)
                excludeColumns.Add("Licensees");

            if (!isPatentScoreOn)
                excludeColumns.Add("PatentScore");

            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, title, _localizer,
                                                    imageColumnSuffix: "ImageFile",
                                                    imageRootFolder: patSettings.ImageFolder,
                                                    excludeColumns: excludeColumns);

            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), $"{title}.xlsx");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetReport([FromBody] FFPortfolioReportCriteria criteria)
        {
            var ffSettings = await _ffSettings.GetSetting();
            var paramId = await _reportParametersService.SaveParameter(criteria.Ids.ToList());

            try
            {
                return await _reportService.GetReport(new FFPortfolioReportCriteriaViewModel()
                {
                    Token = criteria.Token,
                    ParameterId = paramId,
                    Sort = criteria.Sort.Member,
                    SortDirection = (int)criteria.Sort.SortDirection,
                    ShowClientRef = ffSettings.HasClientRef && (!IsPortfolioReview || ffSettings.PortfolioHasClientRef),
                }, ReportType.FFPortfolioReport);
            }
            catch
            {
                return BadRequest(_reportService.GetErrorMessage());
            }
        }

        public async Task<IActionResult> GetActionDueList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.InstructableList.Select(d => new { ActionDue = d.PatActionDue.FFInstrxTypeAction.ActionDue ?? d.ActionDue }).Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.InstructableList.ProjectTo<ClientListViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetInstructionTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.InstructableList.ProjectTo<InstructionTypeViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.InstructableList.ProjectTo<CountryLookupViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.InstructableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetPatPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueService.CountryApplicationList, request, property, text, filterType, requiredRelation);
        }
    }
}
