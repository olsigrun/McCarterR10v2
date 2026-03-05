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
using R10.Core;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.GeneralMatter.Controllers.Matter
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class MatterOtherPartyController : BaseController
    {
        private readonly IChildEntityService<GMMatter, GMMatterOtherParty> _matterOtherPartyService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public MatterOtherPartyController(IChildEntityService<GMMatter, GMMatterOtherParty> service, 
            IStringLocalizer<SharedResource> localizer)
        {
            _matterOtherPartyService = service;
            _localizer = localizer;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _matterOtherPartyService.QueryableList.Where(p => p.MatId == id).ProjectTo<GMMatterOtherPartyViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int id,
            [Bind(Prefix = "updated")]IEnumerable<GMMatterOtherParty> updated,
            [Bind(Prefix = "new")]IEnumerable<GMMatterOtherParty> added,
            [Bind(Prefix = "deleted")]IEnumerable<GMMatterOtherParty> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _matterOtherPartyService.Update(id, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Other Party has been saved successfully."].ToString() :
                    _localizer["Other Parties have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] GMMatterOtherParty deleted)
        {
            if (deleted.OPID > 0)
            {
                await _matterOtherPartyService.Update(deleted.MatId, User.GetUserName(), new List<GMMatterOtherParty>(), new List<GMMatterOtherParty>(), new List<GMMatterOtherParty>() { deleted });
                return Ok(new { success = _localizer["Other Party has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_matterOtherPartyService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetContactPersonList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_matterOtherPartyService.QueryableList.Select(s => new GMOtherPartyListViewModel { ContactPerson = s.GMOtherParty.ContactPerson }), request, property, text, filterType, requiredRelation, false);
        }
    }
}