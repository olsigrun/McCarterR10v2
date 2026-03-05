using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Helpers;
using R10.Core.Entities.Clearance;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Security;
using R10.Core.Identity;
using R10.Web.Areas.Clearance.ViewModels;
using R10.Core.Exceptions;

namespace R10.Web.Areas.Clearance.Controllers
{
    [Area("SearchRequest"), Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
    public class TmcListController : BaseController
    {
        private readonly IMultipleEntityService<TmcClearance, TmcList> _clearanceListService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IAuthorizationService _authService;

        public TmcListController(
            IMultipleEntityService<TmcClearance, TmcList> clearanceListService,
            IStringLocalizer<SharedResource> localizer,
            IAuthorizationService authService)
        {
            _clearanceListService = clearanceListService;
            _localizer = localizer;
            _authService = authService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _clearanceListService.QueryableList.Where(tmc => tmc.TmcId == id).OrderBy(ma => ma.OrderOfEntry)
                                    .ProjectTo<ClearanceListItemViewModel>().ToListAsync();

            return Json(result.ToDataSourceResult(request));
        }

        //[Authorize(Policy = SearchRequestAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int id,
            [Bind(Prefix = "updated")] IEnumerable<TmcList> updated,
            [Bind(Prefix = "new")] IEnumerable<TmcList> added,
            [Bind(Prefix = "deleted")] IEnumerable<TmcList> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                var canUpdate = User.IsAdmin() || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.FullModify)).Succeeded || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.Reviewer)).Succeeded;
                if (!canUpdate)
                    throw new NoRecordPermissionException();

                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _clearanceListService.Update(id, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Item has been saved successfully."].ToString() :
                    _localizer["Items have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        //[Authorize(Policy = SearchRequestAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] TmcList deleted)
        {
            if (deleted.ListId > 0)
            {
                var canDelete = User.IsAdmin() || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.FullModify)).Succeeded || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.Reviewer)).Succeeded;
                if (!canDelete)
                    throw new NoRecordPermissionException();

                await _clearanceListService.Update(deleted.TmcId, User.GetUserName(), new List<TmcList>(), new List<TmcList>(), new List<TmcList>() { deleted });
                return Ok(new { success = _localizer["Item has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        //[Authorize(Policy = SearchRequestAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridReorder([DataSourceRequest] DataSourceRequest request, int id, int newIndex)
        {
            var canReorder = User.IsAdmin() || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.FullModify)).Succeeded || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.Reviewer)).Succeeded;
            if (!canReorder)
                throw new NoRecordPermissionException();

            await _clearanceListService.Reorder(id, User.GetUserName(), newIndex);
            return Ok(new { success = _localizer["Item has been updated successfully."].ToString() });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_clearanceListService.QueryableListWithEntityFilter, request, property, text, filterType, requiredRelation);
        }

        public IActionResult GetItemStatusData()
        {
            var sendAs = new List<string>
            {
                "Rejected",
                "Cleared"
            };
            return Json(sendAs);
        }
    }
}