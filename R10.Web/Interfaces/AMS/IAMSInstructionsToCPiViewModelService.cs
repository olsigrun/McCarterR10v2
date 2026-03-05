using AutoMapper;
using Kendo.Mvc.UI;
using R10.Core.Entities.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IAMSInstructionsToCPiViewModelService
    {
        Task<SendToCPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSDue> instructions, MapperConfiguration config);
        Task<IQueryable<AMSDue>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> instructions, bool isAMSIntegrated);
        Task<List<SendToCPiDataViewModel>> GetInstructionsToCPi(Dictionary<int, string> Instructions);
        Task<List<AMSConfirmationRecipientViewModel>> GetConfirmationLetterRecipients(IQueryable<string> entities);
        Task<List<AMSAgentResponsibilityRecipientViewModel>> GetAgentResponsibilityLetterRecipients(IQueryable<string> agents);
        Task<AMSInstructionTotal> GetPayTotal(List<int> payDueIds);
    }
}
