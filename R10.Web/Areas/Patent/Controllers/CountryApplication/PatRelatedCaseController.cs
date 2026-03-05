using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatRelatedCaseController : BaseController
    {

        private readonly ICountryApplicationService _applicationService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IWorkflowViewModelService _workflowViewModelService;

        public PatRelatedCaseController(ICountryApplicationService applicationService,
            IStringLocalizer<SharedResource> localizer,
            ISystemSettings<PatSetting> settings,
            IWorkflowViewModelService workflowViewModelService)
        {
            _applicationService = applicationService;
            _localizer = localizer;
            _settings = settings;
            _workflowViewModelService = workflowViewModelService;
        }

        public async Task<IActionResult> RelatedCasesRead([DataSourceRequest] DataSourceRequest request, int appId)
        {
            var relatedCases = (await _applicationService.GetRelatedCases(appId));
            var result = relatedCases.ToDataSourceResult(request);
            return Json(result);
        }


        public async Task<IActionResult> GetSelectableCountries(string caseNumber)
        {
            if (string.IsNullOrEmpty(caseNumber))
            {
                var countries = await _applicationService.PatCountries.Select(c => new { c.Country, Name = c.CountryName }).OrderBy(c => c.Country).ToListAsync();
                return Json(countries);
            }
            var applications = await _applicationService.CountryApplications.Where(c => c.CaseNumber == caseNumber).Select(c => new { RelatedAppId = c.AppId, Country = c.Country, Name = c.SubCase, SubCase = c.SubCase, CaseType = c.CaseType, Status = c.ApplicationStatus, PatentNo = c.PatNumber, IssDate = c.IssDate.FormatToDisplay() }).OrderBy(c => c.Country).ToListAsync();
            return Json(applications);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedCasesUpdate([DataSourceRequest] DataSourceRequest request, int parentId, [Bind(Prefix = "updated")] IList<PatRelatedCase> updated,
            [Bind(Prefix = "new")] IList<PatRelatedCase> added, [Bind(Prefix = "deleted")] IList<PatRelatedCase> deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            added.Each(item => item.AppId = parentId);
            await _applicationService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
            var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                  _localizer["Related case has been saved successfully."].ToString() :
                  _localizer["Related cases have been saved successfully"].ToString();

            //check workflow
            var settings = await _settings.GetSetting();
            if ((added.Any(r => r.RelatedCountry.ToUpper() == "US" && r.RelationshipType != null && (r.RelationshipType.ToLower() == "family" || r.RelationshipType.ToLower() == "subject matter")) ||
                 updated.Any(r => r.RelatedCountry.ToUpper() == "US" && r.RelationshipType != null && (r.RelationshipType.ToLower() == "family" || r.RelationshipType.ToLower() == "subject matter"))
                ) && settings.IsWorkflowOn)
            {
                return Ok(new { success = success, hasWorkflow = true, appId = parentId });
            }
            else
            {
                return Ok(new { success = success });
            }
        }

        public async Task<IActionResult> ProcessWorkflow(int appId)
        {
            var application = await _applicationService.CountryApplications.Where(c => c.AppId == appId && c.Country == "US" && c.CaseType != "PRO" && c.PatApplicationStatus.ActiveSwitch && c.ApplicationStatus != "Issued" && c.ApplicationStatus != "Granted").Include(c => c.Invention).FirstOrDefaultAsync();
            if (application != null)
            {
                var workflowActions = await _workflowViewModelService.GetCountryApplicationWorkflowActions(application, PatWorkflowTriggerType.USRelatedCase, true);
                if (workflowActions.Any())
                {
                    var createActionWorkflows = workflowActions.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.CreateAction).Distinct().ToList();
                    var actionTypes = new List<PatWorkflowCreateActionViewModel>();
                    var baseDate = DateTime.Now.Date;

                    foreach (var item in createActionWorkflows)
                    {
                        var actionType = await _applicationService.PatActionTypes.Where(a => a.ActionTypeID == item.ActionValueId).FirstOrDefaultAsync();
                        if (actionType != null)
                        {
                            if (!await _applicationService.PatActionDues.AnyAsync(ad => ad.AppId == appId && ad.ActionType == actionType.ActionType && ad.BaseDate == baseDate))
                            {
                                actionTypes.Add(new PatWorkflowCreateActionViewModel
                                {
                                    Generate = true,
                                    ActionTypeId = actionType.ActionTypeID,
                                    ActionType = actionType.ActionType,
                                    BaseDate = baseDate
                                });
                            }
                        }
                    }

                    if (actionTypes.Any()) {
                        ViewBag.AppId = appId;
                        return PartialView("_IDSActionConfirm", actionTypes);
                    }
                }
            }
            return Ok();
        }

        [HttpPost]
        public async Task<IActionResult> SaveWorkflowAction(int appId, List<PatWorkflowCreateActionViewModel> actionTypes)
        {
            foreach (var item in actionTypes)
            {
                await _applicationService.GenerateWorkflowAction(appId, item.ActionTypeId, item.BaseDate);
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.RemarksOnlyModify)]
        public async Task<IActionResult> RelatedCasesUpdateRemarksOnly([DataSourceRequest] DataSourceRequest request,
            int parentId, [Bind(Prefix = "updated")] IList<PatRelatedCase> updated)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            await _applicationService.UpdateChild(parentId, User.GetUserName(), updated, new List<PatRelatedCase>(), new List<PatRelatedCase>());
            var success = updated.Count() == 1 ?
                  _localizer["Related case has been saved successfully."].ToString() :
                  _localizer["Related cases have been saved successfully"].ToString();
            return Ok(new { success = success });
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedCasesDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] PatRelatedCase deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deleted.RelatedCasesId >= 0)
            {
                await _applicationService.UpdateChild((int)deleted.AppId, User.GetUserName(), new List<PatRelatedCase>(), new List<PatRelatedCase>(), new List<PatRelatedCase>() { deleted });
                return Ok(new { success = _localizer["Related case has been deleted successfully."].ToString() });
            }
            return Ok();
        }






    }
}