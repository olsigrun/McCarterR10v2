using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R9.Core.Entities.DMS;
using R9.Core.Interfaces;
using R9.Web.Extensions;
using R9.Web.Extensions.ActionResults;
using R9.Web.Helpers;
using R9.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSActionController : BaseController
    {

        private readonly IAuthorizationService _authService;
        private readonly IChildEntityRepository<DMSActionDue, DMSDueDate> _repository;
        

        public DMSActionController(IAuthorizationService authService,
                                    IChildEntityRepository<DMSActionDue, DMSDueDate> repository)
        {
            _authService = authService;
            _repository = repository;
        }                

        public async Task<IActionResult> ActionsRead([DataSourceRequest] DataSourceRequest request, int dmsId, bool outstandingOnly = false)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new {errors = ModelState.Errors()});

            var actId = 0;
            var actionDue = _repository.ParentQueryableList.FirstOrDefault(d => d.DMSId == dmsId);
            if (actionDue != null)
                actId = actionDue.ActId;

            var actions = new List<DMSDueDate>();
            if (outstandingOnly)
                actions = (await _repository.QueryableList.Where(d => d.ActId == actId && !d.DateTaken.HasValue).ToListAsync());
            else
                actions = (await _repository.QueryableList.Where(d => d.ActId == actId).ToListAsync());

            var result = actions.ToDataSourceResult(request);
            return Json(result);

        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionsDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] DMSDueDate deletedDueDate)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deletedDueDate.DDId > 0)
            {
                UpdateEntityStamps(deletedDueDate, deletedDueDate.ActId); //for stamping of the header record
                await _repository.EntityDelete(deletedDueDate.ActId, deletedDueDate);
            }

            return Ok();
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionsUpdate([DataSourceRequest] DataSourceRequest request, int dmsId, [Bind(Prefix = "updated")]IEnumerable<DMSDueDate> updatedActionDueDates,
           [Bind(Prefix = "new")]IEnumerable<DMSDueDate> newActionDueDates, [Bind(Prefix = "deleted")]IEnumerable<DMSDueDate> deletedActionDueDates)
        {

            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            var actId = _repository.ParentQueryableList.Where(d => d.DMSId == dmsId).FirstOrDefault().ActId;

            foreach (var item in updatedActionDueDates)
            {
                UpdateEntityStamps(item, item.DDId);
            }

            foreach (var item in newActionDueDates)
            {
                item.ActId = actId;
                UpdateEntityStamps(item, item.DDId);
            }

            if (deletedActionDueDates.Any() || updatedActionDueDates.Any() || newActionDueDates.Any())
                await _repository.EntityUpdates(actId, GetUserName(), updatedActionDueDates, newActionDueDates, deletedActionDueDates);

            return Ok();
        }



        public async Task<IActionResult> GetPicklistData(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var dueDates = _repository.QueryableList;
            var result = await QueryHelper.GetPicklistDataAsync(dueDates, property, text, filterType, requiredRelation);
            return Json(result);
        }


    }
}