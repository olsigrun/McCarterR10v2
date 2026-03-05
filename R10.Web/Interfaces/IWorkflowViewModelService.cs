using Microsoft.AspNetCore.Mvc;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Trademark;
using R10.Web.Areas;
using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IWorkflowViewModelService
    {
        Task<List<PatWorkflowAction>> GetCountryApplicationWorkflowActions(CountryApplication application, PatWorkflowTriggerType triggerType,bool clearBase=true);
        Task<List<PatWorkflowAction>> GetInventionWorkflowActions(Invention invention, PatWorkflowTriggerType triggerType, bool clearBase = true);
        Task<List<PatWorkflowAction>> GetPatActionDueWorkflowActions(PatActionDue actionDue, PatWorkflowTriggerType triggerType, bool clearBase = true);
        Task<List<PatWorkflowAction>> GetPatActionDueInvWorkflowActions(PatActionDueInv actionDue, PatWorkflowTriggerType triggerType, bool clearBase = true);
        Task<List<PatWorkflowAction>> GetPatCostTrackingWorkflowActions(PatCostTrack costTrack, PatWorkflowTriggerType triggerType, bool clearBase = true);

        Task<List<TmkWorkflowAction>> GetTrademarkWorkflowActions(TmkTrademark trademark, TmkWorkflowTriggerType triggerType, bool clearBase = true);
        Task<List<TmkWorkflowAction>> GetTmkActionDueWorkflowActions(TmkActionDue actionDue, TmkWorkflowTriggerType triggerType, bool clearBase = true);
        Task<List<TmkWorkflowAction>> GetTmkCostTrackingWorkflowActions(TmkCostTrack costTrack, TmkWorkflowTriggerType triggerType, bool clearBase = true);

        Task<List<GMWorkflowAction>> GetGeneralMatterWorkflowActions(GMMatter gm, GMWorkflowTriggerType triggerType, bool clearBase = true);
        Task<List<GMWorkflowAction>> GetGMActionDueWorkflowActions(GMActionDue actionDue, GMWorkflowTriggerType triggerType, bool clearBase = true);
        Task<List<GMWorkflowAction>> GetGMCostTrackingWorkflowActions(GMCostTrack costTrack, GMWorkflowTriggerType triggerType, bool clearBase = true);

        List<PatWorkflowAction> ClearPatBaseWorkflowActions(List<PatWorkflowAction> workflowActions);
        List<TmkWorkflowAction> ClearTmkBaseWorkflowActions(List<TmkWorkflowAction> workflowActions);
        List<GMWorkflowAction> ClearGMBaseWorkflowActions(List<GMWorkflowAction> workflowActions);
    }
}
