using R10.Web.Helpers;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.DTOs;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Interfaces.RMS;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkDueDateController : BaseController
    {
        private readonly IDueDateService<TmkActionDue, TmkDueDate> _dueDateService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IEntityService<TmkDueDateDelegation> _dueDateDelegationEntityService;
        private readonly IRMSDueService _rmsDueService;
        private readonly IAuthorizationService _authService;

        public TmkDueDateController(IDueDateService<TmkActionDue, TmkDueDate> dueDateService, IMapper mapper, IStringLocalizer<SharedResource> localizer,
            IEntityService<TmkDueDateDelegation> dueDateDelegationEntityService,
            IRMSDueService rmsDueService,
            IAuthorizationService authService)
        {
            _dueDateService = dueDateService;
            _mapper = mapper;
            _localizer = localizer;
            _dueDateDelegationEntityService = dueDateDelegationEntityService;
            _rmsDueService = rmsDueService;
            _authService = authService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId, bool outstandingOnly)
        {
            var result = await _dueDateService.QueryableList
                                   .Where(d => d.TmkActionDue.TmkId == parentId && (!outstandingOnly || d.DateTaken == null))
                                   .ProjectTo<ActionDueViewModel>()
                                   .ToListAsync();

            //rms
            if ((await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.FullModify)).Succeeded)
            {
                var dueIds = result.Select(d => d.DDId).ToList();
                var rmsInstructables = await _rmsDueService.InstructableList
                                                .Where(i => dueIds.Contains(i.DDId))
                                                .Select(i => i.DDId)
                                                .ToListAsync();

                result.ForEach(d => d.IsRMSInstructable = rmsInstructables.Contains(d.DDId));
            }

            var delegations = _dueDateDelegationEntityService.QueryableList;
            result.ForEach(c => c.HasDelegations = delegations.Any(d => d.DDId == c.DDId));

            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int parentId,
            [Bind(Prefix = "updated")]IList<TmkDueDate> updated,
            [Bind(Prefix = "deleted")]IList<TmkDueDate> deleted)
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
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.RemarksOnlyModify)]
        public async Task<IActionResult> GridUpdateRemarksOnly(int parentId,
             [Bind(Prefix = "updated")]IList<TmkDueDate> updated)
        {

            if (updated.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                //var dueDates = await _dueDateService.QueryableList.Where(d => d.ActId == updated.FirstOrDefault().ActId).ToListAsync();
                var dueDates = await _dueDateService.QueryableList.Where(d => d.TmkActionDue.TmkId == parentId).ToListAsync();
                dueDates = dueDates.Where(a => updated.Any(u => u.DDId == a.DDId)).ToList();

                foreach (var dd in dueDates)
                {
                    var updatedActionDue = updated.FirstOrDefault(u => u.DDId == dd.DDId);
                    dd.Remarks = updatedActionDue.Remarks;
                    dd.UpdatedBy = User.GetUserName();
                    dd.LastUpdate = DateTime.Now;
                    dd.tStamp = updatedActionDue.tStamp;
                }

                await _dueDateService.Update(parentId, User.GetUserName(), dueDates, new List<TmkDueDate>());

                var success = updated.Count() == 1 ?
                    _localizer["Action Due has been saved successfully."].ToString() :
                    _localizer["Actions have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }


        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] ActionDueViewModel deleted)
        {
            if (deleted.DDId >= 0 && await _dueDateService.ActionsDue.AnyAsync(ad => ad.ActId == deleted.ActId))
            {
                await _dueDateService.Update(deleted.ParentId, User.GetUserName(), new List<TmkDueDate>(), new List<TmkDueDate>() { _mapper.Map<TmkDueDate>(deleted) });
                return Ok(new { success = _localizer["Action Due has been deleted successfully."].ToString() });
            }
            return Ok();
        }
    }
}
