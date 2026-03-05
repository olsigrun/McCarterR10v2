using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime;
using System.Text;
using System.Threading.Tasks;
using DocumentFormat.OpenXml.Wordprocessing;
using GleamTech.AspNet;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Localization;
using Microsoft.SharePoint.Client;
using Newtonsoft.Json;
using OpenIddict.Validation.AspNetCore;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Core.Interfaces.Shared;
using R10.Core.Services.Shared;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Services;
using R10.Web.Services.DocumentStorage;

namespace R10.Web.Areas.RTS.Controllers
{
    //[Area("Patent"), Authorize(AuthenticationSchemes = AuthSchemes, Policy = PatentAuthorizationPolicy.CanAccessRTS)]
    [Area("Patent"), Authorize(AuthenticationSchemes = AuthSchemes, Policy = PatentAuthorizationPolicy.CanAccessSystem)] //allow Limited
    public class RTSInfoController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IRTSService _rtsService;
        private readonly ICountryApplicationService _applicationService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IEntityService<PatApplicationStatus> _applicationStatusService;
        private readonly IApplicationDbContext _repository;
        private readonly IPatActionDueViewModelService _actionDueViewModelService;
        private readonly IEPOService _epoService;
        private readonly IEntityService<PatEPOMailLog> _epoMailLogService;
        private readonly IDocumentService _docService;
        private readonly INumberFormatService _numberFormatService;
        private readonly IWorkflowViewModelService _workflowViewModelService;

        private const string AuthSchemes = "Identity.Application" + "," + OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme;

        public RTSInfoController(ICountryApplicationService applicationService, IRTSService rtsService,
                                 IAuthorizationService authService, IStringLocalizer<SharedResource> localizer, ISystemSettings<PatSetting> settings,
                                 IEntityService<PatApplicationStatus> applicationStatusService,
                                 IApplicationDbContext repository, IPatActionDueViewModelService actionDueViewModelService, 
                                 IEPOService epoService, IEntityService<PatEPOMailLog> epoMailLogService,
                                 IDocumentService docService, INumberFormatService numberFormatService, 
                                 IWorkflowViewModelService workflowViewModelService)
        {
            _applicationService = applicationService;
            _rtsService = rtsService;
            _authService = authService;
            _localizer = localizer;
            _settings = settings;
            _applicationStatusService = applicationStatusService;
            _repository = repository;
            _actionDueViewModelService = actionDueViewModelService;
            _epoService = epoService;
            _epoMailLogService = epoMailLogService;
            _docService = docService;
            _numberFormatService = numberFormatService;
            _workflowViewModelService = workflowViewModelService;
        }

        public async Task<IActionResult> GetSearchActionList(string property, string text, FilterType filterType)
        {
            var list = _rtsService.RTSSearchActions;
            return Json(await QueryHelper.GetPicklistDataAsync(list, property, text, filterType));
        }

