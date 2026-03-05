using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services;
using R10.Core;
using DocuSign.eSign.Model;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessActionType)]
    public class ActionTypeController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<GMActionType> _viewModelService;
        private readonly IParentEntityService<GMActionType, GMActionParameter> _actionTypeService;
        private readonly IActionDueService<GMActionDue, GMDueDate> _actionDueService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;
        private readonly IGMMatterService _gmMatterService;

        private readonly string _dataContainer = "gmActionTypeDetail";

        public ActionTypeController(
            IAuthorizationService authService, 
            IViewModelService<GMActionType> viewModelService,
            IParentEntityService<GMActionType, GMActionParameter> actionTypeService,
            IActionDueService<GMActionDue, GMDueDate> actionDueService,
            IStringLocalizer<SharedResource> localizer,
            IReportService reportService, IGMMatterService gmMatterService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _actionTypeService = actionTypeService;
            _actionDueService = actionDueService;
            _localizer = localizer;
            _reportService = reportService;
            _gmMatterService = gmMatterService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "gmActionTypeSearch",
                Title = _localizer["Action Type Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.ActionTypeModify)).Succeeded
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
                PageId = "gmActionTypeSearchResults",
                Title = _localizer["Action Type Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.ActionTypeModify)).Succeeded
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
                var actionTypes = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid<ActionTypeSearchResultViewModel>(request, actionTypes, "ActionType", "ActionTypeID");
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

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                if (Request.IsAjax())
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction("Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Action Type Detail"].ToString(),
                RecordId = detail.ActionTypeID,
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

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Action Type Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel gmActionTypePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(gmActionTypePrintModel, ReportType.GMActionTypePrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.ActionTypeModify)]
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
                Title = _localizer["New Action Type"].ToString(),
                RecordId = detail.ActionTypeID,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }


        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.ActionTypeCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var entity = await _actionTypeService.GetByIdAsync(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _actionTypeService.Delete(entity);

            return Ok();
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.ActionTypeModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] GMActionType actionType)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(actionType, actionType.ActionTypeID);

                if (actionType.ActionTypeID > 0)
                    await _actionTypeService.Update(actionType);
                else {
                    if (!string.IsNullOrEmpty(actionType.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<ActionTypeCopyViewModel>(actionType.CopyOptions);
                        if (copyOptions.CopyParameters)
                        {
                            var parameters = await _actionTypeService.ChildService.QueryableList.AsNoTracking().Where(p => p.ActionTypeID == copyOptions.ActionTypeId).ToListAsync();
                            parameters.Each(p => {
                                p.ActionTypeID = 0;
                                p.ActParamId = 0;
                                p.CreatedBy = actionType.CreatedBy;
                                p.UpdatedBy = actionType.UpdatedBy;
                                p.DateCreated = actionType.DateCreated;
                                p.LastUpdate = actionType.LastUpdate;
                            });
                            actionType.ActionParameters = new List<GMActionParameter>();
                            actionType.ActionParameters.AddRange(parameters);
                        }
                    }
                    await _actionTypeService.Add(actionType);
                }
                    

                return Json(actionType.ActionTypeID);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.ActionTypeRemarksOnly)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] GMActionType actionType)
        {
            UpdateEntityStamps(actionType, actionType.ActionTypeID);
            await _actionTypeService.UpdateRemarks(actionType);
            return Json(actionType.ActionTypeID);
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var actionType = await _actionTypeService.GetByIdAsync(id);
            if (actionType == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = actionType.CreatedBy, dateCreated = actionType.DateCreated, updatedBy = actionType.UpdatedBy, lastUpdate = actionType.LastUpdate, tStamp = actionType.tStamp });
        }

        [HttpGet()]
        public async Task<IActionResult> Copy(int id)
        {
            var viewModel = await _actionTypeService.QueryableList.Where(a => a.ActionTypeID == id)
                            .Select(c => new ActionTypeCopyViewModel
                            {
                                ActionTypeId = id,
                                ActionType = c.ActionType,
                                CopyParameters = true,
                                CopyRemarks = true
                            }).FirstOrDefaultAsync();

            return PartialView("_Copy", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EditCopied([FromBody] ActionTypeCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");
        }

        private async Task<DetailPageViewModel<ActionTypeViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<ActionTypeViewModel>();
            var actionType = await _actionTypeService.QueryableList.Where(a => a.ActionTypeID == id).ProjectTo<ActionTypeViewModel>().FirstOrDefaultAsync();
          
            viewModel.Detail =actionType;
            if (viewModel.Detail != null)
            {
                viewModel.AddGeneralMatterActionTypeSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                viewModel.PageActions = await GetMorePageActions(viewModel);

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
                viewModel.CanEmail = false;
                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;
            }
            return viewModel;
        }

        private async Task<List<DetailPageAction>> GetMorePageActions(DetailPageViewModel<ActionTypeViewModel> pagePermission)
        {
            var pageActions = new List<DetailPageAction>();

            if (pagePermission.CanAddRecord)
                pageActions.Add(new DetailPageAction { Url = Url.Action("ActionDueCompute", "ActionType", new { area = "GeneralMatter", actionTypeId = pagePermission.Detail.ActionTypeID, country = pagePermission.Detail.Country }), Label = _localizer[$"Generate"], IsPopup = true, IconClass = "fa-bolt", ControlId = "actionDueCompute", IsPageNav = true });

            return pageActions;
        }

        private async Task<DetailPageViewModel<ActionTypeViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<ActionTypeViewModel>();
            viewModel.Detail = new ActionTypeViewModel();

            viewModel.AddGeneralMatterActionTypeSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        public async Task<IActionResult> ActionParametersRead([DataSourceRequest] DataSourceRequest request, int actionTypeId)
        {
            var result = (await _actionTypeService.ChildService.QueryableList.Where(p => p.ActionTypeID == actionTypeId).ToListAsync()).ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.ActionTypeModify)]
        public async Task<IActionResult> ActionParametersUpdate(int actionTypeId, 
            [Bind(Prefix = "updated")]IEnumerable<GMActionParameter> updated,
            [Bind(Prefix = "new")]IEnumerable<GMActionParameter> added, 
            [Bind(Prefix = "deleted")]IEnumerable<GMActionParameter> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.ActionTypeCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _actionTypeService.ChildService.Update(actionTypeId, User.GetUserName(), updated, added, deleted );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                _localizer["Action Parameter has been saved successfully."].ToString() :
                _localizer["Action Parameters have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.ActionTypeCanDelete)]
        public async Task<IActionResult> ActionParametersDelete([Bind(Prefix = "deleted")] GMActionParameter deleted)
        {
            if (deleted.ActParamId > 0)
            {
                await _actionTypeService.ChildService.Update(deleted.ActionTypeID, User.GetUserName(), new List<GMActionParameter>(), new List<GMActionParameter>(), new List<GMActionParameter>() { deleted });
                return Ok(new { success = _localizer["Action Parameter has been deleted successfully."].ToString() });
            }
            return Ok();
        }


        //search screen
        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_actionTypeService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetFollowUpActionList(string country)
        {
            var actionTypes = _actionTypeService.QueryableList.Where(a => a.Country == country || a.Country == null)
                                .Select(a => new { ActionType = a.ActionType })
                                .OrderBy(a => a.ActionType);
            return Json(await actionTypes.ToListAsync());
        }

        //picklist from Action Due screen
        public async Task<IActionResult> GetActionTypeList(string caseNumber,string? subCase)
        {
            var matter = await _gmMatterService.QueryableList.Where(gm=> gm.CaseNumber==caseNumber && gm.SubCase==(subCase ?? "")).Include(gm=> gm.Countries).FirstOrDefaultAsync();
            if (matter != null) {
                var actionTypes = await _actionTypeService.QueryableList.Include(a=> a.Responsible).ToListAsync();
                var hasCountry = actionTypes.Where(a => matter.Countries.Any(c => c.Country == a.Country))
                                            .Select(a => new { ActionTypeID = a.ActionTypeID, ActionType = a.ActionType, ResponsibleID = a.ResponsibleID, ResponsibleCode = a.Responsible?.AttorneyCode, ResponsibleName = a.Responsible?.AttorneyName });

                var noCountry = actionTypes.Where(a => string.IsNullOrEmpty(a.Country) && !hasCountry.Any(c => c.ActionType == a.ActionType))
                                                                            .Select(a => new { ActionTypeID = a.ActionTypeID, ActionType = a.ActionType, ResponsibleID = a.ResponsibleID, ResponsibleCode = a.Responsible?.AttorneyCode, ResponsibleName = a.Responsible?.AttorneyName });

                //var actionTypes = _actionTypeService.QueryableList
                //                    .Select(a => new { ActionTypeID = a.ActionTypeID, ActionType = a.ActionType, ResponsibleID = a.ResponsibleID, ResponsibleCode = a.Responsible.AttorneyCode, ResponsibleName = a.Responsible.AttorneyName })
                //                    .OrderBy(a => a.ActionType);
                //return Json(await actionTypes.ToListAsync());
                return Json(hasCountry.Union(noCountry).OrderBy(a => a.ActionType).ToList());
            }
            return Ok();
        }

        //zoom from Action Due screen
        [HttpGet()]
        public async Task<IActionResult> DetailLink(string actionType)
        {
            if (!string.IsNullOrEmpty(actionType))
            {
                var actionTypeId = await _actionTypeService.QueryableList.Where(a => a.ActionType == actionType).Select(a => a.ActionTypeID).FirstOrDefaultAsync();
                if (actionTypeId > 0)
                    return RedirectToAction(nameof(Detail), new { id = actionTypeId, singleRecord = true, fromSearch = true });
            }


            if ((await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.FullModify)).Succeeded)
                return RedirectToAction(nameof(Add), new { fromSearch = true, actionType = actionType });
            else
                return new RecordDoesNotExistResult();
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLinkId(int id)
        {
            if (id > 0)
            {
                var actionType = await _actionTypeService.QueryableList.Where(a => a.ActionTypeID == id).FirstOrDefaultAsync();
                if (actionType != null)
                    return RedirectToAction(nameof(Detail), new { id = actionType.ActionTypeID, singleRecord = true, fromSearch = true });
            }
            return new RecordDoesNotExistResult();
        }

        private async Task ExtractCopyParams(DetailPageViewModel<ActionTypeViewModel> page)
        {
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<ActionTypeCopyViewModel>(copyOptionsString);
            if (copyOptions != null)
            {

                var source = await _actionTypeService.QueryableList.Where(a => a.ActionTypeID == copyOptions.ActionTypeId).ProjectTo<ActionTypeViewModel>().FirstOrDefaultAsync();
                page.Detail = source;

                page.Detail.ActionTypeID = 0;
                page.Detail.ActionType = copyOptions.ActionType;
                page.Detail.Remarks = copyOptions.CopyRemarks ? source.Remarks : "";
            }
        }

        #region Retroactive Action Generation
        public async Task<IActionResult> ActionDueCompute(int actionTypeId, int actParamId = 0)
        {
            var vm = new ActionDueRetroParam();

            if (actParamId == 0)
            {
                vm = await _actionTypeService.QueryableList.ProjectTo<ActionDueRetroParam>()
                .FirstOrDefaultAsync(d => d.ActionTypeID == actionTypeId);
            }
            else
            {
                vm = await _actionTypeService.ChildService.QueryableList.ProjectTo<ActionDueRetroParam>()
                .FirstOrDefaultAsync(d => d.ActParamId == actParamId);
            }
            return PartialView("_ActionDueCompute", vm);
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GenerateActionDues([FromBody] ActionDueRetroParam criteria)
        {
            await _actionDueService.RetroGenerateActionDues(criteria);
            return Ok();
        }
        #endregion
    }
}