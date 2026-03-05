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
using R10.Core.Entities.PatClearance;
using R10.Web.Areas.PatClearance.ViewModels;
using R10.Core.Helpers;
using R10.Web.Services;
using System.ComponentModel.DataAnnotations;
using R10.Core.Entities.Trademark;

namespace R10.Web.Areas.PatClearance.Controllers
{
    [Area("PatClearance"), Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
    public class WorkflowController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PacWorkflow> _workflowViewModelService;
        private readonly IPacWorkflowService _workflowService;
        private readonly IStringLocalizer<PatentResource> _localizer;
        private readonly IReportService _reportService;

        protected readonly IQuickEmailSetupService _quickEmailSetupService;
        private readonly IEntityService<PacClearanceStatus> _clearanceStatusService;

        private readonly string _dataContainer = "clearanceWorkflowDetailsView";

        public WorkflowController(
            IAuthorizationService authService,
            IPacWorkflowService workflowService,
            IViewModelService<PacWorkflow> workflowViewModelService,
            IReportService reportService,
            IStringLocalizer<PatentResource> localizer,
            IQuickEmailSetupService quickEmailSetupService,
            IEntityService<PacClearanceStatus> clearanceStatusService
            )
        {
            _authService = authService;
            _workflowService = workflowService;
            _workflowViewModelService = workflowViewModelService;
            _localizer = localizer;
            _reportService = reportService;

            _quickEmailSetupService = quickEmailSetupService;
            _clearanceStatusService = clearanceStatusService;
        }

        protected IQueryable<PacWorkflow> PacWorkflows => _workflowService.PacWorkflows;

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

        public IActionResult PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var workflows = this.PacWorkflows;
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

        private async Task<DetailPageViewModel<PacWorkflowDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PacWorkflowDetailViewModel>
            {
                Detail = await GetById(id)
            };

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentClearanceSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;
                viewModel.CanPrintRecord = true;
                //viewModel.CanDeleteRecord = !viewModel.Detail.IsCPiAction;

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
            ViewBag.DownloadName = "Clearance Workflow Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel PacWorkflowPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(PacWorkflowPrintModel, ReportType.PacClearanceWorkflowPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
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

        private async Task<DetailPageViewModel<PacWorkflowDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PacWorkflowDetailViewModel>
            {
                Detail = new PacWorkflowDetailViewModel()
            };

            viewModel.AddPatentClearanceSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            viewModel.Detail.Trigger = "Status Changed";
            viewModel.Detail.TriggerTypeId = 0;
            return viewModel;
        }

