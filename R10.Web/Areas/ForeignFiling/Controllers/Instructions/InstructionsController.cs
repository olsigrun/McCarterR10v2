using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.ForeignFiling;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.Controllers
{
    [Area("ForeignFiling"), Authorize(Policy = ForeignFilingAuthorizationPolicy.RegularUser)]
    public class InstructionsController : PortfolioReviewBaseController
    {
        public InstructionsController(
            IAuthorizationService authService,
            IFFDueService dueService,
            IFFDueCountryService dueCountryService, 
            IStringLocalizer<SharedResource> localizer, 
            ExportHelper exportHelper, 
            IReportService reportService, 
            IReportParameterService reportParametersService, 
            ISystemSettings<FFSetting> ffSettings, 
            ISystemSettings<PatSetting> patSettings) : base(authService, dueService, dueCountryService, localizer, exportHelper, reportService, reportParametersService, ffSettings, patSettings)
        {
        }

        public async Task<IActionResult> Index()
        {
            var model = new InstructionPageViewModel()
            {
                Page = PageType.Search,
                PageId = "ffInstructionsSearch",
                Title = _localizer["Instructions"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, ForeignFilingAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = false
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            if (TempData["DDId"] != null)
            {
                var ddId = (int)TempData["DDId"];
                if (ddId > 0)
                {
                    var tempData = await _dueService.InstructableList.Where(d => d.DDId == ddId)
                        .Select(d => new {
                            CaseNumber = d.PatActionDue.CaseNumber,
                            Country = d.PatActionDue.Country,
                            InstructionType = d.FFDue.ClientInstructionType,
                            InstructionDescription = d.FFDue.ClientInstrxType.ClientDescription
                        }).FirstOrDefaultAsync();

                    ViewData["CaseNumber"] = tempData.CaseNumber;
                    ViewData["Country"] = tempData.Country;
                    ViewData["InstructionType"] = tempData.InstructionType;
                    ViewData["InstructionDescription"] = tempData.InstructionDescription;
                }
            }

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new InstructionPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "ffInstructionsSearchResults",
                Title = _localizer["Instructions"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, ForeignFilingAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = false,
                DefaultSort = DefaultSort,
                InstructionTypes = await _dueService.ActionInstrxTypes.ProjectTo<FFInstructionTypeActionDueViewModel>().ToListAsync()
            };

            return PartialView("Index", model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        public IActionResult DetailLink(int id)
        {
            TempData["DDId"] = id;

            return RedirectToAction("Index");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetActionClosingCount()
        {
            return Json(await _dueService.ActionClosingList.CountAsync());
        }
    }
}
