using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using DocumentFormat.OpenXml.Bibliography;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Shared;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Core.Interfaces.Patent;
using R10.Web.Api.Models;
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
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessAuxiliary)]
    public class PatInventorAwardController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IEntityService<PatInventorAppAward> _auxService;
        private readonly IEntityService<PatInventorDMSAward> _DMSauxService;
        private readonly IApplicationDbContext _dbContext;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IParentEntityService<PatInventor, PatInventorAppAward> _parentEntityService;
        private readonly IParentEntityService<PatInventor, PatInventorDMSAward> _DMSparentEntityService;
        private readonly ICountryApplicationService _applicationService;
        private readonly IInventionService _inventionService;
        private readonly IDisclosureService _disclosureService;
        private readonly ISystemSettings<PatSetting> _settings;

        public PatInventorAwardController(IAuthorizationService authService, IApplicationDbContext dbContext, IEntityService<PatInventorAppAward> auxService, IStringLocalizer<SharedResource> localizer
            , IParentEntityService<PatInventor, PatInventorAppAward> parentEntityService
            , IEntityService<PatInventorDMSAward> DMSauxService
            , IParentEntityService<PatInventor, PatInventorDMSAward> DMSparentEntityService
            , ICountryApplicationService applicationService
            , IInventionService inventionService
            , IDisclosureService disclosureService
            , ISystemSettings<PatSetting> settings)//, IEntityService<CountryApplication> countryAppService)
        {
            _authService = authService;
            _auxService = auxService;
            _dbContext = dbContext;
            _localizer = localizer;
            _parentEntityService = parentEntityService;
            _DMSauxService = DMSauxService;
            _DMSparentEntityService = DMSparentEntityService;
            _applicationService = applicationService;
            _inventionService = inventionService;
            _disclosureService = disclosureService;
            _settings = settings;
        }

        public async Task<IActionResult> InventorAwardsRead([DataSourceRequest] DataSourceRequest request, InventorAwardsSearchViewModel search)
        {
            var AppResult = await _auxService.QueryableList
                                   .Where(c => c.InventorID == search.SearchInventorId)
                                   .Where(c=> search.SearchSystemType == null || EF.Functions.Like("Patent", search.SearchSystemType.Replace("*", "%")))
                                   .ProjectTo<PatInventorAwardViewModel>()
                                   .Where(c => search.SearchCaseNumber == null || EF.Functions.Like(c.CaseNumber, search.SearchCaseNumber.Replace("*","%")))
                                   .Where(c => search.SearchSubCase == null || EF.Functions.Like(c.SubCase, search.SearchSubCase.Replace("*", "%")))
                                   .Where(c => search.SearchCountry == null || EF.Functions.Like(c.Country, search.SearchCountry.Replace("*", "%")))
                                   .Where(c => search.SearchAmountFrom == null || c.Amount >= search.SearchAmountFrom)
                                   .Where(c => search.SearchAmountTo == null || c.Amount <= search.SearchAmountTo)
                                   .Where(c => search.SearchAwardType == null || EF.Functions.Like(c.AwardType, search.SearchAwardType.Replace("*", "%")))
                                   .Where(c => search.SearchAwardDateFrom == null || c.AwardDate >= search.SearchAwardDateFrom)
                                   .Where(c => search.SearchAwardDateTo == null || c.AwardDate <= search.SearchAwardDateTo)
                                   .Where(c => search.SearchPaymentDateFrom == null || c.PaymentDate >= search.SearchPaymentDateFrom)
                                   .Where(c => search.SearchPaymentDateTo == null || c.PaymentDate <= search.SearchPaymentDateTo)
                                   .ToListAsync();
            AppResult.Each(c => c.AwardSource = "App");

            var DMSResult =await _DMSauxService.QueryableList
                                   .Where(c => c.InventorID == search.SearchInventorId)
                                   .Where(c => search.SearchSystemType == null || EF.Functions.Like("Invention Disclosure", search.SearchSystemType.Replace("*", "%")))
                                   .ProjectTo<PatInventorAwardViewModel>()
                                   .Where(c => search.SearchCaseNumber == null || EF.Functions.Like(c.CaseNumber, search.SearchCaseNumber.Replace("*", "%")))
                                   .Where(c => search.SearchSubCase == null)
                                   .Where(c => search.SearchCountry == null)
                                   .Where(c => search.SearchAmountFrom == null || c.Amount >= search.SearchAmountFrom)
                                   .Where(c => search.SearchAmountTo == null || c.Amount <= search.SearchAmountTo)
                                   .Where(c => search.SearchAwardType == null || EF.Functions.Like(c.AwardType, search.SearchAwardType.Replace("*", "%")))
                                   .Where(c => search.SearchAwardDateFrom == null || c.AwardDate >= search.SearchAwardDateFrom)
                                   .Where(c => search.SearchAwardDateTo == null || c.AwardDate <= search.SearchAwardDateTo)
                                   .Where(c => search.SearchPaymentDateFrom == null || c.PaymentDate >= search.SearchPaymentDateFrom)
                                   .Where(c => search.SearchPaymentDateTo == null || c.PaymentDate <= search.SearchPaymentDateTo)
                                   .ToListAsync();
            DMSResult.Each(c => c.AwardSource = "DMS");

            var result = AppResult;

            foreach(PatInventorAwardViewModel dms in DMSResult)
            {
                result.Add(dms);
            }

            return Json(result.OrderBy(c => c.AwardDate).ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryModify)]
        public async Task<IActionResult> InventorAwardsUpdate([DataSourceRequest] DataSourceRequest request, int inventorId, [Bind(Prefix = "updated")]IList<PatInventorAwardViewModel> updated,
            [Bind(Prefix = "new")]IList<PatInventorAwardViewModel> added, [Bind(Prefix = "deleted")]IList<PatInventorAwardViewModel> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.AuxiliaryCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            added.Each(item => item.InventorID = inventorId);

            List<PatInventorAppAward> appAwardsUpdatedPayments = new List<PatInventorAppAward>();
            List<PatInventorDMSAward> DMSAwardsUpdatedPayments = new List<PatInventorDMSAward>();

            var updatedApps = await ToAppAwardList(added.Where(c => c.AwardSource.Equals("App")));
            var updatedDMS = await ToDMSAwardList(added.Where(c => c.AwardSource.Equals("DMS")));

            var settings = await _settings.GetSetting();
            if (settings.IsWorkflowOn)
            {
                foreach (var updatedAppRecord in updatedApps)
                {
                    var update = await _parentEntityService.ChildService.GetByIdAsync(updatedAppRecord.AwardId);
                    if (update.PaymentDate == null && updatedAppRecord.PaymentDate != null)
                        appAwardsUpdatedPayments.Add(updatedAppRecord);
                }
                foreach (var updatedDMSRecord in updatedDMS)
                {
                    var update = await _DMSparentEntityService.ChildService.GetByIdAsync(updatedDMSRecord.AwardId);
                    if (update.PaymentDate == null && updatedDMSRecord.PaymentDate != null)
                        DMSAwardsUpdatedPayments.Add(updatedDMSRecord);
                }
            }
                

            await _parentEntityService.ChildService.Update(inventorId, User.GetUserName(), updatedApps, new List<PatInventorAppAward>(), new List<PatInventorAppAward>());
            await _DMSparentEntityService.ChildService.Update(inventorId, User.GetUserName(), updatedDMS, new List<PatInventorDMSAward>(), new List<PatInventorDMSAward>());

            var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                  _localizer["Inventor Award has been saved successfully."].ToString() :
                  _localizer["Inventor Awards have been saved successfully"].ToString();

            if (settings.IsWorkflowOn)
            {
                List<WorkflowEmailViewModel> emailWorkflows = new List<WorkflowEmailViewModel>();

                foreach (var appAwardUpdatedPayment in appAwardsUpdatedPayments)
                {
                    var workFlows = new List<WorkflowViewModel>();
                    var workflowActions = new List<PatWorkflowAction>();

                    if (appAwardsUpdatedPayments.Any())
                    {
                        workflowActions = (await CheckWorkflowAction(PatWorkflowTriggerType.InventorAwardPaid)).ToList();
                    }

                    var invId = _applicationService.CountryApplications.First(c => c.AppId == appAwardUpdatedPayment.AppId).InvId;
                    var clientId = _inventionService.QueryableList.First(c => c.InvId == invId).ClientID;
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
                foreach (var DMSAwardUpdatedPayment in DMSAwardsUpdatedPayments)
                {
                    var workFlows = new List<WorkflowViewModel>();
                    var workflowActions = new List<DMSWorkflowAction>();

                    if (DMSAwardsUpdatedPayments.Any())
                    {
                        workflowActions = (await CheckWorkflowAction(WorkflowTriggerType.InventorAwardPaid)).ToList();
                    }
                    var clientId = _disclosureService.QueryableList.First(c => c.DMSId == DMSAwardUpdatedPayment.DMSId).ClientID;
                    workflowActions = workflowActions.Where(w => string.IsNullOrEmpty(w.DMSWorkflow.ClientFilter) || (w.DMSWorkflow.ClientFilter != null && w.DMSWorkflow.ClientFilter.Contains("|" + clientId.ToString() + "|"))).ToList();

                    if (workflowActions.Any())
                    {
                        //client specific will override the base
                        foreach (var item in workflowActions.Where(wf => !string.IsNullOrEmpty(wf.DMSWorkflow.ClientFilter)).ToList())
                        {
                            workflowActions.RemoveAll(bf => string.IsNullOrEmpty(bf.DMSWorkflow.ClientFilter) && bf.ActionTypeId == item.ActionTypeId);
                        }

                        var emailUrl = Url.Action("EmailDMSAward", "PatInventorAward");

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

                        var DMSEmailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.SendEmail)
                        .Select(wf => new WorkflowEmailViewModel
                        {
                            isAutoEmail = !wf.Preview,
                            qeSetupId = wf.ActionValueId,
                            autoAttachImages = wf.AutoAttachImages,
                            id = DMSAwardUpdatedPayment.AwardId,
                            fileNames = new string[] { },
                            emailUrl = wf.EmailUrl,
                        }).Distinct().ToList();
                        if (DMSEmailWorkflows.Any())
                        {
                            emailWorkflows.AddRange(DMSEmailWorkflows);
                        }
                    }
                }
                if (emailWorkflows.Any())
                {
                    return Json(new { success = success, id = 0, sendEmail = true, emailUrl = "", emailWorkflows });
                }
            }

            return Ok(new { success = success });
        }

        public async Task<List<PatWorkflowAction>> CheckWorkflowAction(PatWorkflowTriggerType triggerType)
        {
            var actions = await _dbContext.PatWorkflowActions.Where(w => w.Workflow.TriggerTypeId == (int)triggerType && w.Workflow.ActiveSwitch).Include(w => w.Workflow).ThenInclude(w => w.SystemScreen).OrderBy(w => w.OrderOfEntry).ToListAsync();
            return actions;
        }

        public async Task<List<DMSWorkflowAction>> CheckWorkflowAction(WorkflowTriggerType triggerType)
        {
            var actions = await _dbContext.DMSWorkflowActions.Where(w => w.DMSWorkflow.TriggerTypeId == (int)triggerType && w.DMSWorkflow.ActiveSwitch).Include(w => w.DMSWorkflow).OrderBy(w => w.OrderOfEntry).ToListAsync();
            return actions;
        }

        private async Task<List<PatInventorAppAward>> ToAppAwardList(IEnumerable<PatInventorAwardViewModel> viewModels)
        {
            var list = await _auxService.QueryableList.ToListAsync();
            var result = new List<PatInventorAppAward> { };

            foreach(PatInventorAwardViewModel award in viewModels)
            {
                PatInventorAppAward current = list.First(c => c.AwardId == award.AwardId);
                current.PaymentDate = award.PaymentDate;
                current.Remarks = award.Remarks;
                result.Add(current);
            }
            
            return result;
        }

        private async Task<List<PatInventorDMSAward>> ToDMSAwardList(IEnumerable<PatInventorAwardViewModel> viewModels)
        {
            var list = await _DMSauxService.QueryableList.ToListAsync();
            var result = new List<PatInventorDMSAward> { };

            foreach (PatInventorAwardViewModel award in viewModels)
            {
                PatInventorDMSAward current = list.First(c => c.AwardId == award.AwardId);
                current.PaymentDate = award.PaymentDate;
                current.Remarks = award.Remarks;
                result.Add(current);
            }

            return result;
        }

        [Authorize(Policy = PatentAuthorizationPolicy.AuxiliaryCanDelete)]
        public async Task<IActionResult> InventorAwardsDelete([Bind(Prefix = "deleted")] PatInventorAwardViewModel deleted)
        {
            if (deleted.AwardId > 0 && deleted.AwardSource.Equals("App"))
            {
                var result = _auxService.QueryableList.First(c => c.AwardId == deleted.AwardId);
                await _parentEntityService.ChildService.Update(deleted.InventorID, User.GetUserName(), new List<PatInventorAppAward>(), new List<PatInventorAppAward>(), new List<PatInventorAppAward>() { result });
                return Ok(new { success = _localizer["Inventor Award has been deleted successfully."].ToString() });
            }

            if (deleted.AwardId > 0 && deleted.AwardSource.Equals("DMS"))
            {
                var result = _DMSauxService.QueryableList.First(c => c.AwardId == deleted.AwardId);
                await _DMSparentEntityService.ChildService.Update(deleted.InventorID, User.GetUserName(), new List<PatInventorDMSAward>(), new List<PatInventorDMSAward>(), new List<PatInventorDMSAward>() { result });
                return Ok(new { success = _localizer["Inventor Award has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public IActionResult Email(int id, string awardSource)
        {
            if (awardSource.Equals("App"))
            {
                var appAward = _auxService.QueryableList.FirstOrDefault(a => a.AwardId == id);
                if (appAward == null) return BadRequest("The Award does not exist in the system.");

                var qeParam = new QuickEmailScreenParameterViewModel
                {
                    SystemType = SystemTypeCode.Patent,
                    ScreenCode = "Award-QEmail",
                    ParentScreenName = ScreenName.PatInventorAppAward,
                    ParentKey = "AwardId",
                    LogParentKey = "AppId",
                    LogParentId = appAward.AppId,
                    ParentId = appAward.AwardId,
                    ParentTable = "PC",
                    IncludeImages = false
                };
                var jsonQEParam = JsonConvert.SerializeObject(qeParam);
                return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
                //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "P", screenCode = "Award-QEmail", parentScreenName = ScreenName.PatInventorAppAward, parentKey = "AwardId", logParentKey = "AppId", parentId = appAward.AwardId, logParentId = appAward.AppId, parentTable = "PC", includeImages = false });
            }
            else
            {
                var DMSAward = _DMSauxService.QueryableList.FirstOrDefault(a => a.AwardId == id);
                if (DMSAward == null) return BadRequest("The Award does not exist in the system.");

                var qeParam = new QuickEmailScreenParameterViewModel
                {
                    SystemType = SystemTypeCode.DMS,
                    ScreenCode = "Award-QEmail",
                    ParentScreenName = ScreenName.PatInventorDMSAward,
                    ParentKey = "AwardId",
                    LogParentKey = "DMSId",
                    LogParentId = DMSAward.AwardId,
                    ParentId = DMSAward.AwardId,
                    ParentTable = "D",
                    IncludeImages = false
                };
                var jsonQEParam = JsonConvert.SerializeObject(qeParam);
                return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
                //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "D", screenCode = "Award-QEmail", parentScreenName = ScreenName.PatInventorDMSAward, parentKey = "AwardId", logParentKey = "DMSId", parentId = DMSAward.AwardId, logParentId = DMSAward.DMSId, parentTable = "D", includeImages = false });
            }
        }

        public IActionResult EmailAppAward(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
            var appAward = _auxService.QueryableList.FirstOrDefault(a => a.AwardId == id);
            if (appAward == null) return BadRequest("The Award does not exist in the system.");

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "Award-QEmail",
                ParentScreenName = ScreenName.PatInventorAppAward,
                ParentKey = "AwardId",
                LogParentKey = "AwardId",
                LogParentId = appAward.AwardId,
                ParentId = appAward.AwardId,
                ParentTable = "PC",
                IncludeImages = false,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "P", screenCode = "Award-QEmail", parentScreenName = ScreenName.PatInventorAppAward, parentKey = "AwardId", logParentKey = "AppId", parentId = appAward.AwardId, logParentId = appAward.AppId, parentTable = "PC", includeImages = false });
        }


        public IActionResult EmailDMSAward(int id, bool sendImmediately = false, int? qeSetupId = null, bool autoAttachImages = false)
        {
                var DMSAward = _DMSauxService.QueryableList.FirstOrDefault(a => a.AwardId == id);
                if (DMSAward == null) return BadRequest("The Award does not exist in the system.");

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.DMS,
                ScreenCode = "Award-QEmail",
                ParentScreenName = ScreenName.PatInventorDMSAward,
                ParentKey = "AwardId",
                LogParentKey = "AwardId",
                LogParentId = DMSAward.AwardId,
                ParentId = DMSAward.AwardId,
                ParentTable = "D",
                IncludeImages = false,
                SendImmediately = sendImmediately,
                QESetupId = qeSetupId,
                AutoAttachImages = autoAttachImages,
                QuickEmailOptOutSetting = QuickEmailOptOutSetting.Workflow
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "D", screenCode = "Award-QEmail", parentScreenName = ScreenName.PatInventorDMSAward, parentKey = "AwardId", logParentKey = "DMSId", parentId = DMSAward.AwardId, logParentId = DMSAward.DMSId, parentTable = "D", includeImages = false });
        }


        public IActionResult GetSystemTypeList()
        {
            var list = new List<SystemTypeForInventorAward>();
            if (User.IsInSystem(SystemType.Patent) && _auxService.QueryableList.Count() > 0)
            {
                var sysType = new SystemTypeForInventorAward() { SystemType = "Patent" };
                list.Add(sysType);
            }
            if (User.IsInSystem(SystemType.DMS) && _DMSauxService.QueryableList.Count() > 0)
            {
                var sysType = new SystemTypeForInventorAward() { SystemType = "Invention Disclosure" };
                list.Add(sysType);
            }
            return Json(list);
        }

        private class SystemTypeForInventorAward
        {
            public string SystemType { get; set; }
        }

        public async Task<IActionResult> GetSearchCaseNumberList(string text)
        {
            var result = await _auxService.QueryableList.ProjectTo<PatInventorAwardViewModel>().Where(c => text == null || c.CaseNumber.StartsWith(text)).Select(c => new InventorAwardsSearch { SearchField = c.CaseNumber })
                .Select(c=> new { CaseNumber = c.SearchField }).Distinct().OrderBy(c => c.CaseNumber).ToListAsync();

            var list = result;
            return Json(list);
        }

        public async Task<IActionResult> GetSearchCountryList(string text)
        {
            var result = await _auxService.QueryableList.ProjectTo<PatInventorAwardViewModel>().Where(c => text == null || c.Country.StartsWith(text)).Select(c => new { Country = c.Country })
                .Distinct().OrderBy(c => c.Country).ToListAsync();

            var list = result;
            return Json(list);
        }

        public async Task<IActionResult> GetSearchSubCaseList(string text)
        {
            var result = await _auxService.QueryableList.ProjectTo<PatInventorAwardViewModel>().Where(c => text == null || c.SubCase.StartsWith(text)).Select(c => new { SubCase = c.SubCase })
               .Distinct().OrderBy(c => c.SubCase).ToListAsync();

            var list = result;
            return Json(list);
        }

        public async Task<IActionResult> GetSearchAwardTypeList(string text)
        {
            var result = await _auxService.QueryableList.ProjectTo<PatInventorAwardViewModel>().Where(c => text == null || c.AwardType.StartsWith(text)).Select(c => new InventorAwardsSearch { SearchField = c.AwardType })
                .Union(_DMSauxService.QueryableList
                                   .ProjectTo<PatInventorAwardViewModel>().Where(c => text == null || c.AwardType.StartsWith(text)).Select(c => new InventorAwardsSearch { SearchField = c.AwardType }))
                .Select(c => new { AwardType = c.SearchField }).Distinct().OrderBy(c => c.AwardType).ToListAsync();

            var list = result;
            return Json(list);
        }

        private class InventorAwardsSearch
        {
            public string SearchField { get; set; }
        }

        public IActionResult AwardsMassUpdate(int inventorId)
        {
            var massUpdate = new InventorAwardsMassUpdateViewModel() { MassUpdateInventorId = inventorId, Controller = "PatInventorAward" };
            return PartialView("_InventorAwardsMassUpdateEntry", massUpdate);
        }

        [Authorize(Policy = SharedAuthorizationPolicy.FullModify)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> AwardsMassUpdateSave([FromBody] InventorAwardsMassUpdateViewModel massUpdate)
        {
            if (ModelState.IsValid)
            {
                //await _dbContext.Database.ExecuteSqlInterpolatedAsync($"procPatInventorAwardsMassUpdatePaymentDate @InventorId={massUpdate.MassUpdateInventorId},@PaymentDate={massUpdate.MassUpdatePaymentDate},@AwardType={massUpdate.MassUpdateAwardType},@AwardDateFrom={massUpdate.MassUpdateAwardDateFrom},@AwardDateTo={massUpdate.MassUpdateAwardDateTo},@PaymentDateOption={massUpdate.MassUpdatePaymentDateOption},@SpecificPaymentDate={massUpdate.MassUpdateSpecificPaymentDate},@UpdatedBy={User.GetUserName()}");
                //return Ok();
                var existAppAwards = await _auxService.QueryableList.Where(a => a.InventorID == (massUpdate.MassUpdateInventorId ?? 0)).ToListAsync();
                var existDMSAwards = await _DMSauxService.QueryableList.Where(a => a.InventorID == (massUpdate.MassUpdateInventorId ?? 0)).ToListAsync();

                if (massUpdate.MassUpdatePaymentDate is null)
                {
                    return BadRequest(_localizer["Please enter a payment date."].ToString());
                }

                if (massUpdate.MassUpdateAwardType is not null)
                {
                    existAppAwards = existAppAwards.Where(a => a.AwardType == massUpdate.MassUpdateAwardType).ToList();
                    existDMSAwards = existDMSAwards.Where(a => a.AwardType == massUpdate.MassUpdateAwardType).ToList();
                }

                if (massUpdate.MassUpdateAwardDateFrom is not null)
                {
                    existAppAwards = existAppAwards.Where(a => a.AwardDate >= massUpdate.MassUpdateAwardDateFrom).ToList();
                    existDMSAwards = existDMSAwards.Where(a => a.AwardDate >= massUpdate.MassUpdateAwardDateFrom).ToList();
                }

                if (massUpdate.MassUpdateAwardDateTo is not null)
                {
                    existAppAwards = existAppAwards.Where(a => a.AwardDate <= massUpdate.MassUpdateAwardDateTo).ToList();
                    existDMSAwards = existDMSAwards.Where(a => a.AwardDate <= massUpdate.MassUpdateAwardDateTo).ToList();
                }

                if (massUpdate.MassUpdatePaymentDateOption != "4")
                {
                    existAppAwards = existAppAwards.Where(a => (massUpdate.MassUpdatePaymentDateOption == "1" && a.PaymentDate is null) ||
                                                         (massUpdate.MassUpdatePaymentDateOption == "2" && a.PaymentDate is not null) ||
                                                         (massUpdate.MassUpdatePaymentDateOption == "3" && a.PaymentDate == massUpdate.MassUpdateSpecificPaymentDate)
                                                    ).ToList();
                    existDMSAwards = existDMSAwards.Where(a => (massUpdate.MassUpdatePaymentDateOption == "1" && a.PaymentDate is null) ||
                                                         (massUpdate.MassUpdatePaymentDateOption == "2" && a.PaymentDate is not null) ||
                                                         (massUpdate.MassUpdatePaymentDateOption == "3" && a.PaymentDate == massUpdate.MassUpdateSpecificPaymentDate)
                                                    ).ToList();
                }

                if (existAppAwards.Any() || existDMSAwards.Any())
                {
                    foreach (PatInventorAppAward award in existAppAwards)
                    {
                        award.PaymentDate = massUpdate.MassUpdatePaymentDate;
                    }
                    foreach (PatInventorDMSAward award in existDMSAwards)
                    {
                        award.PaymentDate = massUpdate.MassUpdatePaymentDate;
                    }

                    if (existAppAwards.Any())
                        await _parentEntityService.ChildService.Update(massUpdate.MassUpdateInventorId ?? 0, User.GetUserName(), existAppAwards, new List<PatInventorAppAward>(), new List<PatInventorAppAward>());
                    if (existDMSAwards.Any())
                        await _DMSparentEntityService.ChildService.Update(massUpdate.MassUpdateInventorId ?? 0, User.GetUserName(), existDMSAwards, new List<PatInventorDMSAward>(), new List<PatInventorDMSAward>());

                    var success = (existAppAwards.Count() + existDMSAwards.Count()) == 1 ?
                        _localizer["Inventor Award has been saved successfully."].ToString() :
                        _localizer["Inventor Awards have been saved successfully."].ToString();

                    var settings = await _settings.GetSetting();

                    if (settings.IsWorkflowOn)
                    {
                        List<WorkflowEmailViewModel> emailWorkflows = new List<WorkflowEmailViewModel>();

                        foreach (var appAwardUpdatedPayment in existAppAwards)
                        {
                            var workFlows = new List<WorkflowViewModel>();
                            var workflowActions = new List<PatWorkflowAction>();

                            if (existAppAwards.Any())
                            {
                                workflowActions = (await CheckWorkflowAction(PatWorkflowTriggerType.InventorAwardPaid)).ToList();
                            }

                            var invId = _applicationService.CountryApplications.First(c => c.AppId == appAwardUpdatedPayment.AppId).InvId;
                            var clientId = _inventionService.QueryableList.First(c => c.InvId == invId).ClientID;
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
                        foreach (var DMSAwardUpdatedPayment in existDMSAwards)
                        {
                            var workFlows = new List<WorkflowViewModel>();
                            var workflowActions = new List<DMSWorkflowAction>();

                            if (existDMSAwards.Any())
                            {
                                workflowActions = (await CheckWorkflowAction(WorkflowTriggerType.InventorAwardPaid)).ToList();
                            }
                            var clientId = _disclosureService.QueryableList.First(c => c.DMSId == DMSAwardUpdatedPayment.DMSId).ClientID;
                            workflowActions = workflowActions.Where(w => string.IsNullOrEmpty(w.DMSWorkflow.ClientFilter) || (w.DMSWorkflow.ClientFilter != null && w.DMSWorkflow.ClientFilter.Contains("|" + clientId.ToString() + "|"))).ToList();

                            if (workflowActions.Any())
                            {
                                //client specific will override the base
                                foreach (var item in workflowActions.Where(wf => !string.IsNullOrEmpty(wf.DMSWorkflow.ClientFilter)).ToList())
                                {
                                    workflowActions.RemoveAll(bf => string.IsNullOrEmpty(bf.DMSWorkflow.ClientFilter) && bf.ActionTypeId == item.ActionTypeId);
                                }

                                var emailUrl = Url.Action("EmailDMSAward", "PatInventorAward");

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

                                var DMSEmailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.SendEmail)
                                .Select(wf => new WorkflowEmailViewModel
                                {
                                    isAutoEmail = !wf.Preview,
                                    qeSetupId = wf.ActionValueId,
                                    autoAttachImages = wf.AutoAttachImages,
                                    id = DMSAwardUpdatedPayment.AwardId,
                                    fileNames = new string[] { },
                                    emailUrl = wf.EmailUrl,
                                }).Distinct().ToList();
                                if (DMSEmailWorkflows.Any())
                                {
                                    emailWorkflows.AddRange(DMSEmailWorkflows);
                                }
                            }
                        }
                        if (emailWorkflows.Any())
                        {
                            foreach (var emailWorkflow in emailWorkflows)
                            {
                                emailWorkflow.isAutoEmail = true; //send email withour preivew if mass update
                            }
                            return Json(new { success = success, id = 0, sendEmail = true, emailUrl = "", emailWorkflows });
                        }
                    }

                    return Ok(new { success = success });
                }

                return BadRequest(_localizer["No Award to update."].ToString());
            }
            return BadRequest(ModelState);
        }

        public async Task<IActionResult> InventorAwardsReadFromInvApp([DataSourceRequest] DataSourceRequest request, ShowAwardViewModel viewModel)
        {
            var list = _auxService.QueryableList.ProjectTo<PatInventorAwardViewModel>().ToList();
            var result = new List<PatInventorAwardViewModel> { };

            if(viewModel.Module.ToLower() == "inv")
            {
                var applications = _applicationService.CountryApplications.Where(c => c.InvId == viewModel.ParentId);
                foreach(var application in applications)
                {
                    //var tempList = list.Where(c => c.Id == application.AppId && c.InventorID == viewModel.InventorID);
                    //if(tempList.Count() > 0)
                    //    result.AddRange(tempList.AsQueryable().ProjectTo<PatInventorAwardViewModel>());
                    result.AddRange(list.Where(c => c.Id == application.AppId && c.InventorID == viewModel.InventorID));
                }
            }
            else if (viewModel.Module.ToLower() == "app")
            {
                //var tempList = list.Where(c => c.Id == viewModel.ParentId && c.InventorID == viewModel.InventorID);
                //if (tempList.Count() > 0)
                //    result.AddRange(tempList.AsQueryable().ProjectTo<PatInventorAwardViewModel>());
                result.AddRange(list.Where(c => c.Id == viewModel.ParentId && c.InventorID == viewModel.InventorID));
            }

            result.Each(c => c.AwardSource = "App");

            return Json(result.OrderBy(c => c.AwardDate).ToDataSourceResult(request));
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            //var countries = _priorityService.QueryableList
            //                        .Select(s => new { Country = s.Country, CountryName = s.PriorityCountry.CountryName })
            //                        .Distinct().OrderBy(property)
            //                        .BuildCriteria(property, text, filterType);
            var result = _auxService.QueryableList
                .Select(c => new { Country = c.PatCountryApplication.Country, CountryName = c.PatCountryApplication.PatCountry.CountryName })
                .Distinct().OrderBy(property)
                .BuildCriteria(property, text, filterType);
            return await GetPicklistData(result, request);
        }
    }
}