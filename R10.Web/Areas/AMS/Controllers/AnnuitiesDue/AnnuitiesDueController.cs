using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Core.Entities.Shared;
using Newtonsoft.Json;

namespace R10.Web.Areas.AMS.Controllers
{
    //USE AMSAuthorizationPolicy.RegularUser ON ACTIONS THAT REQUIRES IT
    //DECISION MAKERS NEED ACCESS TO GetPicklistData
    //[Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.CanAccessSystem)]
    public class AnnuitiesDueController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IAMSDueService _amsDueService;
        private readonly IAMSDueViewModelService _amsDueViewModelService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        private readonly string _dataContainer = "annuitiesDueDetail";

        public AnnuitiesDueController(
            IAuthorizationService authService, 
            IAMSDueService amsDueService,
            IAMSDueViewModelService amsDueViewModelService,
            IStringLocalizer<SharedResource> localizer,
            IReportService reportService,
            ISystemSettings<AMSSetting> amsSettings)
        {
            _authService = authService;
            _amsDueService = amsDueService;
            _amsDueViewModelService = amsDueViewModelService;
            _localizer = localizer;
            _reportService = reportService;
            _amsSettings = amsSettings;
        }

        protected IQueryable<AMSDue> AnnuitiesDue => _amsDueService.QueryableList;

