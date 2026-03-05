using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.RMS;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Core.Interfaces.RMS;
using R10.Web.Areas.RMS.Helpers;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Interfaces.RMS;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.Controllers.Instructions
{
    [Area("RMS"), Authorize(Policy = RMSAuthorizationPolicy.RegularUser)]
    public class InstructionsController : PortfolioReviewBaseController
    {
        public InstructionsController(
            IAuthorizationService authService,
            IRMSDueService rmsDueService,
            IRMSReminderSetupService reminderSetup,
            IStringLocalizer<SharedResource> localizer, 
            ExportHelper exportHelper, 
            IReportService reportService, 
            IReportParameterService reportParametersService, 
            ISystemSettings<RMSSetting> rmsSettings, 
            ISystemSettings<TmkSetting> tmkSettings,
            IRMSDocViewModelService rmsDocService,
            IBaseService<RMSReminderSetupDoc> reminderSetupDocService,
            IDocumentHelper documentHelper) : base(authService, rmsDueService, localizer, exportHelper, reportService, reportParametersService, rmsSettings, tmkSettings, rmsDocService, documentHelper)

        {
        }

        public async Task<IActionResult> Index()
        {
            var model = new RMSInstructionPageViewModel()
            {
                Page = PageType.Search,
                PageId = "rmsInstructionsSearch",
                Title = _localizer["Instructions"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = false,
                IsDecisionManagementUser = false //TODO: DECISION MANAGEMENT ??  await _rmsDueService.IsDecisionManagementUser()
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            if (TempData["DDId"] != null)
            {
                var ddId = (int)TempData["DDId"];
                if (ddId > 0)
                {
                    var tempData = await _rmsDueService.InstructableList.Where(d => d.DDId == ddId)
                        .Select(d => new {
                            CaseNumber = d.TmkActionDue.CaseNumber,
                            Country = d.TmkActionDue.Country,
                            InstructionType = d.RMSDue.ClientInstructionType,
                            InstructionDescription = d.RMSDue.ClientInstrxType.ClientDescription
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
            var model = new RMSInstructionPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "rmsInstructionsSearchResults",
                Title = _localizer["Instructions"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = false,
                DefaultSort = DefaultSort,
                IsDecisionManagementUser = false, //TODO: DECISION MANAGEMENT ?? await _rmsDueService.IsDecisionManagementUser()
                InstructionTypes = await _rmsDueService.ActionInstrxTypes.ProjectTo<RMSInstructionTypeActionDueViewModel>().ToListAsync()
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
            return Json(await _rmsDueService.ActionClosingList.CountAsync());
        }
    }
}