        [HttpPost]
        public async Task<IActionResult> PublicDataMenu(string country, int appId, string activeTab)
        {
            var menu = await _rtsService.GetMenu(country);
            var plAppId = await GetPLAppId(appId);

            if (!_epoService.IsAPIOn())
                menu.RemoveAll(d => d.UserControlId?.ToLower() == "rtsepomailbox");

            return PartialView("_RTSPublicDataMenu", new RTSPublicDataMenuViewModel { AppId = appId, PLAppId = plAppId, ActiveTab = activeTab, InfoMenu = menu });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetPublicDataInfo(int appId, string rtsMenuChoice)
        {
            var plAppId = await GetPLAppId(appId);
            switch (rtsMenuChoice.ToLower())
            {
                case "rtscaseinfo":
                    return await CaseInfo(plAppId);

                case "rtsusbiblio":
                    return BiblioUS(plAppId);

                case "rtsassignment":
                    return await GetAssignments(plAppId);

                case "rtspriority":
                    return await GetPriorities(plAppId);

                case "rtsabstract":
                    return GetAbstractClaims(plAppId);

                case "rtsreferences":
                    return await GetReferences(plAppId);

                case "rtspta":
                    return await GetPTA(plAppId);

                case "rtscontinuity":
                    return await GetContinuity(plAppId);

                case "rtsusagent":
                    return await GetCorrespondence(plAppId);

                case "rtsifw":
                    return await GetIFW(plAppId);

                case "rtsaction":
                    return GetActions(plAppId);

                case "rtsagent":
                    return await GetAgents(plAppId);

                case "rtsactionupdhist":
                    return await GetActionUpdHistory(plAppId);

                case "rtsactionclosedupdhist":
                    return GetActionClosedUpdHistory(plAppId);

                case "rtsdescountry":
                    return await GetDesCountries(plAppId);

                case "rtspfsdoc":
                    return await GetPFSDocs(appId);

                case "rtslsd":
                    return await GetLSDs(appId);

                case "rtsipc":
                    return await GetIPCs(appId);

                case "rtscpc":
                    return await GetCPCs(appId);

                case "rtspfscountryupdhist":
                    return GetPFSCtryAppUpdHistory(appId);

                case "rtspfstitleupdhist":
                    return await GetPFSTitleUpdateHistory(appId);

                case "rtspfsabstractupdhist":
                    return await GetPFSAbstractUpdateHistory(appId);

                case "rtsepomailbox":
                    return await GetEPOMailbox(appId);

                default:
                    return await CaseInfo(plAppId);

            }

        }

        public async Task<IActionResult> GetFileHistory([DataSourceRequest] DataSourceRequest request, int id)
        {
            var plAppId = await GetPLAppId(id);
            var model = (await _rtsService.GetIFWs(plAppId)).Where(i => !string.IsNullOrEmpty(i.Filename))
                         .Select(f => new FileHistoryInfoViewModel
                         {
                             RecId = f.PLAppId,
                             Description = f.Description,
                             MailRoomDate=f.MailRoomDate,
                             Filename = f.Filename,
                             NoPages = f.NoPages,
                             PageStart = f.PageStart,
                             DocName=f.DocName,
                             CaseNumber = f.CaseNumber,
                             Country = f.Country,
                             SubCase = f.SubCase
                         }).ToList();

            //Include documents from MyEPO
            var epoLogs = await _epoMailLogService.QueryableList.AsNoTracking().Where(d => d.AppId == id).ToListAsync();
            if (epoLogs != null && epoLogs.Count > 0)
            {
                var docIds = new List<int>();
                foreach (var log in epoLogs)
                {
                    if (!string.IsNullOrEmpty(log.DocId))
                    {
                        var temp_docIds = log.DocId.Split("|").Where(d => !string.IsNullOrEmpty(d)).Select(d =>
                        {
                            int tempOut;
                            bool isInt = false;
                            if (int.TryParse(d, out tempOut))
                            {
                                isInt = true;
                            }
                            return new { tempOut, isInt };
                        }).Where(d => d.isInt).Select(d => d.tempOut).ToList();

                        if (temp_docIds != null && temp_docIds.Count > 0) docIds.AddRange(temp_docIds);                        
                    }
                }

                if (docIds.Count > 0)
                {
                    var application = await _applicationService.CountryApplications.AsNoTracking()
                                                .Where(d => d.AppId == id).Select(d => new { d.CaseNumber, d.Country, d.SubCase }).FirstOrDefaultAsync();
                    //var viewUrl = Url.Action("GetEPOMailFile", "FileViewer", new { area = "", system = SystemType.Patent, screenCode = ScreenCode.Application, appId = id, zoom = 1 });
                    var settings = await _settings.GetSetting();
                    //if (settings.IsSharePointIntegrationOn) viewUrl = Url.Action("DownloadEPOMailFile", "SharePointGraph", new { area = "Shared", systemType = SystemTypeCode.Patent });

                    var documents = await _docService.DocDocuments.AsNoTracking().Where(d => docIds.Contains(d.DocId))
                                                    .Select(d => new FileHistoryInfoViewModel()
                                                    {
                                                        RecId = id,
                                                        Description = d.DocName,
                                                        MailRoomDate = d.DateCreated,
                                                        Filename = d.DocFile != null ? d.DocFile.DocFileName : d.DocName,                                                           
                                                        NoPages = 0,
                                                        PageStart = 1,
                                                        DocName = d.DocName,
                                                        CaseNumber = application != null ? application.CaseNumber : "",
                                                        Country = application != null ? application.Country : "",
                                                        SubCase = application != null ? application.SubCase : "",
                                                        ViewUrl = settings.IsSharePointIntegrationOn ? (Url.Action("DownloadEPOMailFile", "SharePointGraph", new { area = "Shared", systemType = SystemTypeCode.Patent, caseNumber = application != null ? application.CaseNumber : "", country = application != null ? application.Country : "", subCase = application != null ? application.SubCase : "", driveItemId = d.DocFile != null ? d.DocFile.DriveItemId : "", fileName = d.DocName, zoom = 1 })) : (Url.Action("GetEPOMailFile", "FileViewer", new { area = "", system = SystemTypeCode.Patent, screenCode = ScreenCode.Application, appId = id, filename = (d.DocFile != null ? d.DocFile.DocFileName : ""), zoom = 1 })),
                                                        DriveItemId = d.DocFile != null ? d.DocFile.DriveItemId : ""
                                                    }).Distinct().ToListAsync();                   

                    if (documents != null && documents.Count > 0) model.AddRange(documents);
                }  
            }

            var result = model.ToDataSourceResult(request);
            return Json(result);
        }

        #region Workflow
        [HttpPost]
        public async Task<IActionResult> ProcessRTSUpdateWorkflow()
        {
            var settings = await _settings.GetSetting();
            var workFlows = new List<RTSUpdateWorkflowViewModel>();
            var emailUrl = "";
            var cutoffMonths = settings.RTSUpdateWorkflowCutOff;

            if (settings.IsWorkflowOn && settings.IsRTSUpdateWorkflowOn) {
                var applicationStatusList = await _applicationStatusService.QueryableList.ToListAsync();
                var grantedApplicationStatus = applicationStatusList.Where(st => st.ApplicationStatus.ToLower() == "granted").FirstOrDefault();
                var publishedApplicationStatus = applicationStatusList.Where(st => st.ApplicationStatus.ToLower() == "published").FirstOrDefault();

                var grantedWorkflowActions = new List<PatWorkflowAction>();
                if (grantedApplicationStatus != null)
                {
                    grantedWorkflowActions = (await _applicationService.CheckWorkflowAction(PatWorkflowTriggerType.StatusChanged)).Where(w => w.Workflow.TriggerValueId == grantedApplicationStatus.StatusId || w.Workflow.TriggerValueId == 0).ToList();
                }

                var publishedWorkflowActions = new List<PatWorkflowAction>();
                if (publishedApplicationStatus != null)
                {
                    publishedWorkflowActions = (await _applicationService.CheckWorkflowAction(PatWorkflowTriggerType.StatusChanged)).Where(w => w.Workflow.TriggerValueId == publishedApplicationStatus.StatusId || w.Workflow.TriggerValueId == 0).ToList();
                }

                if (grantedWorkflowActions.Any() || publishedWorkflowActions.Any()) {
                    var batches = await _rtsService.GetPFSUpdatesForWorkflow();

                    foreach (var batch in batches)
                    {
                        if (grantedWorkflowActions.Any()) {
                            var grantedCases = await _rtsService.GetPFSUpdatesToGrantedForWorkflow(batch.BatchId);
                            if (grantedCases.Any()) {
                                foreach (var rec in grantedCases) {
                                    var process = !settings.IsRTSUpdateWorkflowDateCheckOn;

                                    if (rec.IssDate.HasValue) {
                                        var date = DateTime.Now.AddMonths(cutoffMonths * -1);
                                        process = rec.IssDate >= date;
                                    }

                                    if (process) {
                                        var app = await _applicationService.CountryApplications.Where(c => c.AppId == rec.AppId).Include(c => c.Invention).Include(c => c.PatApplicationStatus).FirstOrDefaultAsync();
                                        grantedWorkflowActions = (await _workflowViewModelService.GetCountryApplicationWorkflowActions(app, PatWorkflowTriggerType.StatusChanged)).Where(w => w.Workflow.TriggerValueId == grantedApplicationStatus.StatusId || w.Workflow.TriggerValueId == 0).ToList();
                                        if (grantedWorkflowActions.Any())
                                        {
                                            foreach (var item in grantedWorkflowActions)
                                            {
                                                workFlows.Add(new RTSUpdateWorkflowViewModel
                                                {
                                                    ActionTypeId = item.ActionTypeId,
                                                    ActionValueId = item.ActionValueId,
                                                    AppId = rec.AppId,
                                                    InvId = rec.InvId,
                                                    QESetupId = item.ActionValueId,
                                                    AutoAttachImages = item.IncludeAttachments,
                                                    BatchId = rec.BatchId,
                                                    PubDate = rec.PubDate,
                                                    IssDate = rec.IssDate
                                                });
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        if (publishedWorkflowActions.Any())
                        {
                            var publishedCases = await _rtsService.GetPFSUpdatesToPublishedForWorkflow(batch.BatchId);
                            if (publishedCases.Any())
                            {
                                foreach (var rec in publishedCases)
                                {
                                    var process = !settings.IsRTSUpdateWorkflowDateCheckOn;
                                    if (rec.PubDate.HasValue)
                                    {
                                        var date = DateTime.Now.AddMonths(cutoffMonths * -1);
                                        process = rec.PubDate >= date;
                                    }

                                    if (process) {
                                        var app = await _applicationService.CountryApplications.Where(c => c.AppId == rec.AppId).Include(c => c.Invention).Include(c => c.PatApplicationStatus).FirstOrDefaultAsync();
                                        publishedWorkflowActions = (await _workflowViewModelService.GetCountryApplicationWorkflowActions(app, PatWorkflowTriggerType.StatusChanged)).Where(w => w.Workflow.TriggerValueId == publishedApplicationStatus.StatusId || w.Workflow.TriggerValueId == 0).ToList();
                                        if (publishedWorkflowActions.Any())
                                        {
                                            foreach (var item in publishedWorkflowActions)
                                            {
                                                workFlows.Add(new RTSUpdateWorkflowViewModel
                                                {
                                                    ActionTypeId = item.ActionTypeId,
                                                    ActionValueId = item.ActionValueId,
                                                    AppId = rec.AppId,
                                                    InvId = rec.InvId,
                                                    QESetupId = item.ActionValueId,
                                                    AutoAttachImages = item.IncludeAttachments,
                                                    BatchId = rec.BatchId,
                                                    PubDate = rec.PubDate,
                                                    IssDate = rec.IssDate
                                                });
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.CreateAction).Distinct().ToList();
                        foreach (var item in createActionWorkflows)
                        {
                            await _applicationService.GenerateWorkflowAction(item.AppId, item.ActionValueId, DateTime.Now);
                        }

                        var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.CloseAction).Distinct().ToList();
                        foreach (var item in closeActionWorkflows)
                        {
                            await _applicationService.CloseWorkflowAction(item.AppId, item.ActionValueId);
                        }

                    } //foreach (var batch in batches)
                } //if (grantedWorkflowActions.Any() || publishedWorkflowActions.Any())
            }
            var emailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.SendEmail).Distinct().ToList();
            return Json(emailWorkflows);
        }

        [HttpPost]
        public  IActionResult StampRTSUpdateWorkflow([FromBody] List<RTSUpdateWorkflowViewModel> updates)
        {
            var batches = updates.Select(u => u.BatchId).Distinct().ToList();
            foreach (var batch in batches)
            {
                foreach (var rec in updates.Where(r => r.BatchId == batch).ToList())
                {
                    _rtsService.MarkPFSUpdatesWorkflowAsGenerated(batch, rec.AppId);
                }
                _rtsService.MarkPFSUpdatesWorkflowBatchAsGenerated(batch);
            }  
            return Ok();    
        }

        //[HttpPost]
        public async Task<IActionResult> ProcessRTSAutoDocketActionWorkflow()
        {
            var newActions = await _repository.PatActionDues.Include(ad => ad.CountryApplication).Include(ad=> ad.DueDates).Where(ad => (bool)ad.IsElectronic && ad.AutoDocketWorkflowStatus == "1").AsNoTracking().ToListAsync();
            var completedActions = await _repository.PatActionDues.Include(ad => ad.CountryApplication).Where(ad => (bool)ad.IsElectronic && ad.AutoDocketWorkflowStatus == "3").AsNoTracking().ToListAsync();
            var emailUrl = Url.Action("EmailSaveWorkflow");
            var emailWorkflows = new List<RTSAutoDocketActionWorkflowViewModel>();

            if (newActions.Any())
            {
                foreach (var actionDue in newActions)
                {
                    //indicator workflow (already handled in stored procs that add pto mapped actions)
                    //var dueDatesFromWorkflow = await _applicationService.GenerateDueDateFromActionParameterWorkflow(actionDue, actionDue.DueDates, PatWorkflowTriggerType.Indicator);
                    //if (dueDatesFromWorkflow != null && dueDatesFromWorkflow.Any())
                    //{
                    //    dueDatesFromWorkflow.Each(dd => { dd.DateCreated = DateTime.Now; dd.LastUpdate = DateTime.Now; });
                    //    actionDue.DueDates.AddRange(dueDatesFromWorkflow);
                    //    await _repository.SaveChangesAsync();
                    //}

                    //new action workflow
                    var wfs = await _actionDueViewModelService.NewOrCompletedActionWorkflow(actionDue, emailUrl, true);
                    if (wfs != null && wfs.Any())
                    {
                        var list = wfs.Select(w => new RTSAutoDocketActionWorkflowViewModel
                        {
                            InvId = actionDue.CountryApplication.InvId,
                            AppId = actionDue.CountryApplication.AppId,
                            ActId = actionDue.ActId,
                            QESetupId = w.qeSetupId,
                            AutoAttachImages = w.autoAttachImages
                        }).ToList();
                        emailWorkflows.AddRange(list);
                    }
                }
            }

            if (completedActions.Any())
            {
                foreach (var actionDue in completedActions)
                {
                    var wfs = await _actionDueViewModelService.NewOrCompletedActionWorkflow(actionDue, emailUrl, false);
                    if (wfs != null && wfs.Any())
                    {
                        var list = wfs.Select(w => new RTSAutoDocketActionWorkflowViewModel
                        {
                            InvId = actionDue.CountryApplication.InvId,
                            AppId = actionDue.CountryApplication.AppId,
                            ActId = actionDue.ActId,
                            QESetupId = w.qeSetupId,
                            AutoAttachImages = w.autoAttachImages
                        }).ToList();
                        emailWorkflows.AddRange(list);
                    }
                }
            }
            return Json(emailWorkflows);
        }

        [HttpPost]
        public IActionResult StampRTSAutoDocketActionWorkflow([FromBody] List<RTSAutoDocketActionWorkflowViewModel> updates)
        {
            foreach (var item in updates)
            {
                _rtsService.MarkRTSAutoDocketActionWorkflowAsGenerated(item.ActId);
            }
            return Ok();
        }


        #endregion

        private async Task<int> GetPLAppId(int appId)
        {
            var plSearch = await _rtsService.RTSSearchRecords.FirstOrDefaultAsync(s => s.PMSAppId == appId);
            return (plSearch?.PLAppId) ?? -1;
        }

        private async Task<IActionResult> CaseInfo(int plAppId)
        {
            var model = _rtsService.GetCaseInfo(plAppId) ?? new RTSSearchBiblioDTO { PLAppId = plAppId };

            if (plAppId > 0)
               model.Inventors = await _rtsService.GetInventors(plAppId);
            model.Titles = await _rtsService.GetTitles(plAppId);

            return PartialView("_RTSCaseInfo", model);
        }

        private IActionResult BiblioUS(int plAppId)
        {
            var model = _rtsService.GetBiblioUS(plAppId);
            if (model == null)
            {
                model = new RTSSearchBiblioUSDTO();
            }
            return PartialView("_RTSUSBiblio", model);
        }

        private async Task<IActionResult> GetAssignments(int plAppId)
        {
            ViewBag.PLAppId = plAppId;
            var assignments = await _rtsService.GetAssignments(plAppId);
            return PartialView("_RTSAssignments", assignments);
        }

        private async Task<IActionResult> GetPriorities(int plAppId)
        {
            ViewBag.PLAppId = plAppId;
            var priorities = await _rtsService.GetPriorities(plAppId);
            return PartialView("_RTSPriority", priorities);
        }

        private IActionResult GetAbstractClaims(int plAppId)
        {
            var model =  _rtsService.GetAbstractClaims(plAppId);
            if (model == null)
            {
                model = new RTSSearchAbstractDTO();
            }
            return PartialView("_RTSAbstract", model);
        }

        private async Task<IActionResult> GetReferences(int plAppId)
        {
            ViewBag.PLAppId = plAppId;
            var docsCited = await _rtsService.GetDocsCited(plAppId);
            var docsRefBy = await _rtsService.GetDocsRefBy(plAppId);
            return PartialView("_RTSReferences", new RTSReferencesViewModel { DocsCited = docsCited, DocsRefBy = docsRefBy });
        }

        private async Task<IActionResult> GetPTA(int plAppId)
        {
            ViewBag.PLAppId = plAppId;
            var pta = await _rtsService.GetPTAs(plAppId);
            return PartialView("_RTSPTA", pta);
        }

        private async Task<IActionResult> GetContinuity(int plAppId)
        {
            ViewBag.PLAppId = plAppId;
            var parents = await _rtsService.GetContinuitiesParent(plAppId);
            var children = await _rtsService.GetContinuitiesChild(plAppId);
            return PartialView("_RTSContinuity", new RTSContinuityViewModel { ParentContinuities = parents, ChildContinuities = children });
        }

        private async Task<IActionResult> GetCorrespondence(int plAppId)
        {
            var model =  _rtsService.GetCorrespondence(plAppId) ?? new RTSSearchUSCorrespondenceDTO();
            model.Agents = await _rtsService.GetAgents(plAppId);
            return PartialView("_RTSUSAgents", model);

        }

        private async Task<IActionResult> GetAgents(int plAppId)
        {
            ViewBag.plAppId = plAppId;
            var model = await _rtsService.GetAgents(plAppId);
            return PartialView("_RTSAgents", model);

        }

        private async Task<IActionResult> GetIFW(int plAppId)
        {
            ViewBag.PLAppId = plAppId;
            var model = await _rtsService.GetIFWs(plAppId);
            return PartialView("_RTSIFW", model);
        }

        //Use for Dashboard widget criteria
        public async Task<IActionResult> GetSearchPTODocumentList(string property, string text, FilterType filterType)
        {
            var list = await _rtsService.GetSearchPTODocuments();
            return Json(list.OrderBy(o => o.Description));
        }

        private IActionResult GetActions(int plAppId)
        {
            ViewBag.PLAppId = plAppId;
            //return PartialView("_RTSActions");
            return ViewComponent("GridRTSAction", new GridOptions { ParentId = plAppId, ParentScreen = "CA" });

        }

        public async Task<IActionResult> GetActionsAsDownloadedData([DataSourceRequest] DataSourceRequest request, int plAppId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var actions = (await _rtsService.GetActionsAsDownloaded(plAppId)).ToDataSourceResult(request);
            return Json(actions);
        }

        public async Task<IActionResult> GetActionsAsMatchedData([DataSourceRequest] DataSourceRequest request, int plAppId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var actions = (await _rtsService.GetActionsAsMatched(plAppId)).ToDataSourceResult(request);
            return Json(actions);
        }

        private async Task<IActionResult> GetDesCountries(int plAppId)
        {
            ViewBag.PLAppId = plAppId;
            var model = await _rtsService.GetDesCountries(plAppId);
            return PartialView("_RTSDesCountry", model);
        }

        private async Task<IActionResult> GetPFSDocs(int appId)
        {
            ViewBag.AppId = appId;
            var model = await _rtsService.GetPFSDocs(appId);
            return PartialView("_RTSPFSDoc", model);
        }

        private async Task<IActionResult> GetLSDs(int appId)
        {
            ViewBag.AppId = appId;
            var model = await _rtsService.GetLSDs(appId);
            return PartialView("_RTSLSD", model);
        }

        private async Task<IActionResult> GetIPCs(int appId)
        {
            ViewBag.AppId = appId;
            var model = await _rtsService.GetIPCs(appId);
            return PartialView("_RTSIPC", model);
        }

        private async Task<IActionResult> GetCPCs(int appId)
        {
            ViewBag.AppId = appId;
            var model = await _rtsService.GetCPCs(appId);
            return PartialView("_RTSCPC", model);
        }

        private IActionResult GetPFSCtryAppUpdHistory(int appId)
        {
            var updates = new RTSCountryAppUpdHistoryViewModel();
            var model =  _rtsService.GetPFSCtryAppUpdHistory(appId);
            if (model != null)
            {
                updates.AppId = model.AppId;
                updates.BatchId = model.BatchId;
                updates.LastUpdate = model.LastUpdate;
                updates.UserId = model.UserId;

                var fields = new List<RTSCountryAppUpdHistoryFieldsViewModel>
                {
                    new RTSCountryAppUpdHistoryFieldsViewModel
                    { FieldName=_localizer["Application No."],OldValue=model.PMSApplNumber,NewValue=model.ApplNumber,Reverted=model.UndoApplNumber},

                    new RTSCountryAppUpdHistoryFieldsViewModel
                        { FieldName=_localizer["Publication No."],OldValue=model.PMSPubNumber,NewValue=model.PubNumber,Reverted=model.UndoPubNumber },

                    new RTSCountryAppUpdHistoryFieldsViewModel
                        { FieldName=_localizer["Patent No."],OldValue=model.PMSPatNumber,NewValue=model.PatNumber,Reverted=model.UndoPatNumber},

                    new RTSCountryAppUpdHistoryFieldsViewModel
                        { FieldName=_localizer["Parent PCT No."],OldValue=model.PMSParentPCTNumber,NewValue=model.PriorityNumber,Reverted=model.UndoPriorityNumber},

                    new RTSCountryAppUpdHistoryFieldsViewModel
                        { FieldName=_localizer["Filing Date"],OldValue=model.PMSFilDate.FormatToDisplay(),NewValue=model.FilDate.FormatToDisplay(),Reverted=model.UndoFilDate},

                    new RTSCountryAppUpdHistoryFieldsViewModel
                        { FieldName=_localizer["Publication Date"],OldValue=model.PMSPubDate.FormatToDisplay(),NewValue=model.PubDate.FormatToDisplay(),Reverted=model.UndoPubDate},

                    new RTSCountryAppUpdHistoryFieldsViewModel
                        { FieldName=_localizer["Issue Date"],OldValue=model.PMSIssDate.FormatToDisplay(),NewValue=model.IssDate.FormatToDisplay(),Reverted=model.UndoIssDate},

                    new RTSCountryAppUpdHistoryFieldsViewModel
                        { FieldName=_localizer["Parent PCT Date"],OldValue=model.PMSParentPCTDate.FormatToDisplay(),NewValue=model.PriorityDate.FormatToDisplay(),Reverted=model.UndoPriorityDate}
                };
                updates.UpdatedFields = fields;

            }
            return PartialView("_RTSPFSCountryAppUpdHistory", updates);
        }

        private async Task<IActionResult> GetActionUpdHistory(int plAppId)
        {
            ViewBag.PLAppId = plAppId;
            var canUndo = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;
            ViewBag.CanUndo = canUndo;

            return PartialView("_RTSActionUpdHistory");
        }

        public async Task<IActionResult> GetActionUpdHistoryBatches(int plAppId, int revertType)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _rtsService.GetActionUpdHistoryBatches(plAppId, revertType)).Select(b => new { JobId = b.JobId, ChangeDate = b.ChangeDate.ToString("dd-MMM-yyyy hh:mm:ss tt") });
            return Json(updates);
        }

        [HttpPost("GetActionUpdHistoryData/{plAppId}")]
        public async Task<IActionResult> GetActionUpdHistoryData([DataSourceRequest] DataSourceRequest request,
                                                                int plAppId, int revertType, int jobId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _rtsService.GetActionUpdHistory(plAppId, revertType, jobId)).ToDataSourceResult(request);
            return Json(updates);
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ActionUpdHistoryUndo(RTSActionUpdHistoryUndoViewModel undoParams)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            await _rtsService.UndoActions(undoParams.JobId, undoParams.PLAppId, User.GetUserName());
            return Ok();
        }

        [HttpGet()]
        private IActionResult GetActionClosedUpdHistory(int plAppId)
        {
            ViewBag.PLAppId = plAppId;
            return PartialView("_RTSActionClosedUpdHistory");
        }

        public async Task<IActionResult> GetActionClosedUpdHistoryBatches(int plAppId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _rtsService.GetActionClosedUpdHistoryBatches(plAppId)).Select(b => new { b.JobId, ChangeDate = b.ChangeDate.ToString("dd-MMM-yyyy hh:mm:ss tt") });
            return Json(updates);
        }

        public async Task<IActionResult> GetActionClosedUpdHistoryData([DataSourceRequest] DataSourceRequest request, int plAppId, int jobId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var updates = (await _rtsService.GetActionClosedUpdHistory(plAppId, jobId)).ToDataSourceResult(request);
            return Json(updates);
        }

        [HttpGet()]
        private async Task<IActionResult> GetPFSTitleUpdateHistory(int appId)
        {
            ViewBag.AppId = appId;
            var model = await _rtsService.GetPFSTitleUpdHistory(appId);
            return PartialView("_RTSPFSTitleUpdHistory", model);
        }

        [HttpGet()]
        private async Task<IActionResult> GetPFSAbstractUpdateHistory(int appId)
        {
            ViewBag.AppId = appId;
            var model = await _rtsService.GetPFSAbstractUpdHistory(appId);
            return PartialView("_RTSPFSAbstractUpdHistory", model);
        }

        //[HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SearchPFS([FromBody] RTSPFSSearchInput searchInput)
        {
            //if (searchInput.SearchNo.Length > 7)
            //   searchInput.SearchNo = searchInput.SearchNo.Right(7); 

            var result = await _rtsService.SearchInpadoc(searchInput);
            result.ForEach(o => {
                o.FilDateDisplay = o.FilDate.FormatToDisplay();
                o.PubDateDisplay = o.PubDate.FormatToDisplay();
                o.IssDateDisplay = o.IssDate.FormatToDisplay();
                o.PCTDateDisplay = o.PCTDate.FormatToDisplay();
                o.ParentDateDisplay = o.ParentDate.FormatToDisplay();
                o.Country = searchInput.SearchCountry;
                o.CaseType = searchInput.SearchCaseType;
                o.NumberType = searchInput.SearchNumberType;

                switch (searchInput.SearchNumberType)
                {
                    case WebLinksNumberType.AppNo:
                        o.DisplayKey = $"{o.AppNo} | {o.FilDateDisplay}";
                        break;

                    case WebLinksNumberType.PubNo:
                        o.DisplayKey = $"{o.PubNo} | {o.PubDateDisplay}";
                        break;

                    default:
                        o.DisplayKey = $"{o.PatNo} | {o.IssDateDisplay}";
                        break;
                }

                if (searchInput.ForIDS) {
                    o.DisplayKey = o.DisplayKey + $"|{o.KD}|{o.AppNo}";
                }
            });

            var sortedList = result.AsQueryable();
            switch (searchInput.SearchNumberType)
            {
                case WebLinksNumberType.AppNo:
                    sortedList = sortedList.OrderByDescending(o => o.FilDate);
                    break;

                case WebLinksNumberType.PubNo:
                    sortedList = sortedList.OrderByDescending(o => o.PubDate);
                    break;

                default:
                    sortedList = sortedList.OrderByDescending(o => o.IssDate);
                    break;
            }
            return Json(sortedList);
        }

        //[HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> FormatPFS([FromBody] RTSPFSSearchOutput data)
        {
            await _rtsService.FormatInpadoc(data.Country, data.CaseType, data.NumberType, data);
            return Json(data);
        }

        //[HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult PreviewPFS([FromBody] RTSPFSSearchOutput data)
        {
            return PartialView("_RTSPFSPreview", data);
        }

        public IActionResult PFSPickListTemplate(string numType)
        {
            string numberLabel;
            string dateLabel;
            switch (numType)
            {
                case "A":
                    numberLabel = "Application No.";
                    dateLabel = "Filing Date";
                    break;
                case "U":
                    numberLabel = "Publication No.";
                    dateLabel = "Publication Date";
                    break;

                default:
                    numberLabel = "Patent No.";
                    dateLabel = "Issue Date";
                    break;
            }

            ViewBag.NumberLabel = _localizer[numberLabel];
            ViewBag.DateLabel = _localizer[dateLabel];
            return PartialView("_RTSPFSPickList");
        }

        private async Task<IActionResult> GetEPOMailbox(int appId)
        {            
            ViewBag.AppId = appId;
            var model = new List<RTSEPOMailboxViewModel>();

            //Check and download new documents from MyEPO Mailbox
            try
            {
                var userName = User.GetUserName();
                var userEmail = User.GetEmail();
                var resultCount = await _epoService.DownloadEPOMailDocuments(new List<int>() { appId }, userName, userEmail, 0);
            }
            catch (Exception ex)
            {
                var error = ex.Message;
            }

            //Get documents
            var epoLogs = await _epoMailLogService.QueryableList.AsNoTracking().Where(d => d.AppId == appId).ToListAsync();
            if (epoLogs != null && epoLogs.Count > 0)
            {
                foreach (var log in epoLogs)
                {
                    if (!string.IsNullOrEmpty(log.DocId))
                    {
                        var docIds = log.DocId.Split("|").Where(d => !string.IsNullOrEmpty(d)).Select(d =>
                        {
                            int tempOut;
                            bool isInt = false;
                            if (int.TryParse(d, out tempOut))
                            {
                                isInt = true;
                            }
                            return new { tempOut, isInt };
                        }).Where(d => d.isInt).Select(d => d.tempOut).ToList();

                        if (docIds != null && docIds.Count > 0)
                        {
                            model.AddRange(docIds.Select(d => new RTSEPOMailboxViewModel() { Description = string.Empty, DispatchDate = log.DispatchDate, DocId = d }).ToList());
                        }

                    }                    
                }

                if (model.Count > 0)
                {
                    var docIds = model.Select(d => d.DocId).Distinct().ToList();
                    var documents = await _docService.DocDocuments.AsNoTracking().Where(d => docIds.Contains(d.DocId))
                                                .Select(d => new { 
                                                    DocName = d.DocName,
                                                    DocId = d.DocId, 
                                                    DriveItemId = d.DocFile != null ? d.DocFile.DriveItemId : "",
                                                    DocFileName = d.DocFile != null ? d.DocFile.DocFileName : ""
                                                }).Distinct().ToListAsync();
                    foreach (var vm in model)
                    {
                        var document = documents.Where(d => d.DocId == vm.DocId).FirstOrDefault();
                        if (document != null)
                        {
                            vm.Description = document.DocName;
                            vm.DriveItemId = document.DriveItemId;
                            vm.DocFileName = document.DocFileName;
                        }
                    }

                    var application = await _applicationService.CountryApplications.AsNoTracking().Where(d => d.AppId == appId).Select(d => new { d.AppId, d.CaseNumber, d.Country, d.SubCase }).FirstOrDefaultAsync();
                    if (application != null)
                        model.ForEach(d => { d.AppId = application.AppId; d.CaseNumber = application.CaseNumber; d.Country = application.Country; d.SubCase = application.SubCase; });
                }
            }

            return PartialView("_RTSEPOMailbox", model);
        }


        protected IQueryable<CountryApplication> CountryApplications => _applicationService.CountryApplications;
    }
}