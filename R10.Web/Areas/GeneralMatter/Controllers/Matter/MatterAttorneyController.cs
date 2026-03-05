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
using R10.Core.Helpers;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Interfaces;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Security;
using R10.Core;
using R10.Core.Exceptions;
using R10.Core.Identity;
using R10.Core.Entities;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class MatterAttorneyController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IGMMatterAttorneyService _matterAttorneyService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<GMSetting> _settings;
        private readonly ICPiSystemSettingManager _systemSettingManager;

        public MatterAttorneyController(
            IAuthorizationService authService,
            IGMMatterAttorneyService matterAttorneyService,
            IStringLocalizer<SharedResource> localizer,
            ISystemSettings<GMSetting> settings,
            ICPiSystemSettingManager systemSettingManager)
        {
            _authService = authService;
            _matterAttorneyService = matterAttorneyService;
            _localizer = localizer;
            _settings = settings;
            _systemSettingManager = systemSettingManager;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _matterAttorneyService.QueryableList.Where(ma => ma.MatId == id).OrderBy(ma => ma.OrderOfEntry)
                                    .ProjectTo<GMMatterAttorneyViewModel>().ToListAsync();

            //Allow display of attorney codes not assigned to user but set grid row to readonly.
            //IGMMatterAttorneyService has no validation when updating codes not assigned to user.
            if (User.GetEntityFilterType() == CPiEntityType.Attorney)
            {
                var entityFilters = await _matterAttorneyService.GetEntityFilters();
                result.ForEach(f => f.ReadOnly = !entityFilters.Any(ef => ef.EntityId == f.AttorneyID));
            }

            return Json(result.ToDataSourceResult(request));
        }

        //Allow dedocket user if Attorneys is enabled in DeDocket Fields setup
        //[Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int id,
            [Bind(Prefix = "updated")]IEnumerable<GMMatterAttorney> updated,
            [Bind(Prefix = "new")]IEnumerable<GMMatterAttorney> added,
            [Bind(Prefix = "deleted")]IEnumerable<GMMatterAttorney> deleted)
        {
            var settings = await _settings.GetSetting();
            var deDocketFields = await _systemSettingManager.GetSystemSetting<DeDocketFields>();
            var isDeDocketer = settings.IsDeDocketOn && User.IsInRoles(SystemType.GeneralMatter, CPiPermissions.DeDocketer) && deDocketFields.GeneralMatter.Attorneys;

            if (!(await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.FullModify)).Succeeded && !isDeDocketer)
                return Forbid();

            var canModifyRoles = isDeDocketer ? CPiPermissions.DeDocketer : CPiPermissions.FullModify;
            var canDeleteRoles = isDeDocketer ? CPiPermissions.DeDocketer : CPiPermissions.CanDelete;

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _matterAttorneyService.Update(id, User.GetUserName(), updated, added, deleted, canModifyRoles, canDeleteRoles);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Attorney has been saved successfully."].ToString() :
                    _localizer["Attorneys have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        //Allow dedocket user if Attorneys is enabled in DeDocket Fields setup
        //[Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] GMMatterAttorney deleted)
        {
            var settings = await _settings.GetSetting();
            var deDocketFields = await _systemSettingManager.GetSystemSetting<DeDocketFields>();
            var isDeDocketer = settings.IsDeDocketOn && User.IsInRoles(SystemType.GeneralMatter, CPiPermissions.DeDocketer) && deDocketFields.GeneralMatter.Attorneys;

            if (!(await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.FullModify)).Succeeded && !isDeDocketer)
                return Forbid();

            var canModifyRoles = isDeDocketer ? CPiPermissions.DeDocketer : CPiPermissions.FullModify;
            var canDeleteRoles = isDeDocketer ? CPiPermissions.DeDocketer : CPiPermissions.CanDelete;

            if (deleted.AttID >= 0)
            {
                await _matterAttorneyService.Update(deleted.MatId, User.GetUserName(), new List<GMMatterAttorney>(), new List<GMMatterAttorney>(), new List<GMMatterAttorney>() { deleted }, canModifyRoles, canDeleteRoles);
                return Ok(new { success = _localizer["Attorney has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridReorder([DataSourceRequest] DataSourceRequest request, int id, int newIndex)
        {
            await _matterAttorneyService.Reorder(id, User.GetUserName(), newIndex);
            return Ok(new { success = _localizer["Attorney has been updated successfully."].ToString() });
        }

        private IQueryable<AttorneyListViewModel> Attorneys => _matterAttorneyService.QueryableListWithEntityFilter
                                                                    .Select(s => new AttorneyListViewModel
                                                                    {
                                                                        AttorneyCode = s.Attorney.AttorneyCode,
                                                                        AttorneyName = s.Attorney.AttorneyName
                                                                    });

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Attorneys, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Attorneys, request, property, text, filterType, requiredRelation, false);
        }
    }
}