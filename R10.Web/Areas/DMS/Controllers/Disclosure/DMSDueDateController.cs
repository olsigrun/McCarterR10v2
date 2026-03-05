using R10.Web.Helpers;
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
using R10.Core.Entities.DMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSDueDateController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IDueDateService<DMSActionDue, DMSDueDate> _dueDateService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IEntityService<DMSDueDateDelegation> _dueDateDelegationEntityService;

        public DMSDueDateController(IDueDateService<DMSActionDue, DMSDueDate> dueDateService, IMapper mapper, IStringLocalizer<SharedResource> localizer, IAuthorizationService authService,
            IEntityService<DMSDueDateDelegation> dueDateDelegationEntityService)
        {
            _authService = authService;
            _dueDateService = dueDateService;
            _mapper = mapper;
            _localizer = localizer;
            _dueDateDelegationEntityService = dueDateDelegationEntityService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId, bool outstandingOnly)
        {
            var result = await _dueDateService.QueryableList
                                   .Where(d => d.DMSActionDue.DMSId == parentId && (!outstandingOnly || d.DateTaken == null))
                                   .ProjectTo<ActionDueViewModel>()
                                   .ToListAsync();

            var delegations = _dueDateDelegationEntityService.QueryableList;
            result.ForEach(c => c.HasDelegations = delegations.Any(d => d.DDId == c.DDId));

            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
        public async Task<IActionResult> GridUpdate(int parentId,
            [Bind(Prefix = "updated")]IList<DMSDueDate> updated,
            [Bind(Prefix = "deleted")]IList<DMSDueDate> deleted)
        {
            if ((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.Reviewer)).Succeeded || (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded)
            {
                if (updated.Any() || deleted.Any())
                {
                    if (!ModelState.IsValid)
                        return new JsonBadRequest(new { errors = ModelState.Errors() });

                    await _dueDateService.Update(parentId, User.GetUserName(), updated, deleted);

                    var success = deleted.Count() + updated.Count() == 1 ?
                        _localizer["Action Due has been saved successfully."].ToString() :
                        _localizer["Actions have been saved successfully"].ToString();
                    return Ok(new { success = success });
                }
            }
               
            return Ok();
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] ActionDueViewModel deleted)
        {
            if (deleted.DDId >= 0 && await _dueDateService.ActionsDue.AnyAsync(ad => ad.ActId == deleted.ActId))
            {
                await _dueDateService.Update(deleted.ParentId, User.GetUserName(), new List<DMSDueDate>(), new List<DMSDueDate>() { _mapper.Map<DMSDueDate>(deleted) });
                return Ok(new { success = _localizer["Action Due has been deleted successfully."].ToString() });
            }
            return Ok();
        }
    }
}