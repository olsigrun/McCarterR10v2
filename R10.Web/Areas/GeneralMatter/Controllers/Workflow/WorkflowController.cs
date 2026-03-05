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
using R10.Core.Entities.GeneralMatter;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Core.Entities.Trademark;
using R10.Core.Entities.Patent;
using Microsoft.Extensions.Caching.Distributed;
using Newtonsoft.Json;
using R10.Web.Areas.Patent.ViewModels;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
    public class WorkflowController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<GMWorkflow> _workflowViewModelService;
        private readonly IGMWorkflowService _workflowService;
        private readonly IStringLocalizer<MatterResource> _localizer;
        private readonly IReportService _reportService;
        private readonly ISystemSettings<GMSetting> _settings;

        protected readonly IQuickEmailSetupService _quickEmailSetupService;
        private readonly IEntityService<GMMatterStatus> _matterStatusService;
        private readonly IParentEntityService<GMActionType, GMActionParameter> _actionTypeService;
        private readonly IDistributedCache _distributedCache;
        private readonly IEntityService<GMIndicator> _indicatorService;

        private readonly string _dataContainer = "gmWorkflowDetailsView";

        public WorkflowController(
            IAuthorizationService authService,
            IGMWorkflowService workflowService,
            IViewModelService<GMWorkflow> workflowViewModelService,
            IReportService reportService,
            IStringLocalizer<MatterResource> localizer,
            IQuickEmailSetupService quickEmailSetupService,
            IEntityService<GMMatterStatus> matterStatusService,
            ISystemSettings<GMSetting> settings,
            IParentEntityService<GMActionType, GMActionParameter> actionTypeService,
            IDistributedCache distributedCache,
            IEntityService<GMIndicator> indicatorService)
        {
            _authService = authService;
            _workflowService = workflowService;
            _workflowViewModelService = workflowViewModelService;
            _localizer = localizer;
            _reportService = reportService;
            _settings = settings;
            _quickEmailSetupService = quickEmailSetupService;
            _matterStatusService = matterStatusService;
            _actionTypeService = actionTypeService;
            _distributedCache = distributedCache;
            _indicatorService = indicatorService;
        }

        protected IQueryable<GMWorkflow> GMWorkflows => _workflowService.GMWorkflows;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "gmWorkflowSearch",
                Title = _localizer["Workflow Search"].ToString(),
                CanAddRecord = await CanAddRecord()
            };

            //when linking to QE Search
            var cacheKey = User.GetUserName() + ":QES-SystemType";
            await _distributedCache.SetStringAsync(cacheKey, SystemTypeCode.GeneralMatter);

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
                PageId = "gmWorkflowSearchResults",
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
                var workflows = this.GMWorkflows;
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

        private async Task<DetailPageViewModel<GMWorkflowDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<GMWorkflowDetailViewModel>
            {
                Detail = await _workflowService.GMWorkflows.ProjectTo<GMWorkflowDetailViewModel>().FirstOrDefaultAsync(wf => wf.WrkId == id)
            };

            if (viewModel.Detail != null)
            {
                viewModel.Detail.ShowScreenField = viewModel.Detail.TriggerTypeId == (int)GMWorkflowTriggerType.RecordDeleted || viewModel.Detail.TriggerTypeId == (int)GMWorkflowTriggerType.NewFileUploaded ||
                                                   viewModel.Detail.TriggerTypeId == (int)GMWorkflowTriggerType.EmailSent;
                viewModel.AddGeneralMatterSecurityPolicies();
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
            ViewBag.DownloadName = "GeneralMatter Workflow Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel GMWorkflowPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(GMWorkflowPrintModel, ReportType.GMWorkflowPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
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

        private async Task<DetailPageViewModel<GMWorkflowDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<GMWorkflowDetailViewModel>
            {
                Detail = new GMWorkflowDetailViewModel()
            };

            viewModel.AddGeneralMatterSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            viewModel.Detail.Trigger = "Status Changed";
            viewModel.Detail.TriggerTypeId = 0;
            return viewModel;
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var workflow = _workflowService.GMWorkflows.FirstOrDefault(c => c.WrkId == id && c.tStamp == Convert.FromBase64String(tStamp));
            if (workflow != null)
            {
                await _workflowService.DeleteWorkflow(workflow);
                return Ok();
            }
            else
                return BadRequest(_localizer["Unable to perform operation because the record is no longer on file or has been modified by another user."]);

        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] GMWorkflow workflowVM)
        {
            var clientFilter = "";
            var attyFilter = "";
            var caseTypeFilter = "";
            var respOfficeFilter = "";

            if (workflowVM.ClientFilterList != null && workflowVM.ClientFilterList.Length > 0)
                clientFilter = "|" + String.Join('|', workflowVM.ClientFilterList) + "|";

            if (workflowVM.AttorneyFilterList != null && workflowVM.AttorneyFilterList.Length > 0)
                attyFilter = "|" + String.Join('|', workflowVM.AttorneyFilterList) + "|";

            if (workflowVM.MatterTypeFilterList != null && workflowVM.MatterTypeFilterList.Length > 0)
                caseTypeFilter = "|" + String.Join('|', workflowVM.MatterTypeFilterList) + "|";

            if (workflowVM.RespOfficeFilterList != null && workflowVM.RespOfficeFilterList.Length > 0)
                respOfficeFilter = "|" + String.Join('|', workflowVM.RespOfficeFilterList) + "|";

            workflowVM.ClientFilter = clientFilter;
            workflowVM.AttorneyFilter = attyFilter;
            workflowVM.MatterTypeFilter = caseTypeFilter;
            workflowVM.RespOfficeFilter = respOfficeFilter;

            if ((GMWorkflowTriggerType)workflowVM.TriggerTypeId == GMWorkflowTriggerType.NewFileUploaded && (workflowVM.ScreenId ?? 0) == 0)
            {
                return BadRequest(_localizer["Screen name is required."].Value);
            }

            if (workflowVM.WrkId > 0)
            {
                var workflow = await _workflowService.GMWorkflows.Where(wf => wf.WrkId == workflowVM.WrkId).FirstOrDefaultAsync();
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
                        var actions = await _workflowService.GMWorkflowActions.AsNoTracking().Where(p => p.WrkId == copyOptions.WrkId).ToListAsync();
                        actions.Each(p => {
                            p.WrkId = 0;
                            p.ActId = 0;
                            p.CreatedBy = workflowVM.CreatedBy;
                            p.UpdatedBy = workflowVM.UpdatedBy;
                            p.DateCreated = workflowVM.DateCreated;
                            p.LastUpdate = workflowVM.LastUpdate;
                        });
                        workflowVM.WorkflowActions = new List<GMWorkflowAction>();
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

        private async Task<GMWorkflowDetailViewModel> GetById(int id)
        {
            var detail = await _workflowService.GMWorkflows.ProjectTo<GMWorkflowDetailViewModel>().FirstOrDefaultAsync(c => c.WrkId == id);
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
            return (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.FullModify)).Succeeded;
        }

        private IQueryable<GMWorkflow> AddRelatedDataCriteria(IQueryable<GMWorkflow> workflows, List<QueryFilterViewModel> mainSearchFilters)
        {
            var triggerValueId = mainSearchFilters.FirstOrDefault(f => f.Property == "TriggerValueId");
            if (triggerValueId != null && triggerValueId.Value == "0")
            {
                mainSearchFilters.Remove(triggerValueId);
            }

            return workflows;
        }

        private CPiDataSourceResult CreateViewModelForGrid(DataSourceRequest request, IQueryable<GMWorkflow> workflows)
        {
            var temp = workflows.ProjectTo<GMWorkflowSearchViewModel>().ToList();

            foreach (var item in temp)
            {
                var triggerTypeId = item.TriggerTypeId;
                var triggerType = (GMWorkflowTriggerType)triggerTypeId;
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
            return await GetPicklistData(_workflowService.GMWorkflows, request, property, text, filterType, requiredRelation);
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
            var actionList = await _workflowService.GMWorkflowActions.ProjectTo<GMWorkflowActionViewModel>()
                                        .Where(t => t.WrkId == parentId).OrderBy(t => t.OrderOfEntry).ToListAsync();
            foreach (var action in actionList)
            {
                if (action.ActionTypeId == (int)GMWorkflowActionType.SendEmail)
                {
                    action.ActionType = GMWorkflowActionType.SendEmail.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _quickEmailSetupService.GetQEMainBySystemType(SystemTypeCode.GeneralMatter).Where(e => e.QESetupID == action.ActionValueId).Select(e => e.TemplateName).FirstOrDefaultAsync();
                    }
                }
                else if (action.ActionTypeId == (int)GMWorkflowActionType.eSignature)
                {
                    action.ActionType = GMWorkflowActionType.eSignature.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _quickEmailSetupService.GetQEMainBySystemType(SystemTypeCode.GeneralMatter).Where(e => e.QESetupID == action.ActionValueId).Select(e => e.TemplateName).FirstOrDefaultAsync();
                    }
                }
                else if (action.ActionTypeId == (int)GMWorkflowActionType.CreateAction)
                {
                    action.ActionType = GMWorkflowActionType.CreateAction.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _actionTypeService.QueryableList.Where(a => a.ActionTypeID == action.ActionValueId).Select(a => a.ActionType).FirstOrDefaultAsync();
                    }
                }
                else if (action.ActionTypeId == (int)GMWorkflowActionType.CloseAction)
                {
                    action.ActionType = GMWorkflowActionType.CloseAction.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _actionTypeService.QueryableList.Where(a => a.ActionTypeID == action.ActionValueId).Select(a => a.ActionType).FirstOrDefaultAsync();
                    }
                }
                action.ActionValue = string.IsNullOrEmpty(action.ActionValue) ? "" : action.ActionValue;
            }
            return Json(actionList.ToDataSourceResult(request));
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionUpdate([DataSourceRequest] DataSourceRequest request, int parentId, byte[]? tStamp,
            [Bind(Prefix = "updated")] IList<GMWorkflowAction> updated,
            [Bind(Prefix = "new")] IList<GMWorkflowAction> added,
            [Bind(Prefix = "deleted")] IList<GMWorkflowAction> deleted)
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

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] GMWorkflowAction deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deleted.ActId > 0)
            {
                UpdateEntityStamps(deleted, deleted.ActId);
                await _workflowService.DeleteWorkflowAction(deleted.WrkId, User.GetUserName(), deleted.ParentTStamp, new List<GMWorkflowAction>() { deleted });
            }
            return Ok();
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionReorder(int id, int newIndex)
        {
            await _workflowService.ReorderWorkflowAction(id, User.GetUserName(), newIndex);

            return Ok(new { success = _localizer["Workflow Action has been updated successfully."].ToString() });
        }

        public async Task<IActionResult> ActionParametersRead([DataSourceRequest] DataSourceRequest request, int wrkId)
        {
            var result = (await _workflowService.GMWorkflowActionParameters.Where(p => p.WrkId == wrkId).ToListAsync()).ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionParametersUpdate(int wrkId,
            [Bind(Prefix = "updated")] IEnumerable<GMWorkflowActionParameter> updated,
            [Bind(Prefix = "new")] IEnumerable<GMWorkflowActionParameter> added,
            [Bind(Prefix = "deleted")] IEnumerable<GMWorkflowActionParameter> deleted)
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

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionParametersDelete([Bind(Prefix = "deleted")] GMWorkflowActionParameter deleted)
        {
            if (deleted.ActParamId > 0)
            {
                await _workflowService.UpdateActionParameter(deleted.WrkId, User.GetUserName(), null, new List<GMWorkflowActionParameter>(), new List<GMWorkflowActionParameter>(), new List<GMWorkflowActionParameter> { deleted });
                return Ok(new { success = _localizer["Action Parameter has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        #endregion

        public async Task<IActionResult> GetTriggerTypes(string property, string text, FilterType filterType)
        {
            var settings = await _settings.GetSetting();

            var result = new List<LookupDTO>();
            foreach (int i in Enum.GetValues(typeof(GMWorkflowTriggerType)))
            {
                if (!settings.IsDelegationOn && (
                    i == (int)GMWorkflowTriggerType.ActionDelegated
                    || i == (int)GMWorkflowTriggerType.ActionDelegatedDuedateChanged
                    || i == (int)GMWorkflowTriggerType.ActionDelegatedReAssigned
                    || i == (int)GMWorkflowTriggerType.ActionDelegatedCompleted
                    || i == (int)GMWorkflowTriggerType.ActionDelegatedDeleted
                    ))
                    continue;
                if (!settings.IsDeDocketOn && i == (int)GMWorkflowTriggerType.DedocketInstruction)
                    continue;

                if (!settings.IsDocumentVerificationOn && (i == (int)GMWorkflowTriggerType.DocumentResponsibleAssigned || i == (int)GMWorkflowTriggerType.DocumentResponsibleReAssigned))
                    continue;

                var triggerType = (GMWorkflowTriggerType)i;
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
            var result = new List<LookupDTO>();

            if (triggerType == (int)GMWorkflowTriggerType.StatusChanged)
            {
                result = await _matterStatusService.QueryableList
                        .Select(st => new LookupDTO { Text = st.MatterStatus, Value = st.MatterStatusID.ToString() })
                        .Distinct()
                        .OrderBy(st => st.Text)
                        .ToListAsync();
            }
            else if (triggerType == (int)GMWorkflowTriggerType.NewAction || triggerType == (int)GMWorkflowTriggerType.ActionClosed)
            {
                result = await _workflowService.GetActionTypes();
            }
            else if (triggerType == (int)GMWorkflowTriggerType.DedocketInstruction)
            {
                result = await _workflowService.GetDedocketInstructions();
            }
            else if (triggerType == (int)GMWorkflowTriggerType.NewCostRecord)
            {
                result = await _workflowService.GetCostTypes();
            }
            else if (triggerType == (int)GMWorkflowTriggerType.EmailSent && !string.IsNullOrEmpty(screenType))
            {
                result = await _workflowService.GetQETemplates(screenType);
            }
            else if (triggerType == (int)GMWorkflowTriggerType.Indicator)
            {
                result = await _indicatorService.QueryableList
                        .Select(i => new LookupDTO { Text = i.Indicator, Value = i.IndicatorId.ToString() })
                        .Distinct()
                        .OrderBy(st => st.Text)
                        .ToListAsync();
            }
            result.Insert(0, new LookupDTO { Text = "", Value = "0" });

            return Json(result);
        }

        private async Task<string> GetTriggerValue(int triggerType, int triggerValueId, string screenType)
        {
            if (triggerType == (int)GMWorkflowTriggerType.StatusChanged)
            {
                return await _matterStatusService.QueryableList.Where(st => st.MatterStatusID == triggerValueId).Select(st => st.MatterStatus).FirstOrDefaultAsync();
            }
            else if (triggerType == (int)GMWorkflowTriggerType.NewAction || triggerType == (int)GMWorkflowTriggerType.ActionClosed)
            {
                return (await _workflowService.GetActionTypes()).Where(at => at.Value == triggerValueId.ToString()).Select(at => at.Text).FirstOrDefault();
            }
            else if (triggerType == (int)GMWorkflowTriggerType.DedocketInstruction)
            {
                return (await _workflowService.GetDedocketInstructions()).Where(at => at.Value == triggerValueId.ToString()).Select(at => at.Text).FirstOrDefault();
            }
            else if (triggerType == (int)GMWorkflowTriggerType.NewCostRecord)
            {
                return (await _workflowService.GetCostTypes()).Where(at => at.Value == triggerValueId.ToString()).Select(at => at.Text).FirstOrDefault();
            }
            else if (triggerType == (int)GMWorkflowTriggerType.EmailSent && !string.IsNullOrEmpty(screenType))
            {
                return (await _workflowService.GetQETemplates(screenType)).Where(at => at.Value == triggerValueId.ToString()).Select(at => at.Text).FirstOrDefault();
            }
            else if (triggerType == (int)GMWorkflowTriggerType.Indicator)
            {
                return await _indicatorService.QueryableList.Where(i => i.IndicatorId == triggerValueId).Select(i => i.Indicator).FirstOrDefaultAsync();
            }
            return String.Empty;

        }

        public async Task<IActionResult> GetActionTypes(int id)
        {
            var result = new List<LookupDTO>();
            var workFlow = await _workflowService.GMWorkflows.Include(wf => wf.SystemScreen).FirstOrDefaultAsync(w => w.WrkId == id);
            if (workFlow != null)
            {
                var workflowTriggerTypeId = (GMWorkflowTriggerType)workFlow.TriggerTypeId;

                if (workflowTriggerTypeId == GMWorkflowTriggerType.EmailSent)
                {
                    DisplayAttribute[] attributes = (DisplayAttribute[])GMWorkflowActionType.CreateAction
                   .GetType()
                   .GetField(GMWorkflowActionType.CreateAction.ToString())
                   .GetCustomAttributes(typeof(DisplayAttribute), false);
                    if (attributes.Length > 0)
                    {
                        result.Add(new LookupDTO { Text = attributes[0].Name, Value = "1" });
                    }
                }
                else if (workflowTriggerTypeId == GMWorkflowTriggerType.ActionDelegated || workflowTriggerTypeId == GMWorkflowTriggerType.ActionDelegatedCompleted ||
                    workflowTriggerTypeId == GMWorkflowTriggerType.ActionDelegatedReAssigned ||
                    workflowTriggerTypeId == GMWorkflowTriggerType.ActionDelegatedDuedateChanged ||
                    workflowTriggerTypeId == GMWorkflowTriggerType.ActionDelegatedDeleted)
                {
                    DisplayAttribute[] attributes = (DisplayAttribute[])GMWorkflowActionType.SendEmail
                .GetType()
                .GetField(GMWorkflowActionType.SendEmail.ToString())
                .GetCustomAttributes(typeof(DisplayAttribute), false);
                    if (attributes.Length > 0)
                    {
                        result.Add(new LookupDTO { Text = attributes[0].Name, Value = "0" });
                    }
                }
                else
                {
                    var emailOnly = false;
                    if (workflowTriggerTypeId == GMWorkflowTriggerType.RecordDeleted && workFlow.SystemScreen.ScreenCode.ToLower() == "gm-workflow")
                    {
                        emailOnly = true;
                    }

                    foreach (int i in Enum.GetValues(typeof(GMWorkflowActionType)))
                    {
                        var triggerType = (GMWorkflowActionType)i;

                        if (emailOnly && triggerType != GMWorkflowActionType.SendEmail)
                        {
                            break;
                        }

                        var ignore = false;
                        if (workflowTriggerTypeId == GMWorkflowTriggerType.NewFileUploaded && workFlow.SystemScreen.ScreenCode.ToLower() != "gm-workflow"
                            && triggerType == GMWorkflowActionType.eSignature)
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
            if (actionTypeId == (int)GMWorkflowActionType.SendEmail || actionTypeId == (int)GMWorkflowActionType.eSignature)
            {
                try
                {
                    var screenId = await GetEmailScreen(triggerType, screenType, actionTypeId);
                    result = await _quickEmailSetupService.GetQEMainBySystemType(SystemTypeCode.GeneralMatter)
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
            else if (actionTypeId == (int)GMWorkflowActionType.CreateAction)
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
            else if (actionTypeId == (int)GMWorkflowActionType.CloseAction)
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
            var systemScreens = _workflowService.GetSystemScreens(SystemTypeCode.GeneralMatter);
            return await GetPicklistData(systemScreens, request, property, text, filterType, new string[] { "ScreenId", "ScreenName" }, requiredRelation);
        }

        public async Task<IActionResult> GetRespOfficeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_workflowService.CPiRespOffices, request, property, text, filterType, new string[] { "RespOffice", "Name" }, requiredRelation);
        }

        [HttpGet()]
        public async Task<IActionResult> Copy(int id)
        {
            var viewModel = await _workflowService.GMWorkflows.Where(w => w.WrkId == id)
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
            if (triggerType == (int)GMWorkflowTriggerType.StatusChanged)
            {
                screenCode = "GM-QEmail";
            }
            else if (triggerType == (int)GMWorkflowTriggerType.RecordDeleted)
            {
                var wfScreen = await _workflowService.GetSystemScreens(SystemTypeCode.GeneralMatter).FirstOrDefaultAsync(s => s.ScreenId == screenType);
                var prefix = wfScreen.ScreenCode.Split('-');
                screenCode = $"{prefix[0]}-Deleted-QEmail";
            }
            else if (triggerType == (int)GMWorkflowTriggerType.NewCostRecord)
            {
                screenCode = "Cost-QEmail";
            }
            else if (triggerType == (int)GMWorkflowTriggerType.NewFileUploaded)
            {
                var wfScreen = await _workflowService.GetSystemScreens(SystemTypeCode.GeneralMatter).FirstOrDefaultAsync(s => s.ScreenId == screenType);
                var prefix = wfScreen.ScreenCode.Split('-');
                if (actionTypeId != (int)GMWorkflowActionType.eSignature)
                {
                    screenCode = $"{prefix[0]}-Images-QEmail";
                }
                else
                {
                    screenCode = $"{prefix[0]}-eSignature-QE";
                }
            }
            else if (triggerType == (int)GMWorkflowTriggerType.NewAction || triggerType == (int)GMWorkflowTriggerType.ActionClosed)
            {
                screenCode = "Act-QEmail";
            }
            else if (triggerType == (int)GMWorkflowTriggerType.DedocketInstruction)
            {
                screenCode = "Act-DeDocket-QEmail";
            }
            else if (triggerType == (int)GMWorkflowTriggerType.ActionDelegated)
            {
                screenCode = "Act-Delegation";
            }
            else if (triggerType == (int)GMWorkflowTriggerType.ActionDelegatedCompleted)
            {
                screenCode = "Act-Delegation-Com";
            }
            else if (triggerType == (int)GMWorkflowTriggerType.ActionDelegatedReAssigned)
            {
                screenCode = "Act-Delegation-Reas";
            }
            else if (triggerType == (int)GMWorkflowTriggerType.ActionDelegatedDuedateChanged)
            {
                screenCode = "Act-Delegation-Chg";
            }
            else if (triggerType == (int)GMWorkflowTriggerType.ActionDelegatedDeleted)
            {
                screenCode = "Act-Delegation-Del";
            }
            else if (triggerType == (int)GMWorkflowTriggerType.DocumentResponsibleAssigned)
            {
                screenCode = "Doc-Responsible-Asg";
            }
            else if (triggerType == (int)GMWorkflowTriggerType.DocumentResponsibleReAssigned)
            {
                screenCode = "Doc-Responsible-Reas";
            }

            var screenId = await _quickEmailSetupService.GetSystemScreensBySystemTypeAsync(SystemTypeCode.GeneralMatter).Where(s => s.ScreenCode == screenCode).FirstOrDefaultAsync();
            return screenId.ScreenId;
        }

        private async Task ExtractCopyParams(DetailPageViewModel<GMWorkflowDetailViewModel> page)
        {
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<WorkflowCopyViewModel>(copyOptionsString);
            if (copyOptions != null)
            {
                var source = await _workflowService.GMWorkflows.Where(w => w.WrkId == copyOptions.WrkId).ProjectTo<GMWorkflowDetailViewModel>().FirstOrDefaultAsync();
                page.Detail = source;

                page.Detail.WrkId = 0;
                page.Detail.Workflow = copyOptions.Workflow;
            }
        }
    }
}