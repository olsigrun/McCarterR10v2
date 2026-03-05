using Kendo.Mvc.UI;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IAMSPrepayViewModelService
    {
        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSDue> amsDue, bool isAMSIntegrated);
        Task<IQueryable<AMSDue>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> instructables, bool isAMSIntegrated);
        Task<IQueryable<AMSDue>> GetAMSDueWithValidContacts(List<AMSReminderValidContactsViewModel> validContacts, IQueryable<AMSDue> instructables, bool isAMSIntegrated);
        Task<List<AMSReminderValidContactsViewModel>> GetValidContacts(IQueryable<AMSDue> amsDue, bool isAMSIntegrated);
        Task<List<AMSPrepayRecipientViewModel>> GetRecipients(IQueryable<AMSRemLogDue> remLogDue);
    }
}
