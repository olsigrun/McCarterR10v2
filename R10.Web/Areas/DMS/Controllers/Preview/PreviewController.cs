using R10.Web.Helpers;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Core.Entities.DMS;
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
using R10.Web.Areas.DMS.ViewModels;
using Microsoft.EntityFrameworkCore;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Newtonsoft.Json;
using R10.Web.Services.DocumentStorage;
using R10.Core.Identity;
using R10.Core.Entities.Shared;

namespace R10.Web.Areas.DMS.Controllers.Review
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessPreview)]
    public class PreviewController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IDisclosureService _disclosureService;
        private readonly IDisclosurePreviewViewModelService _disclosurePreviewViewModelService;
        private readonly IDMSPreviewService _previewService;
        private readonly IChildEntityService<Disclosure, DMSKeyword> _keywordService;
        private readonly IClientService _clientService;
        private readonly IAttorneyService _attorneyService;
        //private readonly IEntityService<PatInventor> _patInventorService;
        private readonly IPatInventorService _patInventorService;
        private readonly IOwnerService _ownerService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;    
        private readonly ISystemSettings<Core.Entities.Patent.PatSetting> _patSettings;
        private readonly ExportHelper _exportHelper;
        private readonly ISystemSettings<DMSSetting> _settings;

        public PreviewController(
            IAuthorizationService authService,
            IDisclosureService disclosureService,
            IDisclosurePreviewViewModelService disclosurePreviewViewModelService,
            IDMSPreviewService previewService,
            IChildEntityService<Disclosure, DMSKeyword> keywordService,
            IClientService clientService,
            IAttorneyService attorneyService,
            //IEntityService<PatInventor> patInventorService,
            IPatInventorService patInventorService,
            IOwnerService ownerService,
            IStringLocalizer<SharedResource> localizer,
            IReportService reportService,            
            ISystemSettings<Core.Entities.Patent.PatSetting> patSettings,            
            ExportHelper exportHelper,
            ISystemSettings<DMSSetting> settings
            )
        {
            _authService = authService;
            _disclosureService = disclosureService;
            _disclosurePreviewViewModelService = disclosurePreviewViewModelService;
            _previewService = previewService;          
            _keywordService = keywordService;
            _clientService = clientService;
            _attorneyService = attorneyService;
            _patInventorService = patInventorService;
            _ownerService = ownerService;
            _localizer = localizer;
            _reportService = reportService;

            _patSettings = patSettings;
            _exportHelper = exportHelper;
            _settings = settings;
        }

        private IQueryable<Disclosure> DisclosuresForPreview => _disclosureService.ForPreviewList;


        public async Task<IActionResult> Index()
        {
            ////redirect decision makers to IPDecisionCentral
            //if (User.ShowIPDecisionCentral())
            //    return RedirectToAction("DMS", "IPDecisionCentral", new { area = "" });

            var model = new DMSPreviewPageViewModel()
            {
                Page = PageType.Search,
                PageId = "dmsDisclosurePreview",
                Title = _localizer["Disclosure Preview"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = false,
                IsPreviewer = (await _disclosureService.GetUserPreviewerId(User.GetEntityFilterType())) > 0,
                IsFullModify = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new DMSPreviewPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "dmsDisclosurePreviewResults",
                Title = _localizer["Disclosure Preview"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = false,
                IsPreviewer = (await _disclosureService.GetUserPreviewerId(User.GetEntityFilterType())) > 0,
                IsFullModify = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded
            };
            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var userPreviewerType = User.GetEntityFilterType();
                var userPreviewerId = await _disclosureService.GetUserPreviewerId(userPreviewerType);
                var disclosures = _disclosurePreviewViewModelService.AddCriteria(this.DisclosuresForPreview, mainSearchFilters, userPreviewerType, userPreviewerId);
                var result = await _disclosurePreviewViewModelService.CreateViewModelForGrid(request, disclosures, userPreviewerType, userPreviewerId, User.GetUserIdentifier());
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }
                     
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks(int dmsId, string remarks, string tStamp)
        {            
            var disclosure = new Disclosure()
            {
                DMSId = dmsId,
                Remarks = remarks,
                tStamp = Convert.FromBase64String(tStamp)
            };
            UpdateEntityStamps(disclosure, dmsId);
            var result = await _disclosureService.UpdateRemarks(disclosure);
            return Json(new { tStamp = result, message = _localizer["Remarks has been saved successfully."].ToString() });
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SavePreview(DMSPreview preview)
        {
            UpdateEntityStamps(preview, preview.DMSPreviewId);
            var result = await _previewService.Update(preview);
            return Json(new { 
                DMSPreviewId = result.DMSPreviewId, 
                PreviewerType = (int)result.PreviewerType, 
                PreviewerId = result.PreviewerId, 
                tStamp = result.tStamp, 
                statusChanged = result.statusChanged,
                message = _localizer["Preview has been saved successfully."].ToString() 
            });
        }

        [ValidateAntiForgeryToken]
        public async Task<PartialViewResult> GetPreviewHistory(int dmsId)
        {            
            ViewData.Model = dmsId;

            return new PartialViewResult()
            {
                ViewName = "_GridPreviewHistory",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [ValidateAntiForgeryToken]
        public async Task<PartialViewResult> GetStatusHistory(int dmsId)
        {
            //TODO: AUTHORIZE?
            //UPDATE: USE AuthorizeAttribute with CanAccessReview Policy
            //if (!(await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.Reviewer)).Succeeded)
            //    Guard.Against.UnAuthorizedAccess((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded);

            ViewData.Model = dmsId;

            return new PartialViewResult()
            {
                ViewName = "_GridStatusHistory",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [ValidateAntiForgeryToken]
        public async Task<PartialViewResult> GetRecommendationHistory(int dmsId)
        {
            //TODO: AUTHORIZE?
            //UPDATE: USE AuthorizeAttribute with CanAccessReview Policy
            //if (!(await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.Reviewer)).Succeeded)
            //    Guard.Against.UnAuthorizedAccess((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded);

            ViewData.Model = dmsId;

            return new PartialViewResult()
            {
                ViewName = "_GridRecommendationHistory",
                ViewData = ViewData,
                TempData = TempData
            };
        }
        
        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Disclosure Preview Print Screen";
            return View();
        }

        //[HttpPost]
        //public IActionResult Print([FromBody] DMSPreviewPrintViewModel dmsReviewPrintModel)
        //{
        //    if (ModelState.IsValid)
        //    {
        //        return _reportService.GetReport(dmsReviewPrintModel, ReportType.DMSReviewPrintScreen).Result;
        //    }

        //    return BadRequest("Unhandled error.");
        //}

        [HttpPost()]
        public async Task<IActionResult> ExportToExcel(string mainSearchFiltersJSON, string hiddenColumns)
        {
            var userPreviewerType = User.GetEntityFilterType();
            var userPreviewerId = await _disclosureService.GetUserPreviewerId(userPreviewerType);
            // convert json array to search filter class object            
            var mainSearchFilters = JsonConvert.DeserializeObject<List<QueryFilterViewModel>>(mainSearchFiltersJSON);
            var disclosures = _disclosurePreviewViewModelService.AddCriteria(this.DisclosuresForPreview, mainSearchFilters, userPreviewerType, userPreviewerId);
            var data = disclosures.ProjectTo<DMSPreviewExportViewModel>().ToList();

            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "List", _localizer, true, "", null, 50, false, null);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), "DisclosurePreviewList.xlsx");
        }

        public async Task<IActionResult> PreviewHistoryGridRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = await _disclosureService.GetPreviews(dmsId).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> StatusHistoryGridRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = await _disclosureService.GetStatusHistory(dmsId).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> RecommendationHistoryGridRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = await _disclosureService.GetRecommendationHistory(dmsId).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        #region Workflow
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CheckWorkflow(int dmsId, string triggerType)
        {
            if (ModelState.IsValid)
            {
                var settings = await _settings.GetSetting();
                if (!settings.IsWorkflowOn) return Ok();

                var workFlowActions = await _disclosureService.CheckWorkflowAction(dmsId, triggerType);
                var qeSetupIds = new List<(int qeSetupId, bool canPreview, bool includeAttachments, QuickEmailOptOutSetting qeSetting)>();
                if (workFlowActions.Count > 0)
                {
                    foreach (var act in workFlowActions)
                    {
                        if (act.ActionTypeId == (int)WorkflowActionType.SendEmail)
                        {
                            var qeOptOutSetting = QuickEmailOptOutSetting.None;

                            switch (triggerType)
                            {
                                case "statuschanged":
                                    var disclosure = await _disclosureService.GetByIdAsync(dmsId);
                                    if (!string.IsNullOrEmpty(disclosure.DisclosureStatus) && disclosure.DisclosureStatus == "Draft")
                                        qeOptOutSetting = QuickEmailOptOutSetting.DMSNewDisclosure;
                                    break;
                                case "newdiscussion":
                                    qeOptOutSetting = QuickEmailOptOutSetting.DMSNewDiscussion;
                                    break;
                                case "discussionreply":
                                    qeOptOutSetting = QuickEmailOptOutSetting.DMSDiscussionReply;
                                    break;
                                default:
                                    break;

                            }
                            qeSetupIds.Add((act.ActionValueId, act.Preview, act.IncludeAttachments, qeOptOutSetting));
                        }
                    }
                }
                var success = _localizer[""].ToString();
                return Ok(new { success = success, sendEmail = true, isAutoEmail = true, qeSetupIds = JsonConvert.SerializeObject(qeSetupIds) });
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        public async Task<IActionResult> SendAutoEmail(int dmsId, int qeSetupId, bool sendImmediately, bool includeAttachments = false, QuickEmailOptOutSetting quickEmailOptOutSetting = QuickEmailOptOutSetting.None)
        {
            var disclosure = await _disclosureService.GetByIdAsync(dmsId);
            var qeParam = new QuickEmailScreenParameterViewModel
            {
                QESetupId = qeSetupId,
                SystemType = SystemTypeCode.DMS,
                ScreenCode = "Dms-QEmail",
                ParentScreenName = ScreenName.DmsDisclosure,
                ParentKey = "DMSId",
                ParentId = dmsId,
                ParentTable = "D",
                IncludeImages = true,
                RoleLink = $"D,{dmsId}",
                SharePointDocLibrary = SharePointDocLibrary.DMS,
                SharePointDocLibraryFolder = SharePointDocLibraryFolder.DMS,
                SharePointRecKey = disclosure.DisclosureNumber,
                SendImmediately = sendImmediately,
                AutoAttachImages = includeAttachments,
                QuickEmailOptOutSetting = quickEmailOptOutSetting
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
        }
        #endregion

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(DisclosuresForPreview, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(DisclosuresForPreview.Select(s => new ClientListViewModel { ClientID = s.Client.ClientID, ClientCode = s.Client.ClientCode, ClientName = s.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetOwnerList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(DisclosuresForPreview.Select(s => new OwnerListViewModel { OwnerID = s.Owner.OwnerID, OwnerCode = s.Owner.OwnerCode, OwnerName = s.Owner.OwnerName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(DisclosuresForPreview.Select(s => new AttorneyListViewModel { AttorneyID = s.Attorney.AttorneyID, AttorneyCode = s.Attorney.AttorneyCode, AttorneyName = s.Attorney.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetKeywordList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_keywordService.QueryableList.Where(k => DisclosuresForPreview.Any(d => d.DMSId == k.DMSId)), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetInventorList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var inventors = _patInventorService.QueryableList;            
            var list = await inventors.Where(i => i.DisclosureInventors.Any(di => DisclosuresForPreview.Any(d => d.DMSId == di.DMSId))).Select(s => new { Inventor = s.Inventor }).OrderBy(s => s.Inventor).ToListAsync();
            return Json(list);
        }       
    }
}