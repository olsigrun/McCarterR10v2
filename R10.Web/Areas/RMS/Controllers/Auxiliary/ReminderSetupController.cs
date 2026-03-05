using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.RMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.RMS;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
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
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using Kendo.Mvc.Extensions;
using AutoMapper;
using R10.Core.Entities.DMS;

namespace R10.Web.Areas.RMS.Controllers.Auxiliary
{
    [Area("RMS"), Authorize(Policy = RMSAuthorizationPolicy.CanAccessAuxiliary)]
    public class ReminderSetupController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<RMSReminderSetup> _viewModelService;
        private readonly IRMSReminderSetupService _auxService;
        private readonly ITmkCountryLawService _countryLawService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;
        private readonly IMapper _mapper;

        private readonly string _dataContainer = "rmsReminderSetupDetail";

        public ReminderSetupController(
            IAuthorizationService authService, 
            IViewModelService<RMSReminderSetup> viewModelService,
            IRMSReminderSetupService auxService,
            ITmkCountryLawService countryLawService,
            IStringLocalizer<SharedResource> localizer, 
            IReportService reportService,
            IMapper mapper)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _auxService = auxService;
            _countryLawService = countryLawService;
            _localizer = localizer;
            _reportService = reportService;
            _mapper = mapper;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "rmsReminderSetupSearch",
                Title = _localizer["Reminder Setup Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                PageId = "rmsReminderSetupSearchResults",
                Title = _localizer["Reminder Setup Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                var queryable = _auxService.QueryableList;
                var hasRequiredDocs = mainSearchFilters.FirstOrDefault(f => f.Property == "HasRequiredDocs");

                if (hasRequiredDocs != null && bool.Parse(hasRequiredDocs.Value))
                {
                    queryable = queryable.Where(r => r.RMSReminderSetupDocs.Any());
                    mainSearchFilters.Remove(hasRequiredDocs);
                }

                queryable = _viewModelService.AddCriteria(queryable, mainSearchFilters);

                var result = await _viewModelService.CreateViewModelForGrid<RMSReminderSetupViewModel>(request, queryable, "Country", "SetupId");
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private async Task<DetailPageViewModel<RMSReminderSetupViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<RMSReminderSetupViewModel>
            {
                Detail = await _auxService.QueryableList
                                        .Where(s => s.SetupId == id)
                                        .ProjectTo<RMSReminderSetupViewModel>()
                                        .SingleOrDefaultAsync()
            };

            if (viewModel.Detail != null)
            {
                viewModel.AddRMSAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                //TODO: PRINT SCREEN REPORT
                viewModel.CanPrintRecord = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.EditScreenUrl = this.Url.Action("Detail", new { id = id });
                viewModel.SearchScreenUrl = this.Url.Action("Index");
            }
            return viewModel;
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false)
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
                Title = _localizer["Reminder Setup Detail"].ToString(),
                RecordId = detail.SetupId,
                SingleRecord = singleRecord || !Request.IsAjax(),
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

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }

        private async Task<DetailPageViewModel<RMSReminderSetupViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<RMSReminderSetupViewModel>
            {
                Detail = new RMSReminderSetupViewModel()
            };

            viewModel.AddRMSAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        [Authorize(Policy = RMSAuthorizationPolicy.AuxiliaryModify)]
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
                Title = _localizer["New Reminder Setup"].ToString(),
                RecordId = detail.SetupId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] RMSReminderSetup reminderSetup)
        {
            if (ModelState.IsValid)
            {
                //validate country-casetype
                if (!string.IsNullOrEmpty(reminderSetup.Country) && !string.IsNullOrEmpty(reminderSetup.CaseType) &&
                    !await _countryLawService.TmkCountryLaws.AnyAsync(c => c.Country == reminderSetup.Country && c.CaseType == reminderSetup.CaseType))
                    return new JsonBadRequest(_localizer["Country/CaseType is not valid."]);

                UpdateEntityStamps(reminderSetup, reminderSetup.SetupId);

                if (reminderSetup.SetupId > 0)
                    await _auxService.Update(reminderSetup);
                else
                    await _auxService.Add(reminderSetup);

                return Json(reminderSetup.SetupId);
            }
            else
                return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost, Authorize(Policy = RMSAuthorizationPolicy.AuxiliaryCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var entity = await _auxService.GetByIdAsync(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _auxService.Delete(entity);

            return Ok();
        }

        public async Task<IActionResult> RequiredDocsRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _auxService.ChildService.QueryableList
                                    .Where(p => p.SetupId == id)
                                    .ProjectTo<RMSReminderSetupDocViewModel>()
                                    .ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = RMSAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> RequiredDocsUpdate(int setupId,
            [Bind(Prefix = "updated")] IEnumerable<RMSReminderSetupDocViewModel> updated,
            [Bind(Prefix = "new")] IEnumerable<RMSReminderSetupDocViewModel> added,
            [Bind(Prefix = "deleted")] IEnumerable<RMSReminderSetupDocViewModel> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.AuxiliaryCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _auxService.ChildService.Update(setupId, User.GetUserName(), _mapper.Map<List<RMSReminderSetupDoc>>(updated), _mapper.Map<List<RMSReminderSetupDoc>>(added), _mapper.Map<List<RMSReminderSetupDoc>>(deleted));
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                _localizer["Required Document has been saved successfully."].ToString() :
                _localizer["Required Documents have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = RMSAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> RequiredDocsDelete([Bind(Prefix = "deleted")] RMSReminderSetupDoc deleted)
        {
            if (deleted.SetUpDocId > 0)
            {
                await _auxService.ChildService.Update(deleted.SetupId, User.GetUserName(), new List<RMSReminderSetupDoc>(), new List<RMSReminderSetupDoc>(), new List<RMSReminderSetupDoc>() { deleted });
                return Ok(new { success = _localizer["Required Document has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var reminderSetup = await _auxService.GetByIdAsync(id);
            if (reminderSetup == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = reminderSetup.CreatedBy, dateCreated = reminderSetup.DateCreated, updatedBy = reminderSetup.UpdatedBy, lastUpdate = reminderSetup.LastUpdate, tStamp = reminderSetup.tStamp });
        }

        //TODO: PRINT SCREEN REPORT
        //[HttpGet]
        //public IActionResult Print()
        //{
        //    ViewBag.Url = Url.Action("Print");
        //    ViewBag.DownloadName = "Reminder Setup Print Screen";
        //    return View();
        //}

        //[HttpPost]
        //public IActionResult Print([FromBody] PrintViewModel model)
        //{
        //    if (ModelState.IsValid)
        //    {
        //        return _reportService.GetReport(model, ReportType.RMSReminderSetupPrintScreen).Result;
        //    }

        //    return BadRequest("Unhandled error.");
        //}

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }
    }
}
