using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Kendo.Mvc.Extensions;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Interfaces;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Core.DTOs;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading.Tasks;
using R10.Core.Entities;
using R10.Web.Services.SharePoint;
using R10.Web.Services;
using Microsoft.Extensions.Options;
using R10.Core;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using R10.Core.Entities.Patent;

namespace R10.Web.Areas.GeneralMatter.Services
{
    public class GMActionDueViewModelService : IGMActionDueViewModelService
    {
        private readonly IActionDueService<GMActionDue, GMDueDate> _actionDueService;
        private readonly IGMMatterService _matterService;
        private readonly IMapper _mapper;
        private Expression<Func<GMDueDate, bool>> _duedateCriteria;
        private readonly IEntityService<GMActionType> _actionTypeService;
        private readonly IEntityService<DeDocketInstruction> _auxService;
        private readonly ISystemSettings<GMSetting> _settings;
        private readonly IEntityService<GMDueDateDelegation> _dueDateDelegationEntityService;
        private readonly INotificationSettingManager _userSettingManager;
        private readonly IWorkflowViewModelService _workflowViewModelService;
        private readonly IDocumentService _docService;        
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;

        public GMActionDueViewModelService(IActionDueService<GMActionDue, GMDueDate> actionDueService, IGMMatterService matterService, IMapper mapper,
                                           IEntityService<GMActionType> actionTypeService, IEntityService<DeDocketInstruction> auxService,
                                           ISystemSettings<GMSetting> settings,
                                           IEntityService<GMDueDateDelegation> dueDateDelegationEntityService,
                                           INotificationSettingManager userSettingManager, IWorkflowViewModelService workflowViewModelService,
                                           IDocumentService docService, ISharePointService sharePointService, IOptions<GraphSettings> graphSettings)
        {
            _actionDueService = actionDueService;
            _matterService = matterService;
            _mapper = mapper;
            _actionTypeService = actionTypeService;
            _auxService = auxService;
            _settings = settings;
            _userSettingManager = userSettingManager;
            _dueDateDelegationEntityService = dueDateDelegationEntityService;
            _workflowViewModelService = workflowViewModelService;
            _docService = docService;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
        }

        public IQueryable<GMActionDueMatterInfoViewModel> MatterInfo => _matterService.QueryableList.ProjectTo<GMActionDueMatterInfoViewModel>();

        public IQueryable<GMActionDue> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<GMActionDue> actionsDue)
        {
            _duedateCriteria = BuildDueDateCriteria(mainSearchFilters);
            if (mainSearchFilters.Count > 0)
            {
                var settings = _settings.GetSetting().GetAwaiter().GetResult();

                var countryOp = mainSearchFilters.GetFilterOperator("CountryOp");
                var country = mainSearchFilters.FirstOrDefault(f => f.Property == "Country");
                if (country != null)
                {
                    country.Operator = countryOp;
                    var countries = country.GetValueList();

                    if (countries.Count > 0)
                    {
                        if (country.Operator == "eq")
                            actionsDue = actionsDue.Where(ad => ad.GMMatter.Countries.Any(c => countries.Contains(c.Country)));
                        else
                            actionsDue = actionsDue.Where(ad => !ad.GMMatter.Countries.Any(c => countries.Contains(c.Country)));
                    }
                    else
                    {
                        if (country.Operator == "eq")
                            actionsDue = actionsDue.Where(ad => ad.GMMatter.Countries.Any(c => c.Country == country.Value));
                        else
                            actionsDue = actionsDue.Where(ad => !ad.GMMatter.Countries.Any(c => c.Country == country.Value));
                    }

                    mainSearchFilters.Remove(country);
                }

                var countryName = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryName");
                if (countryName != null)
                {
                    actionsDue = actionsDue.Where(ad => ad.GMMatter.Countries.Any(c => EF.Functions.Like(c.GMCountry.CountryName, countryName.Value)));
                    mainSearchFilters.Remove(countryName);
                }

                var matterTypeOp = mainSearchFilters.GetFilterOperator("MatterTypeOp");
                var matterType = mainSearchFilters.FirstOrDefault(f => f.Property == "GMMatter.MatterType");
                if (matterType != null)
                {
                    matterType.Operator = matterTypeOp;
                    var matterTypes = matterType.GetValueList();

                    if (matterTypes.Count > 0)
                    {
                        if (matterType.Operator == "eq")
                            actionsDue = actionsDue.Where(ad => matterTypes.Contains(ad.GMMatter.MatterType));
                        else
                            actionsDue = actionsDue.Where(ad => !matterTypes.Contains(ad.GMMatter.MatterType));

                        mainSearchFilters.Remove(matterType);
                    }
                }

                var matterStatusOp = mainSearchFilters.GetFilterOperator("MatterStatusOp");
                var matterStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "GMMatter.MatterStatus");
                if (matterStatus != null)
                {
                    matterStatus.Operator = matterStatusOp;
                    var matterStatuses = matterStatus.GetValueList();

                    if (matterStatuses.Count > 0)
                    {
                        if (matterStatus.Operator == "eq")
                            actionsDue = actionsDue.Where(ad => matterStatuses.Contains(ad.GMMatter.MatterStatus));
                        else
                            actionsDue = actionsDue.Where(ad => !matterStatuses.Contains(ad.GMMatter.MatterStatus));

                        mainSearchFilters.Remove(matterStatus);
                    }
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("DueDates.")) != null)
                {
                    var actionDue = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.ActionDue");
                    var indicator = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.Indicator");
                    var dueDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DueDateFrom");
                    var dueDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DueDateTo");
                    var dateTakenFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DateTakenFrom");
                    var dateTakenTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DateTakenTo");
                    var outstandingOnly = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.ShowOutstandingActionsOnly");
                    var duedatesAttorney = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.Attorney");

                    actionsDue = actionsDue.Where(ad => ad.DueDates.Any(d => (actionDue == null || EF.Functions.Like(d.ActionDue, actionDue.Value)) &&
                                                                             (indicator == null || EF.Functions.Like(d.Indicator, indicator.Value)) &&
                                                                             (dueDateFrom == null || d.DueDate >= Convert.ToDateTime(dueDateFrom.Value)) &&
                                                                             (dueDateTo == null || d.DueDate <= Convert.ToDateTime(dueDateTo.Value)) &&
                                                                             (dateTakenFrom == null || d.DateTaken >= Convert.ToDateTime(dateTakenFrom.Value)) &&
                                                                             (dateTakenTo == null || d.DateTaken <= Convert.ToDateTime(dateTakenTo.Value)) &&
                                                                             (outstandingOnly == null || d.DateTaken == null) &&
                                                                             (duedatesAttorney == null || d.DueDateAttorney.AttorneyCode == duedatesAttorney.Value)
                                                                             ));

                    mainSearchFilters.Remove(actionDue);
                    mainSearchFilters.Remove(indicator);
                    mainSearchFilters.Remove(dueDateFrom);
                    mainSearchFilters.Remove(dueDateTo);
                    mainSearchFilters.Remove(dateTakenFrom);
                    mainSearchFilters.Remove(dateTakenTo);
                    mainSearchFilters.Remove(outstandingOnly);
                    mainSearchFilters.Remove(duedatesAttorney);
                }

