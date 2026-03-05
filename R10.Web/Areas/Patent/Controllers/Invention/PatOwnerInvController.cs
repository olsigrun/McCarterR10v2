using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatOwnerInvController : BaseController
    {
        private readonly IMultipleEntityService<Invention, PatOwnerInv> _patOwnerInvService;
        private readonly IMapper _mapper;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public PatOwnerInvController(
            IMultipleEntityService<Invention, PatOwnerInv> patOwnerInvService,
            IMapper mapper,
            ISystemSettings<PatSetting> settings,
            IStringLocalizer<SharedResource> localizer)
        {
            _patOwnerInvService = patOwnerInvService;
            _mapper = mapper;
            _settings = settings;
            _localizer = localizer;
        }              

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _patOwnerInvService.QueryableList.Where(o => o.InvId == parentId).OrderBy(o => o.OrderOfEntry)
                                    .ProjectTo<OwnerViewModel>().ToListAsync();

            //Allow display of owner codes not assigned to user but set grid row to readonly.
            //IPatOwnerInvService has no validation when updating codes not assigned to user.
            if (User.GetEntityFilterType() == CPiEntityType.Owner)
            {
                var entityFilters = await _patOwnerInvService.GetEntityFilters();
                result.ForEach(f => f.ReadOnly = !entityFilters.Any(ef => ef.EntityId == f.OwnerID));
            }

            return Json(result.ToDataSourceResult(request));
        }
        
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int parentId, 
            [Bind(Prefix = "updated")]IEnumerable<OwnerViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<OwnerViewModel> added, 
            [Bind(Prefix = "deleted")]IEnumerable<OwnerViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var settings = await _settings.GetSetting();
                var ownerLabel = settings.LabelOwner;

                await _patOwnerInvService.Update(parentId, User.GetUserName(),
                    _mapper.Map<List<PatOwnerInv>>(updated),
                    _mapper.Map<List<PatOwnerInv>>(added),
                    _mapper.Map<List<PatOwnerInv>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer[$"{ownerLabel} has been saved successfully."].ToString() :
                    _localizer[$"{ownerLabel}s have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] OwnerViewModel deleted)
        {
            if (deleted.OwnerID >= 0)
            {
                var settings = await _settings.GetSetting();
                var ownerLabel = settings.LabelOwner;

                await _patOwnerInvService.Update(deleted.ParentId, User.GetUserName(), new List<PatOwnerInv>(), new List<PatOwnerInv>(), new List<PatOwnerInv>() { _mapper.Map<PatOwnerInv>(deleted) });
                return Ok(new { success = _localizer[$"{ownerLabel} has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridReorder(int id, int newIndex)
        {
            var settings = await _settings.GetSetting();
            var ownerLabel = settings.LabelOwner;

            await _patOwnerInvService.Reorder(id, User.GetUserName(), newIndex);
            return Ok(new { success = _localizer[$"{ownerLabel} has been updated successfully."].ToString() });
        }

        private IQueryable<OwnerListViewModel> Owners => _patOwnerInvService.QueryableListWithEntityFilter
                                                            .Select(s => new OwnerListViewModel
                                                            {
                                                                OwnerID = s.Owner.OwnerID,
                                                                OwnerCode = s.Owner.OwnerCode,
                                                                OwnerName = s.Owner.OwnerName
                                                            });

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Owners, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetOwnerList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Owners, request, property, text, filterType, requiredRelation, false);
        }
    }
}