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
    public class PatInventorAppController : BaseController
    {
        private readonly IMultipleEntityService<PatInventorApp> _patInventorAppService;
        private readonly ICountryApplicationService _countryApplicationService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;
        private readonly IPatInventorAppAwardUpdateService _appAwardService;
        private readonly ISystemSettings<PatSetting> _settings;

        public PatInventorAppController(
            IMultipleEntityService<PatInventorApp> patInventorAppService,
            ICountryApplicationService countryApplicationService,
            IStringLocalizer<SharedResource> localizer, 
            IMapper mapper,
            IPatInventorAppAwardUpdateService appAwardService,
            ISystemSettings<PatSetting> settings)
        {
            _patInventorAppService = patInventorAppService;
            _countryApplicationService = countryApplicationService;
            _mapper = mapper;
            _localizer = localizer;
            _appAwardService = appAwardService;
            _settings = settings;
        }              

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _countryApplicationService.QueryableChildList<PatInventorApp>().Where(i => i.AppId == parentId).OrderBy(o => o.OrderOfEntry)
                                    .ProjectTo<InventorViewModel>().ToListAsync();

            //Allow display of inventors not assigned to user but set grid row to readonly.
            //IPatInventorInvService has no validation when updating codes not assigned to user.
            if (User.GetEntityFilterType() == CPiEntityType.Inventor)
            {
                var entityFilters = await _countryApplicationService.GetUserEntityFilters();
                result.ForEach(f => f.ReadOnly = !entityFilters.Any(ef => ef.EntityId == f.InventorID));
            }

            return Json(result.ToDataSourceResult(request));
        }
        
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int parentId,
            [Bind(Prefix = "updated")]IEnumerable<InventorViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<InventorViewModel> added,
            [Bind(Prefix = "deleted")]IEnumerable<InventorViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                if (deleted.Count() > 0 && (await _settings.GetSetting()).IsInventorAwardOn)
                {
                    await _appAwardService.DeleteInventorAppAwards(_mapper.Map<List<PatInventorApp>>(deleted), User.GetUserName());
                }

                await _patInventorAppService.Update(parentId, User.GetUserName(),
                    _mapper.Map<List<PatInventorApp>>(updated),
                    _mapper.Map<List<PatInventorApp>>(added),
                    _mapper.Map<List<PatInventorApp>>(deleted)
                    );
                if ((added.Count()>0 || updated.Count()>0) && (await _settings.GetSetting()).IsInventorAwardOn)
                {
                    await _appAwardService.UpdateInventorAppAwards(parentId, null, true, User.GetUserName());
                }
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Inventor has been saved successfully."].ToString() :
                    _localizer["Inventors have been saved successfully."].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] InventorViewModel deleted)
        {
            if (deleted.InventorID >= 0)
            {
                await _patInventorAppService.Update(deleted.ParentId, User.GetUserName(), new List<PatInventorApp>(), new List<PatInventorApp>(), new List<PatInventorApp>() { _mapper.Map<PatInventorApp>(deleted) });
                //if ((await _settings.GetSetting()).IsInventorAwardOn)
                //{
                //    await _appAwardService.UpdateInventorAppAwards(deleted.ParentId, null, true, User.GetUserName());
                //}
                return Ok(new { success = _localizer["Inventor has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        private async Task DeleteAppAwards(InventorViewModel deleted)
        {
            await _appAwardService.DeleteInventorAppAwards(new List<PatInventorApp>() { _mapper.Map<PatInventorApp>(deleted) }, User.GetUserName());
        }

        public IActionResult AwardsMassUpdate(int appId)
        {
            var massUpdate = new InventorAwardsMassUpdateViewModel() { MassUpdateAppId = appId, Controller = "PatInventorApp" };
            return PartialView("../PatInventorAward/_InventorAwardsMassUpdateEntry", massUpdate);
        }

        [Authorize(Policy = SharedAuthorizationPolicy.FullModify)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> AwardsMassUpdateSave([FromBody] InventorAwardsMassUpdateViewModel massUpdate)
        {
            if (ModelState.IsValid && massUpdate.MassUpdateAppId is not null)
            {
                //await _dbContext.Database.ExecuteSqlInterpolatedAsync($"procPatInventorAwardsMassUpdatePaymentDate @InventorId={massUpdate.MassUpdateInventorId},@PaymentDate={massUpdate.MassUpdatePaymentDate},@AwardType={massUpdate.MassUpdateAwardType},@AwardDateFrom={massUpdate.MassUpdateAwardDateFrom},@AwardDateTo={massUpdate.MassUpdateAwardDateTo},@PaymentDateOption={massUpdate.MassUpdatePaymentDateOption},@SpecificPaymentDate={massUpdate.MassUpdateSpecificPaymentDate},@UpdatedBy={User.GetUserName()}");
                //var existAwards = (await _countryApplicationService.GetInventorAwardInfo(massUpdate.MassUpdateAppId ?? 0)).Awards.ToList();
                var existAwards = _appAwardService.PatInventorAppAwards.Where(a => a.AppId == (massUpdate.MassUpdateAppId ?? 0)).ToList();

                if (massUpdate.MassUpdatePaymentDate is null)
                {
                    return BadRequest(_localizer["Please enter a payment date."].ToString());
                }

                if (massUpdate.MassUpdateAwardType is not null)
                {
                    existAwards = existAwards.Where(a => a.AwardType == massUpdate.MassUpdateAwardType).ToList();
                }

                if (massUpdate.MassUpdateAwardDateFrom is not null)
                {
                    existAwards = existAwards.Where(a => a.AwardDate >= massUpdate.MassUpdateAwardDateFrom).ToList();
                }

                if (massUpdate.MassUpdateAwardDateTo is not null)
                {
                    existAwards = existAwards.Where(a => a.AwardDate <= massUpdate.MassUpdateAwardDateTo).ToList();
                }

                if (massUpdate.MassUpdatePaymentDateOption != "4")
                {
                    existAwards = existAwards.Where(a => (massUpdate.MassUpdatePaymentDateOption == "1" && a.PaymentDate is null) ||
                                                         (massUpdate.MassUpdatePaymentDateOption == "2" && a.PaymentDate is not null) ||
                                                         (massUpdate.MassUpdatePaymentDateOption == "3" && a.PaymentDate == massUpdate.MassUpdateSpecificPaymentDate)
                                                    ).ToList();
                }

                if (existAwards.Any())
                {
                    foreach (PatInventorAppAward award in existAwards)
                    {
                        award.PaymentDate = massUpdate.MassUpdatePaymentDate;
                    }
                    await _appAwardService.UpdateInventorAppAwards(existAwards, User.GetUserName());

                    var success = existAwards.Count() == 1 ?
                        _localizer["Inventor Award has been saved successfully."].ToString() :
                        _localizer["Inventor Awards have been saved successfully."].ToString();

                    var settings = await _settings.GetSetting();

                    if (settings.IsWorkflowOn)
                    {
                        List<WorkflowEmailViewModel> emailWorkflows = new List<WorkflowEmailViewModel>();

                        foreach (var appAwardUpdatedPayment in existAwards)
                        {
                            var workFlows = new List<WorkflowViewModel>();
                            var workflowActions = new List<PatWorkflowAction>();

                            if (existAwards.Any())
                            {
                                workflowActions = (await _countryApplicationService.CheckWorkflowAction(PatWorkflowTriggerType.InventorAwardPaid)).ToList();
                            }

                            var countryApp = _countryApplicationService.CountryApplications.First(c => c.AppId == appAwardUpdatedPayment.AppId);
                            var invId = countryApp.InvId;
                            var clientId = countryApp.Invention == null ? 0 : countryApp.Invention.ClientID;
                            workflowActions = workflowActions.Where(w => string.IsNullOrEmpty(w.Workflow.ClientFilter) || (w.Workflow.ClientFilter != null && w.Workflow.ClientFilter.Contains("|" + clientId.ToString() + "|"))).ToList();

                            if (workflowActions.Any())
                            {
                                //client specific will override the base
                                foreach (var item in workflowActions.Where(wf => !string.IsNullOrEmpty(wf.Workflow.ClientFilter)).ToList())
                                {
                                    workflowActions.RemoveAll(bf => string.IsNullOrEmpty(bf.Workflow.ClientFilter) && bf.ActionTypeId == item.ActionTypeId);
                                }

                                var emailUrl = Url.Action("EmailAppAward", "PatInventorAward");

                                foreach (var item in workflowActions)
                                {
                                    var workFlow = new WorkflowViewModel
                                    {
                                        ActionTypeId = item.ActionTypeId,
                                        ActionValueId = item.ActionValueId,
                                        Preview = item.Preview,
                                        AutoAttachImages = item.IncludeAttachments,
                                        EmailUrl = emailUrl
                                    };
                                    workFlows.Add(workFlow);
                                }

                                var AppEmailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.SendEmail)
                                .Select(wf => new WorkflowEmailViewModel
                                {
                                    isAutoEmail = !wf.Preview,
                                    qeSetupId = wf.ActionValueId,
                                    autoAttachImages = wf.AutoAttachImages,
                                    id = appAwardUpdatedPayment.AwardId,
                                    fileNames = new string[] { },
                                    emailUrl = wf.EmailUrl,
                                }).Distinct().ToList();
                                if (AppEmailWorkflows.Any())
                                {
                                    emailWorkflows.AddRange(AppEmailWorkflows);
                                }
                            }
                        }
                        if (emailWorkflows.Any())
                        {
                            foreach (var emailWorkflow in emailWorkflows)
                            {
                                emailWorkflow.isAutoEmail = true; //send email without preivew if mass update
                            }
                            return Json(new { success = success, id = 0, sendEmail = true, emailUrl = "", emailWorkflows });
                        }
                    }

                    return Ok(new { success = success });
                }

                return BadRequest(_localizer["No Award to update."].ToString());

            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridReorder(int id, int newIndex)
        {
            await _patInventorAppService.Reorder(id, User.GetUserName(), newIndex);

            if ((await _settings.GetSetting()).IsInventorAwardOn)
            {
                await _appAwardService.UpdateInventorAppAwardsByInventorAppId(id, User.GetUserName());
            }

            return Ok(new { success = _localizer["Inventor has been updated successfully."].ToString() });
        }

        private IQueryable<PatInventorListViewModel> Inventors => _patInventorAppService.QueryableListWithEntityFilter
                                                                    .Select(s => new PatInventorListViewModel
                                                                    {
                                                                        InventorID = s.InventorAppInventor.InventorID,
                                                                        Inventor = s.InventorAppInventor.Inventor,
                                                                        FirstName = s.InventorAppInventor.FirstName,
                                                                        LastName = s.InventorAppInventor.LastName,
                                                                        MiddleInitial = s.InventorAppInventor.MiddleInitial
                                                                    });

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventors, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetInventorByApp([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, int appId, string requiredRelation = "")
        {
            var appInventor = await _patInventorAppService.QueryableListWithEntityFilter.Where(d => d.AppId == appId)
                                    .Select(s => new PatInventorListViewModel
                                    {
                                        InventorID = s.InventorAppInventor.InventorID,
                                        Inventor = s.InventorAppInventor.Inventor,
                                        FirstName = s.InventorAppInventor.FirstName,
                                        LastName = s.InventorAppInventor.LastName,
                                        MiddleInitial = s.InventorAppInventor.MiddleInitial
                                    }).ToListAsync();

            return Json(appInventor);
        }
    }
}