                //dedocket
                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("DeDocket")) != null)
                {
                    var deDocketInstruction = mainSearchFilters.FirstOrDefault(f => f.Property == "DeDocket.Instruction");
                    var deDocketInstructedBy = mainSearchFilters.FirstOrDefault(f => f.Property == "DeDocket.InstructedBy");
                    var deDocketInstructionFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DeDocket.InstructionDateFrom");
                    var deDocketInstructionTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DeDocket.InstructionDateTo");
                    var deDocketInstrCompleted = mainSearchFilters.FirstOrDefault(f => f.Property == "DeDocket.DeDocketInstrCompleted");

                    Expression<Func<GMActionDue, bool>> instructionDateFilter =
                        ad => ad.DueDates.Any(dd => (deDocketInstruction == null || dd.DueDateDeDockets.Any(ddk => EF.Functions.Like(ddk.Instruction, deDocketInstruction.Value))) &&
                                                    (deDocketInstructedBy == null || dd.DueDateDeDockets.Any(ddk => EF.Functions.Like(ddk.InstructedBy, deDocketInstructedBy.Value))) &&
                                                    (deDocketInstrCompleted == null || (deDocketInstrCompleted.Value == "1" && dd.DueDateDeDockets.Any(ddk => ddk.InstructionCompleted)) || (deDocketInstrCompleted.Value == "0" && dd.DueDateDeDockets.Any(ddk => !ddk.InstructionCompleted || ddk.InstructionCompleted == null))) &&
                                                    (deDocketInstructionFrom == null || dd.DueDateDeDockets.Any(ddk => ddk.InstructionDate >= Convert.ToDateTime(deDocketInstructionFrom.Value)) &&
                                                    (deDocketInstructionTo == null || dd.DueDateDeDockets.Any(ddk => ddk.InstructionDate <= Convert.ToDateTime(deDocketInstructionTo.Value).AddDays(1).AddSeconds(-1)))
                                                    ));
                    

                    actionsDue = actionsDue.Where(instructionDateFilter);

                    mainSearchFilters.Remove(deDocketInstruction);
                    mainSearchFilters.Remove(deDocketInstructedBy);
                    mainSearchFilters.Remove(deDocketInstructionFrom);
                    mainSearchFilters.Remove(deDocketInstructionTo);
                    mainSearchFilters.Remove(deDocketInstrCompleted);
                }


                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("DocVerify.")) != null)
                {
                    var docName = mainSearchFilters.FirstOrDefault(f => f.Property == "DocVerify.DocName");
                    var verifiedBy = mainSearchFilters.FirstOrDefault(f => f.Property == "DocVerify.VerifiedBy");
                    var verifiedDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DocVerify.VerifiedDateFrom");
                    var verifiedDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DocVerify.VerifiedDateTo");

                    actionsDue = actionsDue.Where(a => (verifiedBy == null || EF.Functions.Like(a.VerifiedBy, verifiedBy.Value))
                                       && (verifiedDateFrom == null || a.DateVerified >= Convert.ToDateTime(verifiedDateFrom.Value))
                                       && (verifiedDateTo == null || a.DateVerified <= Convert.ToDateTime(verifiedDateTo.Value)));

                    if (docName != null)
                    {
                        if (settings.IsSharePointIntegrationOn && settings.IsSharePointListRealTime)
                        {
                            var graphClient = _sharePointService.GetGraphClient();                            
                            var docs = new List<SharePointGraphDocPicklistViewModel>();

                            if (settings.IsSharePointIntegrationByMetadataOn)
                                docs = graphClient.GetSiteDocumentNamesByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, SharePointDocLibraryFolder.GeneralMatter, docName != null ? docName.Value : "").GetAwaiter().GetResult();
                            else
                                docs = graphClient.GetSiteDocumentNames(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.GeneralMatter, new List<string> { SharePointDocLibraryFolder.GeneralMatter }, docName != null ? docName.Value : "").GetAwaiter().GetResult();


                            if (docs.Count > 0)
                            {
                                docs.ForEach(d =>
                                {                                    
                                    var caseNumber = "";
                                    var subCase = "";

                                    if (settings.IsSharePointIntegrationByMetadataOn)
                                    {
                                        var recKeys = d.RecKey.Split(SharePointSeparator.Field);
                                        caseNumber = recKeys[0];
                                        if (recKeys.Length > 1)
                                        {
                                            subCase = recKeys[1];
                                        }
                                    }
                                    else
                                    {
                                        var folders = d.Folder.Split("/");
                                        var caseNumbers = folders[1].Split(SharePointSeparator.Field);
                                        caseNumber = caseNumbers[0];
                                        subCase = "";
                                        if (caseNumbers.Length > 1)
                                        {
                                            subCase = caseNumbers[1];
                                        }
                                    }

                                    var matter = _matterService.QueryableList.Where(a => a.CaseNumber == caseNumber && a.SubCase == subCase).FirstOrDefaultAsync().GetAwaiter().GetResult();
                                    if (matter != null)
                                        d.ParentId = matter.MatId;
                                });
                                var driveItemIds = docs.Where(d => d.ParentId > 0).Select(d => d.Id).ToList();
                                var actIds = _docService.DocVerifications.Where(d => driveItemIds.Contains(d.DocDocument.DocFile.DriveItemId) && d.ActId > 0).Select(d => d.ActId).ToListAsync().GetAwaiter().GetResult();

                                actionsDue = actionsDue.Where(a => actIds.Contains(a.ActId));
                            }
                            else
                            {
                                actionsDue = actionsDue.Where(a => false);
                            }
                        }
                        else
                        {
                            actionsDue = actionsDue.Where(a =>
                                  _docService.DocDocuments.Any(d => d.DocFolder.SystemType == SystemTypeCode.GeneralMatter
                                            && d.DocFolder.ScreenCode.ToLower() == "gm"
                                            && d.DocFolder.DataKey.ToLower() == "matid"
                                            && d.DocFolder.DataKeyValue == a.MatId
                                            && d.IsActRequired
                                            && (docName == null || EF.Functions.Like(d.DocName, docName.Value))));
                        }
                    }                    

                    mainSearchFilters.Remove(docName);
                    mainSearchFilters.Remove(verifiedBy);
                    mainSearchFilters.Remove(verifiedDateFrom);
                    mainSearchFilters.Remove(verifiedDateTo);
                }

                if (mainSearchFilters.Any())
                    actionsDue = QueryHelper.BuildCriteria<GMActionDue>(actionsDue, mainSearchFilters);
            }

            return actionsDue;
        }

        public async Task<CaseNumberLookupViewModel> CaseNumberSearchValueMapper(IQueryable<GMActionDue> actionsDue, string value)
        {
            var result = await _actionDueService.QueryableList.Where(ad => ad.CaseNumber == value)
                .Select(ad => new CaseNumberLookupViewModel { Id = ad.ActId, CaseNumber = ad.CaseNumber }).FirstOrDefaultAsync();
            return result;
        }

        public GMActionDue ConvertViewModelToActionDue(GMActionDueDetailViewModel viewModel)
        {
            return _mapper.Map<GMActionDue>(viewModel);
        }

        public async Task<GMActionDueDetailViewModel> CreateViewModelForDetailScreen(int id)
        {
            var viewModel = new GMActionDueDetailViewModel();

            if (id > 0)
            {
                viewModel = await _actionDueService.QueryableList.ProjectTo<GMActionDueDetailViewModel>()
                    .SingleOrDefaultAsync(i => i.ActId == id);

                if (viewModel != null)
                    viewModel.CanModifyAttorney = await _actionDueService.CanModifyAttorney(viewModel.ResponsibleID ?? 0);
            }

            return viewModel;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<GMActionDue> actionsDue, List<QueryFilterViewModel> dueDateFilters)
        {
            //var model = actionsDue.ProjectTo<GMActionDueSearchResultViewModel>();

            IQueryable<GMActionDueSearchResultViewModel> model;
            if (dueDateFilters.Count() == 0)
            {
                model = actionsDue.Select(ad => new GMActionDueSearchResultViewModel
                {
                    ActId = ad.ActId,
                    CaseNumber = ad.CaseNumber,
                    SubCase = ad.SubCase,
                    ActionType = ad.ActionType,
                    BaseDate = ad.BaseDate,
                    MatterStatus = ad.GMMatter.MatterStatus,
                    DueDate = ad.DueDates.OrderBy(dd => dd.DueDate).FirstOrDefault().DueDate,
                    ActionDue = ad.DueDates.OrderBy(dd => dd.DueDate).FirstOrDefault().ActionDue,
                    DateTaken = ad.DueDates.OrderBy(dd => dd.DueDate).FirstOrDefault().DateTaken,
                    CreatedBy = ad.CreatedBy,
                    UpdatedBy = ad.UpdatedBy,
                    DateCreated = ad.DateCreated,
                    LastUpdate = ad.LastUpdate
                });
            }
            else
            {

                var actionDue = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.ActionDue");
                var indicator = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.Indicator");
                var dueDateFrom = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.DueDateFrom");
                var dueDateTo = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.DueDateTo");
                var dateTakenFrom = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.DateTakenFrom");
                var dateTakenTo = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.DateTakenTo");
                var outstandingOnly = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.ShowOutstandingActionsOnly");
                var duedatesAttorney = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.Attorney");
                

                Expression<Func<GMDueDate, bool>> dueDatePredicate = (item) => false;
                Expression<Func<GMDueDate, bool>> dueDateDummyPredicate = (item) => false;

                if (actionDue != null)
                {
                    var actionDues = actionDue.GetValueListForLoop();
                    if (actionDues.Count > 0)
                    {
                        var actionDuePredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<GMDueDate>("ActionDue", actionDues, false);
                        if (dueDatePredicate.ToString() == dueDateDummyPredicate.ToString())
                            dueDatePredicate = dueDatePredicate.Or(actionDuePredicate);
                        else
                            dueDatePredicate = dueDatePredicate.And(actionDuePredicate);
                    }
                }
                if (indicator != null)
                {
                    indicator.Operator = "eq";
                    var indicators = indicator.GetValueListForLoop();
                    if (indicators.Count > 0)
                    {
                        Expression<Func<GMDueDate, bool>> indicatorPredicate = dd => ((indicator.Operator == "eq" && indicators.Contains(dd.Indicator))
                                                                                            || (indicator.Operator != "eq" && !indicators.Contains(dd.Indicator)));
                        if (dueDatePredicate.ToString() == dueDateDummyPredicate.ToString())
                            dueDatePredicate = dueDatePredicate.Or(indicatorPredicate);
                        else
                            dueDatePredicate = dueDatePredicate.And(indicatorPredicate);
                    }
                }
                if (duedatesAttorney != null)
                {
                    var ddAttorneys = duedatesAttorney.GetValueListForLoop();
                    if (ddAttorneys.Count > 0)
                    {
                        var ddAttorneyPredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<GMDueDate>("DueDateAttorney.AttorneyCode", ddAttorneys, false);
                        if (dueDatePredicate.ToString() == dueDateDummyPredicate.ToString())
                            dueDatePredicate = dueDatePredicate.Or(ddAttorneyPredicate);
                        else
                            dueDatePredicate = dueDatePredicate.And(ddAttorneyPredicate);
                    }
                }

                Expression<Func<GMDueDate, bool>> dueDateCombinedPredicate = d => (
                                                                    (dueDateFrom == null || d.DueDate >= Convert.ToDateTime(dueDateFrom.Value)) &&
                                                                    (dueDateTo == null || d.DueDate <= Convert.ToDateTime(dueDateTo.Value)) &&
                                                                    (dateTakenFrom == null || d.DateTaken >= Convert.ToDateTime(dateTakenFrom.Value)) &&
                                                                    (dateTakenTo == null || d.DateTaken <= Convert.ToDateTime(dateTakenTo.Value)) &&
                                                                    (outstandingOnly == null || d.DateTaken == null)
                                                                );

                if (dueDatePredicate.ToString() == dueDateDummyPredicate.ToString())
                    dueDatePredicate = dueDatePredicate.Or(dueDateCombinedPredicate);
                else
                    dueDatePredicate = dueDatePredicate.And(dueDateCombinedPredicate);


                model = actionsDue.Select(ad => new GMActionDueSearchResultViewModel
                {
                    ActId = ad.ActId,
                    CaseNumber = ad.CaseNumber,
                    SubCase = ad.SubCase,
                    ActionType = ad.ActionType,
                    BaseDate = ad.BaseDate,
                    MatterStatus = ad.GMMatter.MatterStatus,
                    DueDate = ad.DueDates
                                      .AsQueryable().Where(dueDatePredicate)
                                    .OrderBy(dd => dd.DueDate).FirstOrDefault().DueDate,
                    ActionDue = ad.DueDates
                                      .AsQueryable().Where(dueDatePredicate)
                                    .OrderBy(dd => dd.DueDate).FirstOrDefault().ActionDue,
                    DateTaken = ad.DueDates
                                      .AsQueryable().Where(dueDatePredicate)
                                    .OrderBy(dd => dd.DueDate).FirstOrDefault().DateTaken,

                    //DueDate = ad.DueDates.Where(d => (actionDue == null || EF.Functions.Like(d.ActionDue, actionDue.Value)) &&
                    //                                (indicator == null || EF.Functions.Like(d.Indicator, indicator.Value)) &&
                    //                                (dueDateFrom == null || d.DueDate >= Convert.ToDateTime(dueDateFrom.Value)) &&
                    //                                (dueDateTo == null || d.DueDate <= Convert.ToDateTime(dueDateTo.Value)) &&
                    //                                (dateTakenFrom == null || d.DateTaken >= Convert.ToDateTime(dateTakenFrom.Value)) &&
                    //                                (dateTakenTo == null || d.DateTaken <= Convert.ToDateTime(dateTakenTo.Value)) &&
                    //                                (outstandingOnly == null || d.DateTaken == null) &&
                    //                                (duedatesAttorney == null || d.DueDateAttorney.AttorneyCode == duedatesAttorney.Value)
                    //)
                    //.OrderBy(dd => dd.DueDate).FirstOrDefault().DueDate,
                    CreatedBy = ad.CreatedBy,
                    UpdatedBy = ad.UpdatedBy,
                    DateCreated = ad.DateCreated,
                    LastUpdate = ad.LastUpdate
                });
            }

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.SubCase);

            var ids = await model.Select(ad => ad.ActId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        public async Task<List<GMActionDueMatterInfoViewModel>> GetMatterInfoList(string caseNumber, string subCase)
        {
            var matterInfo = await _matterService.QueryableList
                .Where(c => c.CaseNumber == caseNumber)
                .ProjectTo<GMActionDueMatterInfoViewModel>()
                .ToListAsync();

            return matterInfo;
        }

        private Expression<Func<GMDueDate, bool>> BuildDueDateCriteria(List<QueryFilterViewModel> mainSearchFilters)
        {
            if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("DueDates.")) != null)
            {
                var actionDue = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.ActionDue");
                var indicator = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.Indicator");
                var dueDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DueDateFrom");
                var dueDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DueDateTo");
                var dateTakenFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DateTakenFrom");
                var dateTakenTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DateTakenTo");
                var outstandingOnly = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.ShowOutstandingActionsOnly");

                Expression<Func<GMDueDate, bool>> criteria = d => (actionDue == null || EF.Functions.Like(d.ActionDue, actionDue.Value)) &&
                                                                        (indicator == null || EF.Functions.Like(d.Indicator, indicator.Value)) &&
                                                                        (dueDateFrom == null || d.DueDate >= Convert.ToDateTime(dueDateFrom.Value)) &&
                                                                        (dueDateTo == null || d.DueDate <= Convert.ToDateTime(dueDateTo.Value)) &&
                                                                        (dateTakenFrom == null || d.DateTaken >= Convert.ToDateTime(dateTakenFrom.Value)) &&
                                                                        (dateTakenTo == null || d.DateTaken <= Convert.ToDateTime(dateTakenTo.Value)) &&
                                                                        (outstandingOnly == null || d.DateTaken == null);
                return criteria;

            }
            return d => true;
        }

        #region Workflow
        public async Task<List<WorkflowEmailViewModel>> NewOrCompletedActionWorkflow(GMActionDue actionDue, string? emailUrl, bool newAction)
        {
            var workFlows = new List<WorkflowViewModel>();
            var matter = await _matterService.QueryableList.Where(m => m.MatId == actionDue.MatId).FirstOrDefaultAsync();
            actionDue.GMMatter = matter;

            var triggerType = newAction ? GMWorkflowTriggerType.NewAction : GMWorkflowTriggerType.ActionClosed;
            var workflowActions = await _workflowViewModelService.GetGMActionDueWorkflowActions(actionDue, triggerType, false);

            if (workflowActions.Any())
            {
                var actionTypes = await _actionTypeService.QueryableList.Where(a => a.ActionType == actionDue.ActionType).ToListAsync();
                var matchedWorkFlows = workflowActions.Where(a => actionTypes.Any(at => at.ActionTypeID == a.Workflow.TriggerValueId || a.Workflow.TriggerValueId == 0)).ToList();
                matchedWorkFlows = _workflowViewModelService.ClearGMBaseWorkflowActions(matchedWorkFlows);

                foreach (var item in matchedWorkFlows)
                {
                    workFlows.Add(new WorkflowViewModel
                    {
                        ActionTypeId = item.ActionTypeId,
                        ActionValueId = item.ActionValueId,
                        Preview = item.Preview,
                        AutoAttachImages = item.IncludeAttachments,
                        EmailUrl = emailUrl
                    });
                }
            }

            //follow up action may trigger a workflow
            if (!string.IsNullOrEmpty(actionDue.FollowUpAction))
            {
                var followUpWorkflowActions = new List<GMWorkflowAction>();
                if (newAction)
                    followUpWorkflowActions = workflowActions;
                else
                {
                    followUpWorkflowActions = await _workflowViewModelService.GetGMActionDueWorkflowActions(actionDue, GMWorkflowTriggerType.NewAction, true);
                }

                //client specific will override the base
                foreach (var item in followUpWorkflowActions.Where(wf => !string.IsNullOrEmpty(wf.Workflow.ClientFilter)).ToList())
                {
                    followUpWorkflowActions.RemoveAll(bf => string.IsNullOrEmpty(bf.Workflow.ClientFilter) && bf.ActionTypeId == item.ActionTypeId);
                }

                var actionTypes = await _actionTypeService.QueryableList.Where(a => a.ActionType == actionDue.FollowUpAction).ToListAsync();
                var matchedWorkFlows = followUpWorkflowActions.Where(a => actionTypes.Any(at => at.ActionTypeID == a.Workflow.TriggerValueId || a.Workflow.TriggerValueId == 0)).ToList();
                matchedWorkFlows = _workflowViewModelService.ClearGMBaseWorkflowActions(matchedWorkFlows);

                foreach (var item in matchedWorkFlows)
                {
                    workFlows.Add(new WorkflowViewModel
                    {
                        ActionTypeId = item.ActionTypeId,
                        ActionValueId = item.ActionValueId,
                        Preview = item.Preview,
                        AutoAttachImages = item.IncludeAttachments,
                        EmailUrl = emailUrl
                    });
                }
            }

            var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CreateAction).Distinct().ToList();
            foreach (var item in createActionWorkflows)
            {
                await _matterService.GenerateWorkflowAction(actionDue.MatId, item.ActionValueId);
            }

            var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CloseAction).Distinct().ToList();
            foreach (var item in closeActionWorkflows)
            {
                await _matterService.CloseWorkflowAction(actionDue.MatId, item.ActionValueId);
            }

            var emailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.SendEmail)
                 .Select(wf => new WorkflowEmailViewModel
                 {
                     isAutoEmail = !wf.Preview,
                     qeSetupId = wf.ActionValueId,
                     autoAttachImages = wf.AutoAttachImages,
                     id = actionDue.ActId,
                     fileNames = new string[] { },
                     emailUrl = emailUrl
                 }).Distinct().ToList();

            return emailWorkflows;
        }

        public async Task<List<WorkflowEmailViewModel>> NewDedocketInstructionWorkflow(IList<ActionDueViewModel> updated, string? emailUrl)
        {
            var wfs = new List<WorkflowEmailViewModel>();
            var existingRecord = await _actionDueService.QueryableList.Where(a => a.ActId == updated.FirstOrDefault().ActId).Include(a => a.GMMatter).FirstOrDefaultAsync();
            var workFlows = new List<WorkflowViewModel>();
            var workflowActions = await _workflowViewModelService.GetGMActionDueWorkflowActions(existingRecord, GMWorkflowTriggerType.DedocketInstruction, false);
            if (workflowActions.Any())
            {
                var instructions = (await _auxService.QueryableList.ToListAsync()).Where(i => updated.Any(u => u.Instruction == i.Instruction)).ToList();
                workflowActions = workflowActions.Where(a => instructions.Any(i => i.InstructionId == a.Workflow.TriggerValueId || a.Workflow.TriggerValueId == 0)).ToList();
                workflowActions = _workflowViewModelService.ClearGMBaseWorkflowActions(workflowActions);

                foreach (var item in workflowActions)
                {
                    var workFlow = new WorkflowViewModel
                    {
                        ActionTypeId = item.ActionTypeId,
                        ActionValueId = item.ActionValueId,
                        Preview = item.Preview,
                        AutoAttachImages = item.IncludeAttachments
                    };
                    workFlows.Add(workFlow);
                }

                var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CreateAction).Distinct().ToList();
                foreach (var item in createActionWorkflows)
                {
                    await _matterService.GenerateWorkflowAction(existingRecord.GMMatter.MatId, item.ActionValueId);
                }

                var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CloseAction).Distinct().ToList();
                foreach (var item in closeActionWorkflows)
                {
                    await _matterService.CloseWorkflowAction(existingRecord.GMMatter.MatId, item.ActionValueId);
                }

                var emailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.SendEmail).ToList();
                if (emailWorkflows.Any())
                {
                    foreach (var wf in emailWorkflows)
                    {
                        foreach (var dd in updated)
                        {
                            if (!string.IsNullOrEmpty(dd.Instruction) && instructions.Any(i => i.Instruction == dd.Instruction))
                            {
                                wfs.Add(new WorkflowEmailViewModel
                                {
                                    isAutoEmail = !wf.Preview,
                                    qeSetupId = wf.ActionValueId,
                                    autoAttachImages = wf.AutoAttachImages,
                                    id = dd.DeDocketId ?? 0,
                                    fileNames = new string[] { },
                                    emailUrl = emailUrl
                                });
                            }
                        }
                    }
                }

            }
            return wfs;
        }

        public async Task<List<WorkflowEmailViewModel>> NewDelegatedTaskWorkflow(string? emailUrl, List<GMDueDateDelegationDetail> newDelegations)
        {
            var emailWorkflows = new List<WorkflowEmailViewModel>();
            var settings = await _settings.GetSetting();

            if (settings.IsWorkflowOn)
            {
                var delegation = newDelegations.FirstOrDefault();
                if (delegation != null)
                {
                    var action = await _actionDueService.QueryableList.Include(a => a.GMMatter).FirstOrDefaultAsync(a => a.ActId == delegation.ActId || a.DueDates.Any(dd => dd.DDId == delegation.DDId));
                    var workflowActions = await _workflowViewModelService.GetGMActionDueWorkflowActions(action, GMWorkflowTriggerType.ActionDelegated, false);
                    workflowActions = workflowActions.Where(w => w.ActionTypeId == (int)GMWorkflowActionType.SendEmail).ToList();
                    workflowActions = _workflowViewModelService.ClearGMBaseWorkflowActions(workflowActions);

                    var doNotEmailList = await _userSettingManager.GetDoNotSendQuickEmailList(QuickEmailOptOutSetting.ActionDelegated, Convert.ToChar(SystemTypeCode.GeneralMatter));

                    var wf = workflowActions.FirstOrDefault();
                    if (wf != null)
                    {
                        foreach (var item in newDelegations.ToList())
                        {
                            int? groupId = null;
                            int parseInt;
                            string? userId = null;
                            if (int.TryParse(item.UserId, out parseInt))
                            {
                                groupId = parseInt;
                            }
                            else
                            {
                                userId = item.UserId;
                            }

                            var delegations = new List<GMDueDateDelegation>();
                            if (item.ActId > 0)
                            {
                                delegations = await _dueDateDelegationEntityService.QueryableList.Where(c => c.NotificationSent == 0 && _actionDueService.QueryableList.Any(a => a.ActId == item.ActId && a.DueDates.Any(dd => dd.DDId == c.DDId) && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId))).ToListAsync();
                            }
                            else if (item.DDId > 0)
                            {
                                delegations = await _dueDateDelegationEntityService.QueryableList.Where(c => c.NotificationSent == 0 && c.DDId == item.DDId && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId)).ToListAsync();
                            }
                            else if (item.DelegationId > 0)
                            {
                                delegations = await _dueDateDelegationEntityService.QueryableList.Where(c => c.DelegationId == item.DelegationId && ((c.GroupId == null && groupId == null) || c.GroupId == groupId) && ((c.UserId == null && userId == null) || c.UserId == userId)).ToListAsync();
                            }
                            foreach (var d in delegations)
                            {
                                var emails = await _matterService.GetDelegationEmails(d.DelegationId);
                                var emailString = "";
                                foreach (var email in emails)
                                {
                                    if (!doNotEmailList.Any(e => e.IsCaseInsensitiveEqual(email.AssignedTo)))
                                    {
                                        emailString = emailString + email.AssignedTo + ";";
                                    }
                                }

                                if (!string.IsNullOrEmpty(emailString))
                                {
                                    emailWorkflows.Add(new WorkflowEmailViewModel
                                    {
                                        isAutoEmail = !wf.Preview,
                                        qeSetupId = wf.ActionValueId,
                                        autoAttachImages = wf.IncludeAttachments,
                                        id = d.DelegationId,
                                        fileNames = new string[] { },
                                        emailUrl = emailUrl,
                                        emailTo = emailString
                                    });
                                }
                            }

                        }
                    }

                }
            }
            return emailWorkflows;
        }

        public async Task<List<WorkflowEmailViewModel>> CompletedDelegatedTaskWorkflow(int actId, string? emailUrl, List<LookupIntDTO> dddIds)
        {
            var wfs = new List<WorkflowEmailViewModel>();

            var settings = await _settings.GetSetting();
            if (settings.IsWorkflowOn)
            {
                var existingRecord = await _actionDueService.QueryableList.Include(a => a.GMMatter).FirstOrDefaultAsync(a => a.ActId == actId);
                
                var emailWorkflows = await _workflowViewModelService.GetGMActionDueWorkflowActions(existingRecord, GMWorkflowTriggerType.ActionDelegatedCompleted, false);
                emailWorkflows = emailWorkflows.Where(w => w.ActionTypeId == (int)GMWorkflowActionType.SendEmail).ToList();
                emailWorkflows = _workflowViewModelService.ClearGMBaseWorkflowActions(emailWorkflows);
                
                var doNotEmailList = await _userSettingManager.GetDoNotSendQuickEmailList(QuickEmailOptOutSetting.ActionCompleted, Convert.ToChar(SystemTypeCode.GeneralMatter));
                if (emailWorkflows.Any())
                {
                    foreach (var wf in emailWorkflows)
                    {
                        foreach (var ddd in dddIds)
                        {
                            var emails = await _matterService.GetDelegationEmails(ddd.Value);
                            var emailString = "";
                            foreach (var email in emails)
                            {
                                if (!doNotEmailList.Any(e => e.IsCaseInsensitiveEqual(email.AssignedTo)))
                                {
                                    emailString = emailString + email.AssignedTo + ";";
                                }
                            }

                            wfs.Add(new WorkflowEmailViewModel
                            {
                                isAutoEmail = !wf.Preview,
                                qeSetupId = wf.ActionValueId,
                                autoAttachImages = wf.IncludeAttachments,
                                id = ddd.Value,
                                fileNames = new string[] { },
                                emailUrl = emailUrl,
                                emailTo = emailString
                            });
                        }
                    }
                }
            }
            return wfs;
        }

        public async Task<List<WorkflowEmailViewModel>> ReassignedDelegatedTaskWorkflow(string? emailUrl, List<GMDueDateDelegationDetail> deletedDelegations)
        {
            var wfs = new List<WorkflowEmailViewModel>();

            var settings = await _settings.GetSetting();
            if (settings.IsWorkflowOn)
            {
                var delegation = deletedDelegations.FirstOrDefault();
                if (delegation != null)
                {
                    var existingRecord = await _actionDueService.QueryableList.Include(a => a.GMMatter).FirstOrDefaultAsync(a => a.ActId == delegation.ActId || a.DueDates.Any(dd => dd.DDId == delegation.DDId));
                    
                    var emailWorkflows = await _workflowViewModelService.GetGMActionDueWorkflowActions(existingRecord, GMWorkflowTriggerType.ActionDelegatedReAssigned, false);
                    emailWorkflows = emailWorkflows.Where(w => w.ActionTypeId == (int)GMWorkflowActionType.SendEmail).ToList();
                    emailWorkflows = _workflowViewModelService.ClearGMBaseWorkflowActions(emailWorkflows);

                    var doNotEmailList = await _userSettingManager.GetDoNotSendQuickEmailList(QuickEmailOptOutSetting.ActionReassigned, Convert.ToChar(SystemTypeCode.GeneralMatter));
                    if (emailWorkflows.Any())
                    {
                        foreach (var wf in emailWorkflows)
                        {
                            foreach (var ddd in deletedDelegations.Where(d => d.DelegationId > 0).ToList())
                            {
                                var emails = await _matterService.GetDeletedDelegationEmails(ddd.DelegationId);
                                var emailString = "";
                                foreach (var email in emails)
                                {
                                    if (!doNotEmailList.Any(e => e.IsCaseInsensitiveEqual(email.AssignedTo)))
                                    {
                                        emailString = emailString + email.AssignedTo + ";";
                                    }
                                }

                                if (!string.IsNullOrEmpty(emailString))
                                {
                                    wfs.Add(new WorkflowEmailViewModel
                                    {
                                        isAutoEmail = !wf.Preview,
                                        qeSetupId = wf.ActionValueId,
                                        autoAttachImages = wf.IncludeAttachments,
                                        id = ddd.DelegationId,
                                        fileNames = new string[] { },
                                        emailUrl = emailUrl,
                                        emailTo = emailString
                                    });
                                }
                            }
                        }
                    }
                }
            }
            return wfs;
        }

        public async Task<List<WorkflowEmailViewModel>> DuedateChangedDelegatedTaskWorkflow(int actId, string? emailUrl, List<LookupIntDTO> dddIds)
        {
            var wfs = new List<WorkflowEmailViewModel>();

            var settings = await _settings.GetSetting();
            if (settings.IsWorkflowOn)
            {
                var existingRecord = await _actionDueService.QueryableList.Where(a => a.ActId == actId).Include(a => a.GMMatter).FirstOrDefaultAsync();

                var emailWorkflows = await _workflowViewModelService.GetGMActionDueWorkflowActions(existingRecord, GMWorkflowTriggerType.ActionDelegatedDuedateChanged, false);
                emailWorkflows = emailWorkflows.Where(w => w.ActionTypeId == (int)GMWorkflowActionType.SendEmail).ToList();
                emailWorkflows = _workflowViewModelService.ClearGMBaseWorkflowActions(emailWorkflows);

                var doNotEmailList = await _userSettingManager.GetDoNotSendQuickEmailList(QuickEmailOptOutSetting.ActionDueDateChanged, Convert.ToChar(SystemTypeCode.GeneralMatter));
                if (emailWorkflows.Any())
                {
                    foreach (var wf in emailWorkflows)
                    {
                        foreach (var ddd in dddIds)
                        {
                            var emails = await _matterService.GetDelegationEmails(ddd.Value);
                            var emailString = "";
                            foreach (var email in emails)
                            {
                                if (!doNotEmailList.Any(e => e.IsCaseInsensitiveEqual(email.AssignedTo)))
                                {
                                    emailString = emailString + email.AssignedTo + ";";
                                }
                            }

                            if (!string.IsNullOrEmpty(emailString))
                            {
                                wfs.Add(new WorkflowEmailViewModel
                                {
                                    isAutoEmail = !wf.Preview,
                                    qeSetupId = wf.ActionValueId,
                                    autoAttachImages = wf.IncludeAttachments,
                                    id = ddd.Value,
                                    fileNames = new string[] { },
                                    emailUrl = emailUrl,
                                    emailTo = emailString
                                });
                            }
                        }
                    }
                }
            }
            return wfs;
        }

        public async Task<List<WorkflowEmailViewModel>> DeletedDelegatedTaskWorkflow(int actId, string? emailUrl, List<DelegationEmailDTO> emails)
        {
            var wfs = new List<WorkflowEmailViewModel>();
            var settings = await _settings.GetSetting();
            if (settings.IsWorkflowOn)
            {
                var existingRecord = await _actionDueService.QueryableList.Where(a => a.ActId == actId).Include(a => a.GMMatter).FirstOrDefaultAsync();

                var emailWorkflows = await _workflowViewModelService.GetGMActionDueWorkflowActions(existingRecord, GMWorkflowTriggerType.ActionDelegatedDeleted, false);
                emailWorkflows = emailWorkflows.Where(w => w.ActionTypeId == (int)GMWorkflowActionType.SendEmail).ToList();
                emailWorkflows = _workflowViewModelService.ClearGMBaseWorkflowActions(emailWorkflows);

                var doNotEmailList = await _userSettingManager.GetDoNotSendQuickEmailList(QuickEmailOptOutSetting.ActionDeleted, Convert.ToChar(SystemTypeCode.GeneralMatter));
                if (emailWorkflows.Any())
                {
                    foreach (var wf in emailWorkflows)
                    {
                        var emailString = "";
                        foreach (var email in emails)
                        {
                            if (!doNotEmailList.Any(e => e.IsCaseInsensitiveEqual(email.AssignedTo)))
                            {
                                emailString = emailString + email.AssignedTo + ";";
                            }
                            if (!string.IsNullOrEmpty(emailString))
                            {
                                wfs.Add(new WorkflowEmailViewModel
                                {
                                    isAutoEmail = !wf.Preview,
                                    qeSetupId = wf.ActionValueId,
                                    autoAttachImages = wf.IncludeAttachments,
                                    id = email.DelegationId,
                                    fileNames = new string[] { },
                                    emailUrl = emailUrl,
                                    emailTo = emailString
                                });
                            }

                        }

                    }
                }
            }
            return wfs;
        }

        public async Task<List<WorkflowEmailViewModel>> DeletedActionDueWorkflow(GMActionDue actionDue, string? emailUrl, string? delegatedEmailUrl, List<LookupIntDTO> openDelegatedDdIds)
        {
            var workFlows = new List<WorkflowViewModel>();
            var emailWorkflows = new List<WorkflowEmailViewModel>();
            
            var workflowActions = await _workflowViewModelService.GetGMActionDueWorkflowActions(actionDue, GMWorkflowTriggerType.RecordDeleted, false);
            workflowActions = workflowActions.Where(a => (a.Workflow.SystemScreen == null || a.Workflow.SystemScreen.ScreenCode.ToLower() == "act-workflow")).ToList();
            workflowActions = _workflowViewModelService.ClearGMBaseWorkflowActions(workflowActions);

            if (workflowActions.Any())
            {
                foreach (var item in workflowActions)
                {
                    var workFlow = new WorkflowViewModel
                    {
                        ActionTypeId = item.ActionTypeId,
                        ActionValueId = item.ActionValueId,
                        Preview = item.Preview
                    };
                    workFlows.Add(workFlow);
                }

                var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CreateAction).Distinct().ToList();
                foreach (var item in createActionWorkflows)
                {
                    await _matterService.GenerateWorkflowAction(actionDue.MatId, item.ActionValueId);
                }

                var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CloseAction).Distinct().ToList();
                foreach (var item in closeActionWorkflows)
                {
                    await _matterService.CloseWorkflowAction(actionDue.MatId, item.ActionValueId);
                }

                var wfs = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.SendEmail).ToList();
                if (wfs.Any())
                {
                    emailWorkflows = wfs.Select(wf => new WorkflowEmailViewModel
                    {
                        isAutoEmail = !wf.Preview,
                        qeSetupId = wf.ActionValueId,
                        autoAttachImages = wf.AutoAttachImages,
                        id = actionDue.ActId,
                        fileNames = new string[] { },
                        emailUrl = emailUrl
                    }).ToList();
                }
            }

            //delegated action
            if (openDelegatedDdIds.Any())
            {
                workflowActions = await _workflowViewModelService.GetGMActionDueWorkflowActions(actionDue, GMWorkflowTriggerType.ActionDelegatedDeleted, true);

                if (workflowActions.Any())
                {
                    var doNotEmailList = await _userSettingManager.GetDoNotSendQuickEmailList(QuickEmailOptOutSetting.ActionDeleted, Convert.ToChar(SystemTypeCode.Patent));
                    var wf = workflowActions.Where(w => w.ActionTypeId == (int)GMWorkflowActionType.SendEmail).FirstOrDefault();
                    if (wf != null)
                    {
                        foreach (var d in openDelegatedDdIds)
                        {
                            var emails = await _matterService.GetDeletedDelegationEmails(d.Value);
                            var emailString = "";
                            foreach (var email in emails)
                            {
                                if (!doNotEmailList.Any(e => e.IsCaseInsensitiveEqual(email.AssignedTo)))
                                {
                                    emailString = emailString + email.AssignedTo + ";";
                                }
                            }

                            if (!string.IsNullOrEmpty(emailString))
                            {
                                emailWorkflows.Add(new WorkflowEmailViewModel
                                {
                                    isAutoEmail = !wf.Preview,
                                    qeSetupId = wf.ActionValueId,
                                    autoAttachImages = wf.IncludeAttachments,
                                    id = d.Value,
                                    fileNames = new string[] { },
                                    emailUrl = delegatedEmailUrl,
                                    emailTo = emailString
                                });
                            }
                        }
                    }
                }
            }
            return emailWorkflows;
        }

        #endregion
    }

}