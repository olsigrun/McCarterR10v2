using Kendo.Mvc.UI;
using R10.Core.Entities.Patent;
using R10.Web.Areas.ForeignFiling.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces.ForeignFiling
{
    public interface IFFActionCloseViewModelService
    {
        Task<ActionCloseDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<PatDueDate> instructions);
        Task<List<FFConfirmationRecipientViewModel>> GetConfirmationLetterRecipients(IQueryable<string> entities);
        Task<List<FFAgentResponsibilityRecipientViewModel>> GetAgentResponsibilityLetterRecipients(IQueryable<string> agents);
    }
}
