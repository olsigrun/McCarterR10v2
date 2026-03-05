using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.RMS;
using R10.Core.Helpers;
using R10.Core.Interfaces.RMS;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.Controllers.Auxiliary
{
    [Area("RMS"), Authorize(Policy = RMSAuthorizationPolicy.CanAccessAuxiliary)]
    public class InstructionTypeController : BaseController
    {
        private readonly IRMSInstrxTypeService _instructionTypeService;
        private readonly IViewModelService<RMSInstrxType> _viewModelService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public InstructionTypeController(IRMSInstrxTypeService instructionTypeService, IViewModelService<RMSInstrxType> viewModelService, IStringLocalizer<SharedResource> localizer)
        {
            _instructionTypeService = instructionTypeService;
            _viewModelService = viewModelService;
            _localizer = localizer;
        }

        public IActionResult Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "rmsInstructionTypeSearch",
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
        public IActionResult Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "rmsInstructionTypeSearchResults",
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
                var queryable = _viewModelService.AddCriteria(mainSearchFilters);
                var result = await _viewModelService.CreateViewModelForGrid<RMSInstrxTypeSearchResultViewModel>(request, queryable, "ClientDescription", "InstructionId");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.AuxiliaryModify)]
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
            var ticklerInstructionTypes = _instructionTypeService.TicklerInstructionTypes.Select(i => new RMSInstructionTypeViewModel() { InstructionType = i.InstructionType, ClientDescription = i.ClientDescription });
            return await GetPicklistData(ticklerInstructionTypes, request, property, text, filterType, new string[] { "InstructionType", "ClientDescription" }, requiredRelation);
        }

        public async Task<IActionResult> GetInstructionTypes([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var ticklerInstructionTypes = _instructionTypeService.QueryableList.Select(i => new RMSInstructionTypeViewModel() { InstructionType = i.InstructionType, ClientDescription = i.ClientDescription });
            return await GetPicklistData(ticklerInstructionTypes, request, property, text, filterType, new string[] { "InstructionType", "ClientDescription" }, requiredRelation);
        }
    }
}
