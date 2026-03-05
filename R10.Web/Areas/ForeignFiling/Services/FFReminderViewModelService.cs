using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces.ForeignFiling;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.Services
{
    public class FFReminderViewModelService : IFFReminderViewModelService
    {
        private readonly IClientContactService _clientContactService;
        private readonly IParentEntityService<EmailType, EmailSetup> _emailTypeService;
        private readonly ISystemSettings<FFSetting> _ffSettings;

        private string _defaultReminderCoverLetter;

        public FFReminderViewModelService(IClientContactService clientContactService, IParentEntityService<EmailType, EmailSetup> emailTypeService, ISystemSettings<FFSetting> ffSettings)
        {
            _clientContactService = clientContactService;
            _emailTypeService = emailTypeService;
            _ffSettings = ffSettings;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<PatDueDate> instructables)
        {
            var defaultCoverLetter = await GetDefaultReminderCoverLetter();
            var viewModel = (from d in instructables
                            join cc in _clientContactService.QueryableList
                                on d.PatActionDue.CountryApplication.Invention.ClientID equals cc.Client.ClientID into grouping
                            from cc in grouping.DefaultIfEmpty()
                            select new FFReminderSearchResultViewModel
                            {
                                ClientContactID = cc == null ? 0 : cc.ClientContactID,
                                ClientCode = d.PatActionDue.CountryApplication.Invention.Client.ClientCode ?? "",
                                ClientName = d.PatActionDue.CountryApplication.Invention.Client.ClientName,
                                ReminderCoverLetter = string.IsNullOrEmpty(d.PatActionDue.CountryApplication.Invention.Client.FFReminderCoverLetter) ? defaultCoverLetter : d.PatActionDue.CountryApplication.Invention.Client.FFReminderCoverLetter,
                                ContactID = cc == null ? 0 : cc.ContactID,
                                ContactName = cc == null ? "" : cc.Contact.ContactName,
                                Email = cc == null ? "" : cc.Contact.EMail,
                                LastReminderSentDate = cc.FFLastReminderSentDate,
                                ReceiveFFReminder = cc == null ? false : cc.FFReceiveReminder,
                                ReceiveFFReminderReport = cc == null ? false : cc.FFReceiveReminderReport,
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

        public async Task<List<FFReminderValidContactsViewModel>> GetValidContacts(IQueryable<PatDueDate> instructables)
        {
            var defaultCoverLetter = await GetDefaultReminderCoverLetter();
            var viewModel = from d in instructables
                            join cc in _clientContactService.QueryableList
                                on d.PatActionDue.CountryApplication.Invention.ClientID equals cc.Client.ClientID into grouping
                            from cc in grouping.DefaultIfEmpty()
                            where cc != null && (!string.IsNullOrEmpty(cc.Client.FFReminderCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((cc.FFReceiveReminder ?? false) || (cc.FFReceiveReminderReport ?? false)) && !string.IsNullOrEmpty(cc.Contact.EMail)
                            select new FFReminderValidContactsViewModel { ClientID = cc.Client.ClientID, ClientContactID = cc.ClientContactID };

            return await viewModel.Distinct().ToListAsync();
        }

        public IQueryable<PatDueDate> GetDueWithValidContacts(List<FFReminderValidContactsViewModel> validContacts, IQueryable<PatDueDate> instructables)
        {
            var validEntities = validContacts.Select(c => c.ClientID).Distinct().ToList();
            return instructables.Where(d => validEntities.Contains(d.PatActionDue.CountryApplication.Invention.ClientID));
        }

        public async Task<List<FFReminderRecipientViewModel>> GetRecipients(IQueryable<FFRemLogDue> remLogDue)
        {
            var defaultCoverLetter = await GetDefaultReminderCoverLetter();
            var viewModel = from client in remLogDue.Select(d => d.Client).Distinct()
                            join cc in _clientContactService.QueryableList
                                on client equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            where cc != null && (!string.IsNullOrEmpty(cc.Client.FFReminderCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((cc.FFReceiveReminder ?? false) || (cc.FFReceiveReminderReport ?? false)) && !string.IsNullOrEmpty(cc.Contact.EMail)
                            select new FFReminderRecipientViewModel()
                            {
                                ClientContactID = cc.ClientContactID,
                                ClientCode = cc.Client.ClientCode,
                                ClientName = cc.Client.ClientName,
                                ReminderCoverLetter = string.IsNullOrEmpty(cc.Client.FFReminderCoverLetter) ? defaultCoverLetter : cc.Client.FFReminderCoverLetter,
                                ClientLanguageCulture = cc.Client.ClientLanguage.LanguageCulture,
                                FFReceiveReminder = cc.FFReceiveReminder,
                                FFReceiveReminderReport = cc.FFReceiveReminderReport,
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
            var ffSettings = await _ffSettings.GetSetting();
            var defaultLetter = ffSettings.DecisionMakerNotification;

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
            await _clientContactService.SaveLastForeignFilingReminderSentDate(recipientID, sentDate, userName);
        }

        private async Task<string> GetDefaultReminderCoverLetter()
        {
            if (!string.IsNullOrEmpty(_defaultReminderCoverLetter))
                return _defaultReminderCoverLetter;

            var ffSettings = await _ffSettings.GetSetting();
            var defaultLetter = ffSettings.ReminderCoverLetter;

            if (await _emailTypeService.IsFFReminderCoverLetterExists(defaultLetter, ffSettings.HasInstructByDate))
                _defaultReminderCoverLetter = defaultLetter;
            else
                _defaultReminderCoverLetter = string.Empty;

            return _defaultReminderCoverLetter;
        }
    }
}
