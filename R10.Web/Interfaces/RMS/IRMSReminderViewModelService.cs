using Kendo.Mvc.UI;
using R10.Core.Entities;
using R10.Core.Entities.RMS;
using R10.Core.Entities.Trademark;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IRMSReminderViewModelService
    {
        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<TmkDueDate> rmsDue);
        IQueryable<TmkDueDate> GetRMSDueWithValidContacts(List<RMSReminderValidContactsViewModel> validContacts, IQueryable<TmkDueDate> instructables);
        Task<List<RMSReminderValidContactsViewModel>> GetValidContacts(IQueryable<TmkDueDate> rmsDue);
        Task<List<RMSReminderRecipientViewModel>> GetRecipients(IQueryable<RMSRemLogDue> remLogDue);
        Task<string> GetNewDecisionMakerNotification();
        Task<byte[]> SaveReminderOption(int recipientID, ReminderOption option, bool value, byte[] tStamp, string userName);
        Task SaveLastReminderSentDate(int recipientID, DateTime sentDate, string userName);
    }
}
