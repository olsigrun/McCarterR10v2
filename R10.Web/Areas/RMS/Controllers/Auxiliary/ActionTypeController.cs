using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.RMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;

namespace R10.Web.Areas.RMS.Controllers.Auxiliary
{
    [Area("RMS"), Authorize(Policy = RMSAuthorizationPolicy.CanAccessAuxiliary)]
    public class ActionTypeController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<RMSInstrxTypeAction> _viewModelService;
        private readonly IParentEntityService<RMSInstrxTypeAction, RMSInstrxTypeActionDetail> _auxService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;
        private readonly IMapper _mapper;

        private readonly string _dataContainer = "rmsActionTypeDetail";

        public ActionTypeController(IAuthorizationService authService, IViewModelService<RMSInstrxTypeAction> viewModelService, IParentEntityService<RMSInstrxTypeAction, RMSInstrxTypeActionDetail> auxService, IStringLocalizer<SharedResource> localizer, IReportService reportService, IMapper mapper)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _auxService = auxService;
            _localizer = localizer;
            _reportService = reportService;
            _mapper = mapper;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "rmsActionTypeSearch",
                Title = _localizer["Action Type Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                PageId = "rmsActionTypeSearchResults",
                Title = _localizer["Action Type Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                var result = await _viewModelService.CreateViewModelForGrid(request, actionTypes, "ActionType", "InstrxTypeActionId");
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

        private async Task<DetailPageViewModel<RMSInstrxTypeAction>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<RMSInstrxTypeAction>();
            viewModel.Detail = await _auxService.GetByIdAsync(id);

            if (viewModel.Detail != null)
            {
                viewModel.AddRMSAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                //TODO: PRINT SCREEN REPORT
                viewModel.CanPrintRecord = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;
            }
            return viewModel;
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false)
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
                RecordId = detail.InstrxTypeActionId,
                SingleRecord = singleRecord || !Request.IsAjax(),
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

        private async Task<DetailPageViewModel<RMSInstrxTypeAction>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<RMSInstrxTypeAction>();
            viewModel.Detail = new RMSInstrxTypeAction();

            viewModel.AddRMSAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        [Authorize(Policy = RMSAuthorizationPolicy.AuxiliaryModify)]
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
                Title = _localizer["New Action Type"].ToString(),
                RecordId = detail.InstrxTypeActionId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] RMSInstrxTypeAction actionType)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(actionType, actionType.InstrxTypeActionId);

                if (actionType.InstrxTypeActionId > 0)
                    await _auxService.Update(actionType);
                else
                    await _auxService.Add(actionType);

                return Json(actionType.InstrxTypeActionId);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.AuxiliaryCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var entity = await _auxService.GetByIdAsync(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _auxService.Delete(entity);

            return Ok();
        }

        public async Task<IActionResult> InstructionTypesRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _auxService.ChildService.QueryableList
                                    .Where(p => p.InstrxTypeActionId == id)
                                    .ProjectTo<RMSInstrxTypeActionDetailViewModel>()
                                    .ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = RMSAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> InstructionTypesUpdate(int id,
            [Bind(Prefix = "updated")] IEnumerable<RMSInstrxTypeActionDetailViewModel> updated,
            [Bind(Prefix = "new")] IEnumerable<RMSInstrxTypeActionDetailViewModel> added,
            [Bind(Prefix = "deleted")] IEnumerable<RMSInstrxTypeActionDetailViewModel> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.AuxiliaryCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _auxService.ChildService.Update(id, User.GetUserName(), _mapper.Map<List<RMSInstrxTypeActionDetail>>(updated), _mapper.Map<List<RMSInstrxTypeActionDetail>>(added), _mapper.Map<List<RMSInstrxTypeActionDetail>>(deleted));
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                _localizer["Instruction has been saved successfully."].ToString() :
                _localizer["Instructions have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = RMSAuthorizationPolicy.AuxiliaryCanDelete)]
        public async Task<IActionResult> InstructionTypesDelete([Bind(Prefix = "deleted")] RMSInstrxTypeActionDetail deleted)
        {
            if (deleted.InstrxTypeActionDetailId > 0)
            {
                await _auxService.ChildService.Update(deleted.InstrxTypeActionId, User.GetUserName(), new List<RMSInstrxTypeActionDetail>(), new List<RMSInstrxTypeActionDetail>(), new List<RMSInstrxTypeActionDetail>() { deleted });
                return Ok(new { success = _localizer["Instruction has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var reminderSetup = await _auxService.GetByIdAsync(id);
            if (reminderSetup == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = reminderSetup.CreatedBy, dateCreated = reminderSetup.DateCreated, updatedBy = reminderSetup.UpdatedBy, lastUpdate = reminderSetup.LastUpdate, tStamp = reminderSetup.tStamp });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }
    }
}
