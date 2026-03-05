using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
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
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
    public class PTOActionMappingController : BaseController
    {

        private readonly IRTSPTOActionMappingService _mappingService;
        private readonly IFormIFWService _formIFWService;
        private readonly IAuthorizationService _authService;
        private readonly IStringLocalizer<PTOActionMappingResource> _localizer;

        public PTOActionMappingController(IRTSPTOActionMappingService mappingService,
                                          IFormIFWService formIFWService,
                                          IAuthorizationService authService,
                                          IStringLocalizer<PTOActionMappingResource> localizer)
        {
            _mappingService = mappingService;
            _formIFWService = formIFWService;
            _authService = authService;
            _localizer = localizer;
        }

        public IActionResult Index()
        {
            //only CPI admins can access this screen
            if (!User.IsSuper())
                return BadRequest();

            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patPTOActionMapSearch",
                Title = _localizer["PTO Action Mapping Search"].ToString(),
                CanAddRecord = false,
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public  async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "patPTOActionMapSearchResults",
                Title = _localizer["PTO Action Mapping Search Results"].ToString(),
                CanAddRecord = false,
                GridPageSize = 10
            };
            var permission = new DetailPagePermission();
            permission.AddPatentSecurityPolicies();
            await permission.ApplyDetailPagePermission(User, _authService);
            model.PagePermission = permission;

            return PartialView("Index", model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            // (fsn) sorry, albeit inefficient but have to do this (toListAsync) to minimize changes in structures
            //var sources = AddCriteria(_mappingService.RTSMapActionDueSources, mainSearchFilters);
            var sources = await AddCriteria(_mappingService.RTSMapActionDueSources, mainSearchFilters).ToListAsync();

            // mark those that have Azure AI/Form Recognizer (Form Extract) links
            var ifwDocs = await _formIFWService.GetPLMapInfo();
            sources.Each(s => {
                var ifw = ifwDocs.Find(i => i.MapSourceId == s.MapSourceId);
                if (ifw != null)
                {
                    s.FormExtractLink = ifw.FormExtractLink;
                }
            });

            var result = await sources.ToDataSourceResultAsync(request);
            return Json(result);

        }

        public async Task<IActionResult> GetEntryScreen() {
            var model = new PageViewModel { GridPageSize = 10 };
            var permission = new DetailPagePermission();
            permission.AddPatentSecurityPolicies();
            await permission.ApplyDetailPagePermission(User, _authService);
            model.PagePermission = permission;
            return PartialView("_MappingEntry", model);
        }

        public async Task<IActionResult> MappingsRead([DataSourceRequest] DataSourceRequest request, string mapSearchAction)
        {
            var mapDues = _mappingService.RTSMapActionDues.Where(d=> d.MapSearchAction== mapSearchAction);
            var result = await mapDues.ToDataSourceResultAsync(request);
            return Json(result);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> MappingsUpdate([DataSourceRequest] DataSourceRequest request, string mapSearchAction, string mapCountry,
                   [Bind(Prefix = "updated")]IList<RTSMapActionDue> updatedMappings,
                   [Bind(Prefix = "new")]IList<RTSMapActionDue> newMappings)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            var notNewMappings = newMappings.Where(n => n.MapDueId > 0); 
            if (notNewMappings.Any()) {
                updatedMappings.AddRange(notNewMappings);
            }

            newMappings = newMappings.Where(n => n.MapDueId == 0).ToList();
            foreach (var item in updatedMappings)
            {
                UpdateEntityStamps(item, item.MapDueId);
            }
            foreach (var item in newMappings)
            {
                item.MapSearchAction = mapSearchAction;
                item.MapCountry = mapCountry;
                //item.IncludeDisplay = item.IncludeDisplay ?? false;
                //item.IncludeCompare = item.IncludeCompare ?? false;
                //item.IncludeUpdate = item.IncludeUpdate ?? false;
                UpdateEntityStamps(item, item.MapDueId);
            }
            if (updatedMappings.Any() || newMappings.Any())
                await _mappingService.MappingsUpdate(updatedMappings, newMappings);

            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> MappingDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] RTSMapActionDue deletedMapping)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            UpdateEntityStamps(deletedMapping, deletedMapping.MapDueId);
            await _mappingService.MappingDelete(deletedMapping);
            return Ok();
        }

        public async Task<IActionResult> ActionsToCloseRead([DataSourceRequest] DataSourceRequest request, int mapSourceId)
        {
            var actions = _mappingService.RTSMapActionsClose.Where(a => a.MapSourceId == mapSourceId)
                                         .Select(c => new RTSMapActionClose
                                         {
                                             MapCloseId = c.MapCloseId,
                                             MapSourceId = c.MapSourceId,
                                             CloseSourceId = c.CloseSourceId,
                                             MapSearchAction = c.ActionSource.MapSearchAction,
                                             tStamp = c.tStamp
                                         });
            var result = await actions.ToDataSourceResultAsync(request);
            return Json(result);
        }
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionsToCloseUpdate([DataSourceRequest] DataSourceRequest request, int mapSourceId,
                   [Bind(Prefix = "updated")]IList<RTSMapActionClose> updatedMappings,
                   [Bind(Prefix = "new")]IList<RTSMapActionClose> newMappings)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            var notNewMappings = newMappings.Where(n => n.MapCloseId > 0);
            if (notNewMappings.Any())
            {
                updatedMappings.AddRange(notNewMappings);
            }

            newMappings = newMappings.Where(n => n.MapCloseId == 0).ToList();
            foreach (var item in updatedMappings)
            {
                item.MapSourceId = mapSourceId;
                UpdateEntityStamps(item, item.MapCloseId);
            }
            foreach (var item in newMappings)
            {
                item.MapSourceId = mapSourceId;
                UpdateEntityStamps(item, item.MapCloseId);
            }
            if (updatedMappings.Any() || newMappings.Any())
                await _mappingService.ActionToCloseUpdate(updatedMappings, newMappings);

            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionToCloseDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] RTSMapActionClose deletedMapping)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            UpdateEntityStamps(deletedMapping, deletedMapping.MapCloseId);
            await _mappingService.ActionToCloseDelete(deletedMapping);
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var sources = _mappingService.RTSMapActionDueSources;
            return Json(await QueryHelper.GetPicklistDataAsync(sources, property, text, filterType, requiredRelation));
        }

        public async Task<IActionResult> GetMappedInfoList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            return await GetPicklistData(_mappingService.RTSMapActionDues, request, property, text, filterType);
        }

        public async Task<IActionResult> GetActionTypes(string mapCountry)
        {
            var actionTypes =  _mappingService.PatActionTypes.Where(t => (string.IsNullOrEmpty(t.Country) || t.Country == mapCountry) && (t.CDueId==0 || t.CDueId==null));
            var list = await actionTypes.Select(t => t.ActionType).Distinct().OrderBy(t => t).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetActionParameters(string mapCountry,string actionType)
        {
            var actionParameters = _mappingService.PatActionParameters.Where(p => p.ActionType.ActionType == actionType &&
                    (p.ActionType.CDueId == 0 || p.ActionType.CDueId == null) &&
           (p.ActionType.Country == mapCountry || string.IsNullOrEmpty(p.ActionType.Country)));
                                    
            var list = await actionParameters.OrderBy(p => p.ActionDue).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetMapSearchActionList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_mappingService.RTSMapActionDueSources, request, property, text, filterType, new string[] { "MapSourceId", "MapSearchAction"}, requiredRelation);
        }

        protected IQueryable<RTSMapActionDueSource> AddCriteria(IQueryable<RTSMapActionDueSource> sources, List<QueryFilterViewModel> mainSearchFilters)
        {
            var pmsActionType = mainSearchFilters.FirstOrDefault(f => f.Property == "PMSActionType");
            if (pmsActionType != null)
            {
                sources = sources.Where(a => _mappingService.RTSMapActionDues.Any(d =>d.MapSearchAction==a.MapSearchAction && EF.Functions.Like(d.PMSActionType, pmsActionType.Value)));
                mainSearchFilters.Remove(pmsActionType);
            }

            var pmsActionDue = mainSearchFilters.FirstOrDefault(f => f.Property == "PMSActionDue");
            if (pmsActionDue != null)
            {
                sources = sources.Where(a => _mappingService.RTSMapActionDues.Any(d => d.MapSearchAction == a.MapSearchAction &&  EF.Functions.Like(d.PMSActionDue, pmsActionDue.Value)));
                mainSearchFilters.Remove(pmsActionDue);
            }

            var match = mainSearchFilters.FirstOrDefault(f => f.Property == "Mapped");
            if (match != null)
            {
                var mapped = Convert.ToBoolean(match.Value);
                if (mapped)
                {
                    sources = sources.Where(a => _mappingService.RTSMapActionDues.Any(d => d.MapSearchAction == a.MapSearchAction));
                }
                else {
                    sources = sources.Where(a => !_mappingService.RTSMapActionDues.Any(d => d.MapSearchAction == a.MapSearchAction));
                }
                mainSearchFilters.Remove(match);
            }

            var mapCompare = mainSearchFilters.FirstOrDefault(f => f.Property == "MapCompare");
            if (mapCompare != null)
            {
                sources = sources.Where(a => _mappingService.RTSMapActionDues.Any(d => d.MapSearchAction == a.MapSearchAction && d.IncludeCompare ));
                mainSearchFilters.Remove(mapCompare);
            }

            var mapUpdate = mainSearchFilters.FirstOrDefault(f => f.Property == "MapUpdate");
            if (mapUpdate != null)
            {
                sources = sources.Where(a => _mappingService.RTSMapActionDues.Any(d => d.MapSearchAction == a.MapSearchAction && d.IncludeUpdate));
                mainSearchFilters.Remove(mapUpdate);
            }

            if (mainSearchFilters.Count > 0)
            {
                sources = QueryHelper.BuildCriteria<RTSMapActionDueSource>(sources, mainSearchFilters);
            }
            return sources;
        }

        //protected async Task<IActionResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<RTSMapActionDueSource> sources)
        //{
        //    if (request.Sorts != null && request.Sorts.Any())
        //        sources = sources.ApplySorting(request.Sorts);
        //    else
        //        sources = sources.OrderBy(app => app.MapSearchAction);

        //    var result = await sources.ToDataSourceResultAsync(request);
        //    return Json(result);
           
        //}

    }
}