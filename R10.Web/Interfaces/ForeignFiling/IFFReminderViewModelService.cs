using Kendo.Mvc.UI;
using R10.Core.Entities;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Entities.Patent;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces.ForeignFiling
{
    public interface IFFReminderViewModelService
    {
        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<PatDueDate> instructables);
        IQueryable<PatDueDate> GetDueWithValidContacts(List<FFReminderValidContactsViewModel> validContacts, IQueryable<PatDueDate> instructables);
        Task<List<FFReminderValidContactsViewModel>> GetValidContacts(IQueryable<PatDueDate> instructables);
        Task<List<FFReminderRecipientViewModel>> GetRecipients(IQueryable<FFRemLogDue> remLogDue);
        Task<string> GetNewDecisionMakerNotification();
        Task<byte[]> SaveReminderOption(int recipientID, ReminderOption option, bool value, byte[] tStamp, string userName);
        Task SaveLastReminderSentDate(int recipientID, DateTime sentDate, string userName);
    }
}
