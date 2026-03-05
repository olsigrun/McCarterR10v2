using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Trademark;
using R10.Core.Entities.PatClearance;
using R10.Core.Entities.Clearance;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Core.Interfaces.Shared;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using System.Net;
using System.Web;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;
using R10.Core.Services.Shared;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessPatentScore)]
    public class PatScoreController : BaseController
    {

        protected readonly ICountryApplicationService _countryApplicationService;
        private readonly ICountryApplicationViewModelService _applicationViewModelService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly INumberFormatService _numberFormatService;
        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly IInventionService _inventionService;
        private readonly IProductSaleService _productSaleService;
        private readonly IProductService _productService;
        private readonly IChildEntityService<Invention, PatKeyword> _keywordService;
        private readonly IHostingEnvironment _hostingEnvironment;
        private readonly ExportHelper _exportHelper;
        protected readonly IRTSService _rtsService;

        public PatScoreController(ICountryApplicationService countryApplicationService,
                                  ICountryApplicationViewModelService appViewModelService,
                                  IStringLocalizer<SharedResource> localizer,
                                  INumberFormatService numberFormatService,
                                  ISystemSettings<PatSetting> patSettings,
                                  IInventionService inventionService,
                                  IProductSaleService productSaleService,
                                  IProductService productService,
                                  IChildEntityService<Invention, PatKeyword> keywordService,
                                  IHostingEnvironment hostingEnvironment,
                                  ExportHelper exportHelper,
                                  IRTSService rtsService
                                  )
        {
            _countryApplicationService = countryApplicationService;
            _applicationViewModelService = appViewModelService;
            _localizer = localizer;
            _numberFormatService = numberFormatService;
            _patSettings = patSettings;
            _inventionService = inventionService;
            _productSaleService = productSaleService;
            _productService = productService;
            _keywordService = keywordService;
            _hostingEnvironment = hostingEnvironment;
            _exportHelper = exportHelper;
            _rtsService = rtsService;
        }

        public async Task<IActionResult> ScoresRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _countryApplicationService.QueryableChildList<PatScore>().Include(s=> s.ScoreCategory).Where(a => a.AppId == parentId).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GetPatentScore(int appId)
        {
            ViewData["IsReadOnly"] = true;
            return await PatentScoreEntry(appId);
        }

        public async Task<IActionResult> PatentScoreEntry(int appId)
        {
            var app = await _countryApplicationService.CountryApplications.FirstOrDefaultAsync(c => c.AppId == appId);
            if (app != null)
            {
                var viewModel = new PatentScoreViewModel();
                var patScores = await _applicationViewModelService.GetPatentScores(appId);
                viewModel.AppId = appId;
                viewModel.PatScores = patScores;
                viewModel.AverageRating = patScores.Average(s => s.Score);

                viewModel.CaseNumber = app.CaseNumber;
                viewModel.Country = app.Country;
                viewModel.SubCase = app.SubCase;
                viewModel.AppTitle = app.AppTitle;
                viewModel.FilDate = app.FilDate;
                viewModel.AppNumber = app.AppNumber;
                viewModel.IssDate = app.IssDate;
                viewModel.PatNumber = app.PatNumber;
                                
                if (!string.IsNullOrEmpty(app.PatNumber))
                {
                    //Get Number of Forward Citations count
                    viewModel.ForwardCitationCount = await GetForwardCitationCount(app);

                    //Get Number of Backward Citations count
                    viewModel.BackwardCitationCount = await GetBackwardCitationCount(app);

                    //Get Number of Claims
                    viewModel.ClaimCount = await GetClaimCount(app);
                }

                //Get Number of Active Cases in the Family
                viewModel.SiblingCount = await GetSiblingCount(app.InvId);

                //Get Number of Office Actions
                viewModel.OfficeActionCount = await _countryApplicationService.QueryableChildList<PatActionDue>().Where(d => d.AppId == appId && d.IsOfficeAction).CountAsync();

                return PartialView("_PatentScore", viewModel);
            }
            return Forbid();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.PatentScoreModify)]
        public async Task<IActionResult> ScoresUpdate(int appId, IList<PatScore> ratings)
        {
            if (ratings.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                
                ratings.Each(a =>  a.AppId = appId);
                var added = ratings.Where(r => r.ScoreId == 0).ToList();
                var updated = new List<PatScore>();
                if (ratings.Any(r => r.ScoreId > 0)) {
                    updated = await _countryApplicationService.QueryableChildList<PatScore>().Where(a => a.AppId == appId).ToListAsync();
                    foreach (var item in updated)
                    {
                        var rating = ratings.FirstOrDefault(r => r.ScoreId == item.ScoreId);
                        if (rating != null)
                        {
                            item.Score = rating.Score;
                            item.Remarks = rating.Remarks;
                        }
                    }
                }
                
                await _countryApplicationService.UpdateChild(appId, User.GetUserName(), updated, added, new List<PatScore>());
                return Ok(new { success = true });
            }
            return Ok();
        }

        private async Task<int> GetForwardCitationCount(CountryApplication app)
        {
            List<PatStatSearchCitationInput> searchInput = new List<PatStatSearchCitationInput>();
            WebLinksNumberInfoDTO rawData = new WebLinksNumberInfoDTO()
            {
                SystemType = WebLinksSystemType.Patent,
                Country = app.Country,
                CaseType = app.CaseType,
                AppNumber = app.AppNumber,
                PubNumber = app.PubNumber,
                PatRegNumber = app.PatNumber,
                FilDate = app.FilDate,
                PubDate = app.PubDate,
                IssRegDate = app.IssDate,
                Number = app.PatNumber,
                NumberDate = app.IssDate,
                NumberType = WebLinksNumberType.PatRegNo
            };

            var parsedData = await _numberFormatService.StandardizeNumber(rawData);

            if (parsedData == null || string.IsNullOrEmpty(parsedData.Number)) return 0;

            searchInput.Add(new PatStatSearchCitationInput()
            {
                AppId = app.AppId,
                PatNumber = parsedData.Number,
                Country = app.Country
            });

            var settings = await _patSettings.GetSetting();
            string serviceUrl = settings.PatStatURL;
            string searchUrl = $"{serviceUrl}/PatentCitationCount";

            try
            {
                using (var client = new HttpClient())
                {
                    client.Timeout = TimeSpan.FromMinutes(10);

                    using (var request = new HttpRequestMessage())
                    {
                        request.RequestUri = new Uri(searchUrl);
                        request.Method = HttpMethod.Post;

                        var jsonData = JsonConvert.SerializeObject(searchInput);
                        var postData = new StringContent(jsonData, Encoding.UTF8, "application/json");
                        request.Content = postData;

                        HttpResponseMessage response = await client.SendAsync(request);
                        var stringResponse = response.Content.ReadAsStringAsync().Result;
                        var result = JsonConvert.DeserializeObject<List<PatStatSearchCitationOutput>>(stringResponse);

                        if (result.Count() > 0)
                        {
                            var data = result.FirstOrDefault();
                            return data.Count;
                        }
                    }
                }
            }
            catch (Exception e)
            {
                var err = e.Message;
            }            
            return 0;
        }

        private async Task<int> GetBackwardCitationCount(CountryApplication app)
        {
            List<PatStatSearchCitationInput> searchInput = new List<PatStatSearchCitationInput>();
            WebLinksNumberInfoDTO rawData = new WebLinksNumberInfoDTO()
            {
                SystemType = WebLinksSystemType.Patent,
                Country = app.Country,
                CaseType = app.CaseType,
                AppNumber = app.AppNumber,
                PubNumber = app.PubNumber,
                PatRegNumber = app.PatNumber,
                FilDate = app.FilDate,
                PubDate = app.PubDate,
                IssRegDate = app.IssDate,
                Number = app.PatNumber,
                NumberDate = app.IssDate,
                NumberType = WebLinksNumberType.PatRegNo
            };

            var parsedData = await _numberFormatService.StandardizeNumber(rawData);

            if (parsedData == null || string.IsNullOrEmpty(parsedData.Number)) return 0;

            searchInput.Add(new PatStatSearchCitationInput()
            {
                AppId = app.AppId,
                PatNumber = parsedData.Number,
                Country = app.Country
            });

            var settings = await _patSettings.GetSetting();
            string serviceUrl = settings.PatStatURL;
            string searchUrl = $"{serviceUrl}/PatentCitationCountBackward";

            try
            {
                using (var client = new HttpClient())
                {
                    client.Timeout = TimeSpan.FromMinutes(10);

                    using (var request = new HttpRequestMessage())
                    {
                        request.RequestUri = new Uri(searchUrl);
                        request.Method = HttpMethod.Post;

                        var jsonData = JsonConvert.SerializeObject(searchInput);
                        var postData = new StringContent(jsonData, Encoding.UTF8, "application/json");
                        request.Content = postData;

                        HttpResponseMessage response = await client.SendAsync(request);
                        var stringResponse = response.Content.ReadAsStringAsync().Result;
                        var result = JsonConvert.DeserializeObject<List<PatStatSearchCitationOutput>>(stringResponse);

                        if (result.Count() > 0)
                        {
                            var data = result.FirstOrDefault();
                            return data.Count;
                        }
                    }
                }
            }
            catch (Exception e)
            {
                var err = e.Message;
            }            
            return 0;
        }

        private async Task<int> GetClaimCount(CountryApplication app)
        {
            var noOfClaims = await _rtsService.GetClaimsCount(app.AppId);
            if (noOfClaims > 0) { 
                return noOfClaims;
            }

            List<PatStatSearchCitationInput> searchInput = new List<PatStatSearchCitationInput>();
            WebLinksNumberInfoDTO rawData = new WebLinksNumberInfoDTO()
            {
                SystemType = WebLinksSystemType.Patent,
                Country = app.Country,
                CaseType = app.CaseType,
                AppNumber = app.AppNumber,
                PubNumber = app.PubNumber,
                PatRegNumber = app.PatNumber,
                FilDate = app.FilDate,
                PubDate = app.PubDate,
                IssRegDate = app.IssDate,
                Number = app.PatNumber,
                NumberDate = app.IssDate,
                NumberType = WebLinksNumberType.PatRegNo
            };

            var parsedData = await _numberFormatService.StandardizeNumber(rawData);

            if (parsedData == null || string.IsNullOrEmpty(parsedData.Number)) return 0;

            searchInput.Add(new PatStatSearchCitationInput()
            {
                AppId = app.AppId,
                PatNumber = parsedData.Number,
                Country = app.Country
            });

            var settings = await _patSettings.GetSetting();
            string serviceUrl = settings.PatStatURL;
            string searchUrl = $"{serviceUrl}/PatentClaimCount";

            try
            {
                using (var client = new HttpClient())
                {
                    client.Timeout = TimeSpan.FromMinutes(10);

                    using (var request = new HttpRequestMessage())
                    {
                        request.RequestUri = new Uri(searchUrl);
                        request.Method = HttpMethod.Post;

                        var jsonData = JsonConvert.SerializeObject(searchInput);
                        var postData = new StringContent(jsonData, Encoding.UTF8, "application/json");
                        request.Content = postData;

                        HttpResponseMessage response = await client.SendAsync(request);
                        var stringResponse = response.Content.ReadAsStringAsync().Result;
                        var result = JsonConvert.DeserializeObject<List<PatStatSearchCitationOutput>>(stringResponse);

                        if (result.Count() > 0)
                        {
                            var data = result.FirstOrDefault();
                            return data.Count;
                        }
                    }
                }
            }
            catch (Exception e)
            {
                var err = e.Message;
            }           
            return 0;
        }

        private async Task<int> GetSiblingCount(int invId)
        {
            var siblingCount = 0;

            //Get record count under Invention
            var appIds =  await _countryApplicationService.CountryApplications.Where(d => d.InvId == invId && d.PatApplicationStatus.ActiveSwitch).Select(d => new { d.AppId }).Distinct().ToListAsync();

            //Get record count for same Family Number
            var familyNum = await _inventionService.QueryableList.Where(d => d.InvId == invId && !string.IsNullOrEmpty(d.FamilyNumber)).Select(d => d.FamilyNumber).FirstOrDefaultAsync();
            if (!string.IsNullOrEmpty(familyNum))
            {
                appIds.AddRange(await _countryApplicationService.CountryApplications.Where(d => d.Invention.FamilyNumber == familyNum && d.PatApplicationStatus.ActiveSwitch).Select(d => new { d.AppId }).Distinct().ToListAsync());
            }

            siblingCount = appIds.Distinct().Count();

            return siblingCount;
        }

        public async Task<IActionResult> GetPrdSalePieChart([DataSourceRequest] DataSourceRequest request, int id)
        {
            var data = _productSaleService.QueryableList
                                        .Where(ps => ps.Product.Active && ps.Product.CountryApplicationProducts.Any(app => app.AppId == id))
                                        .Select(ps => new
                                        {
                                            ps.Product.ProductCode,
                                            ps.Yr,
                                            ps.CurrencyType,
                                            ps.Q1,
                                            ps.Q2,
                                            ps.Q3,
                                            ps.Q4
                                        })
                                        .AsEnumerable()
                                        .GroupBy(grp => new { grp.ProductCode, grp.CurrencyType })
                                        .Select(s => new ChartDTO()
                                        {
                                            Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                            Value = s.Sum(d => d.Q1) + s.Sum(d => d.Q2) + s.Sum(d => d.Q3) + s.Sum(d => d.Q4)
                                        })
                                        .ToList();

            return Json(data);
        }

        public async Task<IActionResult> GetTopKeywordChart([DataSourceRequest] DataSourceRequest request, int id)
        {
            var data = new List<ChartDTO>();

            var invId = await _countryApplicationService.CountryApplications.Where(d => d.AppId == id).Select(d => d.InvId).FirstOrDefaultAsync();

            var kwList = await _keywordService.QueryableList.Where(d => d.InvId == invId).Select(d => d.Keyword).ToListAsync();

            data.AddRange(await _keywordService.QueryableList
                                                    .Where(d => kwList.Contains(d.Keyword))
                                                    .GroupBy(grp => grp.Keyword)
                                                    .Select(d => new ChartDTO()
                                                    {
                                                        Category = d.Key,
                                                        Value = d.Count()
                                                    })
                                                    .OrderByDescending(o => o.Value).Take(5)
                                                    .ToListAsync()
                                                    );

            return Json(data);
        }

        [HttpGet()]
        public async Task<IActionResult> GetForwardCitationDetail(int appId)
        {
            var app = await _countryApplicationService.GetById(appId);
            
            List<PatStatSearchCitationInput> searchInput = new List<PatStatSearchCitationInput>();
            WebLinksNumberInfoDTO rawData = new WebLinksNumberInfoDTO()
            {
                SystemType = WebLinksSystemType.Patent,
                Country = app.Country,
                CaseType = app.CaseType,
                AppNumber = app.AppNumber,
                PubNumber = app.PubNumber,
                PatRegNumber = app.PatNumber,
                FilDate = app.FilDate,
                PubDate = app.PubDate,
                IssRegDate = app.IssDate,
                Number = app.PatNumber,
                NumberDate = app.IssDate,
                NumberType = WebLinksNumberType.PatRegNo
            };

            var parsedData = await _numberFormatService.StandardizeNumber(rawData);

            if (parsedData == null || string.IsNullOrEmpty(parsedData.Number)) return PartialView("_ForwardCitation", new List<PatStatSearchCitationDetail>());

            searchInput.Add(new PatStatSearchCitationInput()
            {
                AppId = app.AppId,
                PatNumber = parsedData.Number,
                Country = app.Country
            });

            var settings = await _patSettings.GetSetting();
            string serviceUrl = settings.PatStatURL;
            string searchUrl = $"{serviceUrl}/PatentCitationDetail";

            try
            {
                using (var client = new HttpClient())
                {
                    client.Timeout = TimeSpan.FromMinutes(10);

                    using (var request = new HttpRequestMessage())
                    {
                        request.RequestUri = new Uri(searchUrl);
                        request.Method = HttpMethod.Post;

                        var jsonData = JsonConvert.SerializeObject(searchInput);
                        var postData = new StringContent(jsonData, Encoding.UTF8, "application/json");
                        request.Content = postData;

                        HttpResponseMessage response = await client.SendAsync(request);
                        var stringResponse = response.Content.ReadAsStringAsync().Result;
                        var result = JsonConvert.DeserializeObject<List<PatStatSearchCitationDetail>>(stringResponse);

                        if (result.Count() > 0)
                        {
                            var linkUrl = settings.PatentSearchLinkUrl;

                            foreach (PatStatSearchCitationDetail item in result)
                            {
                                if (item.AppTitle.StartsWith("&#"))
                                    item.AppTitle = HttpUtility.HtmlDecode(item.AppTitle);

                                var titleSearch = BuildLinkUrl(item);
                                var espacenetSearchUrl = linkUrl.Replace("<<AppNo>>", item.Country) + WebUtility.UrlEncode(titleSearch);
                                item.LinkUrl = espacenetSearchUrl;
                            }

                            return PartialView("_ForwardCitation", result);
                        }
                    }
                }
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return PartialView("_ForwardCitation", new List<PatStatSearchCitationDetail>());
        }

        [HttpGet()]
        public async Task<IActionResult> GetBackwardCitationDetail(int appId)
        {
            var app = await _countryApplicationService.GetById(appId);

            List<PatStatSearchCitationInput> searchInput = new List<PatStatSearchCitationInput>();
            WebLinksNumberInfoDTO rawData = new WebLinksNumberInfoDTO()
            {
                SystemType = WebLinksSystemType.Patent,
                Country = app.Country,
                CaseType = app.CaseType,
                AppNumber = app.AppNumber,
                PubNumber = app.PubNumber,
                PatRegNumber = app.PatNumber,
                FilDate = app.FilDate,
                PubDate = app.PubDate,
                IssRegDate = app.IssDate,
                Number = app.PatNumber,
                NumberDate = app.IssDate,
                NumberType = WebLinksNumberType.PatRegNo
            };

            var parsedData = await _numberFormatService.StandardizeNumber(rawData);

            if (parsedData == null || string.IsNullOrEmpty(parsedData.Number)) return PartialView("_BackwardCitation", new List<PatStatSearchCitationDetail>());

            searchInput.Add(new PatStatSearchCitationInput()
            {
                AppId = app.AppId,
                PatNumber = parsedData.Number,
                Country = app.Country
            });

            var settings = await _patSettings.GetSetting();
            string serviceUrl = settings.PatStatURL;
            string searchUrl = $"{serviceUrl}/PatentCitationDetailBackward";

            try
            {
                using (var client = new HttpClient())
                {
                    client.Timeout = TimeSpan.FromMinutes(10);

                    using (var request = new HttpRequestMessage())
                    {
                        request.RequestUri = new Uri(searchUrl);
                        request.Method = HttpMethod.Post;

                        var jsonData = JsonConvert.SerializeObject(searchInput);
                        var postData = new StringContent(jsonData, Encoding.UTF8, "application/json");
                        request.Content = postData;

                        HttpResponseMessage response = await client.SendAsync(request);
                        var stringResponse = response.Content.ReadAsStringAsync().Result;
                        var result = JsonConvert.DeserializeObject<List<PatStatSearchCitationDetail>>(stringResponse);

                        if (result.Count() > 0)
                        {
                            var linkUrl = settings.PatentSearchLinkUrl;

                            foreach (PatStatSearchCitationDetail item in result)
                            {
                                if (item.AppTitle.StartsWith("&#"))
                                    item.AppTitle = HttpUtility.HtmlDecode(item.AppTitle);

                                var titleSearch = BuildLinkUrl(item);
                                var espacenetSearchUrl = linkUrl.Replace("<<AppNo>>", item.Country) + WebUtility.UrlEncode(titleSearch);
                                item.LinkUrl = espacenetSearchUrl;
                            }

                            return PartialView("_BackwardCitation", result);
                        }
                    }
                }
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return PartialView("_BackwardCitation", new List<PatStatSearchCitationDetail>());
        }

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }

        private string BuildLinkUrl(PatStatSearchCitationDetail item)
        {
            var titleSearch = "";
            if (item.PatNumber != null)
            {
                DateTime docDate = (DateTime)item.EarliestIssDate;
                var pubDate = docDate.Year.ToString() + "-" + docDate.Month.ToString("00") + "-" + docDate.Day.ToString("00");
                titleSearch = $" and ti=\"{item.AppTitle}\" and pd=\"{pubDate}\"";
            }
            else
            {
                titleSearch = $" and ti=\"{item.AppTitle}\"";
            }
            return titleSearch;
        }

        [HttpPost]
        public async Task<IActionResult> ExportToPowerPoint(string contentType, string base64, string fileName)
        {
            try
            {
                var ppMS = await _exportHelper.DataToPowerPointMemoryStream(contentType, base64, fileName);
                return File(ppMS.ToArray(), ImageHelper.GetContentType(".pptx"), fileName.Split("|")[0] + ".pptx");
            }
            catch (Exception e)
            {
                var error = e.Message;
            }
            return Ok();
        }
    }
}