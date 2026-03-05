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
using R10.Core.Entities.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Core.Entities;
using Microsoft.Extensions.Caching.Distributed;
using R10.Core.Services;
using Newtonsoft.Json;
using DocuSign.eSign.Model;
using ActiveQueryBuilder.Core;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
    public class WorkflowController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatWorkflow> _workflowViewModelService;
        private readonly IPatWorkflowService _workflowService;
        private readonly IStringLocalizer<PatentResource> _localizer;
        private readonly IReportService _reportService;
        private readonly ISystemSettings<PatSetting> _settings;

        protected readonly IQuickEmailSetupService _quickEmailSetupService;
        private readonly IEntityService<PatApplicationStatus> _applicationStatusService;
        private readonly IParentEntityService<PatActionType, PatActionParameter> _actionTypeService;
        private readonly IEntityService<PatDisclosureStatus> _disclosureStatusService;
        private readonly IEntityService<PatIndicator> _indicatorService;
        private readonly IDistributedCache _distributedCache;

        private readonly string _dataContainer = "patWorkflowDetailsView";

        public WorkflowController(
            IAuthorizationService authService,
            IPatWorkflowService workflowService,
            IViewModelService<PatWorkflow> workflowViewModelService,
            IReportService reportService,
            IStringLocalizer<PatentResource> localizer,
            IQuickEmailSetupService quickEmailSetupService,
            ISystemSettings<PatSetting> settings,
            IEntityService<PatApplicationStatus> applicationStatusService,
            IParentEntityService<PatActionType, PatActionParameter> actionTypeService,
            IEntityService<PatDisclosureStatus> disclosureStatusService,
            IDistributedCache distributedCache,
            IEntityService<PatIndicator> indicatorService)
        {
            _authService = authService;
            _workflowService = workflowService;
            _workflowViewModelService = workflowViewModelService;
            _localizer = localizer;
            _reportService = reportService;
            _settings = settings;
            _quickEmailSetupService = quickEmailSetupService;
            _applicationStatusService = applicationStatusService;
            _actionTypeService = actionTypeService;
            _disclosureStatusService = disclosureStatusService;
            _distributedCache = distributedCache;
            _indicatorService = indicatorService;
        }

        protected IQueryable<PatWorkflow> PatWorkflows => _workflowService.PatWorkflows;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patWorkflowSearch",
                Title = _localizer["Workflow Search"].ToString(),
                CanAddRecord = await CanAddRecord()
            };

            //when linking to QE Search
            var cacheKey = User.GetUserName() + ":QES-SystemType";
            await _distributedCache.SetStringAsync(cacheKey, SystemTypeCode.Patent);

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
                PageId = "patWorkflowSearchResults",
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
                var workflows = this.PatWorkflows;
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

        private async Task<DetailPageViewModel<PatWorkflowDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatWorkflowDetailViewModel>
            {
                Detail = await _workflowService.PatWorkflows.ProjectTo<PatWorkflowDetailViewModel>().FirstOrDefaultAsync(wf => wf.WrkId == id)
            };

            if (viewModel.Detail != null)
            {
                viewModel.Detail.ShowScreenField = viewModel.Detail.TriggerTypeId == (int)PatWorkflowTriggerType.RecordDeleted || viewModel.Detail.TriggerTypeId == (int)PatWorkflowTriggerType.NewFileUploaded ||
                                                   viewModel.Detail.TriggerTypeId == (int)PatWorkflowTriggerType.EmailSent;
                viewModel.AddPatentSecurityPolicies();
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
            ViewBag.DownloadName = "Patent Workflow Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel PatWorkflowPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(PatWorkflowPrintModel, ReportType.PatWorkflowPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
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

        [HttpGet()]
        public async Task<IActionResult> Copy(int id)
        {
            var viewModel = await _workflowService.PatWorkflows.Where(w => w.WrkId == id)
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

        private async Task<DetailPageViewModel<PatWorkflowDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatWorkflowDetailViewModel>
            {
                Detail = new PatWorkflowDetailViewModel()
            };

            viewModel.AddPatentSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            viewModel.Detail.Trigger = "Status Changed";
            viewModel.Detail.TriggerTypeId = 0;
            return viewModel;
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            
            var workflow = _workflowService.PatWorkflows.FirstOrDefault(c => c.WrkId == id && c.tStamp == Convert.FromBase64String(tStamp));
            if (workflow != null)
            {
                await _workflowService.DeleteWorkflow(workflow);
                return Ok();
            }
            else
                return BadRequest(_localizer["Unable to perform operation because the record is no longer on file or has been modified by another user."]);

        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatWorkflow workflowVM)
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

            if ((PatWorkflowTriggerType)workflowVM.TriggerTypeId==PatWorkflowTriggerType.NewFileUploaded && (workflowVM.ScreenId ?? 0) ==0) {
                return BadRequest(_localizer["Screen name is required."].Value);
            }

            if (workflowVM.WrkId > 0)
            {
                var workflow = await _workflowService.PatWorkflows.Where(wf => wf.WrkId == workflowVM.WrkId).FirstOrDefaultAsync();
                if (workflow != null)
                {
                    if (!ModelState.IsValid)
                    {
                        return new JsonBadRequest(new { errors = ModelState.Errors() });
                    }
                    else {
                        workflowVM.CPIWorkflow = workflow.CPIWorkflow;
                        workflow = workflowVM;
                    }
                    UpdateEntityStamps(workflow, workflow.WrkId);
                    await _workflowService.UpdateWorkflow(workflow);
                }
                return Json(workflow.WrkId);
            }
            else if (ModelState.IsValid) {
                UpdateEntityStamps(workflowVM, workflowVM.WrkId);

                if (!string.IsNullOrEmpty(workflowVM.CopyOptions))
                {
                    var copyOptions = JsonConvert.DeserializeObject<WorkflowCopyViewModel>(workflowVM.CopyOptions);
                    if (copyOptions.CopyActions)
                    {
                        var actions = await _workflowService.PatWorkflowActions.AsNoTracking().Where(p => p.WrkId == copyOptions.WrkId).ToListAsync();
                        actions.Each(p => {
                            p.WrkId = 0;
                            p.ActId = 0;
                            p.CreatedBy = workflowVM.CreatedBy;
                            p.UpdatedBy = workflowVM.UpdatedBy;
                            p.DateCreated = workflowVM.DateCreated;
                            p.LastUpdate = workflowVM.LastUpdate;
                        });
                        workflowVM.WorkflowActions = new List<PatWorkflowAction>();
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

        private async Task<PatWorkflowDetailViewModel> GetById(int id)
        {
            var detail = await _workflowService.PatWorkflows.ProjectTo<PatWorkflowDetailViewModel>().FirstOrDefaultAsync(c => c.WrkId == id);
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
            return (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;
        }

        private IQueryable<PatWorkflow> AddRelatedDataCriteria(IQueryable<PatWorkflow> workflows, List<QueryFilterViewModel> mainSearchFilters)
        {
            var triggerValueId = mainSearchFilters.FirstOrDefault(f => f.Property == "TriggerValueId");
            if (triggerValueId != null && triggerValueId.Value == "0")
            {
                mainSearchFilters.Remove(triggerValueId);
            }

            return workflows;
        }

        private CPiDataSourceResult CreateViewModelForGrid(DataSourceRequest request, IQueryable<PatWorkflow> workflows)
        {
            var temp = workflows.ProjectTo<PatWorkflowSearchViewModel>().ToList();

            foreach (var item in temp)
            {
                var triggerTypeId = item.TriggerTypeId;
                var triggerType = (PatWorkflowTriggerType)triggerTypeId;
                DisplayAttribute[] attributes = (DisplayAttribute[])triggerType
                   .GetType()
                   .GetField(triggerType.ToString())
                   .GetCustomAttributes(typeof(DisplayAttribute), false);
                item.Trigger = attributes[0].Name;

                if (string.IsNullOrEmpty(item.TriggerValueName))
                {
                    item.TriggerValue = GetTriggerValue(item.TriggerTypeId, item.TriggerValueId, item.ScreenName).GetAwaiter().GetResult();
                }
                else {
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
            return await GetPicklistData(_workflowService.PatWorkflows, request, property, text, filterType, requiredRelation);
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

        public async Task<IActionResult> GetRespOfficeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_workflowService.CPiRespOffices, request, property, text, filterType, new string[] { "RespOffice", "Name" }, requiredRelation);
        }

        #region Workflow Action

        public async Task<IActionResult> ActionRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            //var result = (await _workflowService.GetWorkflowActions(parentId)).ToDataSourceResult(request);
            var actionList = await _workflowService.PatWorkflowActions.ProjectTo<PatWorkflowActionViewModel>()
                                        .Where(t => t.WrkId == parentId).OrderBy(t => t.OrderOfEntry).ToListAsync();
            foreach (var action in actionList)
            {
                if (action.ActionTypeId == (int)PatWorkflowActionType.SendEmail)
                {
                    action.ActionType = PatWorkflowActionType.SendEmail.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _quickEmailSetupService.GetQEMainBySystemType(SystemTypeCode.Patent).Where(e => e.QESetupID == action.ActionValueId).Select(e => e.TemplateName).FirstOrDefaultAsync();
                    }
                }
                else if (action.ActionTypeId == (int)PatWorkflowActionType.eSignature)
                {
                    action.ActionType = PatWorkflowActionType.eSignature.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _quickEmailSetupService.GetQEMainBySystemType(SystemTypeCode.Patent).Where(e => e.QESetupID == action.ActionValueId).Select(e => e.TemplateName).FirstOrDefaultAsync();
                    }
                }
                else if (action.ActionTypeId == (int)PatWorkflowActionType.CreateAction)
                {
                    action.ActionType = PatWorkflowActionType.CreateAction.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _actionTypeService.QueryableList.Where(a => a.ActionTypeID == action.ActionValueId).Select(a => a.ActionType).FirstOrDefaultAsync();
                    }
                }
                else if (action.ActionTypeId == (int)PatWorkflowActionType.CloseAction)
                {
                    action.ActionType = PatWorkflowActionType.CloseAction.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _actionTypeService.QueryableList.Where(a => a.ActionTypeID == action.ActionValueId).Select(a => a.ActionType).FirstOrDefaultAsync();
                    }
                    //else if (action.ActionValueId == 0)
                    //{
                    //    action.ActionValue = "All";
                    //}
                }
                action.ActionValue = string.IsNullOrEmpty(action.ActionValue) ? "" : action.ActionValue;
            }
            return Json(actionList.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionUpdate([DataSourceRequest] DataSourceRequest request, int parentId, byte[]? tStamp,
            [Bind(Prefix = "updated")] IList<PatWorkflowAction> updated,
            [Bind(Prefix = "new")] IList<PatWorkflowAction> added,
            [Bind(Prefix = "deleted")] IList<PatWorkflowAction> deleted)
        {
            ModelState.Clear();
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

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] PatWorkflowAction deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deleted.ActId > 0)
            {
                UpdateEntityStamps(deleted, deleted.ActId);
                await _workflowService.DeleteWorkflowAction(deleted.WrkId, User.GetUserName(), deleted.ParentTStamp, new List<PatWorkflowAction>() { deleted });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionReorder(int id, int newIndex)
        {
            await _workflowService.ReorderWorkflowAction(id, User.GetUserName(), newIndex);

            return Ok(new { success = _localizer["Workflow Action has been updated successfully."].ToString() });
        }

        public async Task<IActionResult> ActionParametersRead([DataSourceRequest] DataSourceRequest request, int wrkId)
        {
            var result = (await _workflowService.PatWorkflowActionParameters.Where(p => p.WrkId == wrkId).ToListAsync()).ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionParametersUpdate(int wrkId, 
            [Bind(Prefix = "updated")] IEnumerable<PatWorkflowActionParameter> updated,
            [Bind(Prefix = "new")] IEnumerable<PatWorkflowActionParameter> added,
            [Bind(Prefix = "deleted")] IEnumerable<PatWorkflowActionParameter> deleted)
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

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionParametersDelete([Bind(Prefix = "deleted")] PatWorkflowActionParameter deleted)
        {
            if (deleted.ActParamId > 0)
            {
                await _workflowService.UpdateActionParameter(deleted.WrkId, User.GetUserName(), null, new List<PatWorkflowActionParameter>(), new List<PatWorkflowActionParameter>(), new List<PatWorkflowActionParameter> { deleted });
                return Ok(new { success = _localizer["Action Parameter has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        #endregion

        public async Task<IActionResult> GetTriggerTypes(string property, string text, FilterType filterType)
        {
            var settings = await _settings.GetSetting();

            var result = new List<LookupDTO>();
            foreach (int i in Enum.GetValues(typeof(PatWorkflowTriggerType)))
            {
                if (!settings.IsDelegationOn && (
                    i == (int)PatWorkflowTriggerType.ActionDelegated
                    || i == (int)PatWorkflowTriggerType.ActionDelegatedDuedateChanged
                    || i == (int)PatWorkflowTriggerType.ActionDelegatedReAssigned
                    || i == (int)PatWorkflowTriggerType.ActionDelegatedCompleted
                    || i == (int)PatWorkflowTriggerType.ActionDelegatedDeleted
                    ))
                    continue;
                if (!settings.IsDeDocketOn && i == (int)PatWorkflowTriggerType.DedocketInstruction)
                    continue;
                if (!settings.IsInventorAwardOn && i == (int)PatWorkflowTriggerType.InventorAwardPaid)
                    continue;

                if (!settings.IsInventorRemunerationOn && i == (int)PatWorkflowTriggerType.InventorRemuneration)
                    continue;

                if (!settings.IsDocumentVerificationOn && (i == (int)PatWorkflowTriggerType.DocumentResponsibleAssigned || i == (int)PatWorkflowTriggerType.DocumentResponsibleReAssigned))
                    continue;

                var triggerType = (PatWorkflowTriggerType)i;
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
            
            if (triggerType == (int)PatWorkflowTriggerType.StatusChanged)
            {
                result = await _applicationStatusService.QueryableList
                        .Select(st => new LookupDescDTO { Text = st.ApplicationStatus, Value = st.StatusId.ToString() })
                        .Distinct()
                        .OrderBy(st => st.Text)
                        .ToListAsync();
            }
            else if (triggerType == (int)PatWorkflowTriggerType.NewAction || triggerType == (int)PatWorkflowTriggerType.ActionClosed)
            {
                result = await _workflowService.GetActionTypes();
            }
            else if (triggerType == (int)PatWorkflowTriggerType.DedocketInstruction)
            {
                result = await _workflowService.GetDedocketInstructions();
            }
            else if (triggerType == (int)PatWorkflowTriggerType.NewCostRecord)
            {
                result = await _workflowService.GetCostTypes();
            }
            else if (triggerType == (int)PatWorkflowTriggerType.EmailSent && !string.IsNullOrEmpty(screenType))
            {
                result = await _workflowService.GetQETemplates(screenType);
            }
            else if (triggerType == (int)PatWorkflowTriggerType.DisclosureStatusChanged)
            {
                result = await _disclosureStatusService.QueryableList
                        .Select(st => new LookupDescDTO { Text = st.DisclosureStatus, Value = st.DisclosureStatusID.ToString() })
                        .Distinct()
                        .OrderBy(st => st.Text)
                        .ToListAsync();
            }
            else if (triggerType == (int)PatWorkflowTriggerType.Indicator)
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
            if (triggerType == (int)PatWorkflowTriggerType.StatusChanged)
            {
                return await _applicationStatusService.QueryableList.Where(st => st.StatusId == triggerValueId).Select(st => st.ApplicationStatus).FirstOrDefaultAsync();
                
            }
            else if (triggerType == (int)PatWorkflowTriggerType.NewAction || triggerType == (int)PatWorkflowTriggerType.ActionClosed)
            {
                return (await _workflowService.GetActionTypes()).Where(at => at.Value == triggerValueId.ToString()).Select(at => at.Text).FirstOrDefault();
            }
            else if (triggerType == (int)PatWorkflowTriggerType.DedocketInstruction)
            {
                return (await _workflowService.GetDedocketInstructions()).Where(at => at.Value == triggerValueId.ToString()).Select(at => at.Text).FirstOrDefault();
            }
            else if (triggerType == (int)PatWorkflowTriggerType.NewCostRecord)
            {
                return (await _workflowService.GetCostTypes()).Where(at => at.Value == triggerValueId.ToString()).Select(at => at.Text).FirstOrDefault();
            }
            else if (triggerType == (int)PatWorkflowTriggerType.EmailSent && !string.IsNullOrEmpty(screenType))
            {
                return (await _workflowService.GetQETemplates(screenType)).Where(at => at.Value == triggerValueId.ToString()).Select(at => at.Text).FirstOrDefault();
            }
            else if (triggerType == (int)PatWorkflowTriggerType.DisclosureStatusChanged)
            {
                return await _disclosureStatusService.QueryableList.Where(st => st.DisclosureStatusID == triggerValueId).Select(st => st.DisclosureStatus).FirstOrDefaultAsync();
            }
            else if (triggerType == (int)PatWorkflowTriggerType.Indicator)
            {
                return await _indicatorService.QueryableList.Where(i => i.IndicatorId == triggerValueId).Select(i => i.Indicator).FirstOrDefaultAsync();
            }
            return String.Empty;

        }


        public async Task<IActionResult> GetActionTypes(int id)
        {
            var result = new List<LookupDTO>();

            var workFlow = await _workflowService.PatWorkflows.Include(wf=> wf.SystemScreen).FirstOrDefaultAsync(w=> w.WrkId==id);
            if (workFlow != null)
            {
                var workflowTriggerTypeId = (PatWorkflowTriggerType)workFlow.TriggerTypeId;

                if (workflowTriggerTypeId == PatWorkflowTriggerType.USRelatedCase ||
                    workflowTriggerTypeId == PatWorkflowTriggerType.EmailSent) {
                    DisplayAttribute[] attributes = (DisplayAttribute[])PatWorkflowActionType.CreateAction
                   .GetType()
                   .GetField(PatWorkflowActionType.CreateAction.ToString())
                   .GetCustomAttributes(typeof(DisplayAttribute), false);
                    if (attributes.Length > 0)
                    {
                        result.Add(new LookupDTO { Text = attributes[0].Name, Value = "1" });
                    }
                }
                else if (workflowTriggerTypeId == PatWorkflowTriggerType.ActionDelegated ||
                         workflowTriggerTypeId == PatWorkflowTriggerType.ActionDelegatedCompleted ||
                         workflowTriggerTypeId == PatWorkflowTriggerType.ActionDelegatedReAssigned ||
                         workflowTriggerTypeId == PatWorkflowTriggerType.ActionDelegatedDuedateChanged ||
                         workflowTriggerTypeId == PatWorkflowTriggerType.ActionDelegatedDeleted ||
                         workflowTriggerTypeId == PatWorkflowTriggerType.InventorRemuneration ||
                         workflowTriggerTypeId == PatWorkflowTriggerType.DisclosureStatusChanged ||
                         workflowTriggerTypeId == PatWorkflowTriggerType.InventorAwardPaid
                        ) {
                    DisplayAttribute[] attributes = (DisplayAttribute[])PatWorkflowActionType.SendEmail
                   .GetType()
                   .GetField(PatWorkflowActionType.SendEmail.ToString())
                   .GetCustomAttributes(typeof(DisplayAttribute), false);
                    if (attributes.Length > 0)
                    {
                        result.Add(new LookupDTO { Text = attributes[0].Name, Value = "0" });
                    }
                }
                else
                {
                    var actionTypes = Enum.GetValues(typeof(PatWorkflowActionType));
                    var emailOnly = false;
                    if (workflowTriggerTypeId == PatWorkflowTriggerType.RecordDeleted && workFlow.SystemScreen.ScreenCode.ToLower() == "ca-workflow") {
                        emailOnly = true;
                    }

                    foreach (int i in actionTypes)
                    {
                        var triggerType = (PatWorkflowActionType)i;

                        if (emailOnly && triggerType != PatWorkflowActionType.SendEmail) {
                            break;
                        }

                        var ignore = false;
                        if (workflowTriggerTypeId == PatWorkflowTriggerType.NewFileUploaded && workFlow.SystemScreen.ScreenCode.ToLower() != "ca-workflow"
                            && triggerType == PatWorkflowActionType.eSignature)
                        {
                            ignore = true;
                        }

                        if (!ignore) {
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

                if (workflowTriggerTypeId != PatWorkflowTriggerType.NewFileUploaded)
                {
                    var eSignature = result.FirstOrDefault(t => t.Value == ((int)PatWorkflowActionType.eSignature).ToString());
                    if (eSignature != null) {
                        result.Remove(eSignature);
                    }
                }
            }
            
            return Json(result);
        }

        public async Task<IActionResult> GetActionValueList([DataSourceRequest] DataSourceRequest request, int triggerType, int screenType, int actionTypeId)
        {
            var result = new List<LookupDTO>();
            if (actionTypeId == (int)PatWorkflowActionType.SendEmail || actionTypeId == (int)PatWorkflowActionType.eSignature)
            {
                try
                {
                    var screenId = await GetEmailScreen(triggerType,screenType, actionTypeId);
                    result = await _quickEmailSetupService.GetQEMainBySystemType(SystemTypeCode.Patent)
                                    .Where(e=> e.ScreenId==screenId)   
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
            else if (actionTypeId == (int)PatWorkflowActionType.CreateAction)
            {
                result = await _actionTypeService.QueryableList.Where(a=> a.CDueId==0 || a.CDueId == null)
                                    .Select(e => new LookupDTO
                                    {
                                        Text = e.ActionType,
                                        Value = e.ActionTypeID.ToString()
                                    })
                                    .Distinct()
                                    .OrderBy(e => e.Text)
                                    .ToListAsync();
            }
            else if (actionTypeId == (int)PatWorkflowActionType.CloseAction)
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
               // result.Insert(0, new LookupDTO { Text = "All", Value = "0" });
            }
            return Json(result);
        }

        public async Task<IActionResult> GetScreenList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var systemScreens = _workflowService.GetSystemScreens(SystemTypeCode.Patent);
            return await GetPicklistData(systemScreens, request, property, text, filterType, new string[] { "ScreenId", "ScreenName" }, requiredRelation);
        }

        private async Task<int> GetEmailScreen(int triggerType, int screenType, int actionTypeId)
        {
            var screenCode = "";
            if (triggerType == (int)PatWorkflowTriggerType.StatusChanged || triggerType == (int)PatWorkflowTriggerType.InventorRemuneration)
            {
                screenCode = "CA-QEmail";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.DisclosureStatusChanged)
            {
                screenCode = "Inv-QEmail";
            }

            else if (triggerType == (int)PatWorkflowTriggerType.AttorneyModified)
            {
                screenCode = "Atty-Modified";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.RecordDeleted)
            {
                var wfScreen = await _workflowService.GetSystemScreens(SystemTypeCode.Patent).FirstOrDefaultAsync(s => s.ScreenId == screenType);
                var prefix = wfScreen.ScreenCode.Split('-');
                screenCode = $"{prefix[0]}-Deleted-QEmail";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.NewCostRecord)
            {
                screenCode = "Cost-QEmail";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.NewFileUploaded)
            {
                var wfScreen = await _workflowService.GetSystemScreens(SystemTypeCode.Patent).FirstOrDefaultAsync(s => s.ScreenId == screenType);
                var prefix = wfScreen.ScreenCode.Split('-');
                if (actionTypeId != (int)PatWorkflowActionType.eSignature)
                {
                    screenCode = $"{prefix[0]}-Images-QEmail";
                }
                else {
                    screenCode = $"{prefix[0]}-eSignature-QE";
                }
            }
            else if (triggerType == (int)PatWorkflowTriggerType.NewAction || triggerType == (int)PatWorkflowTriggerType.ActionClosed)
            {
                screenCode = "Act-QEmail";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.DedocketInstruction)
            {
                screenCode = "Act-DeDocket-QEmail";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.ActionDelegated)
            {
                screenCode = "Act-Delegation";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.ActionDelegatedCompleted)
            {
                screenCode = "Act-Delegation-Com";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.ActionDelegatedReAssigned)
            {
                screenCode = "Act-Delegation-Reas";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.ActionDelegatedDuedateChanged)
            {
                screenCode = "Act-Delegation-Chg";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.ActionDelegatedDeleted)
            {
                screenCode = "Act-Delegation-Del";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.InventorAwardPaid)
            {
                screenCode = "Award-QEmail";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.DocumentResponsibleAssigned)
            {
                screenCode = "Doc-Responsible-Asg";
            }
            else if (triggerType == (int)PatWorkflowTriggerType.DocumentResponsibleReAssigned)
            {
                screenCode = "Doc-Responsible-Reas";
            }

            var screenId = await _quickEmailSetupService.GetSystemScreensBySystemTypeAsync(SystemTypeCode.Patent).Where(s => s.ScreenCode == screenCode).FirstOrDefaultAsync();
            return screenId.ScreenId;
        }

        private async Task ExtractCopyParams(DetailPageViewModel<PatWorkflowDetailViewModel> page)
        {
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<WorkflowCopyViewModel>(copyOptionsString);
            if (copyOptions != null)
            {
                var source = await _workflowService.PatWorkflows.Where(w => w.WrkId==copyOptions.WrkId).ProjectTo<PatWorkflowDetailViewModel>().FirstOrDefaultAsync();
                page.Detail = source;

                page.Detail.WrkId = 0;
                page.Detail.Workflow = copyOptions.Workflow;
            }
        }

    }
}