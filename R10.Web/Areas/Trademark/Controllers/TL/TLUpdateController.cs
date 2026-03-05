using ActiveQueryBuilder.View.DatabaseSchemaView;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Services;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Areas.Trademark.ViewModels.Report;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using System.Reflection;

namespace R10.Web.Areas.Trademark.Controllers
{

    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessTrademarkLinks)]
    public class TLUpdateController : BaseController
    {
        private readonly ITLUpdateService _updateService;
        private readonly IAuthorizationService _authService;
        private readonly IStringLocalizer<TrademarkLinksResource> _localizer;
        private readonly IReportService _reportService;
        private readonly ISystemSettings<TmkSetting> _settings;
        private readonly ITmkTrademarkViewModelService _trademarkViewModelService;
        private readonly ITmkTrademarkService _trademarkService;

        public TLUpdateController(ITLUpdateService updateService,
                                          IAuthorizationService authService,
                                          IStringLocalizer<TrademarkLinksResource> localizer,
                                          IReportService reportService,
                                          ISystemSettings<TmkSetting> settings,
                                          ITmkTrademarkViewModelService trademarkViewModelService,
                                          ITmkTrademarkService trademarkService)
        {
            _updateService = updateService;
            _authService = authService;
            _localizer = localizer;
            _reportService = reportService;
            _settings = settings;
            _trademarkViewModelService = trademarkViewModelService;
            _trademarkService = trademarkService;
        }

        public async Task<IActionResult> Index()
        {
            var canModify = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded;
            ViewBag.CanModify = canModify;
            return View();
        }

        public async Task<IActionResult> GetUpdateScreen(string updateType)
        {
            var model = new TLUpdatePageViewModel()
            {
                UpdateType = updateType,
                PageId = $"tl{updateType}Update"
            };
            var permission = new DetailPagePermission();
            permission.AddTrademarkSecurityPolicies();
            await permission.ApplyDetailPagePermission(User, _authService);
            model.PagePermission = permission;

            await _updateService.InitializeUpdate(updateType);
            return PartialView("_UpdateIndex", model);
        }

        public IActionResult GetUndoMenu()
        {
            return PartialView("_UpdateLogs");
        }

        public async Task<IActionResult> GetUndoScreen(int tmkId, string menuChoice)
        {

            switch (menuChoice)
            {
                case TLUpdateType.TrademarkName:
                    return await GetUpdHistoryScreen(tmkId, "_TmkNameUpdHistory");

                case TLUpdateType.Action:
                    return await GetUpdHistoryScreen(tmkId, "_ActionUpdHistory");

                case TLUpdateType.Goods:
                    return await GetUpdHistoryScreen(tmkId, "_GoodsUpdHistory");

                default:
                    return await GetUpdHistoryScreen(tmkId, "_BiblioUpdHistory");

            }

        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Undo(int logId, string updateType)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var result = false;
            var user = User.GetUserName();
            switch (updateType)
            {
                case TLUpdateType.TrademarkName:
                    result = await _updateService.UndoTrademarkName(0, 0, logId, user);
                    break;

                case TLUpdateType.Action:
                    result = await _updateService.UndoActions(0, 0, logId, user);
                    break;

                case TLUpdateType.Goods:
                    result = await _updateService.UndoGoods(0, 0, logId, user);
                    break;

                default:
                    result = await _updateService.UndoBiblio(0, 0, logId, user);
                    break;
            }
            if (result)
                return Ok(new { success = _localizer["Update has been reverted successfully"].ToString() });
            else
                return BadRequest(_localizer["Undo failed, the record may have been changed already since this update"].ToString());
        }

        [HttpPost]
        public IActionResult Print([FromBody] TLUpdatePrintViewModel model, int update)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(model, update == 2 ? ReportType.TLUpdateTrademarkName : (update == 3 ? ReportType.TLUpdateAction : ReportType.TLUpdateBibliographic)).Result;
            }

            return BadRequest(ModelState);
        }

        #region Biblio
        public async Task<IActionResult> BiblioUpdateRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var sources = AddCriteria(_updateService.TLUpdates<TLBiblioUpdate>(), mainSearchFilters);
            var result = await sources.ToDataSourceResultAsync(request);
            return Json(result);

        }


        public IActionResult GoodsCompare(int tlTmkId)
        {
            ViewBag.TLTmkId = tlTmkId;
            return PartialView("_CompareGoods");
        }

        public async Task<IActionResult> GoodsCompareRead([DataSourceRequest] DataSourceRequest request, int tlTmkId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var list = await _updateService.CompareGoods(tlTmkId);
            var result = list.ToDataSourceResult(request);
            return Json(result);

        }


        [HttpPost]
        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> BiblioUpdateSetting(int tlTmkId, string fieldName, bool update, string tStamp)
        {
            await _updateService.BiblioUpdateSetting(tlTmkId, fieldName, update, tStamp);
            return Ok(new { success = _localizer["Record has been updated successfully"].ToString() });

        }

        [HttpPost]
        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> UpdateBiblioRecord(int tlTmkId)
        {
            var result = await _updateService.UpdateBiblioRecord(tlTmkId, User.GetUserName());
            if (result > 0)
            {
                var settings = await _settings.GetSetting();
                if (settings.IsWorkflowOn && settings.IsTLUpdateWorkflowOn)
                {
                    var cutoffMonths = settings.TLUpdateWorkflowCutOff;
                    var records = await _updateService.GetUpdateWorkflowRecs(result, tlTmkId);
                    if (records != null)
                    {

                        var emailUrl = Url.Action("EmailSaveWorkflow", "TmkTrademark");
                        var actionEmailUrl = Url.Action("Email", "TmkTrademark");
                        var emailWorkflows = new List<WorkflowEmailViewModel>();

                        foreach (var rec in records.Where(r => r.TmkId > 0).ToList())
                        {

                            var process = !settings.IsTLUpdateWorkflowDateCheckOn;

                            if (rec.TriggerDate.HasValue)
                            {
                                var date = DateTime.Now.AddMonths(cutoffMonths * -1);
                                process = rec.TriggerDate >= date;
                            }

                            if (process)
                            {
                                var oldTrademarkStatus = rec.OldTrademarkStatus;
                                var trademark = new TmkTrademark { TmkId = rec.TmkId, ClientID = rec.ClientId };

                                var workflows = await _trademarkViewModelService.ProcessSaveWorkflow(trademark, true, false, oldTrademarkStatus, emailUrl, "", User.GetUserName(), 0, "", actionEmailUrl);
                                emailWorkflows.AddRange(workflows);
                            }
                        }

                        if (emailWorkflows.Any())
                        {
                            return Json(new { success = _localizer["Record has been updated successfully"].ToString(), emailWorkflows });
                        }
                    }
                }
                return Ok(new { success = _localizer["Record has been updated successfully"].ToString() });
            }

            else
                return BadRequest(_localizer["There is nothing to update"].ToString());
        }

        [HttpPost]
        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> UpdateBiblioRecords(List<QueryFilterViewModel> mainSearchFilters)
        {
            var criteria = ConvertToUpdateCriteria(mainSearchFilters);
            criteria.UpdatedBy = User.GetUserName();

            var result = await _updateService.UpdateBiblioRecords(criteria);
            if (result > 0)
            {
                var settings = await _settings.GetSetting();
                if (settings.IsWorkflowOn && settings.IsTLUpdateWorkflowOn)
                {
                    var cutoffMonths = settings.TLUpdateWorkflowCutOff;
                    var records = await _updateService.GetUpdateWorkflowRecs(result, 0);
                    if (records != null)
                    {

                        var emailUrl = Url.Action("EmailSaveWorkflow", "TmkTrademark");
                        var actionEmailUrl = Url.Action("Email", "TmkTrademark");
                        var emailWorkflows = new List<WorkflowEmailViewModel>();

                        foreach (var rec in records.Where(r => r.TmkId > 0).ToList())
                        {

                            var process = !settings.IsTLUpdateWorkflowDateCheckOn;

                            if (rec.TriggerDate.HasValue)
                            {
                                var date = DateTime.Now.AddMonths(cutoffMonths * -1);
                                process = rec.TriggerDate >= date;
                            }

                            if (process)
                            {
                                var oldTrademarkStatus = rec.OldTrademarkStatus;
                                var trademark = new TmkTrademark { TmkId = rec.TmkId, ClientID = rec.ClientId };

                                var workflows = await _trademarkViewModelService.ProcessSaveWorkflow(trademark, true, false, oldTrademarkStatus, emailUrl, "", User.GetUserName(), 0, "", actionEmailUrl);
                                emailWorkflows.AddRange(workflows);
                            }
                        }

                        if (emailWorkflows.Any())
                        {
                            return Json(new { success = _localizer["Record has been updated successfully"].ToString(), emailWorkflows });
                        }
                    }
                }
                return Ok(new { success = _localizer["Records have been updated successfully"].ToString() });
            }

            else
                return BadRequest(_localizer["There is nothing to update"].ToString());
        }

        public async Task<IActionResult> GetBiblioUpdHistoryBatches(int tmkId, int revertType)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _updateService.GetBiblioUpdHistoryBatches(tmkId, revertType)).Select(b => new { JobId = b.JobId, ChangeDate = b.ChangeDate.ToString("dd-MMM-yyyy hh:mm:ss tt") });
            return Json(updates);
        }

        [HttpPost()]
        public async Task<IActionResult> GetBiblioUpdHistoryData([DataSourceRequest] DataSourceRequest request,
                                                                int tmkId, int revertType, int jobId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _updateService.GetBiblioUpdHistory(tmkId, revertType, jobId)).ToDataSourceResult(request);
            return Json(updates);
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> BiblioUpdHistoryUndo(TLUpdHistoryUndoViewModel undoParams)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var result = await _updateService.UndoBiblio(undoParams.JobId, undoParams.TmkId, 0, User.GetUserName());
            if (result)
                return Ok(new { success = _localizer["Updates have been reverted successfully"].ToString() });
            else
                return BadRequest(_localizer["Undo failed, the records may have been changed already since this update"].ToString());
        }
        #endregion

        #region TrademarkName
        public async Task<IActionResult> TrademarkNameUpdateRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var sources = AddCriteria(_updateService.TLUpdates<TLTrademarkNameUpdate>(), mainSearchFilters);
            var result = await sources.ToDataSourceResultAsync(request);
            return Json(result);

        }

        [HttpPost]
        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> TrademarkNameUpdateSetting(int tlTmkId, string fieldName, bool update, string tStamp)
        {
            await _updateService.TrademarkNameUpdateSetting(tlTmkId, fieldName, update, tStamp);
            return Ok(new { success = _localizer["Record has been updated successfully"].ToString() });

        }

        [HttpPost]
        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> UpdateTrademarkNameRecord(int tlTmkId)
        {
            var result = await _updateService.UpdateTrademarkNameRecord(tlTmkId, User.GetUserName());
            if (result)
                return Ok(new { success = _localizer["Record has been updated successfully"].ToString() });
            else
                return BadRequest(_localizer["There is nothing to update"].ToString());
        }

        [HttpPost]
        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> UpdateTrademarkNameRecords(List<QueryFilterViewModel> mainSearchFilters)
        {
            var criteria = ConvertToUpdateCriteria(mainSearchFilters);
            criteria.UpdatedBy = User.GetUserName();

            var result = await _updateService.UpdateTrademarkNameRecords(criteria);
            if (result)
                return Ok(new { success = _localizer["Records have been updated successfully"].ToString() });
            else
                return BadRequest(_localizer["There is nothing to update"].ToString());
        }

        public async Task<IActionResult> GetTrademarkNameUpdHistoryBatches(int tmkId, int revertType)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _updateService.GetTrademarkNameUpdHistoryBatches(tmkId, revertType)).Select(b => new { JobId = b.JobId, ChangeDate = b.ChangeDate.ToString("dd-MMM-yyyy hh:mm:ss tt") });
            return Json(updates);
        }

        [HttpPost()]
        public async Task<IActionResult> GetTrademarkNameUpdHistoryData([DataSourceRequest] DataSourceRequest request,
                                                                int tmkId, int revertType, int jobId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _updateService.GetTrademarkNameUpdHistory(tmkId, revertType, jobId)).ToDataSourceResult(request);
            return Json(updates);
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> TrademarkNameUpdHistoryUndo(TLUpdHistoryUndoViewModel undoParams)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var result = await _updateService.UndoTrademarkName(undoParams.JobId, undoParams.TmkId, 0, User.GetUserName());
            if (result)
                return Ok(new { success = _localizer["Updates have been reverted successfully"].ToString() });
            else
                return BadRequest(_localizer["Undo failed, the records may have been changed already since this update"].ToString());
        }

        #endregion

        #region Actions
        public async Task<IActionResult> ActionUpdateRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var sources = AddCriteria(await _updateService.TLActionUpdates(), mainSearchFilters);
            var result = await sources.ToDataSourceResultAsync(request);
            return Json(result);

        }

        [HttpPost]
        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> UpdateActionRecords(List<QueryFilterViewModel> mainSearchFilters)
        {
            var criteria = ConvertToUpdateCriteria(mainSearchFilters);
            criteria.UpdatedBy = User.GetUserName();

            var result = await _updateService.UpdateActionRecords(criteria);
            if (result)
                return Ok(new { success = _localizer["Records have been updated successfully"].ToString() });
            else
                return BadRequest(_localizer["There is nothing to update"].ToString());
        }

        public async Task<IActionResult> GetActionUpdHistoryBatches(int tmkId, int revertType)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _updateService.GetActionUpdHistoryBatches(tmkId, revertType)).Select(b => new { JobId = b.JobId, ChangeDate = b.ChangeDate.ToString("dd-MMM-yyyy hh:mm:ss tt") });
            return Json(updates);
        }

        [HttpPost()]
        public async Task<IActionResult> GetActionUpdHistoryData([DataSourceRequest] DataSourceRequest request,
                                                                int tmkId, int revertType, int jobId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _updateService.GetActionUpdHistory(tmkId, revertType, jobId)).ToDataSourceResult(request);
            return Json(updates);
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionUpdHistoryUndo(TLUpdHistoryUndoViewModel undoParams)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var result = await _updateService.UndoActions(undoParams.JobId, undoParams.TmkId, 0, User.GetUserName());
            if (result)
                return Ok(new { success = _localizer["Updates have been reverted successfully"].ToString() });
            else
                return BadRequest(_localizer["Undo failed, the records may have been changed already since this update"].ToString());
        }

        #endregion

        #region Goods
        public async Task<IActionResult> GetGoodsUpdHistoryBatches(int tmkId, int revertType)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _updateService.GetGoodsUpdHistoryBatches(tmkId, revertType)).Select(b => new { JobId = b.JobId, ChangeDate = b.ChangeDate.ToString("dd-MMM-yyyy hh:mm:ss tt") });
            return Json(updates);
        }

        [HttpPost()]
        public async Task<IActionResult> GetGoodsUpdHistoryData([DataSourceRequest] DataSourceRequest request,
                                                                int tmkId, int revertType, int jobId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _updateService.GetGoodsUpdHistory(tmkId, revertType, jobId)).ToDataSourceResult(request);
            return Json(updates);
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GoodsUpdHistoryUndo(TLUpdHistoryUndoViewModel undoParams)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var result = await _updateService.UndoGoods(undoParams.JobId, undoParams.TmkId, 0, User.GetUserName());
            if (result)
                return Ok(new { success = _localizer["Updates have been reverted successfully"].ToString() });
            else
                return BadRequest(_localizer["Undo failed, the records may have been changed already since this update"].ToString());
        }
        #endregion

        protected IQueryable<T> AddCriteria<T>(IQueryable<T> searchRecords, List<QueryFilterViewModel> mainSearchFilters) where T : TMSEntityFilter
        {
            var client = mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Client"));
            //if (client != null)
            //{
            //    searchRecords = searchRecords.Where(a => _updateService.Clients.Any(c => EF.Functions.Like(c.ClientCode, client.Value) && c.ClientID == a.ClientId));
            //    mainSearchFilters.Remove(client);
            //}
            if (client != null)
            {
                var clients = client.GetValueList();

                if (clients.Count > 0)
                {
                    var clientId = _updateService.Clients.Where(c => clients.Contains(c.ClientCode)).Select(c => c.ClientID).ToList();
                    searchRecords = searchRecords.Where(a => clientId.Contains(a.ClientId??0));
                    mainSearchFilters.Remove(client);
                }
                else
                {
                    searchRecords = searchRecords.Where(a => _updateService.Clients.Any(c => EF.Functions.Like(c.ClientCode, client.Value) && c.ClientID == a.ClientId));
                    mainSearchFilters.Remove(client);
                }
            }

            var country = mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("TMSCountry"));
            if (country != null)
            {
                var countries = country.GetValueList();

                if (countries.Count > 0)
                {
                    searchRecords = searchRecords.Where(a => countries.Contains(a.TMSCountry));
                    mainSearchFilters.Remove(country);
                }
                else
                {
                    country.Property = "TMSCountry";
                }
            }

                if (typeof(T) != typeof(TLActionComparePTO))
            {
                var showExcluded = mainSearchFilters.FirstOrDefault(f => f.Property == "Exclude");
                if (showExcluded == null)
                    mainSearchFilters.Add(new QueryFilterViewModel { Property = "Exclude", Value = "false" });
                else
                    mainSearchFilters.Remove(showExcluded);
            }

            if (mainSearchFilters.Count > 0)
            {
                searchRecords = QueryHelper.BuildCriteria<T>(searchRecords, mainSearchFilters);
            }
            return searchRecords;
        }

        private TLUpdateCriteria ConvertToUpdateCriteria(List<QueryFilterViewModel> mainSearchFilters)
        {
            var criteria = new TLUpdateCriteria();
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

                }
            }
            return criteria;
        }

        private async Task<IActionResult> GetUpdHistoryScreen(int tmkId, string screen)
        {
            var canUndo = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded;
            ViewBag.CanUndo = canUndo;
            ViewBag.TmkId = tmkId;
            return PartialView(screen);
        }

    }
}