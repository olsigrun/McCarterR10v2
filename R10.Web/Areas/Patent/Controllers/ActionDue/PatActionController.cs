using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R9.Core.Entities.Patent;
using R9.Core.Interfaces.Patent;
using R9.Core.DTOs;
using R9.Web.Extensions;
using R9.Web.Extensions.ActionResults;
using R9.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatActionController : BaseController
    {
        private readonly IPatActionService _actionService;

        public PatActionController(IPatActionService actionService)
        {
            _actionService = actionService;
        }

        public async Task<IActionResult> ActionsRead([DataSourceRequest] DataSourceRequest request, int parentId, ActionDisplayOption actionDisplayOption)
        {
            var result = (await _actionService.GetActions(parentId, actionDisplayOption)).ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionsUpdate([DataSourceRequest] DataSourceRequest request, int parentId, [Bind(Prefix = "updated")]IList<PatDueDate> updatedActions,
                                                        [Bind(Prefix = "deleted")]IList<PatDueDate> deletedActions)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            foreach (var item in updatedActions)
            {
                UpdateEntityStamps(item, item.DDId);
            }
            if (deletedActions.Any() || updatedActions.Any())       // || newAssignments.Any())
                await _actionService.ActionsUpdate(parentId, GetUserName(), updatedActions, deletedActions);
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionsDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] PatDueDate deletedAction)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            if (deletedAction.DDId > 0)
            {
                UpdateEntityStamps(deletedAction, deletedAction.DDId); //for stamping of the header record
                await _actionService.ActionDelete(deletedAction);
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionDues, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetDueDatesPicklist([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionDueDates, request, property, text, filterType, requiredRelation);
        }

        private IQueryable<PatActionDue> ActionDues => _actionService.ActionDues;
        private IQueryable<PatDueDate> ActionDueDates => _actionService.ActionDueDates;


    }
}
