using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Shared;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class ActionDueController : BaseController
    {
        private readonly IActionDueService<DMSActionDue, DMSDueDate> _actionDueService;
        private readonly IDueDateService<DMSActionDue, DMSDueDate> _dueDateService;
        private readonly IAuthorizationService _authService;
        private readonly IDMSActionDueViewModelService _actionDueViewModelService;
        private readonly IStringLocalizer<ActionDueResource> _localizer;
        private readonly IReportService _reportService;
        private readonly IEntityService<DMSDueDateDelegation> _dueDateDelegationEntityService;
        private readonly IDelegationService _delegationService;
        private readonly IDisclosureService _disclosureService;
        private readonly IDMSWorkflowService _workflowService;
        private readonly ISystemSettings<DMSSetting> _settings;
        private readonly INotificationSettingManager _userSettingManager;

        private readonly string _dataContainer = "actionDueDetail";

        public ActionDueController(
           IActionDueService<DMSActionDue, DMSDueDate> actionDueService,
           IDueDateService<DMSActionDue, DMSDueDate> dueDateService,
           IAuthorizationService authService,
           IDMSActionDueViewModelService actionDueViewModelService,
           IStringLocalizer<ActionDueResource> localizer,
           IReportService reportService,
           IEntityService<DMSDueDateDelegation> dueDateDelegationEntityService,
           IDelegationService delegationService,
           IDisclosureService disclosureService,
           IDMSWorkflowService workflowService,
           ISystemSettings<DMSSetting> settings,
           INotificationSettingManager userSettingManager)
        {
            _actionDueService = actionDueService;
            _dueDateService = dueDateService;
            _authService = authService;
            _actionDueViewModelService = actionDueViewModelService;
            _localizer = localizer;
            _reportService = reportService;
            _dueDateDelegationEntityService = dueDateDelegationEntityService;
            _delegationService = delegationService;
            _disclosureService = disclosureService;
            _workflowService = workflowService;
            _settings = settings;
            _userSettingManager = userSettingManager;
        }

        protected IQueryable<DMSActionDue> ActionsDue => _actionDueService.QueryableList;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "actionDueSearch",
                Title = _localizer["Action Due Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpGet()]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "actionDueSearchResults",
                Title = _localizer["Action Due Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var dueDateFilter = mainSearchFilters.Where(f => f.Property.StartsWith("DueDates.")).ToList();
                var actionsDue = _actionDueViewModelService.AddCriteria(mainSearchFilters, ActionsDue);
                var result = await _actionDueViewModelService.CreateViewModelForGrid(request, actionsDue, dueDateFilter);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpGet()]
        public IActionResult Copy(int id)
        {
            var viewModel = new ActionCopyViewModel
            {
                ActId = id,
                CopyDueDates = true,
                CopyRemarks = true,
                CopyDocuments = true
            };
            return PartialView("_Copy", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EditCopied([FromBody] ActionCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var actionDue = _actionDueService.GetByIdAsync(copy.ActId); //validate source permission
            if (actionDue == null)
                return BadRequest();

            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");
        }

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }

        private async Task<DetailPageViewModel<DMSActionDueDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<DMSActionDueDetailViewModel>();
            viewModel.Detail = await _actionDueViewModelService.CreateViewModelForDetailScreen(id);
            await _delegationService.DelegationSetUp();

            if (viewModel.Detail != null)
            {
                //todo: consider resp office 
                viewModel.AddDMSSecurityPolicies(false);
                await viewModel.ApplyDetailPagePermission(User, _authService);

                this.AddDefaultNavigationUrls(viewModel);
                viewModel.PageActions = GetMorePageActions(viewModel);

                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{id}";
                viewModel.Container = _dataContainer;

                //search screen and delete confirmation urls
                viewModel.SearchScreenUrl = Url.Action("Index");
                //viewModel.DeleteConfirmationUrl = Url.DeleteConfirmWithCodeLink();

                //ACTIONS DUE PERMISSIONS
                //ACTION IS ONLY VISIBILE FOR REGULAR USERS
                var actionsPagePermission = new DetailPagePermission();
                actionsPagePermission.AddDMSSecurityPolicies();
                await actionsPagePermission.ApplyDetailPagePermission(User, _authService);
                //Allow Reviewer to complete Actions
                if ((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.Reviewer)).Succeeded) actionsPagePermission.CanEditRecord = true;
                viewModel.Detail.DMSActionPagePermission = actionsPagePermission;
            }
            return viewModel;
        }

        private List<DetailPageAction> GetMorePageActions(DetailPageViewModel<DMSActionDueDetailViewModel> pagePermission)
        {
            var pageActions = new List<DetailPageAction>();
            //pageActions.Add(new DetailPageAction
            //{
            //    Url = Url.Action("DelegateDueDate", "ActionDue", new { area = "DMS", actId = pagePermission.Detail.ActId }),
            //    Label = _localizer[$"Delegate"],
            //    IconClass = _dueDateDelegationEntityService.QueryableList.Any(c => c.ActId == pagePermission.Detail.ActId) ? "fa-users delegation-icon-" + pagePermission.Detail.ActId.ToString() : "fa-user delegation-icon-" + pagePermission.Detail.ActId.ToString(),
            //    ControlId = "delegateActionButton"
            //});

            return pageActions;
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                Guard.Against.NoRecordPermission(!Request.IsAjax());
                return RedirectToAction("Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Action Due Detail"].ToString(),
                RecordId = id,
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

        private async Task<DetailPageViewModel<DMSActionDueDetailViewModel>> PrepareAddScreen(int parentId)
        {
            var viewModel = new DetailPageViewModel<DMSActionDueDetailViewModel>();

            viewModel.Detail = await _actionDueViewModelService.CreateViewModelForDetailScreen(0);
            if (parentId > 0)
            {
                var detail = await _actionDueViewModelService.DiscInfo.Where(d => d.DMSId == parentId).ProjectTo<DMSActionDueDetailViewModel>().SingleOrDefaultAsync();
                if (detail != null)
                {
                    viewModel.Detail = detail;
                }
            }

            //todo: consider resp office 
            viewModel.AddDMSSecurityPolicies(false);
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Action Due Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] DMSActionDuePrintViewModel dmsActionDuePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(dmsActionDuePrintModel, ReportType.DMSActionDuePrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add(bool fromSearch = false, int parentId = 0)
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            var page = await PrepareAddScreen(parentId);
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
                PageId = page.Container,    //container name
                Title = _localizer["New Action Due"].ToString(),
                RecordId = detail.ActId,
                //SingleRecord = singleRecord || !Request.IsAjax(),
                //ActiveTab = tab,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch,
                AfterInsert = "dmsActionDuePage.afterInsert"
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> Email(int id)
        {
            var action = await _actionDueService.QueryableList.FirstOrDefaultAsync(a => a.ActId == id);
            var canEmail = User.IsAdmin() || !(await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.LimitedRead)).Succeeded;
            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.DMS,
                ScreenCode = "Act-QEmail",
                ParentScreenName = ScreenName.DmsActionDue,
                ParentKey = "ActId",
                ParentId = id,
                ParentTable = "DAct",
                IncludeImages = false,
                RoleLink = $"DAct,{id}|D,{action.DMSId}"
                //SharePointDocLibrary = SharePointDocLibrary.Patent,
                //SharePointDocLibraryFolder = SharePointDocLibraryFolder.Invention,
                //SharePointRecKey = ""
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "D", screenCode = "Act-QEmail", parentScreenName = ScreenName.DmsActionDue, parentKey = "ActId", parentId = id, parentTable = "DAct", includeImages = false, roleLink = $"DAct,{id}|D,{action.DMSId}" });
        }

        public async Task<IActionResult> EmailDueDate(int id)
        {
            var action = await _actionDueService.QueryableList.Include(a => a.Disclosure).FirstOrDefaultAsync(a => a.DueDates.Any(dd => dd.DDId == id));
            var canEmail = User.IsAdmin() || (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.CanAccessSystem)).Succeeded;
            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.DMS,
                ScreenCode = "Act-DueDate-QEmail",
                ParentScreenName = ScreenName.DmsActionDueDate,
                ParentKey = "DDId",
                ParentId = id,
                ParentTable = "DActDueDate",
                IncludeImages = false,
                RoleLink = $"D,{action.DMSId}|DAct,{action.ActId}|DActDueDate,{id}"
                //SharePointDocLibrary = SharePointDocLibrary.Patent,
                //SharePointDocLibraryFolder = SharePointDocLibraryFolder.Invention,
                //SharePointRecKey = ""
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "D", screenCode = "Act-DueDate-QEmail", parentScreenName = ScreenName.DmsActionDueDate, parentKey = "DDId", parentId = id, parentTable = "DActDueDate", includeImages = true, roleLink = $"D,{action.DMSId}|DAct,{action.ActId}|DActDueDate,{id}" });
        }

        public async Task<IActionResult> EmailDueDateDelegation(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false, string? emailTo = null)
        {
            var action = await _actionDueService.QueryableList.Include(a => a.Disclosure).FirstOrDefaultAsync(a => a.Delegations.Any(ad => ad.ActId > 0 && ad.DelegationId == id) || a.DueDates.Any(dd => dd.Delegations.Any(ddd => ddd.DelegationId == id && ddd.DDId > 0))); ;
            var canEmail = User.IsAdmin() || (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.CanAccessSystem)).Succeeded;
            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.DMS,
                ScreenCode = "Act-DueDate-QEmail",
                ParentScreenName = ScreenName.DmsActionDelegation,
                ParentKey = "DelegationId",
                ParentId = id,
                ParentTable = "DActDueDate",
                IncludeImages = false,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                RoleLink = $"D,{action.DMSId}|DAct,{action.ActId}|DActDueDate,{id}",
                EmailTo = emailTo,
                //SharePointDocLibrary = SharePointDocLibrary.Patent,
                //SharePointDocLibraryFolder = SharePointDocLibraryFolder.Invention,
                //SharePointRecKey = ""
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "D", screenCode = "Act-DueDate-QEmail", parentScreenName = ScreenName.DmsActionDelegation, parentKey = "DelegationId", parentId = id, parentTable = "DActDueDate", includeImages = true, sendImmediately = sendImmediately, qeSetupId = qeSetupId, autoAttachImages = autoAttachImages, roleLink = $"D,{action.DMSId}|DAct,{action.ActId}|DActDueDate,{id}", emailTo = emailTo });
        }


        public async Task<IActionResult> DelegateDueDate(int actId, int? ddId, int? caseId)
        {
            var delegationOpts = _delegationService.GetAvaliableGroupAndUser(SystemType.DMS, caseId);

            var viewModel = _dueDateService.QueryableList.Where(c => c.DDId == ddId).ProjectTo<DueDateDelegationViewModel>().FirstOrDefault(c => c.DDId == ddId);
            if (viewModel == null)
            {
                viewModel = _actionDueService.QueryableList.Where(c => c.ActId == actId).ProjectTo<DueDateDelegationViewModel>().FirstOrDefault(c => c.ActId == actId);
            }
            else
            {
                viewModel.ActId = null;
            }

            if (viewModel != null)
                viewModel.DelegationOptions = delegationOpts;
            //var caseId = _actionDueService.QueryableList.FirstOrDefault(c => c.ActId == actId).DMSId;

            var groups = _delegationService.GetGroups();
            var users = _delegationService.GetUsers();

            var delegations = _dueDateDelegationEntityService.QueryableList.ProjectTo<DueDateDelegationViewModelDetail>().Where(c => ddId == null ? (c.ActId == actId) : (c.DDId == ddId)).ToList();
            var currentGroups = delegations.Where(c => c.GroupId != null).ToList();
            currentGroups.ForEach(c => c.Name = groups.FirstOrDefault(d => d.Id == c.GroupId)?.Name);
            currentGroups.ForEach(c => c.Id = c.GroupId.ToString());
            var currentUsers = delegations.Where(c => c.UserId != null).ToList();
            currentUsers.ForEach(c => c.Name = users.FirstOrDefault(d => d.Id == c.UserId)?.FirstName + " " + users.FirstOrDefault(d => d.Id == c.UserId)?.LastName + "(" + users.FirstOrDefault(d => d.Id == c.UserId)?.Email + ")");
            currentUsers.ForEach(c => c.Id = c.UserId);
            currentGroups.AddRange(currentUsers);

            if (viewModel != null)
                viewModel.CurrentDelegations = currentGroups;

            //viewModel.DelegationOptions = _delegationService.GetAvaliableGroupAndUser(SystemType.DMS, caseId);

            return PartialView("_DueDateDelegation", viewModel);
        }

        [HttpPost]
        public async Task<JsonResult> SaveDelegation(int? actId, int? ddId, string id, bool added)
        {
            int? groupId = null;
            int parseInt;
            string? userId = null;
            if (int.TryParse(id, out parseInt))
            {
                groupId = parseInt;
            }
            else
            {
                userId = id;
            }
            var delegation = _dueDateDelegationEntityService.QueryableList.FirstOrDefault(c => ((c.ActId == null && actId == null) || c.ActId == actId) && ((c.DDId == null && ddId == null) || c.DDId == ddId) && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId));
            if (actId == null)
            {
                if (added && delegation == null)
                {
                    //add 
                    await _dueDateDelegationEntityService.Add(new DMSDueDateDelegation { ActId = actId, DDId = ddId, GroupId = groupId, UserId = userId, NotificationSent = 0, CreatedBy = User.GetUserName(), DateCreated = DateTime.Now, UpdatedBy = User.GetUserName(), LastUpdate = DateTime.Now });
                    return Json(new { success = true, message = "Delegation added successfully." });
                }
                else if (!added && delegation != null)
                {
                    //delete
                    await _dueDateDelegationEntityService.Delete(delegation);
                    return Json(new { success = true, message = "Delegation deleted successfully." });
                }
                else
                {
                    return Json(new { success = true, message = "No Update Needed." });
                }
            }
            else
            {
                var delegations = _dueDateDelegationEntityService.QueryableList;
                if (added && delegation == null)
                {
                    //add
                    List<DMSDueDateDelegation> addedDelegations = new List<DMSDueDateDelegation>();
                    addedDelegations.Add(new DMSDueDateDelegation { ActId = actId, DDId = ddId, GroupId = groupId, UserId = userId, NotificationSent = 0, CreatedBy = User.GetUserName(), DateCreated = DateTime.Now, UpdatedBy = User.GetUserName(), LastUpdate = DateTime.Now });

                    var duedates = _dueDateService.QueryableList.Where(c => c.ActId == actId && c.DateTaken == null);
                    foreach (var duedate in duedates)
                    {
                        if (!delegations.Any(c => (c.DDId == duedate.DDId && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId))))
                        {
                            addedDelegations.Add(new DMSDueDateDelegation { ActId = null, DDId = duedate.DDId, GroupId = groupId, UserId = userId, NotificationSent = 0, CreatedBy = User.GetUserName(), DateCreated = DateTime.Now, UpdatedBy = User.GetUserName(), LastUpdate = DateTime.Now });
                        }
                    }

                    await _dueDateDelegationEntityService.Add(addedDelegations);
                    return Json(new { success = true, message = "Delegations added successfully." });
                }
                else if (!added && delegation != null)
                {
                    //delete
                    List<DMSDueDateDelegation> deletedDelegations = new List<DMSDueDateDelegation>();
                    deletedDelegations.Add(delegation);

                    var duedates = _dueDateService.QueryableList.Where(c => c.ActId == actId && c.DateTaken == null);
                    foreach (var duedate in duedates)
                    {
                        if (delegations.Any(c => (c.DDId == duedate.DDId && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId))))
                        {
                            deletedDelegations.Add(delegations.First(c => (c.DDId == duedate.DDId && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId))));
                        }
                    }

                    await _dueDateDelegationEntityService.Delete(deletedDelegations);
                    return Json(new { success = true, message = "Delegations deleted successfully." });
                }
                else
                {
                    return Json(new { success = true, message = "No Update Needed." });
                }
            }

            return Json(new { success = false, message = "Error updating widget." });
        }

        [Authorize(Policy = DMSAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            await _actionDueService.Delete(new DMSActionDue { ActId = id, UpdatedBy = User.GetUserName(), tStamp = System.Convert.FromBase64String(tStamp) });
            return Ok();
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] DMSActionDue viewModel)
        {
            if (ModelState.IsValid)
            {
                //var actionDue = _actionDueViewModelService.ConvertViewModelToActionDue(viewModel);
                UpdateEntityStamps(viewModel, viewModel.ActId);

                if (viewModel.ActId > 0)
                    await _actionDueService.Update(viewModel);
                else
                {
                    if (!string.IsNullOrEmpty(viewModel.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<ActionCopyViewModel>(viewModel.CopyOptions);
                        if (copyOptions.CopyDueDates)
                        {
                            var dueDates = await _dueDateService.QueryableList.AsNoTracking().Where(p => p.ActId == copyOptions.ActId).ToListAsync();
                            dueDates.Each(p =>
                            {
                                p.ActId = 0;
                                p.DDId = 0;
                                p.CreatedBy = viewModel.CreatedBy;
                                p.UpdatedBy = viewModel.UpdatedBy;
                                p.DateCreated = viewModel.DateCreated;
                                p.LastUpdate = viewModel.LastUpdate;
                            });
                            viewModel.DueDates = new List<DMSDueDate>();
                            viewModel.DueDates.AddRange(dueDates);
                        }
                    }
                    await _actionDueService.Add(viewModel);
                }
                return Json(viewModel.ActId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.Reviewer)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveResponseDate([FromBody] DMSActionDue actionDue)
        {
            UpdateEntityStamps(actionDue, actionDue.ActId);
            await _actionDueService.UpdateResponseDate(actionDue);
            return Json(actionDue.ActId);
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.RemarksOnlyModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] DMSActionDue actionDue)
        {
            UpdateEntityStamps(actionDue, actionDue.ActId);
            await _actionDueService.UpdateRemarks(actionDue);
            return Json(actionDue.ActId);
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var actionDue = await _actionDueService.GetByIdAsync(id);
            if (actionDue == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = actionDue.CreatedBy, dateCreated = actionDue.DateCreated, updatedBy = actionDue.UpdatedBy, lastUpdate = actionDue.LastUpdate, tStamp = actionDue.tStamp });
        }

        public async Task<IActionResult> UpdateRecordStamps(int id)
        {
            var actionDue = await _actionDueService.GetByIdAsync(id);
            if (actionDue != null)
            {
                actionDue.UpdatedBy = User.GetUserName();
                actionDue.LastUpdate = DateTime.Now;
                await _actionDueService.Update(actionDue);
            }

            return Ok();
        }

        public async Task<IActionResult> GetDiscInfo(string caseNumber, string country, string subCase)
        {
            if (string.IsNullOrEmpty(subCase))
                subCase = "";

            var apps = await _actionDueViewModelService.GetDiscInfoList(caseNumber);
            return Json(apps);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetStatusList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(ad => new { DisclosureStatus = ad.Disclosure.DisclosureStatus }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetDiscTitleList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(ad => new { DisclosureTitle = ad.Disclosure.DisclosureTitle }), request, property, text, filterType, requiredRelation, false);
        }
        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(s => new AttorneyListViewModel { AttorneyCode = s.Responsible.AttorneyCode, AttorneyName = s.Responsible.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAttorneyNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionsDue.Select(s => new AttorneyListViewModel { AttorneyName = s.Responsible.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }


        //zoom from DMS 
        [HttpGet()]
        public async Task<IActionResult> DetailFromMain(int id)
        {
            if (id > 0)
            {
                var actionDue = await _actionDueService.GetByIdAsync(id);
                if (actionDue == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = actionDue.ActId, singleRecord = false, fromSearch = true });
            }
            return new RecordDoesNotExistResult();
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id, int parentId)
        {
            if (id > 0)
            {
                var actionDue = await _actionDueService.GetByIdAsync(id);
                if (actionDue == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = actionDue.ActId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true, parentId = parentId });
        }

        [HttpPost]
        public async Task<JsonResult> NewDelegationWorkflow(List<DMSDueDateDelegationDetail> newDelegations)
        {
            //var settings = await _settings.GetSetting();
            //if (settings.IsWorkflowOn)

            var emailWorkflows = new List<WorkflowEmailViewModel>();

            var delegation = newDelegations.FirstOrDefault();
            if (delegation != null)
            {
                var action = await _actionDueService.QueryableList.Include(a => a.Disclosure).FirstOrDefaultAsync(a => a.ActId == delegation.ActId || a.DueDates.Any(dd => dd.DDId == delegation.DDId));
                var workflowActions = await _disclosureService.CheckWorkflowAction(action.DMSId, "actiondelegated");
                var emailUrl = Url.Action("EmailDueDateDelegation");
                var doNotEmailList = await _userSettingManager.GetDoNotSendQuickEmailList(QuickEmailOptOutSetting.ActionDelegated, Convert.ToChar(SystemTypeCode.DMS));

                var wf = workflowActions.Where(w => w.ActionTypeId == (int)WorkflowActionType.SendEmail).FirstOrDefault();
                if (wf.ActionValueId > 0)
                {
                    foreach (var item in newDelegations.ToList())
                    {
                        int? groupId = null;
                        int parseInt;
                        string? userId = null;
                        if (int.TryParse(item.UserId, out parseInt))
                        {
                            groupId = parseInt;
                        }
                        else
                        {
                            userId = item.UserId;
                        }

                        var delegations = new List<DMSDueDateDelegation>();
                        if (item.ActId > 0)
                        {
                            delegations = await _dueDateDelegationEntityService.QueryableList.Where(c => c.NotificationSent == 0 && _actionDueService.QueryableList.Any(a => a.ActId == item.ActId && a.DueDates.Any(dd => dd.DDId == c.DDId) && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId))).ToListAsync();
                        }
                        else if (item.DDId > 0)
                        {
                            delegations = await _dueDateDelegationEntityService.QueryableList.Where(c => c.NotificationSent == 0 && c.DDId == item.DDId && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId)).ToListAsync();
                        }

                        foreach (var d in delegations)
                        {
                            var emails = await _workflowService.GetDelegationEmails(d.DelegationId);
                            var emailString = "";
                            foreach (var email in emails)
                            {
                                if (!doNotEmailList.Any(e => e.IsCaseInsensitiveEqual(email.AssignedTo)))
                                {
                                    emailString = emailString + email.AssignedTo + ";";
                                }
                            }
                            if (!string.IsNullOrEmpty(emailString)) {
                                emailWorkflows.Add(new WorkflowEmailViewModel
                                {
                                    isAutoEmail = !wf.Preview,
                                    qeSetupId = wf.ActionValueId,
                                    autoAttachImages = wf.IncludeAttachments,
                                    id = d.DelegationId,
                                    fileNames = new string[] { },
                                    emailUrl = emailUrl,
                                    emailTo = emailString
                                });
                            }
                        }
                    }
                }
                return Json(new { id = 0, sendEmail = true, emailWorkflows });
            }
            return Json(0);
        }

        private async Task ExtractCopyParams(DetailPageViewModel<DMSActionDueDetailViewModel> page)
        {
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<ActionCopyViewModel>(copyOptionsString);
            if (copyOptions != null)
            {

                var source = await _actionDueService.QueryableList.Where(a => a.ActId == copyOptions.ActId).ProjectTo<DMSActionDueDetailViewModel>().FirstOrDefaultAsync();
                page.Detail = source;

                page.Detail.ActId = 0;
                page.Detail.Remarks = copyOptions.CopyRemarks ? source.Remarks : "";
            }
        }
    }
}