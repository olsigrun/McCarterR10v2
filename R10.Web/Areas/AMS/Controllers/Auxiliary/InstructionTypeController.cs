using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;

namespace R10.Web.Areas.AMS.Controllers.Auxiliary
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.CanAccessAuxiliary)]
    public class InstructionTypeController : BaseController
    {
        private readonly IAMSInstrxTypeService _instructionTypeService;
        private readonly IViewModelService<AMSInstrxType> _viewModelService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public InstructionTypeController(IAMSInstrxTypeService instructionTypeService, IViewModelService<AMSInstrxType> viewModelService, IStringLocalizer<SharedResource> localizer)
        {
            _instructionTypeService = instructionTypeService;
            _viewModelService = viewModelService;
            _localizer = localizer;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "amsInstructionTypeSearch",
                Title = _localizer["Instruction Type Setup"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = false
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
                PageId = "amsInstructionTypeSearchResults",
                Title = _localizer["Instruction Type Setup"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = false,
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
                var templates = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid(request, templates, "ClientDescription", "InstructionId");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveSetting(int instructionId, InstructionTypeSetting setting, bool value, string tStamp)
        {
            var result = await _instructionTypeService.SaveSetting(instructionId, setting, value, Convert.FromBase64String(tStamp), User.GetUserName());
            return Json(new { tStamp = result, message = _localizer["Record has been saved successfully."].ToString() });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_instructionTypeService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetInstructionTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_instructionTypeService.QueryableList, request, property, text, filterType, new string[] { "InstructionId", "ClientDescription" }, requiredRelation);
        }

        public async Task<IActionResult> GetTicklerInstructionTypes([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var ticklerInstructionTypes = _instructionTypeService.TicklerInstructionTypes.Select(i => new AMSInstructionTypeViewModel() { InstructionType = i.InstructionType, ClientDescription = i.ClientDescription });
            return await GetPicklistData(ticklerInstructionTypes, request, property, text, filterType, new string[] { "InstructionType", "ClientDescription" }, requiredRelation);
        }
    }
}
