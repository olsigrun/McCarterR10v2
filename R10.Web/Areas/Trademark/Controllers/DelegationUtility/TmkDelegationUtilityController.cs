using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.AccessControl;
using System.Threading.Tasks;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.DTOs;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Trademark;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Security;
using R10.Web.Interfaces;
using R10.Core.Entities;
using R10.Web.Areas.Shared.ViewModels;
using R10.Core.Entities.Patent;

namespace R10.Web.Areas.Trademark.Controllers
{

    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.InternalFullModify)]
    public class TmkDelegationUtilityController : BaseController
    {
        private readonly ITmkDelegationUtilityService _delegationUtilityService;
        private readonly IDelegationService _delegationService;
        private readonly ITmkActionDueViewModelService _actionDueViewModelService;

        public TmkDelegationUtilityController(
                    ITmkDelegationUtilityService delegationUtilityService,
                    IDelegationService delegationService,
                    ITmkActionDueViewModelService actionDueViewModelService)
        {
            _delegationUtilityService = delegationUtilityService;
            _delegationService = delegationService;
            _actionDueViewModelService = actionDueViewModelService;
        }

        public IActionResult Index()
        {
            return View();
        }

        public async Task<IActionResult> GetDelegatedUserPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_delegationUtilityService.TmkDelegationUserDTO, request, property, text, filterType, requiredRelation,false);
        }

        public async Task<IActionResult> GetDelegatedGroupPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_delegationUtilityService.TmkDelegationGroupDTO, request, property, text, filterType, requiredRelation,false);
        }

        public async Task<IActionResult> GetDelegatedActionTypePicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_delegationUtilityService.TmkDelegationActionTypeDTO, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetDelegatedActionDuePicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_delegationUtilityService.TmkDelegationActionDueDTO, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetDelegatedIndicatorPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_delegationUtilityService.TmkDelegationIndicatorDTO, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetDelegateToActionTypePicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_delegationUtilityService.TmkDelegationActionTypeDelegateDTO, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetDelegateToActionDuePicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_delegationUtilityService.TmkDelegationActionDueDelegateDTO, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetDelegateToIndicatorPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_delegationUtilityService.TmkDelegationIndicatorDelegateDTO, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetAvailableGroupAndUser([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var users = _delegationService.GetAvaliableGroupAndUser(SystemType.Trademark, null);
            return Json(users);
        }

        public async Task<IActionResult> ReadPreviewList([DataSourceRequest] DataSourceRequest request, DelegationUtilityCriteriaDTO? mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var result= await _delegationUtilityService.GetPreviewList(mainSearchFilters);
                var list = result.ToDataSourceResult(request);
                return Json(list);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.InternalFullModify)]
        [HttpPost]
        public async Task<IActionResult> RunUpdate(string updateMode, List<DelegationUtilitySelectionDTO> selection, string[] delegateTo,bool triggerWorkflow, string? fromUser, string? fromGroup, bool reassign)
        {
            if (ModelState.IsValid)
            {
                var ids = selection.Select(s=> s.Id).ToArray();
                var fromGroupId = string.IsNullOrEmpty(fromGroup) ? 0 : Convert.ToInt32(fromGroup);
                var updateResult = await _delegationUtilityService.RunUpdate(updateMode, ids, delegateTo, User.GetUserName(), fromUser, fromGroupId, reassign);

                if (triggerWorkflow) {
                    var emailWorkflows = new List<WorkflowEmailViewModel>();
                    //clear
                    if (updateMode == "c")
                    {
                        var emailUrl = Url.Action("EmailReassignedDelegation", "ActionDue");
                        var deletedDelegations = selection.Select(r => new TmkDueDateDelegationDetail {ActId=r.ActId, DelegationId = r.Id}).ToList();
                        emailWorkflows = await _actionDueViewModelService.ReassignedDelegatedTaskWorkflow(emailUrl, deletedDelegations);
                    }
                    else {
                        if (!string.IsNullOrEmpty(updateResult.DeletedDelegationIds))
                        {
                            var emailUrl = Url.Action("EmailReassignedDelegation", "ActionDue");

                            string[] deletedDelegationIds = updateResult.DeletedDelegationIds.Split(",");
                            if (deletedDelegationIds.Length > 0)
                            {
                                var deletedDelegations = deletedDelegationIds.Select(r => new TmkDueDateDelegationDetail { DelegationId = Convert.ToInt32(r) }).ToList();
                                emailWorkflows = await _actionDueViewModelService.ReassignedDelegatedTaskWorkflow(emailUrl, deletedDelegations);
                            }
                        }

                        if (!string.IsNullOrEmpty(updateResult.NewDelegationIds))
                        {
                            var emailUrl = Url.Action("EmailDueDateDelegation", "ActionDue");
                            string[] newDelegationIds = updateResult.NewDelegationIds.Split(",");
                            if (newDelegationIds.Length > 0)
                            {
                                foreach (var item in delegateTo)
                                {
                                    var newDelegations = newDelegationIds.Select(r => new TmkDueDateDelegationDetail { DelegationId = Convert.ToInt32(r), UserId = item }).ToList();
                                    var result = await _actionDueViewModelService.NewDelegatedTaskWorkflow(emailUrl, newDelegations);
                                    emailWorkflows.AddRange(result);
                                }
                            }
                        }
                      
                    }
                    return Json(new { emailWorkflows });
                }
                return Ok();
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }


        
    }
}
