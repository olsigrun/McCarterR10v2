using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers.Auxiliary
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessInventorAwardAuxiliary)]
    public class InventorAwardCriteriaController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatInventorAwardType> _viewModelService;
        private readonly IEntityService<PatInventorAwardType> _auxService;
        private readonly IClientService _clientService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "patInventorAwardCriteriaDetail";

        public InventorAwardCriteriaController(IAuthorizationService authService, IViewModelService<PatInventorAwardType> viewModelService, IEntityService<PatInventorAwardType> auxService,
            IClientService clientService,
            IReportService reportService, IStringLocalizer<SharedResource> localizer)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _auxService = auxService;
            _clientService = clientService;
            _localizer = localizer;
            _reportService = reportService;
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessAuxiliary)]
        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patInventorAwardCriteriaSearch",
                Title = _localizer["Inventor Award Criteria Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded
                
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
                PageId = "patInventorAwardCriteriaSearchResults",
                Title = _localizer["Inventor Award Criteria Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded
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
                var clientCriteria = mainSearchFilters.FirstOrDefault(c => c.Property == "ClientId");
                if(clientCriteria == null)
                {
                    var awardTypes = _viewModelService.AddCriteria(mainSearchFilters);
                    var result = await _viewModelService.CreateViewModelForGrid(request, awardTypes, "AwardTypeId", "AwardTypeId");
                    return Json(result);
                }
                else
                {
                    mainSearchFilters.Remove(clientCriteria);
                    var awardTypes = _viewModelService.AddCriteria(mainSearchFilters);
                    awardTypes = awardTypes.Where(c=>(","+c.ClientIds+",").Contains("," + clientCriteria.Value +","));
                    var result = await _viewModelService.CreateViewModelForGrid(request, awardTypes, "AwardTypeId", "AwardTypeId");
                    return Json(result);
                }
                
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(string id)
        {
            if (id != null && id.Length > 0)
            {
                var entity = await _viewModelService.GetEntityByCode("AwardTypeId", id);
                if (entity == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = entity.AwardTypeId, singleRecord = true, fromSearch = true });
            }
            else
                return RedirectToAction(nameof(Add), new { fromSearch = true });
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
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
            if (detail.BasedOn.Equals("Filing") || detail.BasedOn.Equals("Issue") || detail.BasedOn.Equals("Disclosure"))
                ViewBag.CriteriaFor = "APP";
            else if (detail.BasedOn.Equals("Submission"))
                ViewBag.CriteriaFor = "DMS";
            else if (detail.BasedOn.Equals("Recommendation"))
                ViewBag.CriteriaFor = "REC";
            else
                ViewBag.CriteriaFor = "";

            ViewBag.BasedOn = page.Detail.BasedOn;

            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Inventor Award Criteria Detail"].ToString(),
                RecordId = detail.AwardTypeId,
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
            ViewBag.DownloadName = "Inventor Award Criteria Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PatInventorAwardTypePrintViewModel patInventorAwardTypePrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(patInventorAwardTypePrintModel, ReportType.PatInventorAwardCriteriaPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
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
                Title = _localizer["New Inventor Award Criteria"].ToString(),
                RecordId = detail.AwardTypeId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryCanDelete)]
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

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatInventorAwardType inventorAwardType)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(inventorAwardType, inventorAwardType.AwardTypeId);
                if (inventorAwardType.Clients != null)
                    inventorAwardType.ClientIds = string.Join(",", inventorAwardType.Clients);

                if (inventorAwardType.AwardTypeId > 0)
                    await _auxService.Update(inventorAwardType);
                else
                    await _auxService.Add(inventorAwardType);

                return Json(inventorAwardType.AwardTypeId);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var inventorAwardType = await _auxService.GetByIdAsync(id);
            if (inventorAwardType == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = inventorAwardType.CreatedBy, dateCreated = inventorAwardType.DateCreated, updatedBy = inventorAwardType.UpdatedBy, lastUpdate = inventorAwardType.LastUpdate, tStamp = inventorAwardType.tStamp });
        }

        private async Task<DetailPageViewModel<PatInventorAwardType>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatInventorAwardType>();
            viewModel.Detail = await _auxService.GetByIdAsync(id);
            viewModel.Detail.Clients = viewModel.Detail.ClientIds?.Split(",")?.Select(Int32.Parse)?.ToArray();

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentAuxiliarySecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;
            }
            return viewModel;
        }

        private async Task<DetailPageViewModel<PatInventorAwardType>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatInventorAwardType>();
            viewModel.Detail = new PatInventorAwardType();

            viewModel.AddPatentAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_auxService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public IActionResult GetBasedOnList(string property, string text, FilterType filterType)
        {
            var list = Enum.GetValues(typeof(AwardTypeBasedOn)).Cast<AwardTypeBasedOn>().Select(a => new { BasedOn = a.ToString() }).ToList();
            if (!User.IsInSystem(SystemType.DMS))
            {
                list.Remove(list.First(c=>c.BasedOn.Equals("Submission")));
                list.Remove(list.First(c => c.BasedOn.Equals("Recommendation")));
            }

            return Json(list);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var awardTypes = _auxService.QueryableList;
            var clientIds = string.Join(",", awardTypes.Where(c=>!string.IsNullOrEmpty(c.ClientIds)).Select(c => c.ClientIds).ToArray()).Split(",").Distinct().Select(Int32.Parse);
            return await GetPicklistData(_clientService.QueryableList.Where(c=> clientIds.Contains(c.ClientID)).Select(s => new ClientListViewModel { ClientID = s.ClientID, ClientCode = s.ClientCode, ClientName = s.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        public enum AwardTypeBasedOn
        {
            Filing,
            Issue,
            Disclosure,
            Submission,
            Recommendation,
        }
    }
}