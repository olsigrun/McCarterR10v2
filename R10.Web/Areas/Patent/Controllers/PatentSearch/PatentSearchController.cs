using Azure;
using Azure.Search.Documents;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.DTOs;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Extensions;
using R10.Web.Models;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.Extensions.Configuration;
using Azure.Search.Documents.Models;
using R10.Web.Helpers;
using AutoMapper;
using R10.Web.Extensions.ActionResults;
using R10.Core.Identity;
using Microsoft.AspNetCore.Identity;
using ClosedXML.Excel;
using Microsoft.AspNetCore.Http;
using System.Globalization;
using System.Net;
using System.Text.Encodings.Web;
using R10.Core.Entities;
using R10.Web.Areas.Shared.ViewModels;
using OpenIddict.Validation.AspNetCore;

namespace R10.Web.Areas.Patent.Controllers
{
    //[Area("Patent"), Authorize]
    [Area("Patent"), Authorize(AuthenticationSchemes = AuthSchemes, Policy = PatentAuthorizationPolicy.Internal)]
    public class PatentSearchController : BaseController
    {
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IConfiguration _configuration;
        private readonly IStringLocalizer<PatentResource> _localizer;
        private readonly ExportHelper _exportHelper;
        private readonly IStringLocalizer<PatentSearchExportViewModel> _psLocalizer;
        private readonly IStringLocalizer<PatentSearchExportBasicCriteriaViewModel> _psCriteriaLocalizer;
        private readonly IApplicationDbContext _repository;
        private readonly UserManager<CPiUser> _userManager;
        private readonly IRTSService _rtsService;
        private readonly JavaScriptEncoder _jsEncoder;
        private readonly IQuickEmailSetupService _quickEmailSetupService;
        private readonly IAuthorizationService _authService;
        private readonly IMapper _mapper;

        private const string AuthSchemes = "Identity.Application" + "," + OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme;
        private const string CriteriaScreenName = "patentSearch";
        private const string QEScreenCode = "PatSearch-QEmail";
        
        public PatentSearchController(
                ISystemSettings<PatSetting> settings,
                IConfiguration configuration,
                IStringLocalizer<PatentResource> localizer,
                ExportHelper exportHelper,
                IStringLocalizer<PatentSearchExportViewModel> psLocalizer,
                IStringLocalizer<PatentSearchExportBasicCriteriaViewModel> psCriteriaLocalizer,
                IApplicationDbContext repository,
                UserManager<CPiUser> userManager,
                IRTSService rtsService,
                JavaScriptEncoder jsEncoder,
                IQuickEmailSetupService quickEmailSetupService,
                IAuthorizationService authService,
                IMapper mapper
            )
        {
            _settings = settings;
            _configuration = configuration;
            _localizer = localizer;
            _exportHelper = exportHelper;
            _psLocalizer = psLocalizer;
            _psCriteriaLocalizer = psCriteriaLocalizer;
            _repository = repository;
            _userManager = userManager;
            _rtsService = rtsService;
            _jsEncoder = jsEncoder;
            _quickEmailSetupService = quickEmailSetupService;
            _authService = authService;
            _mapper = mapper;
        }

        [HttpGet()]
        public async Task<IActionResult> Index(string searchStr)
        {
            if (!(User.IsInSystem(SystemType.Patent) || User.IsInSystem(SystemType.PatClearance)))
                return Forbid();

            ViewBag.patSearchSearchMode = GetSearchMode();
            ViewBag.patSearchQueryType = GetQueryType();
            ViewBag.patSearchFieldList = await GetFieldList();

            if (!string.IsNullOrEmpty(searchStr))
            {
                ViewData["SearchStr"] = searchStr;
                ViewData["SearchCount"] = searchStr.Split(";").Length;
            }

            if (Request.IsAjax())
                return PartialView();

            return View();
        }

        public async Task<IActionResult> Index()
        {
            if (!(User.IsInSystem(SystemType.Patent) || User.IsInSystem(SystemType.PatClearance)))
                return Forbid();

            ViewBag.patSearchSearchMode = GetSearchMode();
            ViewBag.patSearchQueryType = GetQueryType();
            ViewBag.patSearchFieldList = await GetFieldList();

            if (Request.IsAjax())
                return PartialView();

            return View();
        }

        public async Task<IActionResult> PatentSearch_Read([DataSourceRequest] DataSourceRequest request, string mode, PatentSearchBasicCriteriaViewModel basicCriteria,
                                                           List<PatentSearchAdvancedCriteriaViewModel> advancedCriteria, string advancedSQLCriteria, int searchId)
        {
            if (mode == PatSearchMode.BasicSearch)
            {
                if (string.IsNullOrEmpty(basicCriteria.SearchString))
                    return BadRequest();

                var searchStr = BuildSearchString(basicCriteria.SearchString, basicCriteria.SearchMode);
                var result = await Search(mode, searchStr, null);
                return Json(result.ToDataSourceResult(request));
            }
            else if (mode == PatSearchMode.AdvancedSearch)
            {
                if (!string.IsNullOrEmpty(advancedSQLCriteria))
                {
                    advancedSQLCriteria = advancedSQLCriteria.Replace(" or ", " OR ").Replace(" Or ", " OR ");
                    advancedSQLCriteria = advancedSQLCriteria.Replace(" and ", " AND ").Replace(" And ", " AND ");
                    var searchStr = advancedSQLCriteria;

                    if (string.IsNullOrEmpty(searchStr))
                        return BadRequest();

                    //with filter - extract filter
                    var filter = "";
                    var startPos = searchStr.IndexOf("~");
                    if (startPos >= 0)
                    {
                        filter = searchStr.Substring(startPos, searchStr.Length - startPos);
                        filter = filter.Replace("~", "");

                        searchStr = searchStr.Substring(0, searchStr.Length - startPos).Trim();
                        if (searchStr.EndsWith(" AND"))
                            searchStr = searchStr.Substring(0, searchStr.Length - 4);
                        else if (searchStr.EndsWith(" OR"))
                            searchStr = searchStr.Substring(0, searchStr.Length - 3);
                    }
                    var result = await Search(mode, searchStr, advancedCriteria, filter, true);
                    return Json(result.ToDataSourceResult(request));
                }
                else
                {
                    var searchStr = await BuildAdvancedSearchString(advancedCriteria);
                    if (string.IsNullOrEmpty(searchStr))
                        return BadRequest();
                    var result = await Search(mode, searchStr, advancedCriteria);
                    return Json(result.ToDataSourceResult(request));
                }
            }
            else
            {
                var result = await GetScheduledSearchResult(searchId);
                return Json(result.ToDataSourceResult(request));
            }
        }

