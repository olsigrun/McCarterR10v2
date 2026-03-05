using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.RMS;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.Services
{
    public class RMSReminderViewModelService : IRMSReminderViewModelService
    {
        private readonly IClientContactService _clientContactService;
        private readonly IParentEntityService<EmailType, EmailSetup> _emailTypeService;
        private readonly ISystemSettings<RMSSetting> _rmsSettings;

        private string _defaultReminderCoverLetter;

        public RMSReminderViewModelService(
            IClientContactService clientContactService, 
            IParentEntityService<EmailType, EmailSetup> emailTypeService, 
            ISystemSettings<RMSSetting> rmsSettings)
        {
            _clientContactService = clientContactService;
            _emailTypeService = emailTypeService;
            _rmsSettings = rmsSettings;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<TmkDueDate> rmsDue)
        {
            var defaultCoverLetter = await GetDefaultReminderCoverLetter();
            var viewModel = (from d in rmsDue
                        join cc in _clientContactService.QueryableList
                            on d.TmkActionDue.TmkTrademark.ClientID equals cc.Client.ClientID into grouping
                        from cc in grouping.DefaultIfEmpty()
                        select new RMSReminderSearchResultViewModel
                        {
                            ClientContactID = cc == null ? 0 : cc.ClientContactID,
                            ClientCode = d.TmkActionDue.TmkTrademark.Client.ClientCode ?? "",
                            ClientName = d.TmkActionDue.TmkTrademark.Client.ClientName,
                            ReminderCoverLetter = string.IsNullOrEmpty(d.TmkActionDue.TmkTrademark.Client.RMSReminderCoverLetter) ? defaultCoverLetter : d.TmkActionDue.TmkTrademark.Client.RMSReminderCoverLetter,
                            ContactID = cc == null ? 0 : cc.ContactID,
                            ContactName = cc == null ? "" : cc.Contact.ContactName,
                            Email = cc == null ? "" : cc.Contact.EMail,
                            LastReminderSentDate = cc.RMSLastReminderSentDate,
                            ReceiveRMSReminder = cc == null ? false : cc.RMSReceiveReminder,
                            ReceiveRMSReminderReport = cc == null ? false : cc.RMSReceiveReminderReport,
                            tStamp = cc == null ? null : cc.tStamp
                        }).Distinct();

            var total = await viewModel.CountAsync();

            if (request.Sorts != null && request.Sorts.Any())
                viewModel = viewModel.ApplySorting(request.Sorts);
            else
                viewModel = viewModel.OrderBy(c => c.ClientCode);

            var data = await viewModel.ApplyPaging(request.Page, request.PageSize).ToListAsync();

            return new CPiDataSourceResult()
            {
                Data = data,
                Total = total
            };
        }

        public async Task<List<RMSReminderValidContactsViewModel>> GetValidContacts(IQueryable<TmkDueDate> rmsDue)
        {
            var defaultCoverLetter = await GetDefaultReminderCoverLetter();
            var viewModel = from d in rmsDue
                            join cc in _clientContactService.QueryableList
                                on d.TmkActionDue.TmkTrademark.ClientID equals cc.Client.ClientID into grouping
                            from cc in grouping.DefaultIfEmpty()
                            where cc != null && (!string.IsNullOrEmpty(cc.Client.RMSReminderCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((cc.RMSReceiveReminder ?? false) || (cc.RMSReceiveReminderReport ?? false)) && !string.IsNullOrEmpty(cc.Contact.EMail)
                            select new RMSReminderValidContactsViewModel { ClientID = cc.Client.ClientID, ClientContactID = cc.ClientContactID };

            return await viewModel.Distinct().ToListAsync();
        }

        public IQueryable<TmkDueDate> GetRMSDueWithValidContacts(List<RMSReminderValidContactsViewModel> validContacts, IQueryable<TmkDueDate> instructables)
        {
            var validEntities = validContacts.Select(c => c.ClientID).Distinct().ToList();
            return instructables.Where(d => validEntities.Contains(d.TmkActionDue.TmkTrademark.ClientID));
        }

        public async Task<List<RMSReminderRecipientViewModel>> GetRecipients(IQueryable<RMSRemLogDue> remLogDue)
        {
            var defaultCoverLetter = await GetDefaultReminderCoverLetter();
            var viewModel = from client in remLogDue.Select(d => d.Client).Distinct()
                            join cc in _clientContactService.QueryableList
                                on client equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            where cc != null && (!string.IsNullOrEmpty(cc.Client.RMSReminderCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((cc.RMSReceiveReminder ?? false) || (cc.RMSReceiveReminderReport ?? false)) && !string.IsNullOrEmpty(cc.Contact.EMail)
                            select new RMSReminderRecipientViewModel()
                            {
                                ClientContactID = cc.ClientContactID,
                                ClientCode = cc.Client.ClientCode,
                                ClientName = cc.Client.ClientName,
                                ReminderCoverLetter = string.IsNullOrEmpty(cc.Client.RMSReminderCoverLetter) ? defaultCoverLetter : cc.Client.RMSReminderCoverLetter,
                                ClientLanguageCulture = cc.Client.ClientLanguage.LanguageCulture,
                                RMSReceiveReminder = cc.RMSReceiveReminder,
                                RMSReceiveReminderReport = cc.RMSReceiveReminderReport,
                                Contact = cc.Contact.Contact,
                                ContactName = (cc.Contact.FirstName ?? "") + " " + (cc.Contact.LastName ?? ""),
                                ContactGreeting = cc.Contact.Greeting,
                                ContactID = cc.ContactID,
                                FirstName = cc.Contact.FirstName,
                                LastName = cc.Contact.LastName,
                                Email = cc.Contact.EMail,
                                LanguageCulture = string.IsNullOrEmpty(cc.Contact.ContactLanguage.LanguageCulture) ? cc.Client.ClientLanguage.LanguageCulture : cc.Contact.ContactLanguage.LanguageCulture
                            };

            return await viewModel.ToListAsync();
        }

        public async Task<string> GetNewDecisionMakerNotification()
        {
            //only called once
            //no need for class-level variable
            var rmsSettings = await _rmsSettings.GetSetting();
            var defaultLetter = rmsSettings.DecisionMakerNotification;

            if (await _emailTypeService.IsUserAccountEmailExists(defaultLetter))
                return defaultLetter;

            return string.Empty;
        }

        public async Task<byte[]> SaveReminderOption(int recipientID, ReminderOption option, bool value, byte[] tStamp, string userName)
        {
            return await _clientContactService.SaveReminderOption(recipientID, option, value, tStamp, userName);
        }

        public async Task SaveLastReminderSentDate(int recipientID, DateTime sentDate, string userName)
        {
            await _clientContactService.SaveLastRenewalReminderSentDate(recipientID, sentDate, userName);
        }

        private async Task<string> GetDefaultReminderCoverLetter()
        {
            if (!string.IsNullOrEmpty(_defaultReminderCoverLetter))
                return _defaultReminderCoverLetter;

            var rmsSettings = await _rmsSettings.GetSetting();
            var defaultLetter = rmsSettings.ReminderCoverLetter;

            if (await _emailTypeService.IsRMSReminderCoverLetterExists(defaultLetter, rmsSettings.HasInstructByDate))
                _defaultReminderCoverLetter = defaultLetter;
            else
                _defaultReminderCoverLetter = string.Empty;

            return _defaultReminderCoverLetter;
        }
    }
}
