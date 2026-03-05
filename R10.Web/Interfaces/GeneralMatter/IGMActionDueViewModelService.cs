using Kendo.Mvc.UI;
using R10.Core.Entities.GeneralMatter;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.DTOs;

namespace R10.Web.Interfaces
{
    public interface IGMActionDueViewModelService
    {
        Task<GMActionDueDetailViewModel> CreateViewModelForDetailScreen(int id);

        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<GMActionDue> actionsDue, List<QueryFilterViewModel> dueDateFilters);
        IQueryable<GMActionDue> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<GMActionDue> actionsDue);
        GMActionDue ConvertViewModelToActionDue(GMActionDueDetailViewModel viewModel);

        Task<CaseNumberLookupViewModel> CaseNumberSearchValueMapper(IQueryable<GMActionDue> actionsDue, string value);

        Task<List<GMActionDueMatterInfoViewModel>> GetMatterInfoList(string caseNumber, string subCase);

        IQueryable<GMActionDueMatterInfoViewModel> MatterInfo { get; }

        #region Workflow
        Task<List<WorkflowEmailViewModel>> NewOrCompletedActionWorkflow(GMActionDue actionDue, string? emailUrl, bool newAction);
        Task<List<WorkflowEmailViewModel>> NewDedocketInstructionWorkflow(IList<ActionDueViewModel> updated, string? emailUrl);
        Task<List<WorkflowEmailViewModel>> DeletedActionDueWorkflow(GMActionDue actionDue, string? emailUrl, string? delegatedEmailUrl, List<LookupIntDTO> openDelegatedDdIds);
        Task<List<WorkflowEmailViewModel>> NewDelegatedTaskWorkflow(string? emailUrl, List<GMDueDateDelegationDetail> newDelegations);
        Task<List<WorkflowEmailViewModel>> CompletedDelegatedTaskWorkflow(int actId, string emailUrl, List<LookupIntDTO> dddIds);
        Task<List<WorkflowEmailViewModel>> ReassignedDelegatedTaskWorkflow(string? emailUrl, List<GMDueDateDelegationDetail> deletedDelegations);
        Task<List<WorkflowEmailViewModel>> DuedateChangedDelegatedTaskWorkflow(int actId, string? emailUrl, List<LookupIntDTO> dddIds);
        Task<List<WorkflowEmailViewModel>> DeletedDelegatedTaskWorkflow(int actId, string? emailUrl, List<DelegationEmailDTO> emails);
        #endregion
    }
}
