using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.AMS.Controllers
{
    public class PortfolioReviewBaseController : BaseController
    {
        protected readonly IAMSDueService _amsDueService;
        protected readonly IAMSInstructionViewModelService _amsInstructionViewModelService;
        protected readonly IStringLocalizer<SharedResource> _localizer;
        protected readonly ExportHelper _exportHelper;
        protected readonly IReportService _reportService;
        protected readonly IReportParameterService _reportParametersService;
        protected readonly ISystemSettings<AMSSetting> _amsSettings;

        public PortfolioReviewBaseController(
            IAMSDueService amsDueService,
            IAMSInstructionViewModelService amsInstructionViewModelService, 
            IStringLocalizer<SharedResource> localizer,
            ExportHelper exportHelper,
            IReportService reportService,
            IReportParameterService reportParametersService,
            ISystemSettings<AMSSetting> amsSettings)
        {
            _amsDueService = amsDueService;
            _amsInstructionViewModelService = amsInstructionViewModelService;
            _localizer = localizer;
            _exportHelper = exportHelper;
            _reportService = reportService;
            _reportParametersService = reportParametersService;
            _amsSettings = amsSettings;
        }

        protected bool IsPortfolioReview => ControllerContext.RouteData.Values["controller"].ToString().ToUpper() == "PORTFOLIOREVIEW";

        protected SortDescriptor GetDefaultSort(bool familyLayout)
        {
            return new SortDescriptor() { Member = familyLayout ? "CaseNumber" : "AnnuityDueDate", SortDirection = ListSortDirection.Ascending };
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveInstruction(int dueId, string instructionType, string reason, string source, string tStamp)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var result = await _amsDueService.SaveInstruction(dueId, instructionType, reason, source, Convert.FromBase64String(tStamp ?? ""), User.GetUserName());

            return Json(new { tStamp = result, refresh = amsSettings.RecalcOnClear && string.IsNullOrEmpty(instructionType), message = _localizer["Instruction has been saved successfully."].ToString() });
        }

        [HttpPost]
        public async Task<IActionResult> GetTotals(List<int> dueIds, bool? includeServiceFee)
        {
            return Json(await _amsInstructionViewModelService.GetTotals(dueIds, includeServiceFee));
        }

        [HttpPost]
        public async Task<IActionResult> GetFamilyTotals(string familyId, List<int> dueIds, bool? includeServiceFee)
        {
            return Json(await _amsInstructionViewModelService.GetFamilyTotals(familyId, dueIds, includeServiceFee));
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> GetInstructionHistory(int dueId, bool showReason)
        {
            //hide history if using decision management
            if (await _amsDueService.IsDecisionManagementUser() && await _amsDueService.IsUseDecisionManagement(dueId))
                Guard.Against.UnAuthorizedAccess(false);

            ViewData.Model = dueId;
            ViewData["ShowReason"] = showReason;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_InstructionHistory",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> GetDecisionManagement(int dueId, string client)
        {
            var amsSettings = await _amsSettings.GetSetting();
            if (!(amsSettings.HasDecisionMgt && await _amsDueService.IsUseDecisionManagement(dueId)))
                Guard.Against.UnAuthorizedAccess(false);

            //set javascript page class
            if (this.ControllerContext.ActionDescriptor.ControllerName.ToUpper() == "INSTRUCTIONS")
                ViewData["ActivePage"] = "instructionsPage";
            else
                ViewData["ActivePage"] = "portfolioReviewPage";

            ViewData.Model = dueId;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_DecisionManagement",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public Microsoft.AspNetCore.Mvc.PartialViewResult GetPatentLicenses(int parentId)
        {
            ViewData.Model = parentId;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_PatentLicenses",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public Microsoft.AspNetCore.Mvc.PartialViewResult GetPatentProducts(int parentId)
        {
            ViewData.Model = parentId;
            ViewData["ActivePage"] = IsPortfolioReview ? "portfolioReviewPage" : "instructionsPage";

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_PatentProducts",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
        public Microsoft.AspNetCore.Mvc.PartialViewResult MarkAll()
        {
            ViewData.Model = _localizer["Mark All"].ToString();
            ViewData["ConfirmUpdate"] = _localizer["<p>All empty instructions on the current page will be updated to <strong>{0}</strong>.</p>"];
            ViewData["ConfirmClear"] = _localizer["<p>All instructions on the current page will be <strong>cleared</strong>.</p>" +
                "<p>{0} WILL NOT be notified of any previously sent instruction that will be removed.</p>" +
                "<p>Please resend any modified instruction to {0} or contact your {0} representative for details.</p>"];

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_DropDownListInstructions",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
        public Microsoft.AspNetCore.Mvc.PartialViewResult MarkFamily(string family)
        {
            ViewData.Model = $"{_localizer["Mark Family"]} ({family})";
            ViewData["ConfirmUpdate"] = _localizer["<p>All empty instructions for family: {1} on the current page will be updated to <strong>{0}</strong>.</p>"];
            ViewData["ConfirmClear"] = _localizer["<p>All instructions for family: {1} on the current page will be <strong>cleared</strong>.</p>" +
                "<p>{0} WILL NOT be notified of any previously sent instruction that will be removed.</p>" +
                "<p>Please resend any modified instruction to {0} or contact your {0} representative for details.</p>"];
            ViewData["Family"] = family;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_DropDownListInstructions",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveBatchInstructions(int[] dueIds, string instructionType, string reason, string source, string[] tStamps)
        {
            var userName = User.GetUserName();

            for (int i = 0; i < dueIds.Length; i++)
            {
                await _amsDueService.SaveInstruction(dueIds[i], instructionType, reason, source, Convert.FromBase64String(tStamps[i] ?? ""), userName);
            }

            return Json(new { message = _localizer["Instructions have been saved successfully."].ToString() });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> ExportToExcel([FromBody] TicklerExportCriteria exportCriteria)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var webLinksBaseUrl = amsSettings.ShowWeblinksInExportToExcel ? Url.Action("AMS", "WebLinks", new { area = "Shared" }, Request.Scheme) : "";
            var mapperOptions = new AMSMapperOptions(amsSettings.HasDecisionMgt, await _amsDueService.IsDecisionManagementUser(), await _amsDueService.GetUserEntityId(), User.HasRespOfficeFilter(SystemType.AMS), await _amsDueService.IsPatentScoreOn(), webLinksBaseUrl ?? "");
            var data = await _amsInstructionViewModelService.CreateViewModelForExport<TicklerExport>(exportCriteria, User.GetAMSMapperConfig(mapperOptions));

            var showClientRef = amsSettings.HasClientRef && (!IsPortfolioReview || amsSettings.PortfolioHasClientRef);
            var showCostToExpiration = !IsPortfolioReview || amsSettings.PortfolioHasCostToExpiration;
            var title = IsPortfolioReview ? _localizer["Portfolio Review"].Value : _localizer["Instructions"].Value;
            var excludeColumns = new List<string>();

            if (!showClientRef)
                excludeColumns.Add("ClientRef");

            if (!showCostToExpiration)
                excludeColumns.Add("CostToExpiration");

            if (!await _amsDueService.IsProductsOn())
                excludeColumns.Add("Products");

            if (!await _amsDueService.IsLicenseesOn())
                excludeColumns.Add("Licensees");

            if (!await _amsDueService.IsPatentScoreOn())
                excludeColumns.Add("PatentScore");

            if (!amsSettings.ShowWeblinksInExportToExcel)
                excludeColumns.Add("WebLinksUrl");

            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, title, _localizer, excludeColumns: excludeColumns);

            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), $"{title}.xlsx");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetReport([FromBody] AMSPortfolioReportCriteria criteria)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var paramId = await _reportParametersService.SaveParameter(criteria.Ids.ToDictionary(i => i[0], i => i[1]));

            try
            {
                return await _reportService.GetReport(new AMSPortfolioReportCriteriaViewModel()
                {
                    Token = criteria.Token,
                    ParameterId = paramId,
                    Sort = criteria.Sort.Member,
                    SortDirection = (int)criteria.Sort.SortDirection,
                    IncludeServiceFee = criteria.IncludeServiceFee,
                    ShowClientRef = amsSettings.HasClientRef && (!IsPortfolioReview || amsSettings.PortfolioHasClientRef),
                    ShowCostToExpiration = !IsPortfolioReview || amsSettings.PortfolioHasCostToExpiration
                }, criteria.FamilyLayout ? ReportType.AMSPortfolioReportFamily : ReportType.AMSPortfolioReport);
            }
            catch
            {
                return BadRequest(_reportService.GetErrorMessage());
            }
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CheckDecisionConflict(int dueId)
        {
            var conflicts = new List<int>();
            if (await _amsDueService.IsDecisionManagementUser())
                conflicts = await _amsDueService.GetDecisionConflicts(new List<int> { dueId });

            return Json(new { conflict = conflicts.Contains(dueId) });
        }
    }
}