        [HttpPost, Authorize(Policy = PatentClearanceAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var workflow = _workflowService.PacWorkflows.FirstOrDefault(c => c.WrkId == id && c.tStamp == Convert.FromBase64String(tStamp));
            if (workflow != null)
            {
                await _workflowService.DeleteWorkflow(workflow);
                return Ok();
            }
            else
                return BadRequest(_localizer["Unable to perform operation because the record is no longer on file or has been modified by another user."]);

        }

        [HttpPost, Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PacWorkflow workflow)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(workflow, workflow.WrkId);

                if (workflow.WrkId > 0)
                    await _workflowService.UpdateWorkflow(workflow);
                else
                    await _workflowService.AddWorkflow(workflow);

                return Json(workflow.WrkId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        private async Task<PacWorkflowDetailViewModel> GetById(int id)
        {
            var detail = await _workflowService.PacWorkflows.ProjectTo<PacWorkflowDetailViewModel>().FirstOrDefaultAsync(c => c.WrkId == id);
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
            return (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.FullModify)).Succeeded;
        }

        private IQueryable<PacWorkflow> AddRelatedDataCriteria(IQueryable<PacWorkflow> workflows, List<QueryFilterViewModel> mainSearchFilters)
        {
            var triggerValueId = mainSearchFilters.FirstOrDefault(f => f.Property == "TriggerValueId");
            if (triggerValueId != null && triggerValueId.Value == "0")
            {
                mainSearchFilters.Remove(triggerValueId);
            }

            return workflows;
        }

        private CPiDataSourceResult CreateViewModelForGrid(DataSourceRequest request, IQueryable<PacWorkflow> workflows)
        {
            var temp = workflows.ProjectTo<PacWorkflowSearchViewModel>().ToList();

            foreach (var item in temp)
            {
                var triggerTypeId = item.TriggerTypeId;
                var triggerType = (WorkflowTriggerType)triggerTypeId;
                DisplayAttribute[] attributes = (DisplayAttribute[])triggerType
                   .GetType()
                   .GetField(triggerType.ToString())
                   .GetCustomAttributes(typeof(DisplayAttribute), false);
                item.Trigger = attributes[0].Name;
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
            return await GetPicklistData(_workflowService.PacWorkflows, request, property, text, filterType, requiredRelation);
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
            var actionList = await _workflowService.PacWorkflowActions.ProjectTo<PacWorkflowActionViewModel>()
                                        .Where(t => t.WrkId == parentId).OrderBy(t => t.OrderOfEntry).ToListAsync();
            foreach (var action in actionList)
            {
                if (action.ActionTypeId == (int)WorkflowActionType.SendEmail)
                {
                    action.ActionType = WorkflowActionType.SendEmail.GetDisplayName();
                    if (action.ActionValueId != 0)
                    {
                        action.ActionValue = await _quickEmailSetupService.GetQEMainBySystemType("E").Where(e => e.QESetupID == action.ActionValueId).Select(e => e.TemplateName).FirstOrDefaultAsync();
                    }
                }                
                action.ActionValue = string.IsNullOrEmpty(action.ActionValue) ? "" : action.ActionValue;
            }
            return Json(actionList.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionUpdate([DataSourceRequest] DataSourceRequest request, int parentId,
            [Bind(Prefix = "updated")] IList<PacWorkflowAction> updated,
            [Bind(Prefix = "new")] IList<PacWorkflowAction> added,
            [Bind(Prefix = "deleted")] IList<PacWorkflowAction> deleted)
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

            await _workflowService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
            return Ok();
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] PacWorkflowAction deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deleted.ActId > 0)
            {
                UpdateEntityStamps(deleted, deleted.ActId);
                await _workflowService.DeleteWorkflowAction(deleted.WrkId, User.GetUserName(), new List<PacWorkflowAction>() { deleted });
            }
            return Ok();
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionReorder(int id, int newIndex)
        {
            await _workflowService.ReorderWorkflowAction(id, User.GetUserName(), newIndex);

            return Ok(new { success = _localizer["Workflow Action has been updated successfully."].ToString() });
        }
        #endregion

        public IActionResult GetTriggerTypes(string property, string text, FilterType filterType)
        {
            var result = new List<LookupDTO>();
            foreach (int i in Enum.GetValues(typeof(WorkflowTriggerType)))
            {
                var triggerType = (WorkflowTriggerType)i;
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
            //ONLY STATUS CHANGE NEED VALUE LIST
            if (triggerType == (int)WorkflowTriggerType.StatusChanged)
            {
                result = await _clearanceStatusService.QueryableList
                        .Select(st => new LookupDTO { Text = st.ClearanceStatus, Value = st.ClearanceStatusId.ToString() })
                        .Distinct()
                        .OrderBy(st => st.Text)
                        .ToListAsync();
            }            

            result.Insert(0, new LookupDTO { Text = "", Value = "0" });

            return Json(result);
        }

        public IActionResult GetActionTypes()
        {
            var result = new List<LookupDTO>();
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
            return Json(result);
        }

        public async Task<IActionResult> GetActionValueList([DataSourceRequest] DataSourceRequest request, int actionTypeId)
        {
            var result = new List<LookupDTO>();
            if (actionTypeId == (int)WorkflowActionType.SendEmail)
            {
                try
                {
                    result = await _quickEmailSetupService.GetQEMainBySystemType("E")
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

            return Json(result);
        }
    }
}