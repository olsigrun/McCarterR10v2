using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessFrenchRemuneration)]
        public class IRFRValorizationRuleController : BaseController
        {
            private readonly IAuthorizationService _authService;
            private readonly IViewModelService<PatIRFRValorizationRule> _viewModelService;
            private readonly IEntityService<PatIRFRValorizationRule> _auxService;
            private readonly IStringLocalizer<SharedResource> _localizer;
            private readonly IReportService _reportService;

            private readonly string _dataContainer = "patIRFRValorizationRuleDetail";

            public IRFRValorizationRuleController(
                IAuthorizationService authService,
                IViewModelService<PatIRFRValorizationRule> viewModelService,
                IEntityService<PatIRFRValorizationRule> auxService,
                IStringLocalizer<SharedResource> localizer,
                IReportService reportService)
            {
                _authService = authService;
                _viewModelService = viewModelService;
                _auxService = auxService;
                _localizer = localizer;
                _reportService = reportService;
            }

            public async Task<IActionResult> Index()
            {
                var model = new PageViewModel()
                {
                    Page = PageType.Search,
                    PageId = "patIRFRValorizationRuleSearch",
                    Title = _localizer["Valorization Rule Search"].ToString(),
                    CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FrenchRemunerationModify)).Succeeded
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
                    PageId = "patIRFRValorizationRuleSearchResults",
                    Title = _localizer["Valorization Rule Search Results"].ToString(),
                    CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FrenchRemunerationModify)).Succeeded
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
                    var patIRFRValorizationRules = _viewModelService.AddCriteria(mainSearchFilters);
                    var result = await _viewModelService.CreateViewModelForGrid(request, patIRFRValorizationRules, "Point", "ValorizationRuleId");
                    return Json(result);
                }
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }

            private async Task<DetailPageViewModel<PatIRFRValorizationRule>> PrepareEditScreen(int id)
            {
                var viewModel = new DetailPageViewModel<PatIRFRValorizationRule>
                {
                    Detail = await GetById(id)
                };

                if (viewModel.Detail != null)
                {
                    viewModel.AddPatentAuxiliarySecurityPolicies();
                    await viewModel.ApplyDetailPagePermission(User, _authService);

                    //hide copy and email buttons
                    viewModel.CanCopyRecord = false;
                    viewModel.CanEmail = false;

                    this.AddDefaultNavigationUrls(viewModel);

                    viewModel.Container = _dataContainer;

                    viewModel.EditScreenUrl = this.Url.Action("Detail", new { id = id }); // $"{viewModel.EditScreenUrl}/{id}";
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

                PatIRFRValorizationRule detail = page.Detail;
                PageViewModel model = new PageViewModel()
                {
                    Page = PageType.Detail,
                    PageId = page.Container,
                    Title = _localizer["Valorization Rule Detail"].ToString(),
                    RecordId = detail.ValorizationRuleId,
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

            private async Task<DetailPageViewModel<PatIRFRValorizationRule>> PrepareAddScreen()
            {
                var viewModel = new DetailPageViewModel<PatIRFRValorizationRule>
                {
                    Detail = new PatIRFRValorizationRule()
                };

                viewModel.AddPatentAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                this.AddDefaultNavigationUrls(viewModel);
                viewModel.Container = _dataContainer;
                return viewModel;
            }

            [Authorize(Policy = PatentAuthorizationPolicy.FrenchRemunerationModify)]
            public async Task<IActionResult> Add(bool fromSearch = false)
            {
                if (!Request.IsAjax())
                    return RedirectToAction("Index");

                var page = await PrepareAddScreen();
                if (page.Detail == null)
                    return RedirectToAction("Index");

                PatIRFRValorizationRule detail = page.Detail;
                PageViewModel model = new PageViewModel()
                {
                    Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                    PageId = page.Container,
                    Title = _localizer["New Valorization Rule"].ToString(),
                    RecordId = detail.ValorizationRuleId,
                    PagePermission = page,
                    Data = detail,
                    FromSearch = fromSearch
                };

                return PartialView("Index", model);
            }

            [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FrenchRemunerationModify)]
            [ValidateAntiForgeryToken]
            public async Task<IActionResult> Save([FromBody] PatIRFRValorizationRule valorizationRule)
            {
                if (ModelState.IsValid)
                {
                    UpdateEntityStamps(valorizationRule, valorizationRule.ValorizationRuleId);

                    if (valorizationRule.ValorizationRuleId > 0)
                        await _auxService.Update(valorizationRule);
                    else
                        await _auxService.Add(valorizationRule);

                    return Json(valorizationRule.ValorizationRuleId);
                }
                else
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
            }

            [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FrenchRemunerationCanDelete)]
            [ValidateAntiForgeryToken]
            public async Task<IActionResult> Delete(int id, string tStamp)
            {
                var entity = await GetById(id);

                if (entity == null)
                    return new RecordDoesNotExistResult();

                entity.tStamp = Convert.FromBase64String(tStamp);
                await _auxService.Delete(entity);

                return Ok();
            }

            private async Task<PatIRFRValorizationRule> GetById(int id)
            {
                return await _auxService.QueryableList.SingleOrDefaultAsync((c => c.ValorizationRuleId == id));
            }

            [HttpGet]
            public IActionResult Print()
            {
                ViewBag.Url = Url.Action("Print");
                ViewBag.DownloadName = "Valorization Rule Print Screen";
                return View();
            }

            [HttpPost]
            public IActionResult Print([FromBody] PrintViewModel patIRFRValorizationRulePrintModel)
            {
                if (ModelState.IsValid)
                {
                    return _reportService.GetReport(patIRFRValorizationRulePrintModel, ReportType.PatIRFRValorizationRulePrintScreen).Result;
                }

                return BadRequest("Unhandled error.");
            }

            public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
            {
                return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
            }

            public async Task<IActionResult> GetValorizationRuleList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
            {
                return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, new string[] { "ValorizationRuleId", "Point", "ValorizationRule" }, requiredRelation);
            }

            [HttpGet()]
            public async Task<IActionResult> DetailLink(string id)
            {
                if (!string.IsNullOrEmpty(id))
                {
                    var entity = await _viewModelService.GetEntityByCode("Point", id);
                    if (entity == null)
                        return new RecordDoesNotExistResult();
                    else
                        return RedirectToAction(nameof(Detail), new { id = entity.ValorizationRuleId, singleRecord = true, fromSearch = true });
                }
                else
                    return RedirectToAction(nameof(Add), new { fromSearch = true });
            }
        }
}
