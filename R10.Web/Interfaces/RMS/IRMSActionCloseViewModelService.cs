using AutoMapper;
using Kendo.Mvc.UI;
using R10.Core.Entities.RMS;
using R10.Core.Entities.Trademark;
using R10.Web.Areas.RMS.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using static R10.Web.Areas.RMS.Helpers.Delegates;

namespace R10.Web.Interfaces.RMS
{
    public interface IRMSActionCloseViewModelService
    {
        Task<ActionCloseDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<TmkDueDate> instructions, GetTrademarkRenewalDate GetTrademarkRenewalDate);
        Task<List<RMSConfirmationRecipientViewModel>> GetConfirmationLetterRecipients(IQueryable<string> entities);
        Task<List<RMSAgentResponsibilityRecipientViewModel>> GetAgentResponsibilityLetterRecipients(IQueryable<string> agents);
    }
}