        public async Task<IActionResult> BuildAdvancedSearchCriteria(List<PatentSearchAdvancedCriteriaViewModel> advancedCriteria)
        {
            var searchStr = await BuildAdvancedSearchString(advancedCriteria);
            var filter = BuildFilter(advancedCriteria);
            if (!string.IsNullOrEmpty(filter))
                searchStr = $"{searchStr} AND ~{filter}~";

            return Content(searchStr);
        }

        [HttpPost]
        public async Task<IActionResult> ExportToExcel(string mode, string exportCriteria)
        {
            var filteredResult = new List<PatentSearchViewModel>();
            var searchStr = String.Empty;
            var fileStream = new MemoryStream();

            if (mode == PatSearchMode.BasicSearch)
            {
                var basicCriteria = JsonConvert.DeserializeObject<PatentSearchExportBasicCriteriaViewModel>(exportCriteria);
                if (basicCriteria.AppIds.Length > 0)
                {
                    searchStr = BuildSearchString(basicCriteria.SearchString, basicCriteria.SearchMode);
                    var result = await Search(mode, searchStr, null);
                    filteredResult = result.Where(r => basicCriteria.AppIds.Any(i => i == r.AppId)).ToList();
                    fileStream = await BuildExcelWorkbook(filteredResult, new List<PatentSearchCriteriaViewModel> { new PatentSearchCriteriaViewModel { SearchString = searchStr } });
                }
            }
            else if (mode == PatSearchMode.AdvancedSearch)
            {
                if (exportCriteria.Contains("advancedSQLStr"))
                {
                    var advancedCriteria = JsonConvert.DeserializeObject<PatentSearchExportAdvancedSQLViewModel>(exportCriteria);
                    if (advancedCriteria.AppIds.Length > 0)
                    {
                        var advancedSQLCriteria = advancedCriteria.AdvancedSQLStr;
                        advancedSQLCriteria = advancedSQLCriteria.Replace(" or ", " OR ").Replace(" Or ", " OR ");
                        advancedSQLCriteria = advancedSQLCriteria.Replace(" and ", " AND ").Replace(" And ", " AND ");
                        searchStr = advancedSQLCriteria;

                        //with filter - extract filter
                        var filter = "";
                        var startPos = searchStr.IndexOf("~");
                        if (startPos >= 0)
                        {
                            filter = searchStr.Substring(startPos, searchStr.Length - startPos);
                            filter = filter.Replace("~", "");

                            searchStr = searchStr.Substring(0, searchStr.Length - startPos).Trim();
                            if (searchStr.EndsWith(" AND"))
                                searchStr = searchStr.Substring(0, searchStr.Length - 4);
                            else if (searchStr.EndsWith(" OR"))
                                searchStr = searchStr.Substring(0, searchStr.Length - 3);
                        }
                        var result = await Search(mode, searchStr, new List<PatentSearchAdvancedCriteriaViewModel>(), filter, true);
                        filteredResult = result.Where(r => advancedCriteria.AppIds.Any(i => i == r.AppId)).ToList();
                        fileStream = await BuildExcelWorkbook(filteredResult, new List<PatentSearchCriteriaViewModel> { new PatentSearchCriteriaViewModel { SearchString = searchStr } });
                    }
                }
                else
                {
                    var advancedCriteria = JsonConvert.DeserializeObject<PatentSearchExportAdvancedCriteriaViewModel>(exportCriteria);
                    if (advancedCriteria.AppIds.Length > 0)
                    {
                        searchStr = await BuildAdvancedSearchString(advancedCriteria.Criteria);
                        var result = await Search(mode, searchStr, advancedCriteria.Criteria);
                        filteredResult = result.Where(r => advancedCriteria.AppIds.Any(i => i == r.AppId)).ToList();
                        fileStream = await BuildExcelWorkbook(filteredResult, new List<PatentSearchCriteriaViewModel> { new PatentSearchCriteriaViewModel { SearchString = searchStr } });
                    }
                }
            }
            else
            {
                var criteria = JsonConvert.DeserializeObject<PatentSearchExportPrevResultCriteriaViewModel>(exportCriteria);
                if (criteria.AppIds.Length > 0)
                {
                    var prevCriteria = await GetScheduledSearchResultCriteria(criteria.SearchId);
                    var listCriteria = JsonConvert.DeserializeObject<List<PatentSearchCriteriaLoadViewModel>>(prevCriteria.Criteria);

                    if (listCriteria.Count > 0)
                    {
                        if (prevCriteria.SearchMode == PatSearchMode.BasicSearch)
                        {
                            var basicCriteria = listCriteria.FirstOrDefault(c => c.Property == "BasicSearchTerm").Value.ToString();
                            searchStr = BuildSearchString(basicCriteria, listCriteria.FirstOrDefault(c => c.Property == "BasicSearchMode").Value.ToString());
                        }
                        else
                        {
                            var advancedCriteria = JsonConvert.DeserializeObject<List<PatentSearchAdvancedCriteriaViewModel>>(listCriteria.FirstOrDefault(c => c.Property == "gridDataFilter").Value.ToString());
                            advancedCriteria.Each(c => c.FieldId = c.Field.FieldId);
                            searchStr = await BuildAdvancedSearchString(advancedCriteria);
                        }
                    }

                    var result = await GetScheduledSearchResultForExport(criteria.SearchId);
                    var filteredPrevResult = result.Where(r => criteria.AppIds.Any(i => i == r.AppId)).ToList();
                    fileStream = await BuildExcelWorkbook(filteredPrevResult, new List<PatentSearchCriteriaViewModel> { new PatentSearchCriteriaViewModel { SearchString = searchStr } });
                }
            }
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), $"PatentSearch.xlsx");
        }

        [HttpGet()]
        public async Task<IActionResult> Settings()
        {
            var viewModel = new PatentSearchSettingViewModel();
            var searchSettings = await GetSearchSettings();

            if (!string.IsNullOrEmpty(searchSettings))
            {
                viewModel = JsonConvert.DeserializeObject<PatentSearchSettingViewModel>(searchSettings);
            }
            return PartialView("_Settings", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditSettings([FromBody] PatentSearchSettingViewModel model)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var settings = JsonConvert.SerializeObject(model);
            if (!string.IsNullOrEmpty(settings))
            {
                var user = await _userManager.GetUserAsync(User);
                var setting = await GetSettingByNameAsync("PatentSearch");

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
            return Ok();
        }

        [HttpGet()]
        public IActionResult DateEntry(PatentSearchDateEntryViewModel model)
        {
            return PartialView("_DateEntry", model);
        }


        public async Task<IActionResult> AdvancedSearchFilterRead([DataSourceRequest] DataSourceRequest request)
        {
            var result = new List<PatentSearchAdvancedCriteriaViewModel>();
            var availableFields = await _repository.PatSearchFields.Where(f => f.IsEnabled).OrderBy(f => f.EntryOrder).ToListAsync();
            var list = availableFields.Select(f => new PatentSearchAdvancedCriteriaViewModel
            {
                FieldId = f.FieldId,
                Criteria = "",
                Field = new PatentSearchFieldListViewModel() { FieldId = f.FieldId, FieldLabel = f.FieldLabel }
            }).ToList();

            return Json(list.ToDataSourceResult(request));

        }

        public async Task<IActionResult> AddToPatentWatch(List<RTSPFSPatentWatchFromPSNumbers> numbers)
        {

            if (numbers.Count > 0)
            {
                var cpiClientCode = await _settings.GetValue<string>("CPIClientCode", "1");
                var remaining = await _rtsService.PatentWatchGetRemaining(cpiClientCode);

                if (numbers.Count > remaining)
                {
                    return BadRequest(_localizer["Adding the selected item(s) will exceed the allowed limit."].ToString());
                }
                var ok = await SearchInpadoc(numbers);
                if (ok)
                    return Ok(new { success = _localizer[$"New {(numbers.Count == 1 ? "entry" : "entries")} added to Patent Watch."].ToString() });
                else
                    return BadRequest();
            }
            return BadRequest();
        }

        #region "Save Criteria Screen"
        public async Task<IActionResult> SaveCriteriaScreen(string screen, string criteria, bool save = true)
        {
            var model = new SearchCriteria { ScreenName = _jsEncoder.Encode(screen), LoginName = User.GetUserName(), CriteriaData = criteria };
            ViewBag.Title = save ? _localizer["Save search criteria"] : _localizer["Saved criteria"];
            ViewBag.Action = save ? "Save" : "Load";

            var settings = await _settings.GetSetting();
            ViewBag.HasMonitoring = settings.IsPatSearchMonitoringOn;
            return PartialView("_SaveCriteria", model);
            //return PartialView("~/Areas/Shared/Views/SearchCriteria/_Criteria.cshtml", model);
        }

        [HttpPost]
        public async Task<IActionResult> Save([FromBody] SearchCriteriaDetail criteria)
        {
            //validate email
            if (criteria != null && criteria.HasMonitoring.HasValue && (bool)criteria.HasMonitoring)
            {
                foreach (var address in criteria.Email.Split(new[] { "," }, StringSplitOptions.RemoveEmptyEntries))
                {
                    if (!IsValidEmail(address))
                        return BadRequest(_localizer[$"Email is not valid: {address}"].ToString());
                }
                if (!(criteria.QESetupId > 0))
                {
                    return BadRequest(_localizer[$"Email Template not valid"].ToString());
                }
            }

            UpdateEntityStamps(criteria, criteria.CritDtlId);

            var header = await _repository.SearchCriteria.Where(h => h.ScreenName == criteria.ScreenName && h.LoginName == User.GetUserName()).FirstOrDefaultAsync();
            if (header == null)
            {
                header = new SearchCriteria { ScreenName = criteria.ScreenName, LoginName = User.GetUserName(), CriteriaDetails = new List<SearchCriteriaDetail>() };
                UpdateEntityStamps(header, header.CriteriaId);

                if (criteria.HasMonitoring.HasValue && (bool)criteria.HasMonitoring)
                    criteria.PatSearchNotify = new PatSearchNotify { EmailsToNotify = criteria.Email, QESetupId = criteria.QESetupId };

                header.CriteriaDetails.Add(criteria);
                _repository.SearchCriteria.Add(header);
            }
            else
            {
                criteria.CriteriaId = header.CriteriaId;

                var existingCheck = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.SearchCriteria.LoginName != User.GetUserName() && d.CriteriaName == criteria.CriteriaName).FirstOrDefaultAsync();
                if (existingCheck != null) {
                    return BadRequest(_localizer["Another user already added this criteria name."].ToString());
                }

                var existing = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.SearchCriteria.LoginName == User.GetUserName() && d.CriteriaName == criteria.CriteriaName).FirstOrDefaultAsync();
                if (existing != null)
                {
                    existing.CriteriaData = criteria.CriteriaData;
                    existing.IsDefault = criteria.IsDefault;
                    existing.HasMonitoring = criteria.HasMonitoring;
                    existing.LastUpdate = DateTime.Now;
                    existing.UpdatedBy = User.GetUserName();

                    if ((bool)criteria.HasMonitoring)
                    {
                        var notify = await _repository.PatSearchNotifies.FirstOrDefaultAsync(n => n.CritDtlId == existing.CritDtlId);
                        if (notify != null)
                        {
                            notify.EmailsToNotify = criteria.Email;
                            notify.QESetupId = criteria.QESetupId;
                        }
                        else
                        {
                            existing.PatSearchNotify = new PatSearchNotify { EmailsToNotify = criteria.Email, QESetupId = criteria.QESetupId };
                        }
                    }
                    _repository.SearchCriteriaDetails.Update(existing);
                }

                //new
                else {
                    if ((bool)criteria.HasMonitoring)
                        criteria.PatSearchNotify = new PatSearchNotify { EmailsToNotify = criteria.Email, QESetupId = criteria.QESetupId };

                    _repository.SearchCriteriaDetails.Add(criteria);
                }

                if ((bool)criteria.IsDefault)
                {
                    var existingDefault = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.SearchCriteria.LoginName == User.GetUserName() && d.CriteriaName != criteria.CriteriaName && d.IsDefault == true).FirstOrDefaultAsync();
                    if (existingDefault != null)
                    {
                        existingDefault.IsDefault = false;
                        _repository.SearchCriteriaDetails.Update(existingDefault);
                    }
                }

            }

            await _repository.SaveChangesAsync();
            return Ok();
        }

        [HttpPost]
        public async Task<IActionResult> Load([FromBody] SearchCriteriaDetail criteria)
        {
            if (criteria.LoadType == "load")
            {
                //var result = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.SearchCriteria.LoginName == User.GetUserName() && d.CriteriaName == criteria.CriteriaName).FirstOrDefaultAsync();
                var result = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.CriteriaName == criteria.CriteriaName).FirstOrDefaultAsync();
                if (result != null)
                    return Content(result.CriteriaData);

                return BadRequest(_localizer["Criteria is not on file"].ToString());
            }
            else
            {
                if (criteria.LoadType == "delete")
                {
                    var existing = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.SearchCriteria.LoginName == User.GetUserName() && d.CriteriaName == criteria.CriteriaName).FirstOrDefaultAsync();
                    if (existing != null)
                    {
                        _repository.SearchCriteriaDetails.Remove(existing);
                        await _repository.SaveChangesAsync();
                    }
                    else
                        return BadRequest(_localizer["Criteria is not on file or is not yours."].ToString());
                }
                else if (criteria.LoadType == "update")
                {
                    //validate email
                    if ((bool)criteria.HasMonitoring)
                    {
                        foreach (var address in criteria.Email.Split(new[] { "," }, StringSplitOptions.RemoveEmptyEntries))
                        {
                            if (!IsValidEmail(address))
                                return BadRequest(_localizer[$"Email is not valid: {address}"].ToString());
                        }
                    }

                    SearchCriteriaDetail existing;
                    if (!string.IsNullOrEmpty(criteria.OldCriteriaName) && criteria.OldCriteriaName != criteria.CriteriaName)
                    {
                        //var dupe = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.SearchCriteria.LoginName == User.GetUserName() && d.CriteriaName == criteria.CriteriaName).FirstOrDefaultAsync();
                        var dupe = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.CriteriaName == criteria.CriteriaName).FirstOrDefaultAsync();
                        if (dupe != null)
                            return BadRequest(_localizer["Criteria Name is already on file"].ToString());

                        //existing = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.SearchCriteria.LoginName == User.GetUserName() && d.CriteriaName == criteria.OldCriteriaName).FirstOrDefaultAsync();
                        existing = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.CriteriaName == criteria.OldCriteriaName).FirstOrDefaultAsync();
                    }
                    else
                        //existing = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.SearchCriteria.LoginName == User.GetUserName() && d.CriteriaName == criteria.CriteriaName).FirstOrDefaultAsync();
                        existing = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.CriteriaName == criteria.CriteriaName).FirstOrDefaultAsync();

                    if (existing != null)
                    {
                        existing.CriteriaName = criteria.CriteriaName;
                        existing.IsDefault = criteria.IsDefault;
                        existing.HasMonitoring = criteria.HasMonitoring;
                        existing.LastUpdate = DateTime.Now;
                        existing.UpdatedBy = User.GetUserName();

                        if ((bool)criteria.IsDefault)
                        {
                            var existingDefault = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == criteria.ScreenName && d.SearchCriteria.LoginName == User.GetUserName() && d.CriteriaName != criteria.CriteriaName && d.IsDefault == true).FirstOrDefaultAsync();
                            if (existingDefault != null)
                            {
                                existingDefault.IsDefault = false;
                                _repository.SearchCriteriaDetails.Update(existingDefault);
                            }
                        }

                        if ((bool)criteria.HasMonitoring)
                        {
                            var notify = await _repository.PatSearchNotifies.FirstOrDefaultAsync(n => n.CritDtlId == existing.CritDtlId);
                            if (notify != null)
                            {
                                notify.EmailsToNotify = criteria.Email;
                                notify.QESetupId = criteria.QESetupId;
                            }
                            else
                            {
                                existing.PatSearchNotify = new PatSearchNotify { EmailsToNotify = criteria.Email, QESetupId = criteria.QESetupId};
                            }
                        }
                        _repository.SearchCriteriaDetails.Update(existing);
                        await _repository.SaveChangesAsync();
                    }

                }
                return Ok();
            }
        }

        public async Task<IActionResult> GetCriteriaNames(string screen, string loginName)
        {
            var names = new List<SearchCriteriaDetail>();
            var canModify = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;

            //include criteria from other users
            if (canModify)
                names = await _repository.SearchCriteria.Where(c => c.ScreenName == screen).SelectMany(c => c.CriteriaDetails).Include(c => c.PatSearchNotify).Include(c => c.PatSearchNotify.QEMain).ToListAsync();
            else
                names = await _repository.SearchCriteria.Where(c => c.ScreenName == screen && c.LoginName == loginName).SelectMany(c => c.CriteriaDetails).Include(c => c.PatSearchNotify).Include(c=> c.PatSearchNotify.QEMain).ToListAsync();

            return Json(names);
        }

        public async Task<IActionResult> GetEmailTemplates([DataSourceRequest] DataSourceRequest request)
        {
            var result = new List<LookupDTO>();
            var screen = await _repository.SystemScreens.FirstOrDefaultAsync(s => s.ScreenCode == QEScreenCode);
            if (screen != null) {
                result = await _quickEmailSetupService.GetQEMainByScreenId(screen.ScreenId)
                                    .Select(e => new LookupDTO
                                    {
                                        Text = e.TemplateName,
                                        Value = e.QESetupID.ToString()
                                    })
                                    .OrderBy(e => e.Text)
                                    .ToListAsync();
            }
            return Json(result);
        }
        #endregion

        #region "Monitoring"
        [HttpPost]
        public async Task<ActionResult> ScheduledSearch(bool firstRun = false)
        {
            var param = await _repository.SearchCriteriaDetails.Where(d => d.SearchCriteria.ScreenName == CriteriaScreenName && (bool)d.HasMonitoring)
                                         .Include(d => d.PatSearchNotify).ToListAsync();
            var searchIdsToSend = new List<QuickEmailMultipleViewModel>();

            foreach (var item in param)
            {

                if (firstRun)
                {
                    var hasLog = await _repository.PatSearchNotifyLogs.AnyAsync(l => l.CritDtlId == item.CritDtlId);
                    if (hasLog)
                        continue;
                }

                var criteria = JsonConvert.DeserializeObject<List<PatentSearchCriteriaLoadViewModel>>(item.CriteriaData);
                var result = new List<PatentSearchViewModel>();
                var newEntries = new List<PatentSearchViewModel>();
                var searchMode = PatSearchMode.BasicSearch;
                var sendEmail = false;

                var isAdvanced = criteria.Any(c => c.Property == "SearchModeOption" && (string)c.Value == "a");
                if (isAdvanced)
                {
                    searchMode = PatSearchMode.AdvancedSearch;
                    var sqlStrValue = criteria.Where(c => c.Property == "advancedSQLStr").Select(c => c.Value).FirstOrDefault();
                    if (sqlStrValue != null)
                    {
                        var advancedSQLCriteria = sqlStrValue.ToString().Replace(" or ", " OR ").Replace(" Or ", " OR ");
                        advancedSQLCriteria = advancedSQLCriteria.Replace(" and ", " AND ").Replace(" And ", " AND ");
                        var searchStr = advancedSQLCriteria;

                        //with filter - extract filter
                        var filter = "";
                        var startPos = searchStr.IndexOf("~");
                        if (startPos >= 0)
                        {
                            filter = searchStr.Substring(startPos, searchStr.Length - startPos);
                            filter = filter.Replace("~", "");

                            searchStr = searchStr.Substring(0, searchStr.Length - startPos).Trim();
                            if (searchStr.EndsWith(" AND"))
                                searchStr = searchStr.Substring(0, searchStr.Length - 4);
                            else if (searchStr.EndsWith(" OR"))
                                searchStr = searchStr.Substring(0, searchStr.Length - 3);
                        }
                        result = await Search(searchMode, searchStr, new List<PatentSearchAdvancedCriteriaViewModel>(), filter, true);
                    }

                    else
                    {
                        var rawValue = criteria.Where(c => c.Property == "gridDataFilter").Select(c => c.Value).FirstOrDefault();
                        if (rawValue != null)
                        {
                            var advancedCriteria = JsonConvert.DeserializeObject<List<PatentSearchAdvancedCriteriaViewModel>>(rawValue.ToString());
                            advancedCriteria.ForEach(c => c.FieldId = c.Field.FieldId);

                            var searchStr = await BuildAdvancedSearchString(advancedCriteria);
                            if (!string.IsNullOrEmpty(searchStr))
                            {
                                result = await Search(searchMode, searchStr, advancedCriteria);
                            }
                        }
                    }
                }
                else
                {
                    var basicSearchTerm = criteria.Where(c => c.Property == "BasicSearchTerm").Select(c => c.Value).FirstOrDefault();
                    if (basicSearchTerm != null)
                    {
                        var basicSearchMode = criteria.Where(c => c.Property == "BasicSearchMode").Select(c => c.Value).FirstOrDefault();

                        var searchStr = BuildSearchString(basicSearchTerm.ToString(), basicSearchMode.ToString());
                        if (!string.IsNullOrEmpty(searchStr))
                        {
                            result = await Search(searchMode, searchStr, null);
                        }
                    }
                }

                if (!string.IsNullOrEmpty(item.PatSearchNotify.EmailsToNotify))
                {
                    var stringResult = JsonConvert.SerializeObject(result.Select(r => r.AppId).ToList());

                    if (stringResult == "[]")
                        stringResult = "";

                    var notifyLog = new PatSearchNotifyLog
                    {
                        CritDtlId = item.CritDtlId,
                        CriteriaName = item.CriteriaName,
                        SearchDate = DateTime.Now,
                        SearchMode = searchMode,
                        Criteria = item.CriteriaData,
                        EmailsToNotify = item.PatSearchNotify.EmailsToNotify,
                        Result = stringResult
                    };
                    var previousResult = await _repository.PatSearchNotifyLogs.Where(l => l.CritDtlId == item.CritDtlId).OrderByDescending(c => c.SearchDate).FirstOrDefaultAsync();
                    if (previousResult != null)
                    {
                        var previousList = JsonConvert.DeserializeObject<List<string>>(previousResult.Result);
                        newEntries = result.Where(r => !previousList.Any(p => p == r.AppId)).ToList();

                        if (newEntries.Count > 0)
                        {
                            sendEmail = true;
                        }
                    }
                    else
                    {
                        newEntries = result;
                    }

                    var stringNewEntries = JsonConvert.SerializeObject(newEntries);
                    if (stringNewEntries == "[]")
                        stringNewEntries = "";
                    notifyLog.NewEntries = stringNewEntries;

                    _repository.PatSearchNotifyLogs.Add(notifyLog);
                    await _repository.SaveChangesAsync();

                    if (sendEmail)
                    {
                        searchIdsToSend.Add(new QuickEmailMultipleViewModel
                        {
                            Id = notifyLog.SearchId,
                            QESetupId = item.PatSearchNotify.QESetupId,
                            To = item.PatSearchNotify.EmailsToNotify,
                            Cc = item.PatSearchNotify.EmailsToNotify_Cc
                        });
                    }
                }
            }

            var output = new PatentSearchEmailCriteriaViewModel();
            if (searchIdsToSend.Count > 0)
            {
                output.EmailUrl = Url.Action("SendQuickEmails", "QuickEmail", new { area = "Shared" }, Request.Scheme);
                output.SystemType = SystemTypeCode.Patent;
                output.ParentKey = "CritDtlId";
                output.SearchIdsToSend = searchIdsToSend;
                output.ParentTable = "PS";
                output.ScreenName = "Patent Search";
            }
            return Json(output);
        }

        public async Task<IActionResult> GetScheduledSearchResults([DataSourceRequest] DataSourceRequest request)
        {
            var list = await _repository.PatSearchNotifyLogs
                    .Select(l=> new PatentSearchScheduledSearchViewModel {
                    SearchId=l.SearchId,
                    SearchDate=l.SearchDate,
                    CriteriaName=l.CriteriaName,
                    HasNewEntries=!string.IsNullOrEmpty(l.NewEntries)
                })
                .OrderByDescending(l => l.SearchId).Take(500).ToListAsync();
            return Json(list.ToDataSourceResult(request));
        }

        public async Task<IActionResult> UpdatesForEmail(int searchId)
        {
            var list = await GetScheduledSearchResultForEmail(searchId);
            return PartialView("_UpdatesForEmail", list);
        }

        private async Task<List<PatSearchDTO>> GetScheduledSearchResult(int searchId)
        {
            var newEntries = await _repository.PatSearchDTO.Where(s => s.SearchId == searchId).ToListAsync();
            return newEntries;
        }

        private async Task<List<PatSearchExportDTO>> GetScheduledSearchResultForExport(int searchId)
        {
            var newEntries = await _repository.PatSearchExportDTO.Where(s => s.SearchId == searchId).ToListAsync();
            return newEntries;
        }

        private async Task<List<PatSearchEmailDTO>> GetScheduledSearchResultForEmail(int searchId)
        {
            var newEntries = await _repository.PatSearchEmailDTO.Where(s => s.SearchId == searchId).Take(100).ToListAsync();
            return newEntries;
        }

        private async Task<PatentSearchScheduledSearchCriteriaViewModel> GetScheduledSearchResultCriteria(int searchId)
        {
            var criteria = await _repository.PatSearchNotifyLogs.Where(l => l.SearchId == searchId)
                                            .Select(l=> new PatentSearchScheduledSearchCriteriaViewModel {SearchMode=l.SearchMode,Criteria= l.Criteria }).FirstOrDefaultAsync();
            return criteria;
        }

        #endregion

        private async Task<List<PatentSearchViewModel>> Search(string mode, string searchStr, List<PatentSearchAdvancedCriteriaViewModel> advancedCriteria, string filter = "", bool hasPreBuiltQuery = false)
        {

            var settings = await _settings.GetSetting();
            var searchApiKey = _configuration.GetSection("PatentSearch:ApiKey").Get<string>();
            var searchIndexName = settings.PatentSearchIndexName;
            var linkUrl = settings.PatentSearchLinkUrl;

            Uri serviceEndpoint = new Uri(settings.PatentSearchUrl);

            SearchClient searchClient = new SearchClient(
               serviceEndpoint,
               searchIndexName,
               new AzureKeyCredential(searchApiKey)
           );

            SearchOptions options;
            SearchResults<PatentSearchViewModel> response;

            options = new SearchOptions()
            {
                //Filter = "(AppDate ge '20200701' and AppDate le '20200710')",
                //OrderBy = { "" }
                ScoringProfile = "inpadoc-scoringprofile",
                Size = settings.PatentSearchResultSize,
            };

            if (mode == PatSearchMode.BasicSearch)
            {
                await BuildSearchFields(options);
            }
            else
            {
                options.QueryType = SearchQueryType.Full;
                options.SearchMode = SearchMode.All;

                if (hasPreBuiltQuery)
                {
                    await BuildHighlightedFields(options, searchStr);
                    if (!string.IsNullOrEmpty(filter))
                        options.Filter = filter;
                }
                else
                {
                    if (advancedCriteria != null)
                        BuildHighlightedFields(options, advancedCriteria);
                    var dateFilter = BuildFilter(advancedCriteria);
                    if (!string.IsNullOrEmpty(dateFilter))
                        options.Filter = dateFilter;
                }
            }

            BuildSelectFields(options);
            response = searchClient.Search<PatentSearchViewModel>(searchStr, options);

            var result = new List<PatentSearchViewModel>();
            var searchResults = response.GetResults();

            foreach (SearchResult<PatentSearchViewModel> item in searchResults)
            {
                var rec = item.Document;
                rec.AppDate = FormatDate(rec.AppDate);

                GetHighlights(rec, item.Highlights);

                rec.Score = item.Score;

                //var appNoString = rec.Appno10;
                //Int32.TryParse(appNoString, out int appNoInt);
                //var titleSearch = $" and ti=\"{rec.Title}\" and num any \"{(appNoInt > 0 ? appNoInt.ToString() : appNoString)}\"";

                var firstDoc = rec.KDDocs.FirstOrDefault();
                var pubDate = "";
                if (firstDoc != null)
                {
                    pubDate = firstDoc.DocDate.Left(4) + "-" + firstDoc.DocDate.Substring(4, 2) + "-" + firstDoc.DocDate.Substring(6, 2);
                }
                var titleSearch = $" and ti=\"{rec.Title}\" and pd=\"{pubDate}\"";

                var searchUrl = linkUrl.Replace("<<AppNo>>", rec.Country) + WebUtility.UrlEncode(titleSearch);
                rec.LinkUrl = searchUrl;
                //rec.LinkUrl = linkUrl.Replace("<<AppNo>>", rec.AppnoOrig.Trim());

                if (rec.Abstract == null)
                    rec.Abstract = "";

                if (rec.Owners == null)
                    rec.Owners = "";

                if (rec.Inventors == null)
                    rec.Inventors = "";

                //if (rec.IPCs == null)
                //    rec.IPCs = "";

                //if (rec.CPCs == null)
                //    rec.CPCs = "";

                result.Add(rec);
            }
            return result;
        }

        private string BuildSearchString(string searchStr, string basicSearchMode)
        {
            var modifiedSearchStr = searchStr;

            if (basicSearchMode.ToLower() == "all")
            {
                var searchStrings = searchStr.Split(" ");
                modifiedSearchStr = String.Join(" + ", searchStrings);
            }
            else if (basicSearchMode.ToLower() == "exact")
            {
                modifiedSearchStr = "\"" + searchStr + "\"";
            }
            return modifiedSearchStr;
        }

        private async Task<string> BuildAdvancedSearchString(List<PatentSearchAdvancedCriteriaViewModel> advancedCriteria)
        {
            var searchStr = String.Empty;
            var availableFields = await _repository.PatSearchFields.Where(f => f.IsEnabled).OrderBy(f => f.EntryOrder).ToListAsync();
            foreach (var item in advancedCriteria)
            {
                var fieldName = availableFields.First(f => f.FieldId == item.FieldId).FieldName;
                item.FieldName = fieldName;

                if (!(fieldName.ToLower().EndsWith("date") || fieldName.ToLower() == "country"))
                {
                    var criteriaString = item.Criteria.Replace(" or ", " OR ");
                    criteriaString = criteriaString.Replace(" Or ", " OR ");
                    var list = criteriaString.Split(" OR ");

                    var condition = String.Empty;
                    foreach (var str in list)
                    {
                        var criteria = BuildSearchString(str, "exact");
                        if (!string.IsNullOrEmpty(condition))
                            condition = condition + " OR ";

                        condition = condition + $"({fieldName}: {criteria})";
                        if (fieldName.ToLower() == "appno10")
                        {
                            condition = condition + " OR " + $"(AppnoOrig: {criteria})";
                        }
                    }

                    if (!string.IsNullOrEmpty(searchStr))
                        searchStr = searchStr + " AND ";
                    searchStr = searchStr + "(" + condition + ")";
                }
            }
            return searchStr;
        }

        private void BuildSelectFields(SearchOptions searchOptions)
        {
            searchOptions.Select.Add("AppId");
            searchOptions.Select.Add("Country");
            searchOptions.Select.Add("Appno10");
            searchOptions.Select.Add("AppnoOrig");
            searchOptions.Select.Add("AppDate");
            searchOptions.Select.Add("Title");
            searchOptions.Select.Add("Abstract");
            searchOptions.Select.Add("Owners");
            searchOptions.Select.Add("Inventors");
            searchOptions.Select.Add("KDDocs");
        }

        private async Task BuildSearchFields(SearchOptions searchOptions)
        {
            var viewModel = new PatentSearchSettingViewModel();
            var searchSettings = await GetSearchSettings();

            if (!string.IsNullOrEmpty(searchSettings))
            {
                viewModel = JsonConvert.DeserializeObject<PatentSearchSettingViewModel>(searchSettings);
            }

            if (viewModel.Appno)
            {
                searchOptions.SearchFields.Add("Appno10");
                searchOptions.SearchFields.Add("AppnoOrig");
                searchOptions.HighlightFields.Add("AppnoOrig");
            }

            //if (viewModel.AppDate)
            //{
            //    searchOptions.SearchFields.Add("AppDate");
            //    searchOptions.HighlightFields.Add("AppDate");
            //}

            if (viewModel.Abstract)
            {
                searchOptions.SearchFields.Add("Abstract");
                searchOptions.HighlightFields.Add("Abstract");
            }

            if (viewModel.Title)
            {
                searchOptions.SearchFields.Add("Title");
                searchOptions.HighlightFields.Add("Title");
            }

            if (viewModel.Inventors)
            {
                searchOptions.SearchFields.Add("Inventors");
                searchOptions.HighlightFields.Add("Inventors");
            }

            if (viewModel.Owners)
            {
                searchOptions.SearchFields.Add("Owners");
                searchOptions.HighlightFields.Add("Owners");
            }

            if (viewModel.IPCs)
                searchOptions.SearchFields.Add("IPCs");

            if (viewModel.CPCs)
                searchOptions.SearchFields.Add("CPCs");

            //if (viewModel.DocDate)
            //    searchOptions.SearchFields.Add("DocDate");

            if (viewModel.Docno)
                searchOptions.SearchFields.Add("KDDocs/Docno10");

            //if (viewModel.PriDate)
            //    searchOptions.SearchFields.Add("PriDate");

            if (viewModel.PriNo)
                searchOptions.SearchFields.Add("Priorities/PriNos10");

            if (searchOptions.SearchFields.Count == 0)
            {
                searchOptions.SearchFields.Add("Title");
                searchOptions.HighlightFields.Add("Title");
            }

        }

        private void BuildHighlightedFields(SearchOptions searchOptions, List<PatentSearchAdvancedCriteriaViewModel> advancedCriteria)
        {
            var list = advancedCriteria.Select(c => c.FieldName).Distinct().ToList();
            foreach (var item in list)
            {
                if (!(item.ToLower() == "kddocs/docno10" || item.ToLower() == "priorities/prinos10" ||
                    item.ToLower() == "ipcs" || item.ToLower() == "cpcs" || item.ToLower() == "country"))
                {
                    searchOptions.HighlightFields.Add(item);
                }

                if (item.ToLower() == "appno10")
                {
                    searchOptions.HighlightFields.Add("AppnoOrig");
                }
            }
        }

        private async Task BuildHighlightedFields(SearchOptions searchOptions, string advancedSQLCriteria)
        {
            var availableFields = await _repository.PatSearchFields.Where(f => f.IsEnabled).OrderBy(f => f.EntryOrder).ToListAsync();
            foreach (var item in availableFields)
            {
                if (advancedSQLCriteria.Contains($"({item.FieldName}:"))
                {
                    if (item.FieldName.ToLower() == "appno10")
                    {
                        searchOptions.HighlightFields.Add("AppnoOrig");
                    }
                    else
                        searchOptions.HighlightFields.Add(item.FieldName);
                }
            }
        }

        private string BuildFilter(List<PatentSearchAdvancedCriteriaViewModel> advancedCriteria)
        {
            //return "(AppDate ge '20200701' and AppDate le '20200710')";

            var criteria = "";
            var list = advancedCriteria.Where(c => c.FieldName.ToLower().EndsWith("date")).ToList();
            foreach (var item in list)
            {
                item.Criteria = item.Criteria.Replace("~", "'");
                if (!string.IsNullOrEmpty(criteria))
                    criteria = $"{criteria} and ({item.Criteria})";
                else
                    criteria = $"({item.Criteria})";
            }

            var country = advancedCriteria.Where(c => c.FieldName.ToLower() == "country").FirstOrDefault();
            if (country != null)
            {
                var countryCriteria = "";
                country.Criteria = country.Criteria.ToUpper();
                var countries = country.Criteria.Split(',');
                foreach (var item in countries)
                {
                    if (!string.IsNullOrEmpty(countryCriteria))
                        countryCriteria = $"{countryCriteria} or (Country eq '{item}')";
                    else
                        countryCriteria = $"(Country eq '{item}')";
                }

                if (!string.IsNullOrEmpty(criteria))
                    criteria = $"{criteria} and ({countryCriteria})";
                else
                    criteria = $"({countryCriteria})";
            }
            return criteria;
        }

        private string FormatDate(string date)
        {
            if (!string.IsNullOrEmpty(date))
            {
                CultureInfo enUS = new CultureInfo("en-US");
                if (date.Contains("/"))
                {
                    DateTime dateTime;
                    if (DateTime.TryParseExact(date, "MM/dd/yyyy", enUS, DateTimeStyles.None, out dateTime))
                    {
                        return dateTime.ToString("dd-MMM-yyyy");
                    }
                }
                else
                {
                    DateTime dateTime;
                    if (DateTime.TryParseExact(date, "yyyyMMdd", enUS, DateTimeStyles.None, out dateTime))
                    {
                        return dateTime.ToString("dd-MMM-yyyy");
                    }
                }
            }
            return date;
        }

        private void GetHighlights(PatentSearchViewModel rec, IDictionary<string, IList<string>> highlights)
        {

            if (highlights != null)
            {
                foreach (var key in highlights.Keys)
                {
                    var value = String.Join(" ", highlights[key].ToArray());
                    if (value != null)
                    {
                        switch (key)
                        {
                            case "AppnoOrig":
                                rec.AppnoOrigHighlighted = value;
                                break;
                            case "AppDate":
                                rec.AppDateHighlighted = $"<em>{FormatDate(rec.AppDate)}</em>";
                                break;
                            case "Abstract":
                                rec.AbstractHighlighted = value;
                                break;
                            case "Title":
                                rec.TitleHighlighted = value;
                                break;
                            case "Inventors":
                                rec.InventorsHighlighted = value;
                                break;
                            case "Owners":
                                rec.OwnersHighlighted = value;
                                break;
                        }

                    }
                }
            }

            if (rec.TitleHighlighted == null)
                rec.TitleHighlighted = rec.Title;

            if (rec.AbstractHighlighted == null)
                rec.AbstractHighlighted = rec.Abstract ?? "";

            if (rec.AppnoOrigHighlighted == null)
                rec.AppnoOrigHighlighted = rec.AppnoOrig;

            if (rec.AppDateHighlighted == null)
                rec.AppDateHighlighted = rec.AppDate;

            if (rec.OwnersHighlighted == null)
                rec.OwnersHighlighted = rec.Owners ?? "";

            if (rec.InventorsHighlighted == null)
                rec.InventorsHighlighted = rec.Inventors ?? "";

        }

        private async Task<MemoryStream> BuildExcelWorkbook<T>(List<T> result, List<PatentSearchCriteriaViewModel> criteria)
        {
            var viewModel = _mapper.Map<List<T>, List<PatentSearchExportViewModel>>(result);
            var wb = new XLWorkbook();
            await _exportHelper.AddWorksheet(viewModel, "Result", _psLocalizer, wb);
            await _exportHelper.AddWorksheet(criteria, "Criteria", _psCriteriaLocalizer, wb);
            //do not use "using" to avoid returning the IDisposable
            MemoryStream stream = new MemoryStream();
            wb.SaveAs(stream);
            return stream;
        }

        private List<LookupDTO> GetQueryType()
        {
            var searchModeList = new List<LookupDTO>
            {
                new LookupDTO  { Value = "Simple", Text = "Simple" },
                new LookupDTO  { Value = "Full", Text = "Full" }
            };
            return searchModeList;
        }

        private List<LookupDTO> GetSearchMode()
        {
            var searchModeList = new List<LookupDTO>
            {
                new LookupDTO  { Value = "Any", Text = "Any" },
                new LookupDTO  { Value = "All", Text = "All" },
                new LookupDTO  { Value = "Exact", Text = "Exact phrase" }
            };
            return searchModeList;
        }

        public async Task<List<PatentSearchFieldListViewModel>> GetFieldList()
        {
            var availableFields = await _repository.PatSearchFields.Where(f => f.IsEnabled).OrderBy(f => f.EntryOrder).ToListAsync();
            var list = availableFields.Select(f => new PatentSearchFieldListViewModel { FieldId = f.FieldId, FieldName = f.FieldName, FieldLabel = f.FieldLabel }).ToList();
            return list;
        }

        private async Task<bool> SearchInpadoc(List<RTSPFSPatentWatchFromPSNumbers> numbers)
        {
            var searchInput = new RTSPFSPatentWatchFromPSInput
            {
                NumberType = "AppNo",
                Numbers = numbers,
                Notify = User.Identity.Name,
                CPIClientCode = await _settings.GetValue<string>("CPIClientCode", "1"),
                UserName = User.GetUserName()
            };
            return await _rtsService.PatentWatchSearchFromPS(searchInput);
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


        private async Task<string> GetSearchSettings()
        {
            var user = await _userManager.GetUserAsync(User);
            var setting = await GetSettingByNameAsync("PatentSearch");

            if (setting != null)
            {
                var userSetting = await GetUserSettingsAsync(user.Id, setting.Id);
                if (userSetting != null)
                    return userSetting.Settings;

                return string.Empty;
            }
            return string.Empty;
        }

        private bool IsValidEmail(string email)
        {
            try
            {
                var addr = new System.Net.Mail.MailAddress(email);
                return addr.Address == email;
            }
            catch
            {
                return false;
            }
        }

    }


    static class PatSearchMode
    {
        public const string BasicSearch = "basic";
        public const string AdvancedSearch = "advanced";
    }
}
