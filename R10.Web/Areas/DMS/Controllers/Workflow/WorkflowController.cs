using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Core.Entities.DMS;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Models.PageViewModels;
using R10.Web.Extensions;
using R10.Web.Areas.Shared.ViewModels;
using Kendo.Mvc.UI;
using R10.Web.Extensions.ActionResults;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Web.Areas.DMS.ViewModels;
using Microsoft.EntityFrameworkCore;
using R10.Core;
using R10.Core.Exceptions;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using R10.Core.DTOs;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.DMS.Controllers.Review
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
    public class WorkflowController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<DMSWorkflow> _workflowViewModelService;
        private readonly IDMSWorkflowService _workflowService;
        private readonly IStringLocalizer<TrademarkResource> _localizer;
        private readonly IReportService _reportService;

        protected readonly IQuickEmailSetupService _quickEmailSetupService;

        private readonly IDisclosureService _disclosureService;
        private readonly IEntityService<DMSDisclosureStatus> _disclosureStatusService;
        private readonly IEntityService<DMSRecommendation> _recommendationService;
        private readonly IParentEntityService<DMSActionType, DMSActionParameter> _actionTypeService;

        private readonly ISystemSettings<DMSSetting> _settings;

        private readonly string _dataContainer = "workflowDetail";

        public WorkflowController(
            IAuthorizationService authService,
            IDMSWorkflowService workflowService,
            IViewModelService<DMSWorkflow> workflowViewModelService,
            IReportService reportService,
            IStringLocalizer<TrademarkResource> localizer,
            IQuickEmailSetupService quickEmailSetupService,
            IDisclosureService disclosureService,
            IEntityService<DMSDisclosureStatus> disclosureStatusService,
            IEntityService<DMSRecommendation> recommendationService,
            IParentEntityService<DMSActionType, DMSActionParameter> actionTypeService,
            ISystemSettings<DMSSetting> settings
            )
        {
            _authService = authService;
            _workflowService = workflowService;
            _workflowViewModelService = workflowViewModelService;
            _localizer = localizer;
            _reportService = reportService;

            _quickEmailSetupService = quickEmailSetupService;
            _disclosureService = disclosureService;
            _disclosureStatusService = disclosureStatusService;
            _recommendationService = recommendationService;
            _actionTypeService = actionTypeService;

            _settings = settings;
        }

        protected IQueryable<DMSWorkflow> DMSWorkflows => _workflowService.DMSWorkflows;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "workflowSearch",
                Title = _localizer["Workflow Search"].ToString(),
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
                PageId = "workflowSearchResults",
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

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var settings = await _settings.GetSetting();

                var workflows = this.DMSWorkflows;
                if (mainSearchFilters.Count > 0)
                {
                    workflows = await AddRelatedDataCriteria(workflows, mainSearchFilters);
                    workflows = _workflowViewModelService.AddCriteria(workflows, mainSearchFilters);
                }

                if (!settings.IsESignatureOn)
                {
                    workflows = workflows.Where(d => (WorkflowTriggerType)d.TriggerTypeId != WorkflowTriggerType.ReadyForESignature);
                }

                var result = await CreateViewModelForGrid(request, workflows);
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

        private async Task<DetailPageViewModel<DMSWorkflowDetailViewModel>> PrepareEditScreen(int id)
        {
            var settings = await _settings.GetSetting();

            var viewModel = new DetailPageViewModel<DMSWorkflowDetailViewModel>
            {
                Detail = await GetById(id)
            };           

            if (viewModel.Detail != null)
            {
                if (!settings.IsESignatureOn && (WorkflowTriggerType)viewModel.Detail.TriggerTypeId == WorkflowTriggerType.ReadyForESignature)
                {                    
                    return new DetailPageViewModel<DMSWorkflowDetailViewModel>();
                }
                else if ((WorkflowTriggerType)viewModel.Detail.TriggerTypeId == WorkflowTriggerType.StatusChanged)
                {
                    var valid_statusIds = await _disclosureService.DisclosureStatuses.AsNoTracking().Select(d => d.DisclosureStatusId).ToListAsync();
                    valid_statusIds.Add(0);
                    if (!valid_statusIds.Any(d => d.Equals(viewModel.Detail.TriggerValueId)))
                        return new DetailPageViewModel<DMSWorkflowDetailViewModel>();
                }

                viewModel.AddDMSSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;
                viewModel.CanPrintRecord = true;
                viewModel.CanDeleteRecord = !viewModel.Detail.CPIWorkflow.HasValue || !(bool)viewModel.Detail.CPIWorkflow;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.EditScreenUrl = Url.Action("Detail", new { id = id });
                viewModel.SearchScreenUrl = Url.Action("Index");                
            }
            return viewModel;
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Workflow Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel DMSWorkflowPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(DMSWorkflowPrintModel, ReportType.DMSWorkflowPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add(bool fromSearch = false)
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            var page = await PrepareAddScreen();
            if (page.Detail == null)
                return RedirectToAction("Index");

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

        private async Task<DetailPageViewModel<DMSWorkflowDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<DMSWorkflowDetailViewModel>
            {
                Detail = new DMSWorkflowDetailViewModel()
            };

            viewModel.AddDMSSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            viewModel.Detail.Trigger = "Status Changed";
            viewModel.Detail.TriggerTypeId = 0;

            return viewModel;
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var workflow = _workflowService.DMSWorkflows.FirstOrDefault(c => c.WrkId == id && c.tStamp == Convert.FromBase64String(tStamp));
            if (workflow != null)
            {
                await _workflowService.DeleteWorkflow(workflow);
                return Ok();
            }
            else
                return BadRequest(_localizer["Unable to perform operation because the record is no longer on file or has been modified by another user."]);

        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] DMSWorkflow workflowVM)
        {
            var clientFilter = "";

            if (workflowVM.ClientFilterList != null && workflowVM.ClientFilterList.Length > 0)
                clientFilter = "|" + String.Join('|', workflowVM.ClientFilterList) + "|";

            workflowVM.ClientFilter = clientFilter;

            if (workflowVM.WrkId > 0)
            {
                var workflow = await _workflowService.DMSWorkflows.Where(wf => wf.WrkId == workflowVM.WrkId).FirstOrDefaultAsync();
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
                await _workflowService.AddWorkflow(workflowVM);
                return Json(workflowVM.WrkId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        private async Task<DMSWorkflowDetailViewModel> GetById(int id)
        {
            var detail = await _workflowService.DMSWorkflows.ProjectTo<DMSWorkflowDetailViewModel>().FirstOrDefaultAsync(c => c.WrkId == id);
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
            return (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded;
        }

        private async Task<IQueryable<DMSWorkflow>> AddRelatedDataCriteria(IQueryable<DMSWorkflow> workflows, List<QueryFilterViewModel> mainSearchFilters)
        {     
            var triggerValueId = mainSearchFilters.FirstOrDefault(f => f.Property == "TriggerValueId");
            if (triggerValueId != null && triggerValueId.Value == "0")
            {                
                mainSearchFilters.Remove(triggerValueId);
            }

            return workflows;
        }

        private async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<DMSWorkflow> workflows)
        {
            var temp = workflows.ProjectTo<DMSWorkflowSearchViewModel>().ToList();

            var valid_statusIds = await _disclosureService.DisclosureStatuses.Select(d => d.DisclosureStatusId).ToListAsync();
            valid_statusIds.Add(0);
            temp.RemoveAll(d => (WorkflowTriggerType)d.TriggerTypeId == WorkflowTriggerType.StatusChanged && !valid_statusIds.Contains(d.TriggerValueId));

            foreach (var item in temp)
            {
                var triggerTypeId = item.TriggerTypeId;
                var triggerType = (WorkflowTriggerType)triggerTypeId;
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
            return await GetPicklistData(_workflowService.DMSWorkflows, request, property, text, filterType, requiredRelation);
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
            //var result = (await _workflowService.GetWorkflowActions(parentId)).ToDataSourceResult(request);
            var actionList = await _workflowService.DMSWorkflowActions.ProjectTo<DMSWorkflowActionViewModel>()
                                        .Where(t => t.WrkId == parentId).OrderBy(t => t.OrderOfEntry).ToListAsync();
            foreach(var action in actionList)
            {
                if (action.ActionTypeId == (int)WorkflowActionType.SendEmail)
                {
                    action.ActionType = WorkflowActionType.SendEmail.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _quickEmailSetupService.GetQEMainBySystemType("D").Where(e => e.QESetupID == action.ActionValueId).Select(e => e.TemplateName).FirstOrDefaultAsync();                        
                    }
                }
                else if (action.ActionTypeId == (int)WorkflowActionType.CreateAction)
                {
                    action.ActionType = WorkflowActionType.CreateAction.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {                        
                        action.ActionValue = await _actionTypeService.QueryableList.Where(a => a.ActionTypeID == action.ActionValueId).Select(a => a.ActionType).FirstOrDefaultAsync();
                    }
                }
                else if (action.ActionTypeId == (int)WorkflowActionType.CloseAction)
                {
                    action.ActionType = WorkflowActionType.CloseAction.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _actionTypeService.QueryableList.Where(a => a.ActionTypeID == action.ActionValueId).Select(a => a.ActionType).FirstOrDefaultAsync();
                    }
                    else if (action.ActionValueId == 0)
                    {
                        action.ActionValue = "All";
                    }
                }
                action.ActionValue = string.IsNullOrEmpty(action.ActionValue) ? "" : action.ActionValue;
            }
            return Json(actionList.ToDataSourceResult(request));
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionUpdate([DataSourceRequest] DataSourceRequest request, int parentId,
            [Bind(Prefix = "updated")] IList<DMSWorkflowAction> updated,
            [Bind(Prefix = "new")] IList<DMSWorkflowAction> added,
            [Bind(Prefix = "deleted")] IList<DMSWorkflowAction> deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            foreach (var item in updated)
            {                
                if (item.ActionValueId < 0)
                {
                    ModelState.AddModelError("ActionValueId", _localizer["The Action Value is required."]);
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                }
                item.DMSWorkflow = null;
                UpdateEntityStamps(item, item.ActId);                
            }
            foreach (var item in added)
            {
                if (item.ActionValueId < 0)
                {
                    ModelState.AddModelError("ActionValueId", _localizer["The Action Value is required."]);
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                }
                item.DMSWorkflow = null;
                UpdateEntityStamps(item, item.ActId);
            }

            added.Each(a => a.WrkId = parentId);

            await _workflowService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
            return Ok();
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] DMSWorkflowAction deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deleted.ActId > 0)
            {
                UpdateEntityStamps(deleted, deleted.ActId);
                await _workflowService.DeleteWorkflowAction(deleted.WrkId, User.GetUserName(), new List<DMSWorkflowAction>() { deleted });
            }
            return Ok();
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionReorder(int id, int newIndex)
        {
            await _workflowService.ReorderWorkflowAction(id, User.GetUserName(), newIndex);

            return Ok(new { success = _localizer["Workflow Action has been updated successfully."].ToString() });
        }
        #endregion

        public async Task<IActionResult> GetTriggerTypes(string property, string text, FilterType filterType)
        {
            var settings = await _settings.GetSetting();

            var result = new List<LookupDTO>();
            foreach (int i in Enum.GetValues(typeof(WorkflowTriggerType)))
            {                
                var triggerType = (WorkflowTriggerType)i;

                //Ignore eSignature type if setting is not on
                if (!settings.IsESignatureOn && triggerType == WorkflowTriggerType.ReadyForESignature) continue;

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

        public async Task<IActionResult> GetTriggerValueList(string property, string text, FilterType filterType, int triggerType)
        {
            var result = new List<LookupDTO>();
            //ONLY STATUS CHANGE AND RECOMMENDATION NEED VALUE LIST
            if (triggerType == (int)WorkflowTriggerType.StatusChanged)
            {
                result = await _disclosureService.DisclosureStatuses.AsNoTracking()
                        .Select(st => new LookupDTO { Text = st.DisclosureStatus, Value = st.DisclosureStatusId.ToString() })
                        .Distinct()
                        .OrderBy(st => st.Text)
                        .ToListAsync();
            }
            else if (triggerType == (int)WorkflowTriggerType.Recommendation)
            {
                result = await _recommendationService.QueryableList
                        .Select(st => new LookupDTO { Text = st.Recommendation, Value = st.RecommendationId.ToString() })
                        .Distinct()
                        .OrderBy(st => st.Text)
                        .ToListAsync();
            }

            result.Insert(0, new LookupDTO { Text = "", Value = "0" });

            return Json(result);
        }

        private async Task<string> GetTriggerValue(int triggerType, int triggerValueId, string screenType)
        {
            if (triggerType == (int)WorkflowTriggerType.StatusChanged)
            {
                return await _disclosureService.DisclosureStatuses.AsNoTracking().Where(st => st.DisclosureStatusId == triggerValueId).Select(st => st.DisclosureStatus).FirstOrDefaultAsync();
            }
            else if (triggerType == (int)WorkflowTriggerType.Recommendation)
            {
                return await _recommendationService.QueryableList.Where(st => st.RecommendationId == triggerValueId).Select(st => st.Recommendation).FirstOrDefaultAsync();
            }
            
            return String.Empty;

        }

        public async Task<IActionResult> GetActionTypes(int id)
        {
            var result = new List<LookupDTO>();
            var workFlow = await _workflowService.DMSWorkflows.FirstOrDefaultAsync(w => w.WrkId == id);
            if (workFlow != null) {
                //if ((WorkflowTriggerType)workFlow.TriggerTypeId == WorkflowTriggerType.ActionDelegated)
                if ((WorkflowTriggerType)workFlow.TriggerTypeId == WorkflowTriggerType.InventorAwardPaid)
                {
                    DisplayAttribute[] attributes = (DisplayAttribute[])WorkflowActionType.SendEmail
                   .GetType()
                   .GetField(WorkflowActionType.SendEmail.ToString())
                   .GetCustomAttributes(typeof(DisplayAttribute), false);
                    if (attributes.Length > 0)
                    {
                        result.Add(new LookupDTO { Text = attributes[0].Name, Value = "0" });
                    }
                }
                else {
                    foreach (int i in Enum.GetValues(typeof(WorkflowActionType)))
                    {
                        var triggerType = (WorkflowActionType)i;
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
            return Json(result);
        }

        public async Task<IActionResult> GetActionValueList([DataSourceRequest] DataSourceRequest request, int actionTypeId, int triggerValueId, int triggerType = 0)
        {
            var result = new List<LookupDTO>();
            if (actionTypeId == (int)WorkflowActionType.SendEmail)
            {
                try
                {
                    var screenId = 0;
                    if (triggerType == (int)WorkflowTriggerType.InventorAwardPaid)
                        screenId = await _quickEmailSetupService.GetSystemScreensBySystemTypeAsync(SystemTypeCode.DMS)
                                                                .Where(s => s.ScreenCode == "Award-QEmail")
                                                                .Select(s => s.ScreenId)
                                                                .FirstOrDefaultAsync();

                    result = await _quickEmailSetupService.GetQEMainBySystemType("D")
                                    //.Where(d => (triggerValueId != (int)WorkflowTriggerType.ActionDelegated && d.DataSource.DataKey.Contains("DMSId")) || (triggerValueId == (int)WorkflowTriggerType.ActionDelegated && d.DataSource.DataKey.Contains("ActId")))
                                    .Where(d => (screenId == 0 && d.DataSource.DataKey.Contains("DMSId")) ||
                                                (screenId != 0 && d.ScreenId == screenId)
                                          )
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
            else if (actionTypeId == (int)WorkflowActionType.CreateAction)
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
            else if (actionTypeId == (int)WorkflowActionType.CloseAction)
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
                result.Insert(0, new LookupDTO { Text = "All", Value = "0" });
            }

            return Json(result);
        }
    }
}