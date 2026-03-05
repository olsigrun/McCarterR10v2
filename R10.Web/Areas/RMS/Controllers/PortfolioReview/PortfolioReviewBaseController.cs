using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.RMS;
using R10.Core.Entities.Trademark;
using R10.Core.Exceptions;
using R10.Core.Helpers;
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
using R10.Web.Security;

namespace R10.Web.Areas.RMS.Controllers
{
    public class PortfolioReviewBaseController : BaseController
    {
        protected readonly IAuthorizationService _authService;
        protected readonly IRMSDueService _rmsDueService;
        protected readonly IStringLocalizer<SharedResource> _localizer;
        protected readonly ExportHelper _exportHelper;
        protected readonly IReportService _reportService;
        protected readonly IReportParameterService _reportParametersService;
        protected readonly ISystemSettings<RMSSetting> _rmsSettings;
        protected readonly ISystemSettings<TmkSetting> _tmkSettings;
        protected readonly IRMSDocViewModelService _rmsDocService;
        protected readonly IDocumentHelper _documentHelper;

        public PortfolioReviewBaseController(
            IAuthorizationService authService,
            IRMSDueService rmsDueService,
            IStringLocalizer<SharedResource> localizer,
            ExportHelper exportHelper,
            IReportService reportService,
            IReportParameterService reportParametersService,
            ISystemSettings<RMSSetting> rmsSettings,
            ISystemSettings<TmkSetting> tmkSettings,
            IRMSDocViewModelService rmsDocService,
            IDocumentHelper documentHelper)
        {
            _authService = authService;
            _rmsDueService = rmsDueService;
            _localizer = localizer;
            _exportHelper = exportHelper;
            _reportService = reportService;
            _reportParametersService = reportParametersService;
            _rmsSettings = rmsSettings;
            _tmkSettings = tmkSettings;
            _rmsDocService = rmsDocService;
            _documentHelper = documentHelper;
        }

        protected bool IsPortfolioReview => ControllerContext.RouteData.Values["controller"].ToString().ToUpper() == "PORTFOLIOREVIEW";
        protected SortDescriptor DefaultSort => new SortDescriptor() { Member = "DueDate", SortDirection = ListSortDirection.Ascending };

        [HttpPost]
        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, RMSInstructionDataSourceRequest instructionRequest, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var rmsSettings = await _rmsSettings.GetSetting();

                var page = request.Page;
                var pageSize = request.PageSize <= 0 ? 20 : request.PageSize;
                var sort = DefaultSort;

                if (request.Sorts.Any())
                    sort = request.Sorts.FirstOrDefault();

                var total = instructionRequest.Total;
                var instructableIds = new List<int>();

                if (instructionRequest.Ids != null && instructionRequest.Ids.Any())
                    instructableIds = instructionRequest.Ids.ToList();

                IEnumerable<int> dueIds = new List<int>();

                //Service Fee option
                //var includeServiceFee = mainSearchFilters.GetServiceFeeOption(rmsSettings.HasServiceFee);

                //Moving between pages will use instructionRequest.Ids to get page data
                //Resorting will get new ids refreshing the search results
                if (!instructionRequest.IsPaging || !instructableIds.Any() || total < instructableIds.Count())
                {
                    var rmsDue = _rmsDueService.InstructableList.AddCriteria(mainSearchFilters);

                    dueIds = await rmsDue.AddSort(sort).Select(d => d.DDId).ToListAsync();
                    total = dueIds.Count();
                    instructableIds = dueIds.Skip((page - 1) * pageSize).Take(pageSize).ToList();
                }

