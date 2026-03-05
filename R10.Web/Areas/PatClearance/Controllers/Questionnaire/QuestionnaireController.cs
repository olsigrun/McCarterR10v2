using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces;
using R10.Core.Entities.PatClearance;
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
using R10.Web.Areas.PatClearance.ViewModels;
using Microsoft.EntityFrameworkCore;
using R10.Core;
using R10.Core.Exceptions;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using R10.Core.DTOs;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.PatClearance.Controllers
{
    [Area("PatClearance"), Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
    public class QuestionnaireController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PacQuestionGroup> _questionGroupViewModelService;
        private readonly IPacQuestionnaireService _questionGroupService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;
        private readonly IChildEntityService<PacClearance, PacQuestion> _PacQuestionService;

        private readonly string _dataContainer = "questionnaireDetail";

        public QuestionnaireController(
            IAuthorizationService authService,
            IPacQuestionnaireService questionGroupService,
            IViewModelService<PacQuestionGroup> questionGroupViewModelService,
            IReportService reportService,
            IStringLocalizer<SharedResource> localizer,
            IChildEntityService<PacClearance, PacQuestion> PacQuestionService
            )
        {
            _authService = authService;
            _questionGroupService = questionGroupService;
            _questionGroupViewModelService = questionGroupViewModelService;
            _localizer = localizer;
            _reportService = reportService;

            _PacQuestionService = PacQuestionService;
        }

        protected IQueryable<PacQuestionGroup> PacQuestionGroups => _questionGroupService.PacQuestionGroups;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "questionnaireSearch",
                Title = _localizer["Questionnaire Search"].ToString(),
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
                PageId = "questionnaireSearchResults",
                Title = _localizer["Questionnaire Search Results"].ToString(),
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
                var questionGroups = this.PacQuestionGroups;
                if (mainSearchFilters.Count > 0)
                {
                    //questionGroups = AddRelatedDataCriteria(questionGroups, mainSearchFilters);
                    questionGroups = _questionGroupViewModelService.AddCriteria(questionGroups, mainSearchFilters);
                }

                var result = CreateViewModelForGrid(request, questionGroups);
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
                Title = _localizer["Questionnaire Detail"].ToString(),
                RecordId = detail.GroupId,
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

        private async Task<DetailPageViewModel<PacQuestionGroup>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PacQuestionGroup>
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
                viewModel.CanPrintRecord = false;
                viewModel.CanDeleteRecord = await CanDeleteQuestionGroup(id);

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.EditScreenUrl = Url.Action("Detail", new { id = id });
                viewModel.SearchScreenUrl = Url.Action("Index");                
            }
            return viewModel;
        }

        //[HttpGet]
        //public IActionResult Print()
        //{
        //    ViewBag.Url = Url.Action("Print");
        //    ViewBag.DownloadName = "Clearance Workflow Print Screen";
        //    return View();
        //}

        //[HttpPost]
        //public IActionResult Print([FromBody] PacCountryLawPrintViewModel PacCountryLawPrintModel)
        //{
        //    if (ModelState.IsValid)
        //    {
        //        return _reportService.GetReport(PacCountryLawPrintModel, ReportType.PacCountryLawPrintScreen).Result;
        //    }

        //    return BadRequest("Unhandled error.");
        //}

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
                Title = _localizer[$"New Questionnaire"].ToString(),
                RecordId = detail.GroupId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        private async Task<DetailPageViewModel<PacQuestionGroup>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PacQuestionGroup>
            {
                Detail = new PacQuestionGroup()
            };

            viewModel.AddPatentClearanceSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            
            return viewModel;
        }

        [HttpPost, Authorize(Policy = PatentClearanceAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var questionGroup = _questionGroupService.PacQuestionGroups.FirstOrDefault(c => c.GroupId == id && c.tStamp == Convert.FromBase64String(tStamp));
            if (questionGroup != null)
            {
                await _questionGroupService.DeleteQuestionGroup(questionGroup);
                return Ok();
            }
            else
                return BadRequest(_localizer["Unable to perform operation because the record is no longer on file or has been modified by another user."]);

        }

        [HttpPost, Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PacQuestionGroup questionGroup)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(questionGroup, questionGroup.GroupId);

                if (questionGroup.GroupId > 0)
                    await _questionGroupService.UpdateQuestionGroup(questionGroup);
                else
                    await _questionGroupService.AddQuestionGroup(questionGroup);

                return Json(questionGroup.GroupId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        private async Task<PacQuestionGroup> GetById(int id)
        {
            var detail = await _questionGroupService.PacQuestionGroups.FirstOrDefaultAsync(c => c.GroupId == id);
            return detail;
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var questionGroup = await GetById(id);
            if (questionGroup == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = questionGroup.CreatedBy, dateCreated = questionGroup.DateCreated, updatedBy = questionGroup.UpdatedBy, lastUpdate = questionGroup.LastUpdate, tStamp = questionGroup.tStamp });
        }

        private async Task<bool> CanAddRecord()
        {
            return (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.FullModify)).Succeeded;
        }

        private async Task<bool> CanDeleteQuestionGroup(int groupId)
        {
            //Can't delete if there are answers
            return !(await _PacQuestionService.QueryableList
                                .Where(q => q.PacQuestionGuide.PacQuestionGroup.GroupId == groupId && !string.IsNullOrEmpty(q.Answer))
                                .AnyAsync());
        }

        //private IQueryable<PacQuestionGroup> AddRelatedDataCriteria(IQueryable<PacQuestionGroup> workflows, List<QueryFilterViewModel> mainSearchFilters)
        //{
        //    var triggerValueId = mainSearchFilters.FirstOrDefault(f => f.Property == "TriggerValueId");
        //    if (triggerValueId != null && triggerValueId.Value == "0")
        //    {                
        //        mainSearchFilters.Remove(triggerValueId);
        //    }

        //    return workflows;
        //}

        private CPiDataSourceResult CreateViewModelForGrid(DataSourceRequest request, IQueryable<PacQuestionGroup> questionGroups)
        {
            var temp = questionGroups.ToList();            
            var model = temp.AsQueryable();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(c => c.GroupName);

            var ids = model.Select(c => c.GroupId).ToArray();

            return new CPiDataSourceResult()
            {
                Data = model.ApplyPaging(request.Page, request.PageSize).ToList(),
                Total = ids.Length,
                Ids = ids
            };
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_questionGroupService.PacQuestionGroups, request, property, text, filterType, requiredRelation);
        }
        
        public async Task<IActionResult> UpdateRecordStamps(int id)
        {
            var questionGroup = await GetById(id);
            if (questionGroup != null)
            {
                questionGroup.UpdatedBy = User.GetUserName();
                questionGroup.LastUpdate = DateTime.Now;
                await _questionGroupService.UpdateQuestionGroup(questionGroup);
            }

            return Ok();
        }

        #region Question Guide

        public async Task<IActionResult> QuestionGuideRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {            
            var questionGuideList = await _questionGroupService.PacQuestionGuides.AsNoTracking().Where(t => t.GroupId == parentId).OrderBy(t => t.OrderOfEntry).ToListAsync();
            
            foreach (var guide in questionGuideList)
            {
                guide.CanEdit = true;
                if (await _PacQuestionService.QueryableList.AnyAsync(q => q.QuestionId == guide.QuestionId && !string.IsNullOrEmpty(q.Answer)))
                {
                    guide.CanEdit = false;
                }

                switch (guide.AnswerType)
                {
                    case "string":
                        guide.AnswerType = "String";
                        break;
                    case "bool":
                        guide.AnswerType = "Boolean";
                        break;
                }
            }

            return Json(questionGuideList.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> QuestionGuideUpdate([DataSourceRequest] DataSourceRequest request, int parentId,
            [Bind(Prefix = "updated")] IList<PacQuestionGuide> updated,
            [Bind(Prefix = "new")] IList<PacQuestionGuide> added,
            [Bind(Prefix = "deleted")] IList<PacQuestionGuide> deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            foreach (var item in updated)
            {    
                item.PacQuestionGroup = null;
                UpdateEntityStamps(item, item.QuestionId);
                switch (item.AnswerType)
                {
                    case "String":
                        item.AnswerType = "string";
                        break;
                    case "DateTime":
                        break;
                    case "Boolean":
                        item.AnswerType = "bool";
                        break;
                }
            }
            foreach (var item in added)
            {
                item.PacQuestionGroup = null;
                UpdateEntityStamps(item, item.QuestionId);
                switch (item.AnswerType)
                {
                    case "String":
                        item.AnswerType = "string";
                        break;
                    case "DateTime":
                        break;
                    case "Boolean":
                        item.AnswerType = "bool";
                        break;
                }
            }

            added.Each(a => a.GroupId = parentId);

            await _questionGroupService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
            return Ok();
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> QuestionGuideDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] PacQuestionGuide deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deleted.QuestionId > 0)
            {
                UpdateEntityStamps(deleted, deleted.QuestionId);
                await _questionGroupService.DeleteQuestionGuide(deleted.GroupId, User.GetUserName(), new List<PacQuestionGuide>() { deleted });
            }
            return Ok();
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> QuestionGuideReorder(int id, int newIndex)
        {
            await _questionGroupService.ReorderQuestionGuide(id, User.GetUserName(), newIndex);

            return Ok(new { success = _localizer["Question has been updated successfully."].ToString() });
        }

        public IActionResult GetQuestionAnswerTypeData()
        {
            var sendAs = new List<string>
            {
                "String",
                "DateTime",
                "Boolean",
                "Selection"
            };
            return Json(sendAs);
        }
        #endregion

        #region Question Guide Child
        public async Task<IActionResult> QuestionGuideChildRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var questionGuideChildList = await _questionGroupService.PacQuestionGuideChildren.AsNoTracking()
                                                    .Where(t => t.QuestionId == parentId)
                                                    .OrderBy(t => t.OrderOfEntry)
                                                    .ToListAsync();
            foreach (var child in questionGuideChildList)
            {
                child.CanEdit = true;
                if (await _PacQuestionService.QueryableList.AnyAsync(q => q.QuestionId == child.QuestionId && !string.IsNullOrEmpty(q.Answer) && q.Answer == child.Description))
                {
                    child.CanEdit = false;
                }
            }

            return Json(questionGuideChildList.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> QuestionGuideChildUpdate([DataSourceRequest] DataSourceRequest request, PacQuestionGuideChild guideChild, bool isUpdate, int parentId)
        {
            if (parentId != 0)
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                IEnumerable<PacQuestionGuideChild> added = Enumerable.Empty<PacQuestionGuideChild>();
                IEnumerable<PacQuestionGuideChild> updated = Enumerable.Empty<PacQuestionGuideChild>();
                IEnumerable<PacQuestionGuideChild> deleted = Enumerable.Empty<PacQuestionGuideChild>();

                UpdateEntityStamps(guideChild, guideChild.ChildId);

                if (isUpdate)
                {
                    updated = new List<PacQuestionGuideChild>() { guideChild };
                }
                else
                {
                    guideChild.QuestionId = parentId;
                    added = new List<PacQuestionGuideChild>() { guideChild };
                }

                await _questionGroupService.QuestionGuideChildUpdate(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                        _localizer["Question Child has been saved successfully."].ToString() :
                        _localizer["Question Children have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> QuestionGuideChildDelete([DataSourceRequest] DataSourceRequest request, PacQuestionGuideChild deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deleted.ChildId > 0)
            {
                UpdateEntityStamps(deleted, deleted.ChildId);
                await _questionGroupService.QuestionGuideChildUpdate(deleted.QuestionId, User.GetUserName(), new List<PacQuestionGuideChild>(), new List<PacQuestionGuideChild>(), new List<PacQuestionGuideChild>() { deleted });
                return Ok(new { success = _localizer["Question Child has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> QuestionGuideChildReorder(int id, int newIndex)
        {
            await _questionGroupService.ReorderQuestionGuideChild(id, User.GetUserName(), newIndex);

            return Ok(new { success = _localizer["Question Child has been updated successfully."].ToString() });
        }
        #endregion
    }
}