        [Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
        public IActionResult Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "annuitiesDueSearch",
                Title = _localizer["Annuities Due Search"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = true
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpGet()]
        [Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        [HttpPost]
        [Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
        [ValidateAntiForgeryToken]
        public IActionResult Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "annuitiesDueSearchResults",
                Title = _localizer["Annuities Due Search Results"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }

        [Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var outstandingOnly = mainSearchFilters.FirstOrDefault(f => f.Property == "OutstandingOnly");
                if (outstandingOnly != null)
                    mainSearchFilters.Remove(outstandingOnly);

                var annuitiesDue = await _amsDueService.GetAnnuities(outstandingOnly != null);
                annuitiesDue = _amsDueViewModelService.AddCriteria(mainSearchFilters, annuitiesDue);
                var result = await _amsDueViewModelService.CreateViewModelForGrid(request, annuitiesDue);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        //TODO: NEEDED? 
        //EXPORT TO EXCEL STILL WORKS EVEN IF COMMENTED OUT
        //[HttpPost()]
        //[Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
        //public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        //{
        //    var fileContents = Convert.FromBase64String(base64);
        //    return File(fileContents, contentType, fileName);
        //}

        private async Task<DetailPageViewModel<AMSDueDetailViewModel>> PrepareEditScreen(int id)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var mapper = User.GetAMSMapperConfig(new AMSMapperOptions(amsSettings.HasDecisionMgt, await _amsDueService.IsDecisionManagementUser(), await _amsDueService.GetUserEntityId(), User.HasRespOfficeFilter(SystemType.AMS), await _amsDueService.IsPatentScoreOn()));
            var viewModel = new DetailPageViewModel<AMSDueDetailViewModel>();
            viewModel.Detail = await _amsDueViewModelService.CreateViewModel<AMSDueDetailViewModel>(id, mapper);

            if (viewModel.Detail != null)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.AMS);
                viewModel.AddAMSSecurityPolicies(hasRespOfficeFilter);
                if (hasRespOfficeFilter)
                {
                    await viewModel.ApplyDetailPagePermission(User, viewModel.Detail.CPIClientCode, _authService);
                }
                else
                {
                    await viewModel.ApplyDetailPagePermission(User, _authService);
                }

                //hide copy button
                viewModel.CanCopyRecord = false;

                //disable edit
                viewModel.CanAddRecord = false;
                viewModel.CanEditRecord = false;
                viewModel.CanDeleteRecord = false;

                this.AddDefaultNavigationUrls(viewModel);

                //disable edit
                // viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{id}";
                viewModel.Container = _dataContainer;

                //search screen and delete confirmation urls
                viewModel.SearchScreenUrl = Url.Action("Index");
                //viewModel.DeleteConfirmationUrl = Url.DeleteConfirmWithCodeLink();
            }
            return viewModel;
        }

        [HttpGet()]
        [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
        public IActionResult DetailLink(int id)
        {
            if (id > 0)
            {
                return RedirectToAction(nameof(Detail), new { id = id, singleRecord = true, fromSearch = true });
            }
            else
            {
                return RedirectToAction("Index");
            }
        }

        [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                Guard.Against.NoRecordPermission(!Request.IsAjax());
                return RedirectToAction("Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Annuity Due Detail"].ToString(),
                RecordId = id,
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

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Annuities Due Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] AMSAnnuityDuePrintScreenCriteriaViewModel amsAnnuityDuePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(amsAnnuityDuePrintModel, ReportType.AMSAnnuitiesDuePrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [HttpPost, Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> MarkDeleted(int dueId, bool ignoreRecord, string tStamp)
        {
            var result = await _amsDueService.MarkDeleted(dueId, ignoreRecord, Convert.FromBase64String(tStamp), User.GetUserName());
            return Json(new { tStamp = result, message = _localizer["Record has been saved successfully."].ToString() });
        }

        public async Task<IActionResult> GetInstructionHistoryData([DataSourceRequest] DataSourceRequest request, int id)
        {
            var model = await _amsDueService.InstrxChangeLogList.Where(l => l.DueID == id)
                                .ProjectTo<AMSInstrxChangeLogViewModel>()
                                .ToListAsync();
            return Json(model.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GetDecisionManagementData([DataSourceRequest] DataSourceRequest request, int id)
        {
            var clientId = await _amsDueService.QueryableList.Where(d => d.DueID == id)
                                              .Select(d => !User.IsAMSIntegrated() || d.AMSMain.CountryApplication == null ?
                                                        d.AMSMain.Client.ClientID :
                                                        d.AMSMain.CountryApplication.Invention.Client.ClientID)
                                              .FirstOrDefaultAsync();
            var decisionMakers = _amsDueService.GetDecisionMakers(clientId);
            var decisions = _amsDueService.InstrxDecisionMgtList.Where(d => d.DueID == id);
            var model = from cc in decisionMakers
                        join d in decisions on cc.ContactID equals d.ContactID into decisionMgt
                        from dm in decisionMgt.DefaultIfEmpty()
                                select new AMSInstrxDecisionMgtViewModel()
                                {
                                    DueID = id,
                                    ContactID = cc.ContactID,
                                    ContactName = cc.Contact.ContactName,
                                    ClientInstruction = dm.AMSInstrxType.ClientDescription ?? "",
                                    ClientInstructionDate = dm.ClientInstructionDate,
                                    ClientInstrxRemarks = dm.ClientInstrxRemarks ?? "",
                                    InstructionType = new AMSInstructionTypeViewModel()
                                    {
                                        InstructionType = dm.ClientInstructionType ?? "",
                                        ClientDescription = dm.AMSInstrxType.ClientDescription ?? ""
                                    },
                                    UpdatedBy = dm.UpdatedBy,
                                    tStamp = dm.tStamp
                                };

            if (request.Sorts[0].Member == "InstructionType")
                request.Sorts[0].Member = "ClientInstruction";

            return Json(model.ToDataSourceResult(request));
        }

        [Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> UpdateDecisionManagementData([Bind(Prefix = "updated")] IEnumerable<AMSInstrxDecisionMgtViewModel> updated)
        {
            if (updated.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var instructions = updated.Select(u => new AMSInstrxDecisionMgt()
                {
                    DueID = u.DueID,
                    ContactID = u.ContactID,
                    ClientInstructionType = u.InstructionType?.InstructionType ?? "",
                    tStamp = u.tStamp,
                    UpdatedBy = User.GetUserName()
                }).ToList();
                await _amsDueService.SaveDecisionMgtInstructions(instructions);

                var success = updated.Count() == 1 ?
                    _localizer["Instruction has been saved successfully."].ToString() :
                    _localizer["Instructions have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(AnnuitiesDue, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(AnnuitiesDue.ProjectTo<ClientListViewModel>(User.GetAMSMapperConfig()).Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(AnnuitiesDue.ProjectTo<AttorneyListViewModel>(User.GetAMSMapperConfig()).Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(AnnuitiesDue.ProjectTo<CountryLookupViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetInstructionTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(AnnuitiesDue.ProjectTo<AMSInstructionTypeViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCPIInstructionTypeList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(AnnuitiesDue.Select(d => new 
            {
                CPIInstructionType = (d.CPIInstructionType ?? ""),
                ClientDescription = (d.CPIInstructionType ?? "")
            }).Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> Email(int id)
        {
            var amsDue = await _amsDueService.QueryableList.Where(d => d.DueID == id).Select(d => new { AnnID = d.AnnID, CPIClientCode = d.AMSMain.CPIClientCode }).FirstOrDefaultAsync();
            var canEmail = amsDue != null && (User.IsAdmin() || !(User.HasRespOfficeFilter(SystemType.AMS) ? (await _authService.AuthorizeAsync(User, amsDue.CPIClientCode, AMSAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.LimitedRead)).Succeeded));

            if (!canEmail)
                throw new NoRecordPermissionException();

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.AMS,
                ScreenCode = "Due-QEMail",
                ParentScreenName = ScreenName.AmsDue,
                ParentKey = "DueId",
                ParentId = id,
                IncludeImages = false,
                RoleLink = amsDue.AnnID.ToString(),
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "A", screenCode = "Due-QEMail", parentScreenName = ScreenName.AmsDue, parentId = id, parentKey = "DueId", roleLink = amsDue.AnnID }); 
        }
    }
}