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
using R10.Core.Helpers;
using System.ComponentModel.DataAnnotations;
using R10.Core.Entities.Trademark;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Core.Entities.Patent;
using Microsoft.Extensions.Caching.Distributed;
using Newtonsoft.Json;
using R10.Web.Areas.Patent.ViewModels;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
    public class WorkflowController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<TmkWorkflow> _workflowViewModelService;
        private readonly ITmkWorkflowService _workflowService;
        private readonly IStringLocalizer<TrademarkResource> _localizer;
        private readonly IReportService _reportService;
        private readonly ISystemSettings<TmkSetting> _settings;

        protected readonly IQuickEmailSetupService _quickEmailSetupService;
        private readonly IEntityService<TmkTrademarkStatus> _trademarkStatusService;
        private readonly IParentEntityService<TmkActionType, TmkActionParameter> _actionTypeService;
        private readonly IDistributedCache _distributedCache;
        private readonly IEntityService<TmkIndicator> _indicatorService;

        private readonly string _dataContainer = "tmkWorkflowDetailsView";

        public WorkflowController(
            IAuthorizationService authService,
            ITmkWorkflowService workflowService,
            IViewModelService<TmkWorkflow> workflowViewModelService,
            IReportService reportService,
            IStringLocalizer<TrademarkResource> localizer,
            IQuickEmailSetupService quickEmailSetupService,
            IEntityService<TmkTrademarkStatus> applicationStatusService,
            ISystemSettings<TmkSetting> settings,
            IParentEntityService<TmkActionType, TmkActionParameter> actionTypeService,
            IDistributedCache distributedCache,
            IEntityService<TmkIndicator> indicatorService)
        {
            _authService = authService;
            _workflowService = workflowService;
            _workflowViewModelService = workflowViewModelService;
            _localizer = localizer;
            _reportService = reportService;
            _settings = settings;
            _quickEmailSetupService = quickEmailSetupService;
            _trademarkStatusService = applicationStatusService;
            _actionTypeService = actionTypeService;
            _distributedCache = distributedCache;
            _indicatorService = indicatorService;
        }

        protected IQueryable<TmkWorkflow> TmkWorkflows => _workflowService.TmkWorkflows;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "tmkWorkflowSearch",
                Title = _localizer["Workflow Search"].ToString(),
                CanAddRecord = await CanAddRecord()
            };

            //when linking to QE Search
            var cacheKey = User.GetUserName() + ":QES-SystemType";
            await _distributedCache.SetStringAsync(cacheKey, SystemTypeCode.Trademark);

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
                PageId = "tmkWorkflowSearchResults",
                Title = _localizer["Workflow Search Results"].ToString(),
                CanAddRecord = await CanAddRecord()
            };

            return PartialView("Index", model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        public IActionResult PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var workflows = this.TmkWorkflows;
                if (mainSearchFilters.Count > 0)
                {
                    workflows = AddRelatedDataCriteria(workflows, mainSearchFilters);
                    workflows = _workflowViewModelService.AddCriteria(workflows, mainSearchFilters);
                }

                var result = CreateViewModelForGrid(request, workflows);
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
                Title = _localizer["Workflow Detail"].ToString(),
                RecordId = detail.WrkId,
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

        private async Task<DetailPageViewModel<TmkWorkflowDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<TmkWorkflowDetailViewModel>
            {
                Detail = await _workflowService.TmkWorkflows.ProjectTo<TmkWorkflowDetailViewModel>().FirstOrDefaultAsync(wf => wf.WrkId == id)
            };

            if (viewModel.Detail != null)
            {
                viewModel.Detail.ShowScreenField = viewModel.Detail.TriggerTypeId == (int)TmkWorkflowTriggerType.RecordDeleted || viewModel.Detail.TriggerTypeId == (int)TmkWorkflowTriggerType.NewFileUploaded ||
                                                   viewModel.Detail.TriggerTypeId == (int)TmkWorkflowTriggerType.EmailSent;
                viewModel.AddTrademarkSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                ViewBag.CanDeleteChildRecord = viewModel.CanDeleteRecord;

                //hide email button
                viewModel.CanEmail = false;
                viewModel.CanPrintRecord = true;
                viewModel.CanDeleteRecord = viewModel.CanDeleteRecord && (!viewModel.Detail.CPIWorkflow.HasValue || !(bool)viewModel.Detail.CPIWorkflow);

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;
                viewModel.EditScreenUrl = Url.Action("Detail", new { id = id });
                viewModel.SearchScreenUrl = Url.Action("Index");
                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
            }
            return viewModel;
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Trademark Workflow Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel TmkWorkflowPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(TmkWorkflowPrintModel, ReportType.TmkWorkflowPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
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
                Title = _localizer[$"New Workflow"].ToString(),
                RecordId = detail.WrkId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        private async Task<DetailPageViewModel<TmkWorkflowDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<TmkWorkflowDetailViewModel>
            {
                Detail = new TmkWorkflowDetailViewModel()
            };

            viewModel.AddTrademarkSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            viewModel.Detail.Trigger = "Status Changed";
            viewModel.Detail.TriggerTypeId = 0;
            return viewModel;
        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var workflow = _workflowService.TmkWorkflows.FirstOrDefault(c => c.WrkId == id && c.tStamp == Convert.FromBase64String(tStamp));
            if (workflow != null)
            {
                await _workflowService.DeleteWorkflow(workflow);
                return Ok();
            }
            else
                return BadRequest(_localizer["Unable to perform operation because the record is no longer on file or has been modified by another user."]);

        }

        [HttpPost, Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] TmkWorkflow workflowVM)
        {
            var clientFilter = "";
            var attyFilter = "";
            var countryFilter = "";
            var caseTypeFilter = "";
            var respOfficeFilter = "";

            if (workflowVM.ClientFilterList != null && workflowVM.ClientFilterList.Length > 0)
                clientFilter = "|" + String.Join('|', workflowVM.ClientFilterList) + "|";

            if (workflowVM.AttorneyFilterList != null && workflowVM.AttorneyFilterList.Length > 0)
                attyFilter = "|" + String.Join('|', workflowVM.AttorneyFilterList) + "|";

            if (workflowVM.CountryFilterList != null && workflowVM.CountryFilterList.Length > 0)
                countryFilter = "|" + String.Join('|', workflowVM.CountryFilterList) + "|";

            if (workflowVM.CaseTypeFilterList != null && workflowVM.CaseTypeFilterList.Length > 0)
                caseTypeFilter = "|" + String.Join('|', workflowVM.CaseTypeFilterList) + "|";

            if (workflowVM.RespOfficeFilterList != null && workflowVM.RespOfficeFilterList.Length > 0)
                respOfficeFilter = "|" + String.Join('|', workflowVM.RespOfficeFilterList) + "|";

            workflowVM.ClientFilter = clientFilter;
            workflowVM.AttorneyFilter = attyFilter;
            workflowVM.CountryFilter = countryFilter;
            workflowVM.CaseTypeFilter = caseTypeFilter;
            workflowVM.RespOfficeFilter = respOfficeFilter;

            if ((TmkWorkflowTriggerType)workflowVM.TriggerTypeId == TmkWorkflowTriggerType.NewFileUploaded && (workflowVM.ScreenId ?? 0) == 0)
            {
                return BadRequest(_localizer["Screen name is required."].Value);
            }

            if (workflowVM.WrkId > 0)
            {
                var workflow = await _workflowService.TmkWorkflows.Where(wf => wf.WrkId == workflowVM.WrkId).FirstOrDefaultAsync();
                if (workflow != null)
                {
            
                    if (!ModelState.IsValid)
                    {
                        return new JsonBadRequest(new { errors = ModelState.Errors() });
                    }
                    else
                    {
                        workflowVM.CPIWorkflow = workflow.CPIWorkflow;
                        workflow = workflowVM;
                    }
                    UpdateEntityStamps(workflow, workflow.WrkId);
                    await _workflowService.UpdateWorkflow(workflow);
                }
                return Json(workflow.WrkId);
            }
            else if (ModelState.IsValid)
            {
                UpdateEntityStamps(workflowVM, workflowVM.WrkId);

                if (!string.IsNullOrEmpty(workflowVM.CopyOptions))
                {
                    var copyOptions = JsonConvert.DeserializeObject<WorkflowCopyViewModel>(workflowVM.CopyOptions);
                    if (copyOptions.CopyActions)
                    {
                        var actions = await _workflowService.TmkWorkflowActions.AsNoTracking().Where(p => p.WrkId == copyOptions.WrkId).ToListAsync();
                        actions.Each(p => {
                            p.WrkId = 0;
                            p.ActId = 0;
                            p.CreatedBy = workflowVM.CreatedBy;
                            p.UpdatedBy = workflowVM.UpdatedBy;
                            p.DateCreated = workflowVM.DateCreated;
                            p.LastUpdate = workflowVM.LastUpdate;
                        });
                        workflowVM.WorkflowActions = new List<TmkWorkflowAction>();
                        workflowVM.WorkflowActions.AddRange(actions);
                    }
                }

                await _workflowService.AddWorkflow(workflowVM);
                return Json(workflowVM.WrkId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }

        }

        private async Task<TmkWorkflowDetailViewModel> GetById(int id)
        {
            var detail = await _workflowService.TmkWorkflows.ProjectTo<TmkWorkflowDetailViewModel>().FirstOrDefaultAsync(c => c.WrkId == id);
            return detail;
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var workflow = await GetById(id);
            if (workflow == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = workflow.CreatedBy, dateCreated = workflow.DateCreated, updatedBy = workflow.UpdatedBy, lastUpdate = workflow.LastUpdate, tStamp = workflow.tStamp });
        }

        private async Task<bool> CanAddRecord()
        {
            return (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded;
        }

        private IQueryable<TmkWorkflow> AddRelatedDataCriteria(IQueryable<TmkWorkflow> workflows, List<QueryFilterViewModel> mainSearchFilters)
        {
            var triggerValueId = mainSearchFilters.FirstOrDefault(f => f.Property == "TriggerValueId");
            if (triggerValueId != null && triggerValueId.Value == "0")
            {
                mainSearchFilters.Remove(triggerValueId);
            }

            return workflows;
        }

        private CPiDataSourceResult CreateViewModelForGrid(DataSourceRequest request, IQueryable<TmkWorkflow> workflows)
        {
            var temp = workflows.ProjectTo<TmkWorkflowSearchViewModel>().ToList();

            foreach (var item in temp)
            {
                var triggerTypeId = item.TriggerTypeId;
                var triggerType = (TmkWorkflowTriggerType)triggerTypeId;
                DisplayAttribute[] attributes = (DisplayAttribute[])triggerType
                   .GetType()
                   .GetField(triggerType.ToString())
                   .GetCustomAttributes(typeof(DisplayAttribute), false);
                item.Trigger = attributes[0].Name;

                if (string.IsNullOrEmpty(item.TriggerValueName))
                {
                    item.TriggerValue = GetTriggerValue(item.TriggerTypeId, item.TriggerValueId, item.ScreenName).GetAwaiter().GetResult();
                }
                else
                {
                    item.TriggerValue = item.TriggerValueName;
                }
            }
            var model = temp.AsQueryable();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(c => c.Workflow).ThenBy(c => c.Trigger);

            var ids = model.Select(c => c.WrkId).ToArray();

            return new CPiDataSourceResult()
            {
                Data = model.ApplyPaging(request.Page, request.PageSize).ToList(),
                Total = ids.Length,
                Ids = ids
            };
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_workflowService.TmkWorkflows, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> UpdateRecordStamps(int id)
        {
            var workflow = await GetById(id);
            if (workflow != null)
            {
                workflow.UpdatedBy = User.GetUserName();
                workflow.LastUpdate = DateTime.Now;
                await _workflowService.UpdateWorkflow(workflow);
            }

            return Ok();
        }


        #region Workflow Action

        public async Task<IActionResult> ActionRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var actionList = await _workflowService.TmkWorkflowActions.ProjectTo<TmkWorkflowActionViewModel>()
                                        .Where(t => t.WrkId == parentId).OrderBy(t => t.OrderOfEntry).ToListAsync();
            foreach (var action in actionList)
            {
                if (action.ActionTypeId == (int)TmkWorkflowActionType.SendEmail)
                {
                    action.ActionType = TmkWorkflowActionType.SendEmail.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _quickEmailSetupService.GetQEMainBySystemType(SystemTypeCode.Trademark).Where(e => e.QESetupID == action.ActionValueId).Select(e => e.TemplateName).FirstOrDefaultAsync();
                    }
                }
                else if (action.ActionTypeId == (int)TmkWorkflowActionType.eSignature)
                {
                    action.ActionType = TmkWorkflowActionType.eSignature.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _quickEmailSetupService.GetQEMainBySystemType(SystemTypeCode.Trademark).Where(e => e.QESetupID == action.ActionValueId).Select(e => e.TemplateName).FirstOrDefaultAsync();
                    }
                }
                else if (action.ActionTypeId == (int)TmkWorkflowActionType.CreateAction)
                {
                    action.ActionType = TmkWorkflowActionType.CreateAction.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _actionTypeService.QueryableList.Where(a => a.ActionTypeID == action.ActionValueId).Select(a => a.ActionType).FirstOrDefaultAsync();
                    }
                }
                else if (action.ActionTypeId == (int)TmkWorkflowActionType.CloseAction)
                {
                    action.ActionType = TmkWorkflowActionType.CloseAction.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _actionTypeService.QueryableList.Where(a => a.ActionTypeID == action.ActionValueId).Select(a => a.ActionType).FirstOrDefaultAsync();
                    }
                }
                action.ActionValue = string.IsNullOrEmpty(action.ActionValue) ? "" : action.ActionValue;
            }
            return Json(actionList.ToDataSourceResult(request));
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionUpdate([DataSourceRequest] DataSourceRequest request, int parentId, byte[]? tStamp,
            [Bind(Prefix = "updated")] IList<TmkWorkflowAction> updated,
            [Bind(Prefix = "new")] IList<TmkWorkflowAction> added,
            [Bind(Prefix = "deleted")] IList<TmkWorkflowAction> deleted)
        {
            if (updated.Any())
            {
                updated.Each(u => u.Workflow = null);
                ModelState.Clear();
                TryValidateModel(updated);
            }

            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            foreach (var item in updated)
            {
                if (item.ActionValueId < 0)
                {
                    ModelState.AddModelError("ActionValueId", _localizer["The Action Value is required."]);
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                }
                item.Workflow = null;
                UpdateEntityStamps(item, item.ActId);
            }
            foreach (var item in added)
            {
                if (item.ActionValueId < 0)
                {
                    ModelState.AddModelError("ActionValueId", _localizer["The Action Value is required."]);
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                }
                item.Workflow = null;
                UpdateEntityStamps(item, item.ActId);
            }

            added.Each(a => a.WrkId = parentId);

            await _workflowService.UpdateChild(parentId, User.GetUserName(), tStamp, updated, added, deleted);
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] TmkWorkflowAction deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deleted.ActId > 0)
            {
                UpdateEntityStamps(deleted, deleted.ActId);
                await _workflowService.DeleteWorkflowAction(deleted.WrkId, User.GetUserName(), deleted.ParentTStamp, new List<TmkWorkflowAction>() { deleted });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionReorder(int id, int newIndex)
        {
            await _workflowService.ReorderWorkflowAction(id, User.GetUserName(), newIndex);

            return Ok(new { success = _localizer["Workflow Action has been updated successfully."].ToString() });
        }

        public async Task<IActionResult> ActionParametersRead([DataSourceRequest] DataSourceRequest request, int wrkId)
        {
            var result = (await _workflowService.TmkWorkflowActionParameters.Where(p => p.WrkId == wrkId).ToListAsync()).ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionParametersUpdate(int wrkId,
            [Bind(Prefix = "updated")] IEnumerable<TmkWorkflowActionParameter> updated,
            [Bind(Prefix = "new")] IEnumerable<TmkWorkflowActionParameter> added,
            [Bind(Prefix = "deleted")] IEnumerable<TmkWorkflowActionParameter> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                ModelState.Clear();
                foreach (var item in updated)
                {
                    UpdateEntityStamps(item, item.ActParamId);
                }
                foreach (var item in added)
                {

                    UpdateEntityStamps(item, item.ActParamId);
                }
                added.Each(a => a.WrkId = wrkId);

                await _workflowService.UpdateActionParameter(wrkId, User.GetUserName(), null, updated, added, deleted);
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionParametersDelete([Bind(Prefix = "deleted")] TmkWorkflowActionParameter deleted)
        {
            if (deleted.ActParamId > 0)
            {
                await _workflowService.UpdateActionParameter(deleted.WrkId, User.GetUserName(), null, new List<TmkWorkflowActionParameter>(), new List<TmkWorkflowActionParameter>(), new List<TmkWorkflowActionParameter> { deleted });
                return Ok(new { success = _localizer["Action Parameter has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        #endregion

        public async Task<IActionResult> GetTriggerTypes(string property, string text, FilterType filterType)
        {
            var settings = await _settings.GetSetting();
            var result = new List<LookupDTO>();
            foreach (int i in Enum.GetValues(typeof(TmkWorkflowTriggerType)))
            {
                if (!settings.IsDelegationOn && (
                    i == (int)TmkWorkflowTriggerType.ActionDelegated
                    || i == (int)TmkWorkflowTriggerType.ActionDelegatedDuedateChanged
                    || i == (int)TmkWorkflowTriggerType.ActionDelegatedReAssigned
                    || i == (int)TmkWorkflowTriggerType.ActionDelegatedCompleted
                    || i == (int)TmkWorkflowTriggerType.ActionDelegatedDeleted
                    ))
                    continue;
                if (!settings.IsDeDocketOn && i == (int)TmkWorkflowTriggerType.DedocketInstruction)
                    continue;

                if (!settings.IsDocumentVerificationOn && (i == (int)TmkWorkflowTriggerType.DocumentResponsibleAssigned || i == (int)TmkWorkflowTriggerType.DocumentResponsibleReAssigned))
                    continue;

                var triggerType = (TmkWorkflowTriggerType)i;
                DisplayAttribute[] attributes = (DisplayAttribute[])triggerType
                   .GetType()
                   .GetField(triggerType.ToString())
                   .GetCustomAttributes(typeof(DisplayAttribute), false);
                if (attributes.Length > 0)
                {
                    result.Add(new LookupDTO { Text = attributes[0].Name, Value = i.ToString() });
                }
            }
            return Json(result);
        }

        public async Task<IActionResult> GetTriggerValueList(string property, string text, FilterType filterType, int triggerType, string screenType)
        {
            var result = new List<LookupDescDTO>();

            if (triggerType == (int)TmkWorkflowTriggerType.StatusChanged)
            {
                result = await _trademarkStatusService.QueryableList
                        .Select(st => new LookupDescDTO { Text = st.TrademarkStatus, Value = st.TrademarkStatusId.ToString() })
                        .Distinct()
                        .OrderBy(st => st.Text)
                        .ToListAsync();
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.NewAction || triggerType == (int)TmkWorkflowTriggerType.ActionClosed)
            {
                result = await _workflowService.GetActionTypes();
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.DedocketInstruction)
            {
                result = await _workflowService.GetDedocketInstructions();
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.NewCostRecord)
            {
                result = await _workflowService.GetCostTypes();
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.EmailSent && !string.IsNullOrEmpty(screenType))
            {
                result = await _workflowService.GetQETemplates(screenType);
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.Indicator)
            {
                result = await _indicatorService.QueryableList
                        .Select(i => new LookupDescDTO { Text = i.Indicator, Value = i.IndicatorId.ToString() })
                        .Distinct()
                        .OrderBy(st => st.Text)
                        .ToListAsync();
            }
            result.Insert(0, new LookupDescDTO { Text = "", Value = "0" });

            return Json(result);
        }

        private async Task<string> GetTriggerValue(int triggerType, int triggerValueId, string screenType)
        {
            if (triggerType == (int)TmkWorkflowTriggerType.StatusChanged)
            {
                return await _trademarkStatusService.QueryableList.Where(st => st.TrademarkStatusId == triggerValueId).Select(st => st.TrademarkStatus).FirstOrDefaultAsync();
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.NewAction || triggerType == (int)TmkWorkflowTriggerType.ActionClosed)
            {
                return (await _workflowService.GetActionTypes()).Where(at => at.Value == triggerValueId.ToString()).Select(at => at.Text).FirstOrDefault();
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.DedocketInstruction)
            {
                return (await _workflowService.GetDedocketInstructions()).Where(at => at.Value == triggerValueId.ToString()).Select(at => at.Text).FirstOrDefault();
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.NewCostRecord)
            {
                return (await _workflowService.GetCostTypes()).Where(at => at.Value == triggerValueId.ToString()).Select(at => at.Text).FirstOrDefault();
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.EmailSent && !string.IsNullOrEmpty(screenType))
            {
                return (await _workflowService.GetQETemplates(screenType)).Where(at => at.Value == triggerValueId.ToString()).Select(at => at.Text).FirstOrDefault();
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.Indicator)
            {
                return await _indicatorService.QueryableList.Where(i => i.IndicatorId == triggerValueId).Select(i => i.Indicator).FirstOrDefaultAsync();
            }
            return String.Empty;

        }

        public async Task<IActionResult> GetActionTypes(int id)
        {
            var result = new List<LookupDTO>();
            var workFlow = await _workflowService.TmkWorkflows.Include(wf => wf.SystemScreen).FirstOrDefaultAsync(w => w.WrkId == id);
            if (workFlow != null)
            {
                var workflowTriggerTypeId = (TmkWorkflowTriggerType)workFlow.TriggerTypeId;

                if (workflowTriggerTypeId == TmkWorkflowTriggerType.EmailSent)
                {
                    DisplayAttribute[] attributes = (DisplayAttribute[])TmkWorkflowActionType.CreateAction
                   .GetType()
                   .GetField(TmkWorkflowActionType.CreateAction.ToString())
                   .GetCustomAttributes(typeof(DisplayAttribute), false);
                    if (attributes.Length > 0)
                    {
                        result.Add(new LookupDTO { Text = attributes[0].Name, Value = "1" });
                    }
                }
                else if (workflowTriggerTypeId == TmkWorkflowTriggerType.ActionDelegated || workflowTriggerTypeId == TmkWorkflowTriggerType.ActionDelegatedCompleted ||
                    workflowTriggerTypeId == TmkWorkflowTriggerType.ActionDelegatedReAssigned ||
                    workflowTriggerTypeId == TmkWorkflowTriggerType.ActionDelegatedDuedateChanged ||
                    workflowTriggerTypeId == TmkWorkflowTriggerType.ActionDelegatedDeleted
                    )
                {
                    DisplayAttribute[] attributes = (DisplayAttribute[])TmkWorkflowActionType.SendEmail
                   .GetType()
                   .GetField(TmkWorkflowActionType.SendEmail.ToString())
                   .GetCustomAttributes(typeof(DisplayAttribute), false);
                    if (attributes.Length > 0)
                    {
                        result.Add(new LookupDTO { Text = attributes[0].Name, Value = "0" });
                    }
                }
                else
                {
                    var emailOnly = false;
                    if (workflowTriggerTypeId == TmkWorkflowTriggerType.RecordDeleted && workFlow.SystemScreen.ScreenCode.ToLower() == "tmk-workflow")
                    {
                        emailOnly = true;
                    }


                    foreach (int i in Enum.GetValues(typeof(TmkWorkflowActionType)))
                    {
                        var triggerType = (TmkWorkflowActionType)i;
                        if (emailOnly && triggerType != TmkWorkflowActionType.SendEmail)
                        {
                            break;
                        }

                        var ignore = false;
                        if (workflowTriggerTypeId == TmkWorkflowTriggerType.NewFileUploaded && workFlow.SystemScreen.ScreenCode.ToLower() != "tmk-workflow"
                            && triggerType == TmkWorkflowActionType.eSignature)
                        {
                            ignore = true;
                        }

                        if (!ignore)
                        {
                            DisplayAttribute[] attributes = (DisplayAttribute[])triggerType
                       .GetType()
                       .GetField(triggerType.ToString())
                       .GetCustomAttributes(typeof(DisplayAttribute), false);
                            if (attributes.Length > 0)
                            {
                                result.Add(new LookupDTO { Text = attributes[0].Name, Value = i.ToString() });
                            }
                        }
                    }
                }
            }
            return Json(result);
        }

        public async Task<IActionResult> GetActionValueList([DataSourceRequest] DataSourceRequest request, int triggerType, int screenType, int actionTypeId)
        {
            var result = new List<LookupDTO>();
            if (actionTypeId == (int)TmkWorkflowActionType.SendEmail || actionTypeId == (int)TmkWorkflowActionType.eSignature)
            {
                try
                {
                    var screenId = await GetEmailScreen(triggerType, screenType, actionTypeId);
                    result = await _quickEmailSetupService.GetQEMainBySystemType(SystemTypeCode.Trademark)
                                   .Where(e => e.ScreenId == screenId)
                                    .Select(e => new LookupDTO
                                    {
                                        Text = e.TemplateName,
                                        Value = e.QESetupID.ToString()
                                    })
                                    .OrderBy(e => e.Text)
                                    .ToListAsync();
                }
                catch (Exception e)
                {
                    var error = e.Message;
                }
            }
            else if (actionTypeId == (int)TmkWorkflowActionType.CreateAction)
            {
                result = await _actionTypeService.QueryableList.Where(a => a.CDueId == 0 || a.CDueId == null)
                                    .Select(e => new LookupDTO
                                    {
                                        Text = e.ActionType,
                                        Value = e.ActionTypeID.ToString()
                                    })
                                    .Distinct()
                                    .OrderBy(e => e.Text)
                                    .ToListAsync();
            }
            else if (actionTypeId == (int)TmkWorkflowActionType.CloseAction)
            {
                result = await _actionTypeService.QueryableList
                                    .Select(e => new LookupDTO
                                    {
                                        Text = e.ActionType,
                                        Value = e.ActionTypeID.ToString()
                                    })
                                    .Distinct()
                                    .OrderBy(e => e.Text)
                                    .ToListAsync();
            }

            return Json(result);
        }

        public async Task<IActionResult> GetScreenList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var systemScreens = _workflowService.GetSystemScreens(SystemTypeCode.Trademark);
            return await GetPicklistData(systemScreens, request, property, text, filterType, new string[] { "ScreenId", "ScreenName" }, requiredRelation);
        }

        public async Task<IActionResult> GetRespOfficeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_workflowService.CPiRespOffices, request, property, text, filterType, new string[] { "RespOffice", "Name" }, requiredRelation);
        }

        [HttpGet()]
        public async Task<IActionResult> Copy(int id)
        {
            var viewModel = await _workflowService.TmkWorkflows.Where(w => w.WrkId == id)
                .Select(c => new WorkflowCopyViewModel
                {
                    WrkId = id,
                    Workflow = c.Workflow,
                    CopyActions = true
                }).FirstOrDefaultAsync();
            return PartialView("_Copy", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EditCopied([FromBody] WorkflowCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");
        }


        private async Task<int> GetEmailScreen(int triggerType, int screenType, int actionTypeId)
        {
            var screenCode = "";
            if (triggerType == (int)TmkWorkflowTriggerType.StatusChanged)
            {
                screenCode = "Tmk-QEmail";
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.AttorneyModified)
            {
                screenCode = "Atty-Modified";
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.RecordDeleted)
            {
                var wfScreen = await _workflowService.GetSystemScreens(SystemTypeCode.Trademark).FirstOrDefaultAsync(s => s.ScreenId == screenType);
                var prefix = wfScreen.ScreenCode.Split('-');
                screenCode = $"{prefix[0]}-Deleted-QEmail";
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.NewCostRecord)
            {
                screenCode = "Cost-QEmail";
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.NewFileUploaded)
            {
                var wfScreen = await _workflowService.GetSystemScreens(SystemTypeCode.Trademark).FirstOrDefaultAsync(s => s.ScreenId == screenType);
                var prefix = wfScreen.ScreenCode.Split('-');
                
                if (actionTypeId != (int)TmkWorkflowActionType.eSignature)
                {
                    screenCode = $"{prefix[0]}-Images-QEmail";
                }
                else
                {
                    screenCode = $"{prefix[0]}-eSignature-QE";
                }
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.NewAction || triggerType == (int)TmkWorkflowTriggerType.ActionClosed)
            {
                screenCode = "Act-QEmail";
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.DedocketInstruction)
            {
                screenCode = "Act-DeDocket-QEmail";
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.ActionDelegated)
            {
                screenCode = "Act-Delegation";
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.ActionDelegatedCompleted)
            {
                screenCode = "Act-Delegation-Com";
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.ActionDelegatedReAssigned)
            {
                screenCode = "Act-Delegation-Reas";
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.ActionDelegatedDuedateChanged)
            {
                screenCode = "Act-Delegation-Chg";
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.ActionDelegatedDeleted)
            {
                screenCode = "Act-Delegation-Del";
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.DocumentResponsibleAssigned)
            {
                screenCode = "Doc-Responsible-Asg";
            }
            else if (triggerType == (int)TmkWorkflowTriggerType.DocumentResponsibleReAssigned)
            {
                screenCode = "Doc-Responsible-Reas";
            }

            var screenId = await _quickEmailSetupService.GetSystemScreensBySystemTypeAsync(SystemTypeCode.Trademark).Where(s => s.ScreenCode == screenCode).FirstOrDefaultAsync();
            return screenId.ScreenId;
        }

        private async Task ExtractCopyParams(DetailPageViewModel<TmkWorkflowDetailViewModel> page)
        {
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<WorkflowCopyViewModel>(copyOptionsString);
            if (copyOptions != null)
            {
                var source = await _workflowService.TmkWorkflows.Where(w => w.WrkId == copyOptions.WrkId).ProjectTo<TmkWorkflowDetailViewModel>().FirstOrDefaultAsync();
                page.Detail = source;

                page.Detail.WrkId = 0;
                page.Detail.Workflow = copyOptions.Workflow;
            }
        }
    }
}