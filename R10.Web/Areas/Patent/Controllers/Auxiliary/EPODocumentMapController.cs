using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services;
using R10.Core;
using R10.Core.Exceptions;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessAuxiliary)]
    public class EPODocumentMapController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatEPODocumentMap> _viewModelService;
        private readonly IParentEntityService<PatEPODocumentMap,PatEPODocumentMapGuide> _epoDocMap;
        private readonly IStringLocalizer<PatentResource> _localizer;
        private readonly IMapper _mapper;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "epoDocumentMapDetail";

        public EPODocumentMapController(
            IAuthorizationService authService, 
            IViewModelService<PatEPODocumentMap> viewModelService, 
            IParentEntityService<PatEPODocumentMap, PatEPODocumentMapGuide> epoDocMap,
            IStringLocalizer<PatentResource> localizer,
            IMapper mapper,
            IReportService reportService)
        {
            _authService = authService;
            _viewModelService = viewModelService;
            _epoDocMap = epoDocMap;
            _localizer = localizer;
            _mapper = mapper;
            _reportService = reportService;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "epoDocumentMapSearch",
                Title = _localizer["EPO Document Map Search"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                PageId = "epoDocumentMapSearchResults",
                Title = _localizer["EPO Document Map Search Results"].ToString(),
                CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryModify)).Succeeded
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
                var mappings = _epoDocMap.QueryableList;
                if (mainSearchFilters.Count > 0)
                {
                    var guideFileName = mainSearchFilters.FirstOrDefault(f => f.Property == "GuideFileName");
                    if (guideFileName != null)
                    {
                        mappings = mappings.Where(w => w.MapGuides != null && w.MapGuides.Any(a => !string.IsNullOrEmpty(a.GuideFileName) && EF.Functions.Like(a.GuideFileName, guideFileName.Value)));
                        mainSearchFilters.Remove(guideFileName);
                    }
                }
                mappings = _viewModelService.AddCriteria(mappings, mainSearchFilters);

                var result = await _viewModelService.CreateViewModelForGrid(request, mappings, "MapName", "MapId");
                return Json(result);
            }

            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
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
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["EPO Document Map Detail"].ToString(),
                RecordId = detail.MapId,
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
            ViewBag.DownloadName = "EPO Document Map Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PrintViewModel patAreaPrintModel)
        {
            throw new NotImplementedException();
            //if (ModelState.IsValid)
            //{
            //    return _reportService.GetReport(patAreaPrintModel, ReportType.PatAreaPrintScreen).Result;
            //}            

            //return BadRequest("Unhandled error.");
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
                Title = _localizer["New EPO Document Map"].ToString(),
                RecordId = detail.MapId,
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
            var entity = await _epoDocMap.GetByIdAsync(id);

            if (entity == null)
                return new RecordDoesNotExistResult();

            entity.tStamp = Convert.FromBase64String(tStamp);
            await _epoDocMap.Delete(entity);

            return Ok();
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatEPODocumentMap ePODocumentMap)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(ePODocumentMap, ePODocumentMap.MapId);

                if (ePODocumentMap.MapId > 0)
                    await _epoDocMap.Update(ePODocumentMap);
                else
                    await _epoDocMap.Add(ePODocumentMap);

                return Json(ePODocumentMap.MapId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var ePODocumentMap = await _epoDocMap.GetByIdAsync(id);
            if (ePODocumentMap == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = ePODocumentMap.CreatedBy, dateCreated = ePODocumentMap.DateCreated, updatedBy = ePODocumentMap.UpdatedBy, lastUpdate = ePODocumentMap.LastUpdate, tStamp = ePODocumentMap.tStamp });
        }
                
        private async Task<DetailPageViewModel<PatEPODocumentMap>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatEPODocumentMap>();
            viewModel.Detail = await _epoDocMap.GetByIdAsync(id);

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

        private async Task<DetailPageViewModel<PatEPODocumentMap>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatEPODocumentMap>();
            viewModel.Detail = new PatEPODocumentMap();

            viewModel.AddPatentAuxiliarySecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        public async Task<IActionResult> GuidesRead([DataSourceRequest] DataSourceRequest request, int mapId)
        {
            var result = (await _epoDocMap.ChildService.QueryableList.Where(ca => ca.MapId == mapId).OrderBy(o => o.OrderOfEntry).ToListAsync()).ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> GuidesUpdate(int mapId,
            [Bind(Prefix = "updated")]IEnumerable<PatEPODocumentMapGuide> updated,
            [Bind(Prefix = "new")]IEnumerable<PatEPODocumentMapGuide> added,
            [Bind(Prefix = "deleted")]IEnumerable<PatEPODocumentMapGuide> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                if (added.Any())
                {
                    var startIndex = 0;
                    try
                    {
                        startIndex = await _epoDocMap.ChildService.QueryableList.Where(d => d.MapId == mapId).MaxAsync(m => m.OrderOfEntry);
                    }
                    catch { }
                    startIndex += 1;

                    foreach (var item in added.AsEnumerable().Reverse())
                    {
                        item.OrderOfEntry = startIndex++;
                    }
                }

                await _epoDocMap.ChildService.Update(mapId, User.GetUserName(),updated,added,deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                _localizer["Mapping has been saved successfully."].ToString() :
                _localizer["Mappings have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryCanDelete)]
        public async Task<IActionResult> GuideDelete([Bind(Prefix = "deleted")] PatEPODocumentMapGuide deleted)
        {
            if (deleted.GuideId > 0)
            {
                await _epoDocMap.ChildService.Update(deleted.MapId, User.GetUserName(), new List<PatEPODocumentMapGuide>(), new List<PatEPODocumentMapGuide>(), new List<PatEPODocumentMapGuide>() { deleted });
                return Ok(new { success = _localizer["Mapping has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> GuideReorder([DataSourceRequest] DataSourceRequest request, int id, int newIndex)
        {
            var userName = User.GetUserName();

            var mapGuide = await _epoDocMap.ChildService.QueryableList.SingleOrDefaultAsync(m => m.GuideId == id);
            if (mapGuide == null) throw new NoRecordPermissionException();
                       
            int mapId = mapGuide.MapId;
            int oldIndex = mapGuide.OrderOfEntry;
                        
            List<PatEPODocumentMapGuide> mapGuides = new List<PatEPODocumentMapGuide>();
            if (oldIndex > newIndex)
            {
                mapGuides = await _epoDocMap.ChildService.QueryableList.Where(d => d.MapId == mapId && d.OrderOfEntry >= newIndex && d.OrderOfEntry < oldIndex).ToListAsync();
                mapGuides.ForEach(d => d.OrderOfEntry = d.OrderOfEntry + 1);
            }
            else
            {
                mapGuides = await _epoDocMap.ChildService.QueryableList.Where(d => d.MapId == mapId && d.OrderOfEntry <= newIndex && d.OrderOfEntry > oldIndex).ToListAsync();
                mapGuides.ForEach(d => d.OrderOfEntry = d.OrderOfEntry - 1);
            }
            mapGuide.OrderOfEntry = newIndex;
            mapGuides.Add(mapGuide);

            await _epoDocMap.ChildService.Update(mapId, userName, mapGuides, new List<PatEPODocumentMapGuide>(), new List<PatEPODocumentMapGuide>());

            return Ok(new { success = _localizer["Mapping has been updated successfully."].ToString() });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_epoDocMap.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetGuideFileNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_epoDocMap.ChildService.QueryableList, request, property, text, filterType, new string[] { "GuideId", "GuideFileName" }, requiredRelation);
        }

        [HttpGet()]
        public IActionResult DetailLink(int? id)
        {
            if (id > 0)
            {
                return RedirectToAction(nameof(Detail), new { id = id, singleRecord = true, fromSearch = true });
            }
            else
            {
                return RedirectToAction(nameof(Add), new { fromSearch = true });
            }
        }
    }
}