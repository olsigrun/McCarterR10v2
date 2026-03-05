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
    public interface IAMSReminderViewModelService
    {
        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSDue> amsDue, bool isAMSIntegrated);
        Task<IQueryable<AMSDue>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> instructables, bool isAMSIntegrated);
        Task<IQueryable<AMSDue>> GetAMSDueWithValidContacts(List<AMSReminderValidContactsViewModel> validContacts, IQueryable<AMSDue> instructables, bool isAMSIntegrated);
        Task<List<AMSReminderValidContactsViewModel>> GetValidContacts(IQueryable<AMSDue> amsDue, bool isAMSIntegrated);
        Task<List<AMSReminderRecipientViewModel>> GetRecipients(IQueryable<AMSRemLogDue> remLogDue);
        Task<List<AMSReminderCcAttorneyViewModel>> GetCCAttorneysByClient(IQueryable<AMSRemLogDue> remLogDue, string clientCode, string clientLanguageCulture);
        Task<string> GetNewDecisionMakerNotification();
        Task<byte[]> SaveReminderOption(int recipientID, ReminderOption option, bool value, byte[] tStamp, string userName);
        Task SaveLastReminderSentDate(int recipientID, DateTime sentDate, string userName);
        Task<List<AMSReminderRecipientViewModel>> GetPreviewRecipients(string code, IQueryable<AMSDue> amsDue, bool isAMSIntegrated);
    }
}
