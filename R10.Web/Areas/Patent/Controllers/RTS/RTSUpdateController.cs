using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;
using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Core.Services;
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
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
    public class RTSUpdateController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IRTSService _rtsService;
        private readonly IApplicationDbContext _repository;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly ICountryApplicationViewModelService _applicationViewModelService;
        private readonly IStringLocalizer<RTSBiblioUpdate> _compareReportLocalizer;
        private readonly ExportHelper _exportHelper;

        public RTSUpdateController(IAuthorizationService authService, IStringLocalizer<SharedResource> localizer, IRTSService rtsService, IApplicationDbContext repository, 
            ISystemSettings<PatSetting> settings, ICountryApplicationViewModelService applicationViewModelService, 
            ExportHelper exportHelper, IStringLocalizer<RTSBiblioUpdate> compareReportLocalizer)
        {
            _authService = authService;
            _localizer = localizer;
            _rtsService = rtsService;
            _repository = repository;
            _settings = settings;
            _applicationViewModelService = applicationViewModelService;
            _exportHelper = exportHelper;
            _compareReportLocalizer = compareReportLocalizer;
        }

        public async Task<IActionResult> Index()
        {
            var canModify = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;
            ViewBag.CanModify = canModify;

            return View();
        }


        public async Task<IActionResult> GetUpdateScreen(string updateType)
        {
            var model = new RTSUpdatePageViewModel()
            {
                UpdateType = updateType,
                PageId = $"rts{updateType}Update"
            };
            var permission = new DetailPagePermission();
            permission.AddPatentSecurityPolicies();
            await permission.ApplyDetailPagePermission(User, _authService);
            model.PagePermission = permission;
            
            return PartialView("_UpdateIndex", model);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var applications = _rtsService.RTSBiblioUpdates;
            if (request.PageSize > 0)
            {
                if (string.IsNullOrEmpty(text))
                {
                    if (request.Filters.Any())
                    {
                        text = (string)((FilterDescriptor)request.Filters[0]).Value;
                    }
                }

                var list = QueryHelper.BuildQueryablePicklist(applications, property, text, filterType, requiredRelation);
                request.Filters.Clear();
                var result = await list.ToDataSourceResultAsync(request);
                result.Data = (result.Data as List<string>).Select(d => new Dictionary<string, string> { { property, d } });
                return Json(result);
            }
            else
            {

                var list = await QueryHelper.BuildQueryableStringPicklist(applications, property, text, filterType, requiredRelation).ToListAsync();
                var result = list.Select(d => new Dictionary<string, string> { { property, d } });
                return Json(result);
            }

        }

        public async Task<IActionResult> GetCountryList(string property, string text, FilterType filterType)
        {
            var countries = _repository.PatCountries.AsNoTracking();
            countries = countries.Where(c => _rtsService.RTSBiblioUpdates.Any(a => a.Country == c.Country));

            countries = countries.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<PatCountry>(property);
            var list = await countries.OrderBy(orderBy).Select(c => new { Country = c.Country, CountryName = c.CountryName, CountryID = c.CountryID }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetBiblioClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var clients = _repository.Clients.AsNoTracking();
            clients = clients.Where(c => _rtsService.RTSBiblioUpdates.Any(a => a.ClientId == c.ClientID));

            clients = clients.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Client>(property);
            var list = await clients.OrderBy(orderBy).Select(c => new { c.ClientCode, c.ClientName}).ToListAsync();
            return Json(list);
        }



        public async Task<IActionResult> BiblioUpdateRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var sources = AddCriteria(_rtsService.RTSBiblioUpdates, mainSearchFilters);
            var result = await sources.ToDataSourceResultAsync(request);
            return Json(result);
        }

        [HttpPost()]
        public async Task<IActionResult> ExportCompareToExcel(string mainSearchFiltersJSON, string sortField, string sortDirection)
        {
            var mainSearchFilters = JsonConvert.DeserializeObject<List<QueryFilterViewModel>>(mainSearchFiltersJSON);
            var sources = AddCriteria(_rtsService.RTSBiblioUpdates, mainSearchFilters);
            var compareRecords = sources.ProjectTo<RTSCompareExportViewModel>();

            if (!string.IsNullOrEmpty(sortField))
            {
                var sort = new SortDescriptor { Member = sortField, SortDirection = sortDirection == "asc" ? ListSortDirection.Ascending : ListSortDirection.Descending };
                compareRecords = compareRecords.ApplySorting(new List<SortDescriptor> { sort });
            }
            var data = compareRecords.ToList();

            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "List", _compareReportLocalizer, true, "", "", 0, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), "CompareReport.xlsx");
        }


        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> BiblioUpdateSetting(int appId, string fieldName, bool update, string tStamp)
        {
            await _rtsService.BiblioUpdateSetting(appId, fieldName, update, tStamp);
            return Ok(new { success = _localizer["Record has been updated successfully"].ToString() });

        }

        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> UpdateBiblioRecord(int appId)
        {
            var result = await _rtsService.UpdateBiblioRecord(appId, User.GetUserName());
            if (result > 0)
            {
                var settings = await _settings.GetSetting();
                if (settings.IsWorkflowOn && settings.IsRTSUpdateWorkflowOn)
                {
                    var cutoffMonths = settings.RTSUpdateWorkflowCutOff;
                    var records = await _rtsService.GetUpdateWorkflowRecs(result, appId);
                    if (records != null && records.Any())
                    {

                        var emailUrl = Url.Action("EmailSaveWorkflow", "CountryApplication");
                        var actionEmailUrl = Url.Action("Email", "CountryApplication");
                        var emailWorkflows = new List<WorkflowEmailViewModel>();

                        var rec = records.First();
                        var process = !settings.IsRTSUpdateWorkflowDateCheckOn;
                        if (rec.TriggerDate.HasValue)
                        {
                            var date = DateTime.Now.AddMonths(cutoffMonths * -1);
                            process = rec.TriggerDate >= date;
                        }

                        if (process)
                        {
                            var application = await _repository.CountryApplications.Include(a=> a.PatApplicationStatus).Include(a => a.Invention).FirstOrDefaultAsync(a => a.AppId == appId);
                            var workflows = await _applicationViewModelService.ProcessSaveWorkflow(application, true, rec.OldApplicationStatus, emailUrl, User.GetUserName(), actionEmailUrl, false, "", "");
                            emailWorkflows.AddRange(workflows);
                        }
                        return Json(new { success = _localizer["Record has been updated successfully"].ToString(), emailWorkflows });

                    }
                }
                return Ok(new { success = _localizer["Record has been updated successfully"].ToString() });
            }

            else
                return BadRequest(_localizer["There is nothing to update"].ToString());
        }

        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> UpdateBiblioRecords(List<QueryFilterViewModel> mainSearchFilters)
        {
            var criteria = ConvertToUpdateCriteria(mainSearchFilters);
            criteria.UpdatedBy = User.GetUserName();

            var result = await _rtsService.UpdateBiblioRecords(criteria);
            if (result > 0)
            {
                var settings = await _settings.GetSetting();
                if (settings.IsWorkflowOn && settings.IsRTSUpdateWorkflowOn)
                {
                    var cutoffMonths = settings.RTSUpdateWorkflowCutOff;
                    var records = await _rtsService.GetUpdateWorkflowRecs(result, 0);
                    if (records != null)
                    {

                        var emailUrl = Url.Action("EmailSaveWorkflow", "CountryApplication");
                        var actionEmailUrl = Url.Action("Email", "CountryApplication");
                        var emailWorkflows = new List<WorkflowEmailViewModel>();

                        foreach (var rec in records.Where(r => r.AppId > 0).ToList())
                        {

                            var process = !settings.IsRTSUpdateWorkflowDateCheckOn;

                            if (rec.TriggerDate.HasValue)
                            {
                                var date = DateTime.Now.AddMonths(cutoffMonths * -1);
                                process = rec.TriggerDate >= date;
                            }

                            if (process)
                            {
                                var application = await _repository.CountryApplications.Include(a => a.PatApplicationStatus).Include(a => a.Invention).FirstOrDefaultAsync(a => a.AppId == rec.AppId);
                                var workflows = await _applicationViewModelService.ProcessSaveWorkflow(application, true, rec.OldApplicationStatus, emailUrl, User.GetUserName(), actionEmailUrl, false, "", "");
                                emailWorkflows.AddRange(workflows);
                            }
                        }
                        return Json(new { success = _localizer["Record has been updated successfully"].ToString(), emailWorkflows });

                    }
                }
                return Ok(new { success = _localizer["Records have been updated successfully"].ToString() });
            }

            else
                return BadRequest(_localizer["There is nothing to update"].ToString());
        }

        public async Task<IActionResult> GetUndoMenu()
        {
            var canUndo = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;
            ViewBag.CanUndo = canUndo;
            return PartialView("_UpdateLogs");
        }

        public async Task<IActionResult> GetBiblioUpdHistoryBatches(int appId, int revertType)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _rtsService.GetBiblioUpdHistoryBatches(appId, revertType)).Select(b => new { JobId = b.JobId, ChangeDate = b.ChangeDate.ToString("dd-MMM-yyyy hh:mm:ss tt") });
            return Json(updates);
        }

        [HttpPost()]
        public async Task<IActionResult> GetBiblioUpdHistoryData([DataSourceRequest] DataSourceRequest request,
                                                                int appId, int revertType, int jobId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _rtsService.GetBiblioUpdHistory(appId, revertType, jobId)).ToDataSourceResult(request);
            return Json(updates);
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> BiblioUpdHistoryUndo(RTSUpdHistoryUndoViewModel undoParams)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var result = await _rtsService.UndoBiblio(undoParams.JobId, undoParams.AppId, 0, User.GetUserName());
            if (result)
                return Ok(new { success = _localizer["Updates have been reverted successfully"].ToString() });
            else
                return BadRequest(_localizer["Undo failed, the records may have been changed already since this update"].ToString());
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Undo(int logId, string updateType)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var result = false;
            var user = User.GetUserName();
            switch (updateType)
            {
                default:
                    result = await _rtsService.UndoBiblio(0, 0, logId, user);
                    break;
            }
            if (result)
                return Ok(new { success = _localizer["Update has been reverted successfully"].ToString() });
            else
                return BadRequest(_localizer["Undo failed, the record may have been changed already since this update"].ToString());
        }

        protected IQueryable<RTSBiblioUpdate> AddCriteria(IQueryable<RTSBiblioUpdate> searchRecords, List<QueryFilterViewModel> mainSearchFilters)
        {
            var client = mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Client"));
            if (client != null)
            {
                var clients = client.GetValueList();

                if (clients.Count > 0)
                {
                    var clientId = _repository.Clients.Where(c => clients.Contains(c.ClientCode)).Select(c => c.ClientID).ToList();
                    searchRecords = searchRecords.Where(a => clientId.Contains(a.ClientId ?? 0));
                    mainSearchFilters.Remove(client);
                }
                else
                {
                    searchRecords = searchRecords.Where(a => _repository.Clients.Any(c => EF.Functions.Like(c.ClientCode, client.Value) && c.ClientID == a.ClientId));
                    mainSearchFilters.Remove(client);
                }
            }

            var country = mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Country"));
            if (country != null)
            {
                var countries = country.GetValueList();

                if (countries.Count > 0)
                {
                    searchRecords = searchRecords.Where(a => countries.Contains(a.Country));
                    mainSearchFilters.Remove(country);
                }
                else
                {
                    country.Property = "Country";
                }
            }

            var showExcluded = mainSearchFilters.FirstOrDefault(f => f.Property == "Exclude");
            if (showExcluded == null)
                mainSearchFilters.Add(new QueryFilterViewModel { Property = "Exclude", Value = "false" });
            else
                mainSearchFilters.Remove(showExcluded);

            if (mainSearchFilters.Count > 0)
            {
                searchRecords = QueryHelper.BuildCriteria<RTSBiblioUpdate>(searchRecords, mainSearchFilters);
            }
            return searchRecords;
        }

        private RTSUpdateCriteria ConvertToUpdateCriteria(List<QueryFilterViewModel> mainSearchFilters)
        {
            var criteria = new RTSUpdateCriteria();
            Type type = criteria.GetType();

            PropertyInfo[] properties = type.GetProperties();
            foreach (PropertyInfo property in properties)
            {
                var propertyName = property.Name.ToLower();

                var filter = mainSearchFilters.FirstOrDefault((f => f.Property.ToLower().StartsWith(propertyName)));
                if (filter != null)
                {

                    if (property.PropertyType == typeof(DateTime?))
                    {
                        var value = Convert.ToDateTime(filter.Value);
                        property.SetValue(criteria, value);
                    }
                    else if (property.PropertyType == typeof(Boolean))
                    {
                        var value = Convert.ToBoolean(filter.Value);
                        property.SetValue(criteria, value);
                    }
                    else
                        property.SetValue(criteria, filter.Value);

                    //else if (property.PropertyType.IsGenericType && property.PropertyType.GetGenericTypeDefinition() == typeof(List<>))
                    //{
                    //    var values = filter.GetValueList();
                    //    if (!values.Any())
                    //        values.Add(filter.Value);

                    //    property.SetValue(criteria, values);

                    //}
                    //else {
                    //    property.SetValue(criteria, filter.Value);
                    //}


                }
            }
            return criteria;
        }


    }
}