                var tmkSettings = await _tmkSettings.GetSetting();
                var isProductsOn = tmkSettings.IsProductsOn;
                var isLicenseesOn = tmkSettings.IsLicenseesOn;
                var canAccessCostEstimator = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CanAccessCostEstimator)).Succeeded;

                var data = await _rmsDueService.InstructableList
                                .Where(d => instructableIds.Any(dueId => dueId == d.DDId))
                                .AddSort(sort)
                                .ProjectTo<RMSInstructionViewModel>(new {
                                    isProductsOn = isProductsOn,
                                    isLicenseesOn = isLicenseesOn,
                                    userId = canAccessCostEstimator ? User.GetUserIdentifier() : ""
                                })
                                .ToListAsync();

                //Required Documents
                var defaultRequiredDocs = await _rmsDocService.GetDefaultRequiredDocs();

                foreach (var row in data)
                {
                    var needsRequiredDocs = false;
                    var hasRequiredDocs  = false;
                    if (row.RMSDueDocs.Any())
                    {
                        needsRequiredDocs = row.RMSDueDocs.Any(doc => doc.IsRequired && !doc.IsUploaded);
                        hasRequiredDocs = row.RMSDueDocs.Any(doc => doc.IsRequired);
                    }

                    if (!needsRequiredDocs)
                    {
                        needsRequiredDocs = defaultRequiredDocs.Any(s => !row.RMSDueDocs.Any(doc => doc.DocId == s.DocId) &&
                                                        (string.IsNullOrEmpty(s.Country) || s.Country == row.Country) &&
                                                        (string.IsNullOrEmpty(s.CaseType) || s.CaseType == row.CaseType) &&
                                                        s.ActionType.ToLower() == row.ActionType.ToLower() &&
                                                        (string.IsNullOrEmpty(s.ActionDue) || s.ActionDue == row.ActionDue)
                                                    );
                        hasRequiredDocs = needsRequiredDocs ? needsRequiredDocs : hasRequiredDocs;
                    }
                    row.NeedsRequiredDocs = needsRequiredDocs;
                    row.HasRequiredDocs = hasRequiredDocs;
                };

                var result = new CPiDataSourceResult()
                {
                    Data = data,
                    Total = total,
                    Ids = dueIds.ToArray()
                };

                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveInstruction(int dueId, string instructionType, string reason, string source, string tStamp)
        {
            //validate required docs
            var requiredDocs = await _rmsDocService.GetDueDocs(dueId, true);
            if (requiredDocs.Any())
                throw new Exception(_localizer["Please upload required documents before submitting an instruction."]);

            var result = await _rmsDueService.SaveInstruction(dueId, instructionType, reason, source, Convert.FromBase64String(tStamp ?? ""), User.GetUserName());
            return Json(new { dueId = result.DueId, tStamp = result.tStamp, message = _localizer["Instruction has been saved successfully."].ToString() });
        }

        //[HttpPost]
        //public async Task<IActionResult> GetTotals(List<int> dueIds, bool? includeServiceFee)
        //{
        //    return Json(await _amsInstructionViewModelService.GetTotals(dueIds, includeServiceFee));
        //}

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> GetInstructionHistory(int dueId, bool showReason)
        {
            //TODO: DECISION MANAGEMENT??
            ////hide history if using decision management
            //if (await _amsDueService.IsDecisionManagementUser() && await _amsDueService.IsUseDecisionManagement(dueId))
            //    Guard.Against.UnAuthorizedAccess(false);

            ViewData.Model = dueId;
            ViewData["ShowReason"] = showReason;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_InstructionHistory",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        //TODO: DECISION MANAGEMENT??
        //[HttpPost, Authorize(Policy = RMSAuthorizationPolicy.DecisionMaker)]
        //[ValidateAntiForgeryToken]
        //public async Task<PartialViewResult> GetDecisionManagement(int dueId, string client)
        //{
        //    var amsSettings = await _amsSettings.GetSetting();
        //    if (!(amsSettings.HasDecisionMgt && await _amsDueService.IsUseDecisionManagement(dueId)))
        //        Guard.Against.UnAuthorizedAccess(false);

        //    //set javascript page class
        //    if (this.ControllerContext.ActionDescriptor.ControllerName.ToUpper() == "INSTRUCTIONS")
        //        ViewData["ActivePage"] = "instructionsPage";
        //    else
        //        ViewData["ActivePage"] = "portfolioReviewPage";

        //    ViewData.Model = dueId;

        //    return new PartialViewResult()
        //    {
        //        ViewName = "_DecisionManagement",
        //        ViewData = ViewData,
        //        TempData = TempData
        //    };
        //}


        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public Microsoft.AspNetCore.Mvc.PartialViewResult GetTrademarkLicenses(int tmkId)
        {
            ViewData.Model = tmkId;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_TrademarkLicenses",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.DecisionMaker)]
        [ValidateAntiForgeryToken]
        public Microsoft.AspNetCore.Mvc.PartialViewResult GetTrademarkProducts(int tmkId)
        {
            ViewData.Model = tmkId;
            ViewData["ActivePage"] = IsPortfolioReview ? "rmsPortfolioReviewPage" : "rmsInstructionsPage";

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_TrademarkProducts",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [Authorize(Policy = RMSAuthorizationPolicy.DecisionMaker)]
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

        public async Task<IActionResult> GetInstructionHistoryData([DataSourceRequest] DataSourceRequest request, int id)
        {
            var model = await _rmsDueService.InstrxChangeLogList.Where(l => l.DueId == id)
                                .ProjectTo<RMSInstrxChangeLogViewModel>()
                                .ToListAsync();
            return Json(model.ToDataSourceResult(request));
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> ExportToExcel([FromBody] TicklerExportCriteria exportCriteria)
        {
            var rmsSettings = await _rmsSettings.GetSetting();
            var tmkSettings = await _tmkSettings.GetSetting();
            //var mapperOptions = new RMSMapperOptions(rmsSettings.HasDecisionMgt, await _amsDueService.IsDecisionManagementUser(), await _amsDueService.GetUserEntityId(), User.HasRespOfficeFilter(SystemType.RMS));
            //var data = await _amsInstructionViewModelService.CreateViewModelForExport<TicklerExport>(exportCriteria, User.GetRMSMapperConfig(mapperOptions));

            var isProductsOn = tmkSettings.IsProductsOn;
            var isLicenseesOn = tmkSettings.IsLicenseesOn;
            var dueIds = exportCriteria.Ids.ToList();
            var data = await _rmsDueService.InstructableList
                                .Where(d => exportCriteria.Ids.Contains(d.DDId))
                                .AddSort(exportCriteria.Sort)
                                .ProjectTo<TicklerExport>(new {
                                    isProductsOn = isProductsOn,
                                    isLicenseesOn = isLicenseesOn,
                                    rowDelim = rmsSettings.ReportExcelRecordDelimiter,
                                    colDelim = rmsSettings.ReportExcelFieldDelimiter
                                })
                                .ToListAsync();

            //var showClientRef = rmsSettings.HasClientRef && (!IsPortfolioReview || rmsSettings.PortfolioHasClientRef);
            //var showCostToExpiration = !IsPortfolioReview || rmsSettings.PortfolioHasCostToExpiration;
            var title = IsPortfolioReview ? _localizer["Portfolio Review"].Value : _localizer["Instructions"].Value;
            var excludeColumns = new List<string>();

            //if (!showClientRef)
            //    excludeColumns.Add("ClientRef");

            //if (!showCostToExpiration)
            //    excludeColumns.Add("CostToExpiration");

            if (!isProductsOn)
                excludeColumns.Add("Products");

            if (!isLicenseesOn)
                excludeColumns.Add("Licensees");

            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, title, _localizer,
                                                    imageColumnSuffix: "ImageFile",
                                                    imageRootFolder: _documentHelper.GetDocumentBasePath(),
                                                    excludeColumns: excludeColumns);

            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), $"{title}.xlsx");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetReport([FromBody] RMSPortfolioReportCriteria criteria)
        {
            var paramId = await _reportParametersService.SaveParameter(criteria.Ids.ToList());

            try
            {
                return await _reportService.GetReport(new RMSPortfolioReportCriteriaViewModel()
                {
                    Token = criteria.Token,
                    ParameterId = paramId,
                    Sort = criteria.Sort.Member,
                    SortDirection = (int)criteria.Sort.SortDirection,
                    ShowClientRef = false
                }, ReportType.RMSPortfolioReport);
            }
            catch
            {
                return BadRequest(_reportService.GetErrorMessage());
            }
        }

        //TODO: DECISION MANAGEMENT??
        //[HttpPost, Authorize(Policy = RMSAuthorizationPolicy.DecisionMaker)]
        //[ValidateAntiForgeryToken]
        //public async Task<IActionResult> CheckDecisionConflict(int dueId)
        //{
        //    var conflicts = new List<int>();
        //    if (await _amsDueService.IsDecisionManagementUser())
        //        conflicts = await _amsDueService.GetDecisionConflicts(new List<int> { dueId });

        //    return Json(new { conflict = conflicts.Contains(dueId) });
        //}

        //Required Documents
        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> GetDocuments(int dueId)
        {
            ViewData.Model = await _rmsDocService.GetDueDocs(dueId);

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_DocsManagement",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveDocument(int dueId, int docId, int act, bool val, string tStamp)
        {
            if (dueId == 0 || docId == 0 || act == 0)
                return BadRequest(_localizer["Unable to save the record."]);

            var result = await _rmsDocService.SaveDocument(dueId, docId, act, val, User.GetUserName(), System.Convert.FromBase64String(tStamp ?? ""));

            return Json(new { tStamp = result, message = _localizer["Document has been updated."].ToString() });
        }


        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> GetDocumentUploadLogs(int dueId)
        {
            ViewData.Model = dueId;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_DocumentUploadLogs",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [Authorize(Policy = RMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> DocumentUploadLogsRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var model = await _rmsDocService.GetDueDocUploadLogs(id);
            return Json(model.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_rmsDueService.InstructableList.ProjectTo<ClientListViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetInstructionTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_rmsDueService.InstructableList.ProjectTo<RMSInstructionTypeViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_rmsDueService.InstructableList.ProjectTo<CountryLookupViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_rmsDueService.InstructableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetTmkPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_rmsDueService.TrademarkList, request, property, text, filterType, requiredRelation);
        }
    }
}