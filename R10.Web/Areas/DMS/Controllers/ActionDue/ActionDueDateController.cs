using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.DMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Entities.Patent;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class ActionDueDateController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IDueDateService<DMSActionDue, DMSDueDate> _dueDateService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IEntityService<DMSDueDateDelegation> _dueDateDelegationEntityService;

        public ActionDueDateController(
            IAuthorizationService authService,
            IDueDateService<DMSActionDue, DMSDueDate> dueDateService,
            IMapper mapper,
            IStringLocalizer<SharedResource> localizer,
            IEntityService<DMSDueDateDelegation> dueDateDelegationEntityService)
        {
            _authService = authService;
            _dueDateService = dueDateService;
            _mapper = mapper;
            _localizer = localizer;
            _dueDateDelegationEntityService = dueDateDelegationEntityService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _dueDateService.QueryableList
                                   .Where(d => d.ActId == parentId)
                                   .ProjectTo<ActionDueViewModel>()
                                   .ToListAsync();

            var delegations = _dueDateDelegationEntityService.QueryableList;
            result.ForEach(c => c.HasDelegations = delegations.Any(d => d.DDId == c.DDId));

            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
        public async Task<IActionResult> GridUpdate(int parentId,
            [Bind(Prefix = "updated")]IList<ActionDueViewModel> updated,
            [Bind(Prefix = "new")]IList<ActionDueViewModel> added,
            [Bind(Prefix = "deleted")]IList<ActionDueViewModel> deleted)
        {
            if ((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.Reviewer)).Succeeded || (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded)
            {
                if (updated.Any() || added.Any() || deleted.Any())
                {
                    //use viewmodel for validation
                    if (!ModelState.IsValid)
                        return new JsonBadRequest(new { errors = ModelState.Errors() });

                    await _dueDateService.Update(parentId, User.GetUserName(), _mapper.Map<List<DMSDueDate>>(updated), _mapper.Map<List<DMSDueDate>>(added), new List<DMSDueDate> { });

                    var success = updated.Count() + added.Count() == 1 ?
                        _localizer["Action Due has been saved successfully."].ToString() :
                        _localizer["Actions have been saved successfully"].ToString();
                    return Ok(new { success = success });
                }
            }
            return Ok();
        }

        [Authorize(Policy = DMSAuthorizationPolicy.RemarksOnlyModify)]
        public async Task<IActionResult> GridUpdateRemarksOnly(int parentId,
            [Bind(Prefix = "updated")]IList<ActionDueViewModel> updated)
        {

            if (updated.Any())
            {
                //use viewmodel for validation
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var dueDates = await _dueDateService.QueryableList.Where(d => d.ActId == parentId).ToListAsync();
                dueDates = dueDates.Where(a => updated.Any(u => u.DDId == a.DDId)).ToList();

                foreach (var dd in dueDates)
                {
                    var updatedActionDue = updated.FirstOrDefault(u => u.DDId == dd.DDId);
                    dd.Remarks = updatedActionDue.Remarks;
                    dd.UpdatedBy = User.GetUserName();
                    dd.LastUpdate = DateTime.Now;
                    dd.tStamp = updatedActionDue.tStamp;
                }
                await _dueDateService.Update(parentId, User.GetUserName(), dueDates, new List<DMSDueDate>(), new List<DMSDueDate>());

                var success = updated.Count() == 1 ?
                    _localizer["Action Due has been saved successfully."].ToString() :
                    _localizer["Actions have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] DMSDueDate deleted)
        {
            if (deleted.DDId >= 0 && await _dueDateService.ActionsDue.AnyAsync(ad => ad.ActId == deleted.ActId))
            {
                await _dueDateService.Update(deleted.ActId, User.GetUserName(), new List<DMSDueDate>(), new List<DMSDueDate>(), new List<DMSDueDate>() { deleted });
                return Ok(new { success = _localizer["Action Due has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        [HttpPost]
        public async Task<IActionResult> ExtendDueDate([FromBody] ExtendDueDateViewModel model)
        {
            var setting = _mapper.Map<DMSDueDateExtension>(model);

            if (model.NewDueDate.HasValue)
            {
                var dueDate = await _dueDateService.QueryableList.FirstOrDefaultAsync(dd => dd.DDId == model.DDId);
                if (dueDate != null)
                {
                    dueDate.DueDate = model.NewDueDate.Value;
                    await _dueDateService.Update(dueDate.ActId, User.GetUserName(), new List<DMSDueDate> { dueDate }, new List<DMSDueDate>(), new List<DMSDueDate>());
                }
                setting.LastDueDate = model.CurrentDueDate;
                setting.NewDueDate = model.NewDueDate.Value;
                setting.OccurenceCount = setting.OccurenceCount + 1;
            }


            UpdateEntityStamps(setting, setting.ExtensionId);
            await _dueDateService.UpdateExtensionSetting(setting);

            if (model.NewDueDate.HasValue)
                return Json(new { dueDate = model.NewDueDate, nextRunDate = setting.NextRunDate, message = _localizer["Next run date is: "] + setting.NextRunDate.FormatToDisplay() });
            else
                return Json(new { nextRunDate = setting.NextRunDate, message = _localizer["Next run date is: "] + setting.NextRunDate.FormatToDisplay() });

        }

        public async Task<IActionResult> GetDueDateExtensionSetting(int ddId,int parentId)
        {
            var setting = await _dueDateService.GetExtensionSetting(ddId, parentId);
            return Json(setting);
        }

        [HttpPost]
        public async Task<IActionResult> UpdateDateTaken(int ddId, DateTime dateTaken)
        {
            var dueDate = await _dueDateService.QueryableList.FirstOrDefaultAsync(dd => dd.DDId == ddId);
            if (dueDate != null)
            {
                dueDate.DateTaken = dateTaken;
                await _dueDateService.Update(dueDate.ActId, User.GetUserName(), new List<DMSDueDate> { dueDate }, new List<DMSDueDate>(), new List<DMSDueDate>());
                return Json(new { dueDate });
            }
            return BadRequest();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", string caseNumber = "", string country = "")
        {
            return await GetPicklistData(_dueDateService.QueryableList, request, property, text, filterType, requiredRelation, true);
        }

    }
}