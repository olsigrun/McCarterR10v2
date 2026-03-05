using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using ActiveQueryBuilder.Web.Server.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.DTOs;
using R10.Core.Entities.Patent;
using R10.Core.Identity;
using R10.Core.Interfaces;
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
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.InternalRTS)]
    public class PDTStatisticsController : BaseController
    {
        private readonly IRTSService _rtsService;
        private readonly IStringLocalizer<StatisticsResource> _localizer;
        private readonly IParentEntityService<PatCountry, PatAreaCountry> _patCountryService;
        private readonly IApplicationDbContext _repository;
        private readonly UserManager<CPiUser> _userManager;

        public PDTStatisticsController(IRTSService rtsService,
            IStringLocalizer<StatisticsResource> localizer,
            IParentEntityService<PatCountry, PatAreaCountry> patCountryService,
            IApplicationDbContext repository,
            UserManager<CPiUser> userManager)
        {
            _rtsService = rtsService;
            _localizer = localizer;
            _patCountryService = patCountryService;
            _repository = repository;
            _userManager = userManager;
        }

        public IActionResult Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.CompactSearchPage,
                PageId = "pdtStatisticsSearch",
                Title = _localizer["Filing Statistics by Country and Year"].ToString(),
                HasSavedCriteria = true
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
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
                var searchResult = (new List<RTSPFSStatisticsSearchOutput>()).AsQueryable();

                var basedOn = mainSearchFilters.Where(f => f.Property == "BasedOn").Select(f => f.Value).FirstOrDefault();
                if (basedOn == "1")
                    searchResult = (await SearchInpadoc(mainSearchFilters, true)).AsQueryable();

                else if (basedOn == "2") 
                    searchResult = (await SearchInpadoc(mainSearchFilters)).AsQueryable();
                
                //world vs yours
                else
                {
                    var yoursResult = (await SearchInpadoc(mainSearchFilters, true));
                    var worldResult = (await SearchInpadoc(mainSearchFilters));

                    //merge
                    worldResult.ForEach(w=> {
                        w.WorldDataCount = w.Count;
                        var yours = yoursResult.FirstOrDefault(y => y.Year==w.Year && y.Country.ToLower() == w.Country.ToLower() && y.Company.ToLower() == w.Company.ToLower() && y.IPC == w.IPC);
                        if (yours != null)
                            w.YourDataCount += yours.Count;
                        
                    });

                    //add yours that are not in world
                    var notFound = yoursResult.Where(y => !worldResult.Any(w => w.Year == y.Year && w.Country.ToLower() == y.Country.ToLower() && w.Company.ToLower() == y.Company.ToLower() && w.IPC == y.IPC)).ToList();
                    if (notFound.Count() > 0)
                    {
                        notFound.ForEach(n => n.YourDataCount = n.Count);
                        worldResult.AddRange(notFound);
                    }
                    searchResult = worldResult.AsQueryable();
                }
                var result = CreateViewModelForGrid(request, searchResult);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpGet]
        public IActionResult LoadChartParam(int reportType)
        {
            if (reportType == 7)
                reportType = 5;

            return PartialView($"_ChartOption_{reportType}");
        }

        [HttpGet]
        public IActionResult ApplicantSelection()
        {
            return PartialView($"_ApplicantSelection");
        }

        public async Task<IActionResult> ApplicantSearch([DataSourceRequest] DataSourceRequest request, string searchText)
        {
            if (searchText != null && searchText.Length > 2) {
                var criteria = new List<QueryFilterViewModel>();
                criteria.Add(new QueryFilterViewModel { Property = "YearFrom", Value = "2020" });
                criteria.Add(new QueryFilterViewModel { Property = "YearTo", Value = "2020" });
                criteria.Add(new QueryFilterViewModel { Property = "ReportType", Value = "101" });
                criteria.Add(new QueryFilterViewModel { Property = "Applicant", Value = searchText });

                var searchResult = await SearchInpadoc(criteria);
                var result = CreateViewModelForGrid(request, searchResult.AsQueryable());
                return Json(result);
            }
            return Ok();            
        }


        private async Task<List<RTSPFSStatisticsSearchOutput>> SearchInpadoc(List<QueryFilterViewModel> mainSearchFilters, bool local=false)
        {
            var searchInput = new RTSPFSStatisticsSearchInput
            {
                ReportType = mainSearchFilters.Where(f => f.Property == "ReportType").Select(f => f.Value).FirstOrDefault(),
                YearFrom = mainSearchFilters.Where(f => f.Property == "YearFrom").Select(f => f.Value).FirstOrDefault(),
                YearTo = mainSearchFilters.Where(f => f.Property == "YearTo").Select(f => f.Value).FirstOrDefault(),
                CountryOp = mainSearchFilters.Where(f => f.Property == "CountryOp").Select(f => f.Value).FirstOrDefault(),
                SymbolType = mainSearchFilters.Where(f => f.Property == "SymbolType").Select(f => f.Value).FirstOrDefault(),
            };
            var country = mainSearchFilters.Where(f => f.Property == "Country").FirstOrDefault();
            if (country != null) {
                var countries = country.GetValueList();
                if (countries.Count > 0)
                    searchInput.Countries = String.Join(',', countries);
                else
                    searchInput.Countries = country.Value;
            }

            //var ipc = mainSearchFilters.Where(f => f.Property == "IPC").FirstOrDefault()?.Value;
            //if (ipc != null)
            //{
            //    var ipcs = ipc.Split('~');
            //    searchInput.IPCs = String.Join('~', ipcs);
            //}

            string cpc;
            cpc = mainSearchFilters.Where(f => f.Property == "CPC").FirstOrDefault()?.Value;
            if (string.IsNullOrEmpty(cpc)) {
                string cpc2 = mainSearchFilters.Where(f => f.Property == "CPC2").FirstOrDefault()?.Value; //non-required
                if (string.IsNullOrEmpty(cpc2) && (searchInput.SymbolType == "I") && (searchInput.ReportType == "5")) {
                    cpc2 = "^";
                }
                if (!string.IsNullOrEmpty(cpc2))
                   cpc = cpc2.Trim();
                else
                    cpc = cpc2;
            }

            if (cpc != null)
            {
                var cpcs = cpc.ToUpper().Split('~');
                if ((searchInput.SymbolType=="C") || (searchInput.ReportType == "7"))
                   searchInput.CPCs = String.Join('~', cpcs);
                else
                   searchInput.IPCs = String.Join('~', cpcs);
            }

            var applicant = mainSearchFilters.Where(f => f.Property == "Applicant").FirstOrDefault()?.Value;
            if (applicant != null)
            {
                applicant = applicant.Trim();
                var applicants = applicant.Split('~');
                searchInput.Applicants = String.Join('~', applicants);
            }

            if (local) {
                var yourApplicant = mainSearchFilters.Where(f => f.Property == "YourApplicant").FirstOrDefault()?.Value;
                if (yourApplicant != null)
                {
                    yourApplicant = yourApplicant.Trim();
                    var yourApplicants = yourApplicant.Split('~');
                    searchInput.YourApplicants = String.Join('~', yourApplicants);
                }
                return _rtsService.StatisticsSearchInpadocLocal(searchInput);
            }
            else {
                if (searchInput.ReportType == "3")
                    searchInput.ReportType = "3b"; //temporary
                else if (searchInput.ReportType == "4")
                    searchInput.ReportType = "4b"; //temporary

                return await _rtsService.StatisticsSearchInpadoc(searchInput);
            }
               


        }

        private CPiDataSourceResult CreateViewModelForGrid(DataSourceRequest request, IQueryable<RTSPFSStatisticsSearchOutput> searchResult)
        {
            var ids =  searchResult.Select(app => app.Id).ToArray();
        
            return new CPiDataSourceResult()
            {
               Data = searchResult,
                Total = ids.Length,
                Ids = ids
            };
        }

        #region Portfolio Analysis - charts

        [HttpGet()]
        public IActionResult PortfolioAnalysis()
        {            
            return PartialView("_PortfolioAnalysis");
        }

        public async Task<IActionResult> GetAnalysisDataForChart([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, bool firstLoad = false)
        {
            mainSearchFilters.ForEach(d => d.Property = d.Property.Replace("Analysis", ""));

            var searchData = new List<RTSPFSStatisticsSearchOutput>();

            mainSearchFilters.Add(new QueryFilterViewModel() { Operator = null, Property = "ReportType", Value = "0" });
            var reportType = mainSearchFilters.Single(d => d.Property == "ReportType");

            //Get Grant Statistics - ReportType 110
            reportType.Value = "110";
            var grantResult = new List<RTSPFSStatisticsSearchOutput>();
            var loadGrant = false;
            if (firstLoad)
            {
                //TmpPatPDTStatisticGrantData
                var tmpResult = await GetTmpDataSettings("TmpPatPDTStatisticGrantData");
                if (!string.IsNullOrEmpty(tmpResult))
                {
                    try
                    {
                        grantResult = JsonConvert.DeserializeObject<List<RTSPFSStatisticsSearchOutput>>(tmpResult);
                    }
                    catch
                    {
                        loadGrant = true;
                    }
                }
                else
                {
                    loadGrant = true;
                }
            }
            
            if (loadGrant || !firstLoad)
            {
                grantResult = await ChartSearchInpadoc(mainSearchFilters);
                var resultStr = JsonConvert.SerializeObject(grantResult);
                if (!string.IsNullOrEmpty(resultStr))
                {
                    await EditTmpDataSettings("TmpPatPDTStatisticGrantData", resultStr);
                }
            }            

            //Get Filing Statistics - ReportType 5
            reportType.Value = "5";
            var filingResult = new List<RTSPFSStatisticsSearchOutput>();
            var loadFiling = false;
            if (firstLoad)
            {
                //TmpPatPDTStatisticFilingData
                var tmpResult = await GetTmpDataSettings("TmpPatPDTStatisticFilingData");
                if (!string.IsNullOrEmpty(tmpResult))
                {
                    try
                    {
                        filingResult = JsonConvert.DeserializeObject<List<RTSPFSStatisticsSearchOutput>>(tmpResult);
                    }
                    catch
                    {
                        loadFiling = true;
                    }
                }
                else
                {
                    loadFiling = true;
                }
            }

            if (loadFiling || !firstLoad)
            {
                filingResult = await ChartSearchInpadoc(mainSearchFilters);
                var resultStr = JsonConvert.SerializeObject(filingResult);
                if (!string.IsNullOrEmpty(resultStr))
                {
                    await EditTmpDataSettings("TmpPatPDTStatisticFilingData", resultStr);
                }
            }            

            var applicantFilter = mainSearchFilters.Where(f => f.Property == "Applicant").FirstOrDefault()?.Value;


            //ApplicationTrendChart
            var appTrendData = GetApplicationTrendChartData(grantResult, filingResult);

            //TopCountriesChart
            var topCountriesData = GetTopCountriesChartData(filingResult, applicantFilter);

            //GeographicCoverageMap
            var geoMap = GetGeographicCoverageMapData(filingResult, applicantFilter);

            //KeyTechnologiesChart
            var keyTechnologiesChart = GetKeyTechnologiesChartData(filingResult, applicantFilter);

            return Json(new { appTrendData = appTrendData, topCountriesData = topCountriesData, geoMap = geoMap, keyTechnologiesChart = keyTechnologiesChart });
        }

        private List<PortfolioAnalysisStackedChart> GetApplicationTrendChartData(List<RTSPFSStatisticsSearchOutput> grantResult, List<RTSPFSStatisticsSearchOutput> filingResult)
        {
            var searchData = new List<RTSPFSStatisticsSearchOutput>();
            searchData.AddRange(grantResult);
            searchData.AddRange(filingResult);
            searchData.ForEach(d => d.WorldDataCount = d.Count);
            var data = searchData.Where(d => !string.IsNullOrEmpty(d.Company))
                                   .GroupBy(grp => new { grp.Country, grp.Year, grp.Company })
                                   .Select(d => new PortfolioAnalysisStackedChart()
                                   {
                                       Category = d.Key.Year + "-" + d.Key.Country,
                                       Group = d.Key.Company,
                                       Color = "ApplicationTrend",
                                       StackLayer1 = d.Sum(s => s.WorldDataCount)
                                   })
                                   .OrderBy(o => o.Category)
                                   .ToList();
            return data;
        }

        private List<ChartDTO> GetTopCountriesChartData(List<RTSPFSStatisticsSearchOutput> filingResult, string applicantFilter)
        {
            var applicants = applicantFilter.Split("~");

            filingResult = filingResult.GroupBy(grp => new { grp.Country, grp.Company })
                                            .Select(d => new RTSPFSStatisticsSearchOutput()
                                            {
                                                Country = d.Key.Country,
                                                CountryName = d.Key.Company,
                                                Count = d.Sum(d => d.Count)
                                            })
                                            .OrderByDescending(o => o.Count)
                                            .ToList();

            var result = new List<RTSPFSStatisticsSearchOutput>();

            var uniqueApplicants = filingResult.Select(d => d.CountryName).Distinct().ToList();
            foreach (var applicant in uniqueApplicants)
            {
                result.AddRange(filingResult.Where(d => d.CountryName == applicant).OrderByDescending(o => o.Count).Take(10).ToList());
            }

            var data = result.Select(d => new ChartDTO()
            {
                Category = d.Country,
                Group = d.CountryName,
                Value = d.Count
            }).OrderByDescending(o => o.Value).Take(10).OrderBy(o => o.Category).ToList();
            return data;
        }

        public List<PortfolioAnalysisCoverageViewModel> GetGeographicCoverageMapData(List<RTSPFSStatisticsSearchOutput> filingResult, string applicantFilter)
        {
            var applicants = applicantFilter.Split("~");

            filingResult = filingResult.GroupBy(grp => new { grp.Country, grp.Company })
                                            .Select(d => new RTSPFSStatisticsSearchOutput()
                                            {
                                                Country = d.Key.Country,
                                                CountryName = d.Key.Company,
                                                Count = d.Sum(d => d.Count)
                                            })
                                            .OrderByDescending(o => o.Count)
                                            .ToList();

            var searchResult = new List<RTSPFSStatisticsSearchOutput>();

            var uniqueApplicants = filingResult.Select(d => d.CountryName).Distinct().ToList();
            foreach (var applicant in uniqueApplicants)
            {
                searchResult.AddRange(filingResult.Where(d => d.CountryName == applicant).OrderByDescending(o => o.Count).Take(10).ToList());
            }

            searchResult = searchResult.GroupBy(grp => new { grp.Country })
                                        .Select(d => new RTSPFSStatisticsSearchOutput()
                                        {
                                            Country = d.Key.Country,
                                            Count = d.Sum(d => d.Count)
                                        })
                                        .ToList();

            var data = _patCountryService.QueryableList
                                    .Select(d => new
                                    {
                                        Country = d.Country,
                                        CountryName = d.CountryName,
                                        Longitude = (double)(d.Longitude == null ? 0 : d.Longitude),
                                        Latitude = (double)(d.Latitude == null ? 0 : d.Latitude)
                                    })
                                    .AsEnumerable()
                                    .Where(d => searchResult.Any(c => c.Country == d.Country))
                                    .Select(d => new PortfolioAnalysisCoverageViewModel()
                                    {
                                        Longitude = d.Longitude,
                                        Latitude = d.Latitude,
                                        Country = d.Country,
                                        CountryName = d.CountryName,
                                        Value = searchResult.Where(c => c.Country == d.Country).Select(c => c.Count).FirstOrDefault(),
                                        Location = new decimal[] { (decimal)(d.Latitude), (decimal)(d.Longitude) }
                                    })
                                    .ToList();
            return data.OrderByDescending(o => o.Value).Take(10).ToList();
        }

        public List<ChartDTO> GetKeyTechnologiesChartData(List<RTSPFSStatisticsSearchOutput> filingResult, string applicantFilter)
        {
            var applicants = applicantFilter.Split("~");

            filingResult = filingResult.GroupBy(grp => new { grp.IPC, grp.Company })
                                            .Select(d => new RTSPFSStatisticsSearchOutput()
                                            {
                                                IPC = d.Key.IPC,
                                                CountryName = d.Key.Company,
                                                Count = d.Sum(d => d.Count)
                                            })
                                            .ToList();

            var result = new List<RTSPFSStatisticsSearchOutput>();

            var uniqueApplicants = filingResult.Select(d => d.CountryName).Distinct().ToList();
            foreach (var applicant in uniqueApplicants)
            {
                result.AddRange(filingResult.Where(d => d.CountryName == applicant).ToList());
            }

            var data = result.Select(d => new ChartDTO()
            {
                Category = d.IPC,
                Group = d.CountryName,
                Value = d.Count
            }).OrderByDescending(o => o.Value).Take(10).OrderBy(o => o.Category).ToList();
            return data;
        }

        private async Task<List<RTSPFSStatisticsSearchOutput>> ChartSearchInpadoc(List<QueryFilterViewModel> mainSearchFilters, bool yourData = false)
        {
            var searchInput = new RTSPFSStatisticsSearchInput
            {
                ReportType = mainSearchFilters.Where(f => f.Property == "ReportType").Select(f => f.Value).FirstOrDefault(),
                YearFrom = mainSearchFilters.Where(f => f.Property == "YearFrom").Select(f => f.Value).FirstOrDefault(),
                YearTo = mainSearchFilters.Where(f => f.Property == "YearTo").Select(f => f.Value).FirstOrDefault(),
                CountryOp = mainSearchFilters.Where(f => f.Property == "CountryOp").Select(f => f.Value).FirstOrDefault(),
                SymbolType = mainSearchFilters.Where(f => f.Property == "SymbolType").Select(f => f.Value).FirstOrDefault(),
            };
            var country = mainSearchFilters.Where(f => f.Property == "Country").FirstOrDefault();
            if (country != null)
            {
                var countries = country.GetValueList();
                if (countries.Count > 0)
                    searchInput.Countries = String.Join(',', countries);
                else
                    searchInput.Countries = country.Value;
            }

            string cpc;
            cpc = mainSearchFilters.Where(f => f.Property == "CPC").FirstOrDefault()?.Value;
            if (string.IsNullOrEmpty(cpc))
            {
                string cpc2 = mainSearchFilters.Where(f => f.Property == "CPC2").FirstOrDefault()?.Value; //non-required
                if (string.IsNullOrEmpty(cpc2) && (searchInput.SymbolType == "I") && (searchInput.ReportType == "5" || searchInput.ReportType == "110"))
                {
                    cpc2 = "^";
                }
                if (!string.IsNullOrEmpty(cpc2))
                    cpc = cpc2.Trim();
                else
                    cpc = cpc2;
            }

            if (cpc != null)
            {
                var cpcs = cpc.ToUpper().Split('~');
                if (searchInput.SymbolType == "C")
                    searchInput.CPCs = String.Join('~', cpcs);
                else
                    searchInput.IPCs = String.Join('~', cpcs);
            }

            var applicant = mainSearchFilters.Where(f => f.Property == "Applicant").FirstOrDefault()?.Value;
            if (applicant != null)
            {
                applicant = applicant.Trim();
                var applicants = applicant.Split('~');
                searchInput.Applicants = String.Join('~', applicants);
            }
            else
            {
                return null;
            }

            if (yourData)
            {
                var yourApplicant = mainSearchFilters.Where(f => f.Property == "YourApplicant").FirstOrDefault()?.Value;
                if (yourApplicant != null)
                {
                    yourApplicant = yourApplicant.Trim();
                    var yourApplicants = yourApplicant.Split('~');
                    searchInput.Applicants = String.Join('~', yourApplicants);
                }                
            }

            return await _rtsService.StatisticsSearchInpadoc(searchInput);
        }

        public async Task<IActionResult> GetAnalysisApplicants([DataSourceRequest] DataSourceRequest request, string applicantSrchStr)
        {
            var searchResult = await _rtsService.StatisticsAuxSearchInpadoc(new RTSPFSStatisticsAuxSearchInput() { SearchType = "Applicant", SearchString = applicantSrchStr});
            var data = searchResult.Select(d => new SelectListItem() { Text = d.Name, Value = d.Description }).ToList();
            return Json(data.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GetAnalysisCPCIPCs([DataSourceRequest] DataSourceRequest request, string analysisSymbolType, string cpcIPCSrchStr)
        {
            var searchResult = await _rtsService.StatisticsAuxSearchInpadoc(new RTSPFSStatisticsAuxSearchInput() { SearchType = analysisSymbolType == "C" ? "CPC" : analysisSymbolType == "I" ? "IPC" : "", SearchString = cpcIPCSrchStr });
            var data = searchResult.Select(d => new SelectListItem() { Text = d.Name, Value = d.Description }).ToList();
            return Json(data.ToDataSourceResult(request));            
        }

        [HttpGet]
        public IActionResult SymbolSelection()
        {
            return PartialView($"_SymbolSelection");
        }

        public async Task<IActionResult> SymbolSearch([DataSourceRequest] DataSourceRequest request, string searchText, string symbolType, string searchMode)
        {
            if (searchText != null && searchText.Length > 2)
            {
                var searchResult = await _rtsService.StatisticsAuxSearchInpadoc(new RTSPFSStatisticsAuxSearchInput() { SearchType = symbolType == "C" ? "CPC" : symbolType == "I" ? "IPC" : "", SearchString = searchText, SearchMode = searchMode });
                var data = searchResult.Select(d => new SelectListItem() { Text = d.Name, Value = d.Description }).ToList();
                return Json(data.ToDataSourceResult(request));
            }
            return Ok();
        }

                
        private async Task EditTmpDataSettings(string settingName, string settings)
        {            
            if (!string.IsNullOrEmpty(settings))
            {
                var user = await _userManager.GetUserAsync(User);
                var setting = await GetSettingByNameAsync(settingName);

                if (setting != null)
                {
                    var userSetting = await GetUserSettingsAsync(user.Id, setting.Id);
                    if (userSetting != null)
                    {
                        userSetting.Settings = settings;
                        await UpdateUserSettingsAsync(userSetting);
                    }
                    else
                    {
                        userSetting = new CPiUserSetting();
                        userSetting.UserId = user.Id;
                        userSetting.SettingId = setting.Id;
                        userSetting.Settings = settings;
                        await AddUserSettingsAsync(userSetting);
                    }
                }
            }
        }

        private async Task<string> GetTmpDataSettings(string settingName)
        {
            var user = await _userManager.GetUserAsync(User);
            var setting = await GetSettingByNameAsync(settingName);

            if (setting != null)
            {
                var userSetting = await GetUserSettingsAsync(user.Id, setting.Id);
                if (userSetting != null)
                    return userSetting.Settings;

                return string.Empty;
            }
            return string.Empty;
        }

        private async Task<CPiSetting> GetSettingByNameAsync(string name)
        {
            return await _repository.CPiSettings.Where(d => d.Name == name).AsNoTracking().FirstOrDefaultAsync();
        }

        private async Task<CPiUserSetting> GetUserSettingsAsync(string userId, int settingId)
        {
            return await _repository.CPiUserSettings.Where(u => u.UserId == userId && u.SettingId == settingId).AsNoTracking().FirstOrDefaultAsync();
        }

        private async Task UpdateUserSettingsAsync(CPiUserSetting userSetting)
        {
            _repository.CPiUserSettings.Update(userSetting);
            await _repository.SaveChangesAsync();
        }

        private async Task AddUserSettingsAsync(CPiUserSetting userSetting)
        {
            _repository.CPiUserSettings.Add(userSetting);
            await _repository.SaveChangesAsync();
        }
        #endregion
    }


}
 