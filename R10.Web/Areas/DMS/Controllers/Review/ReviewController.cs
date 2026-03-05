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
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessReview)]
    public class ReviewController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IDisclosureService _disclosureService;
        private readonly IDisclosureReviewViewModelService _disclosureReviewViewModelService;
        private readonly IDMSReviewService _reviewService;
        private readonly IEntityService<DMSRating> _ratingService;
        private readonly IChildEntityService<Disclosure, DMSKeyword> _keywordService;
        private readonly IClientService _clientService;
        private readonly IAttorneyService _attorneyService;
        //private readonly IEntityService<PatInventor> _patInventorService;
        private readonly IPatInventorService _patInventorService;
        private readonly IOwnerService _ownerService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;
        private readonly IActionDueService<DMSActionDue, DMSDueDate> _actionDueService;
        private readonly IParentEntityService<DMSActionType, DMSActionParameter> _actionTypeService;
        private readonly IDMSValuationMatrixService _valuationMatrixService;
        private readonly IDocumentStorage _documentStorageService;
        private readonly IPatInventorAppAwardUpdateService _appAwardService;
        private readonly ISystemSettings<Core.Entities.Patent.PatSetting> _patSettings;
        private readonly ExportHelper _exportHelper;
        private readonly ISystemSettings<DMSSetting> _settings;


        public ReviewController(
            IAuthorizationService authService,
            IDisclosureService disclosureService,
            IDisclosureReviewViewModelService disclosureReviewViewModelService,
            IDMSReviewService reviewService,
            IEntityService<DMSRating> ratingService,
            IChildEntityService<Disclosure, DMSKeyword> keywordService,
            IClientService clientService,
            IAttorneyService attorneyService,
            //IEntityService<PatInventor> patInventorService,
            IPatInventorService patInventorService,
            IOwnerService ownerService,
            IStringLocalizer<SharedResource> localizer,
            IReportService reportService,
            IActionDueService<DMSActionDue, DMSDueDate> actionDueService,
            IParentEntityService<DMSActionType, DMSActionParameter> actionTypeService,
            IDMSValuationMatrixService valuationMatrixService,
            IDocumentStorage documentStorageService,
            IPatInventorAppAwardUpdateService appAwardService,
            ISystemSettings<Core.Entities.Patent.PatSetting> patSettings,            
            ExportHelper exportHelper,
            ISystemSettings<DMSSetting> settings
            )
        {
            _authService = authService;
            _disclosureService = disclosureService;
            _disclosureReviewViewModelService = disclosureReviewViewModelService;
            _reviewService = reviewService;
            _ratingService = ratingService;
            _keywordService = keywordService;
            _clientService = clientService;
            _attorneyService = attorneyService;
            _patInventorService = patInventorService;
            _ownerService = ownerService;
            _localizer = localizer;
            _reportService = reportService;

            _actionDueService = actionDueService;
            _actionTypeService = actionTypeService;

            _valuationMatrixService = valuationMatrixService;
            _documentStorageService = documentStorageService;

            _appAwardService = appAwardService;
            _patSettings = patSettings;
            _exportHelper = exportHelper;

            _settings = settings;
        }

        private IQueryable<Disclosure> DisclosuresForReview => _disclosureService.ForReviewList;


        public async Task<IActionResult> Index()
        {
            //redirect decision makers to IPDecisionCentral
            if (User.ShowIPDecisionCentral())
                return RedirectToAction("DMS", "IPDecisionCentral", new { area = "" });

            var model = new DMSReviewPageViewModel()
            {
                Page = PageType.Search,
                PageId = "dmsDisclosureReview",
                Title = _localizer["Disclosure Review"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = false,
                IsReviewer = (await _disclosureService.GetUserReviewerId(User.GetEntityFilterType())) > 0,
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
            var model = new DMSReviewPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "dmsDisclosureReviewResults",
                Title = _localizer["Disclosure Review"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = false,
                IsReviewer = (await _disclosureService.GetUserReviewerId(User.GetEntityFilterType())) > 0,
                IsFullModify = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded,
                Ratings = await _ratingService.QueryableList.Select(r => new DMSRatingViewModel()
                {
                    RatingId = r.RatingId,
                    Rating = r.Rating,
                    RatingValue = r.RatingValue
                }).OrderBy(r => r.RatingValue).ToListAsync()
            };
            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var userReviewerType = User.GetEntityFilterType();
                var userReviewerId = await _disclosureService.GetUserReviewerId(userReviewerType);
                var disclosures = _disclosureReviewViewModelService.AddCriteria(this.DisclosuresForReview, mainSearchFilters, userReviewerType, userReviewerId);
                var result = await _disclosureReviewViewModelService.CreateViewModelForGrid(request, disclosures, userReviewerType, userReviewerId, User.GetUserIdentifier());
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        //[HttpPost, Authorize(Policy = DMSAuthorizationPolicy.Reviewer)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRating(DMSReview review)
        {
            UpdateEntityStamps(review, review.DMSReviewId);
            var result = await _reviewService.Update(review);
            return Json(new { DMSReviewId = result.DMSReviewId, ReviewerType = (int)result.ReviewerType, ReviewerId = result.ReviewerId, tStamp = result.tStamp, message = _localizer["Rating has been saved successfully."].ToString() });
        }
                
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks(int dmsId, string remarks, string tStamp)
        {
            //DMS has no remarks-only role. 
            //Inventors can no longer edit remarks  when disclosure is for review.
            //REVIEWERS AND FULLMDOFIY CAN UPDATE REMARKS
            //UPDATE: USE AuthorizeAttribute with CanAccessReview Policy 
            //if (!(await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.Reviewer)).Succeeded)
            //        Guard.Against.UnAuthorizedAccess((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded);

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
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> EditRecommendation(string recommendation)
        {
            //REVIEWERS AND FULLMDOFIY CAN UPDATE RECOMMENDATION
            //UPDATE: USE AuthorizeAttribute with CanAccessReview Policy 
            //if (!(await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.Reviewer)).Succeeded)
            //    Guard.Against.UnAuthorizedAccess((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded);

            ViewData.Model = recommendation;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_ComboBoxRecommendation",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRecommendation(int dmsId, string recommendation, string tStamp)
        {
            //REVIEWERS AND FULLMDOFIY CAN UPDATE RECOMMENDATION
            //UPDATE: USE AuthorizeAttribute with CanAccessReview Policy
            //if (!(await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.Reviewer)).Succeeded)
            //    Guard.Against.UnAuthorizedAccess((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded);

            var disclosure = new Disclosure()
            {
                DMSId = dmsId,
                Recommendation = recommendation,
                tStamp = Convert.FromBase64String(tStamp)
            };
            UpdateEntityStamps(disclosure, dmsId);
            var result = await _disclosureService.UpdateRecommendation(disclosure);

            var isInventorAwardOn = (await _patSettings.GetSetting()).IsInventorAwardOn;
            if (isInventorAwardOn)
            {
                await _appAwardService.UpdateInventorDMSAwards(disclosure.DMSId, false, User.GetUserName());
            }
            return Json(new { tStamp = result.tStamp, isSendEmail = result.IsSendEmail, message = _localizer["Recommendation has been saved successfully."].ToString() });
        }

        [ValidateAntiForgeryToken]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> GetStatusHistory(int dmsId)
        {
            //TODO: AUTHORIZE?
            //UPDATE: USE AuthorizeAttribute with CanAccessReview Policy
            //if (!(await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.Reviewer)).Succeeded)
            //    Guard.Against.UnAuthorizedAccess((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded);

            ViewData.Model = dmsId;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_GridStatusHistory",
                ViewData = ViewData,
                TempData = TempData
            };
        }

        [ValidateAntiForgeryToken]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> GetRecommendationHistory(int dmsId)
        {
            //TODO: AUTHORIZE?
            //UPDATE: USE AuthorizeAttribute with CanAccessReview Policy
            //if (!(await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.Reviewer)).Succeeded)
            //    Guard.Against.UnAuthorizedAccess((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded);

            ViewData.Model = dmsId;

            return new Microsoft.AspNetCore.Mvc.PartialViewResult()
            {
                ViewName = "_GridRecommendationHistory",
                ViewData = ViewData,
                TempData = TempData
            };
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

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Disclosure Review Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] DMSReviewPrintViewModel dmsReviewPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(dmsReviewPrintModel, ReportType.DMSReviewPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [HttpPost()]
        public async Task<IActionResult> ExportToExcel(string mainSearchFiltersJSON, string hiddenColumns)
        {
            var userReviewerType = User.GetEntityFilterType();
            var userReviewerId = await _disclosureService.GetUserReviewerId(userReviewerType);
            // convert json array to search filter class object            
            var mainSearchFilters = JsonConvert.DeserializeObject<List<QueryFilterViewModel>>(mainSearchFiltersJSON);
            var disclosures = _disclosureReviewViewModelService.AddCriteria(this.DisclosuresForReview, mainSearchFilters, userReviewerType, userReviewerId);
            var data = disclosures.ProjectTo<DMSReviewExportViewModel>().ToList();

            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "List", _localizer, true, "", null, 50, false, null);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), "DisclosureReviewList.xlsx");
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

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(DisclosuresForReview, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(DisclosuresForReview.Select(s => new ClientListViewModel { ClientID = s.Client.ClientID, ClientCode = s.Client.ClientCode, ClientName = s.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetOwnerList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(DisclosuresForReview.Select(s => new OwnerListViewModel { OwnerID = s.Owner.OwnerID, OwnerCode = s.Owner.OwnerCode, OwnerName = s.Owner.OwnerName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(DisclosuresForReview.Select(s => new AttorneyListViewModel { AttorneyID = s.Attorney.AttorneyID, AttorneyCode = s.Attorney.AttorneyCode, AttorneyName = s.Attorney.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetKeywordList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_keywordService.QueryableList.Where(k => DisclosuresForReview.Any(d => d.DMSId == k.DMSId)), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetInventorList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var inventors = _patInventorService.QueryableList;            
            var list = await inventors.Where(i => i.DisclosureInventors.Any(di => DisclosuresForReview.Any(d => d.DMSId == di.DMSId))).Select(s => new { Inventor = s.Inventor }).OrderBy(s => s.Inventor).ToListAsync();
            return Json(list);
        }

        #region Valuation Matrix
        public async Task<IActionResult> ValuationSpreadSheetGrid_Read([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            /*Note on how valuation works
             * 2 cases: Rating system of the valuation category is either Numeric Range or not;
             *  If rating system is Numeric Range, only Value/Weight and Remarks are editable;
             *  If rating system is not Numeric Range, only Rating and Remarks are editable; Value/Weight is coming from Value column in Valuation Matrix aux page;  
             */

            var userId = User.GetUserIdentifier();
            var reviewerId = await _disclosureService.GetUserReviewerId(User.GetEntityFilterType());
            var userReviewerType = User.GetEntityFilterType();
            var isFullModify = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded;

            //var result = await _disclosureService.GetValuations(dmsId)
            //                    .Where(v => isFullModify || (v.ReviewerId == reviewerId && v.ReviewerType == userReviewerType))
            //                    .ProjectTo<DMSValuationViewModel>().ToListAsync();                       
            var result = await _disclosureService.GetValuations(dmsId)
                                .Where(v => isFullModify || (v.ReviewerId == reviewerId && v.ReviewerType == userReviewerType))
                                .ProjectTo<DMSValuationSpreadSheetViewModel>(new
                                {
                                    userReviewerType = (int)userReviewerType,
                                    userReviewerId = reviewerId,
                                    userId = userId
                                }).ToListAsync();
           
            if (isFullModify)
            {
                var temp = result.Where(d => d.UserId == userId).ToList();
                temp.AddRange(result.Where(d => d.UserId != userId).ToList());
                result = temp;
            }

            if (reviewerId > 0 || isFullModify)
            {
                try
                {
                    //Generate/add valuation matrix which is still active and has active/inUse rates
                    var addValuationList = _valuationMatrixService.DMSValuationMatrixRates
                                        .Where(m => m.DMSValuationMatrix.ActiveSwitch && m.InUse && (m.DMSValuationMatrix.RatingSystem.ToUpper() != "NUMERIC RANGE" || string.IsNullOrEmpty(m.DMSValuationMatrix.RatingSystem))
                                        )
                                        .Select(d => new { d.ValId }).Distinct()
                                        .AsEnumerable()
                                        .Where(d => (!result.Any() || !result.Any(r => r.ValId == d.ValId && ((reviewerId > 0 && !isFullModify) || (isFullModify && r.UserId == userId)) )))
                                        .Select(m => new DMSValuation()
                                        {
                                            DMSValId = 0,
                                            DMSId = dmsId,
                                            ReviewerId = (reviewerId > 0 && !isFullModify) ? reviewerId : (isFullModify) ? 0 : 0,
                                            ReviewerType = (reviewerId > 0 && !isFullModify) ? userReviewerType : (isFullModify) ? CPiEntityType.None : CPiEntityType.None,
                                            ValId = m.ValId,
                                            UserId = userId
                                        }).Distinct().ToList();

                    addValuationList.AddRange(_valuationMatrixService.DMSValuationMatrixRates
                                    .Where(m => m.DMSValuationMatrix.ActiveSwitch && m.InUse && m.DMSValuationMatrix.RatingSystem.ToUpper() == "NUMERIC RANGE")
                                    .Select(d => new { d.ValId, d.RateId }).Distinct()
                                    .AsEnumerable()
                                    .Where(d => (!result.Any() || !result.Any(r => r.ValId == d.ValId && ((reviewerId > 0 && !isFullModify) || (isFullModify && r.UserId == userId)) )))
                                    .Select(m => new DMSValuation()
                                    {
                                        DMSValId = 0,
                                        DMSId = dmsId,
                                        ReviewerId = (reviewerId > 0 && !isFullModify) ? reviewerId : (isFullModify) ? 0 : 0,
                                        ReviewerType = (reviewerId > 0 && !isFullModify) ? userReviewerType : (isFullModify) ? CPiEntityType.None : CPiEntityType.None,
                                        ValId = m.ValId,
                                        RateId = m.RateId,
                                        UserId = userId
                                    }).Distinct().ToList());

                    if (addValuationList.Count > 0)
                    {
                        foreach (var valuation in addValuationList)
                        {
                            UpdateEntityStamps(valuation, valuation.DMSValId);
                            await _reviewService.UpdateValuation(valuation);
                        }

                        //Refresh result before return
                        if (!isFullModify)
                        {
                            result = await _disclosureService.GetValuations(dmsId)
                                        .Where(v => v.ReviewerId == reviewerId && v.ReviewerType == userReviewerType)
                                        .ProjectTo<DMSValuationSpreadSheetViewModel>(new
                                        {
                                            userReviewerType = (int)userReviewerType,
                                            userReviewerId = reviewerId,
                                            userId = userId
                                        }).ToListAsync();
                        }
                        else if (isFullModify)
                        {
                            var temp = await _disclosureService.GetValuations(dmsId)                                        
                                        .ProjectTo<DMSValuationSpreadSheetViewModel>(new
                                        {
                                            userReviewerType = (int)userReviewerType,
                                            userReviewerId = reviewerId,
                                            userId = userId
                                        }).ToListAsync();

                            result = temp.Where(d => d.UserId == userId).ToList();
                            result.AddRange(temp.Where(d => d.UserId != userId).ToList());
                        }
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                }
            }

            if (result.Count > 0)
            {
                foreach (var valuation in result)
                {
                    if (string.IsNullOrEmpty(valuation.ReviewerName))
                    {
                        valuation.ReviewerName = await _disclosureService.GetCPiUserName(valuation.UserId);
                    }
                }
            }

            return Json(result.ToDataSourceResult(request));
        }

        [HttpPost]
        public async Task<IActionResult> ValuationSpreadSheetGrid_Submit([FromBody] List<DMSValuationSpreadSheetViewModel> updated)
        {
            if (updated != null && ModelState.IsValid)
            {
                foreach (var item in updated)
                {
                    DMSValuation entity = new DMSValuation
                    {
                        DMSValId = item.DMSValId,
                        DMSId = item.DMSId,
                        ReviewerType = item.ReviewerType,
                        ReviewerId = item.ReviewerId,
                        RateId = item.RateId,
                        RatingDate = item.RatingDate,
                        Remarks = item.Remarks,
                        Weight = item.Weight
                    };

                    UpdateEntityStamps(entity, entity.DMSValId);
                    await _reviewService.UpdateValuation(entity);

                    item.RatingDate = entity.LastUpdate;
                }
            }
            return Json(updated);
        }
        #endregion
    }
}