using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;

namespace R10.Web.Areas.AMS.Controllers.Auxiliary
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.CanAccessFeeSetup)]
    public class FeeSetupController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<AMSFee> _viewModelService;
        private readonly IAMSFeeService _feeService;
        private readonly IEntityService<PatCaseType> _patCaseTypeService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        private readonly string _dataContainer = "amsFeeSetupDetail";

        public FeeSetupController(
            IAuthorizationService authService, 
            IViewModelService<AMSFee> viewModelService,
            IAMSFeeService feeService,
            IEntityService<PatCaseType> patCaseTypeService,
            IStringLocalizer<SharedResource> localizer)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _feeService = feeService;
            _patCaseTypeService = patCaseTypeService;
            _localizer = localizer;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "amsFeeSetupSearch",
                Title = _localizer["Fee Setup Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                PageId = "amsFeeSetupSearchResults",
                Title = _localizer["Fee Setup Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                var amsFees = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, amsFees, "FeeSetupName", "FeeSetupId");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<AMSFee>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<AMSFee>();
            viewModel.Detail = await _feeService.QueryableList.SingleOrDefaultAsync(m => m.FeeSetupId == id);

            if (viewModel.Detail != null)
            {
                viewModel.AddAMSAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                //hide print button
                viewModel.CanPrintRecord = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;
            }
            return viewModel;
        }

        private async Task<DetailPageViewModel<AMSFee>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<AMSFee>();
            viewModel.Detail = new AMSFee();

            viewModel.AddAMSAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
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
                Title = _localizer["Fee Setup Detail"].ToString(),
                RecordId = detail.FeeSetupId,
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

        [Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryModify)]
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
                Title = _localizer["New Fee Setup"].ToString(),
                RecordId = detail.FeeSetupId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] AMSFee amsFee)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(amsFee, amsFee.FeeSetupId);

                if (amsFee.FeeSetupId > 0)
                    await _feeService.Update(amsFee);
                else
                    await _feeService.Add(amsFee);

                return Json(amsFee.FeeSetupId);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var entity = await _feeService.GetByIdAsync(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _feeService.Delete(entity);

            return Ok();
        }

        public async Task<IActionResult> FeeDetailRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _feeService.ChildService.QueryableList.Where(p => p.FeeSetupId == id).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> FeeDetailUpdate(string feeSetupName,
            [Bind(Prefix = "updated")] IEnumerable<AMSFeeDetail> updated,
            [Bind(Prefix = "new")] IEnumerable<AMSFeeDetail> added,
            [Bind(Prefix = "deleted")] IEnumerable<AMSFeeDetail> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.AuxiliaryCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _feeService.ChildService.Update(feeSetupName, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                _localizer["Fee Detail has been saved successfully."].ToString() :
                _localizer["Fee Details have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryCanDelete)]
        public async Task<IActionResult> FeeDetailDelete([Bind(Prefix = "deleted")] AMSFeeDetail deleted)
        {
            if (deleted.FeeDetailId > 0)
            {
                await _feeService.ChildService.Update(deleted.FeeSetupName, User.GetUserName(), new List<AMSFeeDetail>(), new List<AMSFeeDetail>(), new List<AMSFeeDetail>() { deleted });
                return Ok(new { success = _localizer["Fee Detail has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var amsFee = await _feeService.GetByIdAsync(id);
            if (amsFee == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = amsFee.CreatedBy, dateCreated = amsFee.DateCreated, updatedBy = amsFee.UpdatedBy, lastUpdate = amsFee.LastUpdate, tStamp = amsFee.tStamp });
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (!string.IsNullOrEmpty(id))
            {
                var entity = await _viewModelService.GetEntityByCode("FeeSetupName", id);
                if (entity == null)
                    //return new RecordDoesNotExistResult();
                    return RedirectToAction(nameof(Add), new { fromSearch = true, name = id });
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.FeeSetupId, singleRecord = true, fromSearch = true });
            }
            else
            {
                return RedirectToAction(nameof(Add), new { fromSearch = true });
            }
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_feeService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetFeeSetupList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_feeService.QueryableList, request, property, text, filterType, new string[] { "FeeSetupName", "Description" }, requiredRelation);
        }

        public async Task<IActionResult> GetCaseTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_patCaseTypeService.QueryableList, request, property, text, filterType, new string[] { "CaseType", "Description" }, requiredRelation);
        }
    }
}
