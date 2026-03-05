using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Services
{
    public class AMSReminderViewModelService : IAMSReminderViewModelService
    {
        private readonly IClientContactService _clientContactService;
        private readonly IAttorneyService _attorneyService;
        private readonly IAMSInstructionViewModelService _amsInstructionViewModelService;
        private readonly IParentEntityService<EmailType, EmailSetup> _emailTypeService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        private string _defaultReminderCoverLetter;

        public AMSReminderViewModelService(
            IClientContactService clientContactService,
            IAttorneyService attorneyService,
            IAMSInstructionViewModelService amsInstructionViewModelService,
            IParentEntityService<EmailType, EmailSetup> emailTypeService,
            ISystemSettings<AMSSetting> amsSettings
            )
        {
            _clientContactService = clientContactService;
            _attorneyService = attorneyService;
            _amsInstructionViewModelService = amsInstructionViewModelService;
            _emailTypeService = emailTypeService;
            _amsSettings = amsSettings;
        }

        public async Task<IQueryable<AMSDue>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> instructables, bool isAMSIntegrated)
        {
            //TODO: CREATE BASE AMSDUE ADDCRITERIA METHOD ??
            return await _amsInstructionViewModelService.AddCriteria(mainSearchFilters, instructables, isAMSIntegrated);
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSDue> amsDue, bool isAMSIntegrated)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var viewModel = (amsSettings.IsSendRemindersToAttorney ?
                await GetSearchResultByAttorneyViewModel(amsDue, isAMSIntegrated) :
                await GetSearchResultByClientViewModel(amsDue, isAMSIntegrated)).Distinct();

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

        private async Task<IQueryable<AMSReminderSearchResultViewModel>> GetSearchResultByClientViewModel(IQueryable<AMSDue> amsDue, bool isAMSIntegrated)
        {
            var defaultCoverLetter = await GetDefaultReminderCoverLetter();
            IQueryable<AMSReminderSearchResultViewModel> viewModel;

            if (isAMSIntegrated)
                viewModel = from d in amsDue
                            join cc in _clientContactService.QueryableList
                                on d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            select new AMSReminderSearchResultViewModel
                            {
                                ClientContactID = cc == null ? 0 : cc.ClientContactID,
                                ClientCode = d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientCode ?? "",
                                ClientName = d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientName : d.AMSMain.CountryApplication.Invention.Client.ClientName,
                                ReminderCoverLetter = d.AMSMain.CountryApplication == null ?
                                                            string.IsNullOrEmpty(d.AMSMain.Client.ReminderCoverLetter) ? defaultCoverLetter : d.AMSMain.Client.ReminderCoverLetter :
                                                            string.IsNullOrEmpty(d.AMSMain.CountryApplication.Invention.Client.ReminderCoverLetter) ? defaultCoverLetter : d.AMSMain.CountryApplication.Invention.Client.ReminderCoverLetter,
                                ContactID = cc == null ? 0 : cc.ContactID,
                                ContactName = cc == null ? "" : cc.Contact.ContactName,
                                Email = cc == null ? "" : cc.Contact.EMail,
                                LastReminderSentDate = cc.LastReminderSentDate,
                                ReceiveReminderOnline = cc == null ? false : cc.ReceiveReminderOnline,
                                ReceiveReminderReport = cc == null ? false : cc.ReceiveReminderReport,
                                tStamp = cc == null ? null : cc.tStamp
                            };
            else
                viewModel = from d in amsDue
                            join cc in _clientContactService.QueryableList
                                on d.AMSMain.CPIClient equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            select new AMSReminderSearchResultViewModel
                            {
                                ClientContactID = cc == null ? 0 : cc.ClientContactID,
                                ClientCode = d.AMSMain.CPIClient,
                                ClientName = d.AMSMain.Client.ClientName,
                                ReminderCoverLetter = string.IsNullOrEmpty(d.AMSMain.Client.ReminderCoverLetter) ? defaultCoverLetter : d.AMSMain.Client.ReminderCoverLetter,
                                ContactID = cc == null ? 0 : cc.ContactID,
                                ContactName = cc == null ? "" : cc.Contact.ContactName,
                                Email = cc == null ? "" : cc.Contact.EMail,
                                LastReminderSentDate = cc.LastReminderSentDate,
                                ReceiveReminderOnline = cc == null ? false : cc.ReceiveReminderOnline,
                                ReceiveReminderReport = cc == null ? false : cc.ReceiveReminderReport,
                                tStamp = cc == null ? null : cc.tStamp
                            };

            return viewModel;
        }

        private async Task<IQueryable<AMSReminderSearchResultViewModel>> GetSearchResultByAttorneyViewModel(IQueryable<AMSDue> amsDue, bool isAMSIntegrated)
        {
            var defaultCoverLetter = await GetDefaultReminderCoverLetter();
            IQueryable<AMSReminderSearchResultViewModel> viewModel;

            if (isAMSIntegrated)
                viewModel = from d in amsDue
                            join att in _attorneyService.QueryableList
                                on d.AMSMain.CountryApplication == null ? d.AMSMain.CPIAttorney : d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode equals att.AttorneyCode 
                            //    into grouping
                            //from att in grouping.DefaultIfEmpty()
                            select new AMSReminderSearchResultViewModel
                            {
                                ClientContactID = att == null ? 0 : att.AttorneyID,
                                ClientCode = d.AMSMain.CountryApplication == null ? d.AMSMain.CPIAttorney : d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode,
                                ClientName = d.AMSMain.CountryApplication == null ? d.AMSMain.Attorney.AttorneyName : d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyName,
                                ReminderCoverLetter = d.AMSMain.CountryApplication == null ?
                                                            string.IsNullOrEmpty(d.AMSMain.Attorney.ReminderCoverLetter) ? defaultCoverLetter : d.AMSMain.Attorney.ReminderCoverLetter :
                                                            string.IsNullOrEmpty(d.AMSMain.CountryApplication.Invention.Attorney1.ReminderCoverLetter) ? defaultCoverLetter : d.AMSMain.CountryApplication.Invention.Attorney1.ReminderCoverLetter,
                                ContactID = att == null ? 0 : att.AttorneyID,
                                ContactName = att == null ? "" : att.AttorneyName,
                                Email = att == null ? "" : att.EMail,
                                LastReminderSentDate = att.LastReminderSentDate,
                                ReceiveReminderOnline = att == null ? false : att.ReceiveReminderOnline,
                                ReceiveReminderReport = att == null ? false : att.ReceiveReminderReport,
                                tStamp = att == null ? null : att.tStamp
                            };
            else
                viewModel = from d in amsDue
                            join att in _attorneyService.QueryableList
                                on d.AMSMain.CPIAttorney equals att.AttorneyCode 
                            //    into grouping
                            //from att in grouping.DefaultIfEmpty()
                            select new AMSReminderSearchResultViewModel
                            {
                                ClientContactID = att == null ? 0 : att.AttorneyID,
                                ClientCode = d.AMSMain.CPIAttorney,
                                ClientName = d.AMSMain.Attorney.AttorneyName,
                                ReminderCoverLetter = string.IsNullOrEmpty(d.AMSMain.Attorney.ReminderCoverLetter) ? defaultCoverLetter : d.AMSMain.Attorney.ReminderCoverLetter,
                                ContactID = att == null ? 0 : att.AttorneyID,
                                ContactName = att == null ? "" : att.AttorneyName,
                                Email = att == null ? "" : att.EMail,
                                LastReminderSentDate = att.LastReminderSentDate,
                                ReceiveReminderOnline = att == null ? false : att.ReceiveReminderOnline,
                                ReceiveReminderReport = att == null ? false : att.ReceiveReminderReport,
                                tStamp = att == null ? null : att.tStamp
                            };

            return viewModel;
        }

        public async Task<IQueryable<AMSDue>> GetAMSDueWithValidContacts(List<AMSReminderValidContactsViewModel> validContacts, IQueryable<AMSDue> instructables, bool isAMSIntegrated)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var validEntities = validContacts.Select(c => c.Client).Distinct().ToList();

            if (amsSettings.IsSendRemindersToAttorney)
                return instructables.Where(d => validEntities.Contains(!isAMSIntegrated || d.AMSMain.CountryApplication == null ? d.AMSMain.CPIAttorney : d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode));
            else
                return instructables.Where(d => validEntities.Contains(!isAMSIntegrated || d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode));
        }

        public async Task<List<AMSReminderValidContactsViewModel>> GetValidContacts(IQueryable<AMSDue> amsDue, bool isAMSIntegrated)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var defaultCoverLetter = await GetDefaultReminderCoverLetter();
            IQueryable<AMSReminderValidContactsViewModel> viewModel;
            
            if (amsSettings.IsSendRemindersToAttorney)
                viewModel = from d in amsDue
                            join att in _attorneyService.QueryableList
                                on !isAMSIntegrated || d.AMSMain.CountryApplication == null ? d.AMSMain.CPIAttorney : d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode equals att.AttorneyCode 
                            //    into grouping
                            //from cc in grouping.DefaultIfEmpty()
                            where att != null && (!string.IsNullOrEmpty(att.ReminderCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((att.ReceiveReminderOnline ?? false) || (att.ReceiveReminderReport ?? false)) && !string.IsNullOrEmpty(att.EMail)
                            select new AMSReminderValidContactsViewModel { Client = att.AttorneyCode, ClientContactID = att.AttorneyID };
            else
                viewModel = from d in amsDue
                            join cc in _clientContactService.QueryableList
                                on !isAMSIntegrated || d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            where cc != null && (!string.IsNullOrEmpty(cc.Client.ReminderCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((cc.ReceiveReminderOnline ?? false) || (cc.ReceiveReminderReport ?? false)) && !string.IsNullOrEmpty(cc.Contact.EMail)
                            select new AMSReminderValidContactsViewModel { Client = cc.Client.ClientCode, ClientContactID = cc.ClientContactID };

            return await viewModel.Distinct().ToListAsync();
        }

        public async Task<List<AMSReminderRecipientViewModel>> GetRecipients(IQueryable<AMSRemLogDue> remLogDue)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var defaultCoverLetter = await GetDefaultReminderCoverLetter();
            var defaultSummaryCoverLetter = await GetDefaultAttorneyCoverLetter();
            IQueryable<AMSReminderRecipientViewModel> viewModel;

            if (amsSettings.IsSendRemindersToAttorney)
                viewModel = from attorney in remLogDue.Select(d => d.CPIAttorney).Distinct()
                            join att in _attorneyService.QueryableList
                                on attorney equals att.AttorneyCode 
                            //    into grouping
                            //from cc in grouping.DefaultIfEmpty()
                            where att != null && (!string.IsNullOrEmpty(att.ReminderCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((att.ReceiveReminderOnline ?? false) || (att.ReceiveReminderReport ?? false)) && !string.IsNullOrEmpty(att.EMail)
                            select new AMSReminderRecipientViewModel()
                            {
                                ClientContactID = att.AttorneyID,
                                ClientCode = att.AttorneyCode,
                                ClientName = att.AttorneyName,
                                //GenerateCcRemToAtty = false,
                                ReminderCoverLetter = string.IsNullOrEmpty(att.ReminderCoverLetter) ? defaultCoverLetter : att.ReminderCoverLetter,
                                //AttorneySummaryCoverLetter = "",
                                ClientLanguageCulture = att.AttorneyLanguage.LanguageCulture,
                                ReceiveReminderOnline = att.ReceiveReminderOnline,
                                ReceiveReminderReport = att.ReceiveReminderReport,
                                Contact = att.AttorneyCode,
                                ContactName = att.AttorneyName,
                                ContactID = att.AttorneyID,
                                Greeting = att.Greeting,
                                FirstName = att.AttorneyName.SplitName().FirstName,
                                LastName = att.AttorneyName.SplitName().LastName,
                                Email = att.EMail,
                                LanguageCulture = att.AttorneyLanguage.LanguageCulture
                            };
            else
                viewModel = from client in remLogDue.Select(d => d.CPIClient).Distinct()
                            join cc in _clientContactService.QueryableList
                                on client equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            where cc != null && (!string.IsNullOrEmpty(cc.Client.ReminderCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((cc.ReceiveReminderOnline ?? false) || (cc.ReceiveReminderReport ?? false)) && !string.IsNullOrEmpty(cc.Contact.EMail)
                            select new AMSReminderRecipientViewModel()
                            {
                                ClientContactID = cc.ClientContactID,
                                ClientCode = cc.Client.ClientCode,
                                ClientName = cc.Client.ClientName,
                                GenerateCcRemToAtty = cc.Client.GenerateCcRemToAtty,
                                ReminderCoverLetter = string.IsNullOrEmpty(cc.Client.ReminderCoverLetter) ? defaultCoverLetter : cc.Client.ReminderCoverLetter,
                                AttorneySummaryCoverLetter = string.IsNullOrEmpty(cc.Client.AttorneySummaryCoverLetter) ? defaultSummaryCoverLetter : cc.Client.AttorneySummaryCoverLetter,
                                ClientLanguageCulture = cc.Client.ClientLanguage.LanguageCulture,
                                ReceiveReminderOnline = cc.ReceiveReminderOnline,
                                ReceiveReminderReport = cc.ReceiveReminderReport,
                                Contact = cc.Contact.Contact,
                                ContactName = (cc.Contact.FirstName ?? "") + " " + (cc.Contact.LastName ?? ""),
                                ContactID = cc.ContactID,
                                Greeting = cc.Contact.Greeting,
                                FirstName = cc.Contact.FirstName,
                                LastName = cc.Contact.LastName,
                                Email = cc.Contact.EMail,
                                LanguageCulture = string.IsNullOrEmpty(cc.Contact.ContactLanguage.LanguageCulture) ? cc.Client.ClientLanguage.LanguageCulture : cc.Contact.ContactLanguage.LanguageCulture
                            };

            return await viewModel.ToListAsync();
        }

        public async Task<List<AMSReminderCcAttorneyViewModel>> GetCCAttorneysByClient(IQueryable<AMSRemLogDue> remLogDue, string clientCode, string clientLanguageCulture)
        {
            var viewModel = from attorney in remLogDue.Where(d => d.CPIClient == clientCode).Select(d => d.CPIAttorney).Distinct()
                            join att in _attorneyService.QueryableList
                                on attorney equals att.AttorneyCode into grouping
                            from att in grouping.DefaultIfEmpty()
                            where att != null && !string.IsNullOrEmpty(att.EMail)
                            select new AMSReminderCcAttorneyViewModel(att.EMail, att.AttorneyName, string.IsNullOrEmpty(att.AttorneyLanguage.LanguageCulture) ? clientLanguageCulture : att.AttorneyLanguage.LanguageCulture, att.AttorneyCode, att.Greeting);

            return await viewModel.ToListAsync();
        }

        private async Task<string> GetDefaultReminderCoverLetter()
        {
            if (!string.IsNullOrEmpty(_defaultReminderCoverLetter))
                return _defaultReminderCoverLetter;

            var amsSettings = await _amsSettings.GetSetting();
            var defaultLetter = amsSettings.ReminderCoverLetter;

            if (await _emailTypeService.IsAMSReminderCoverLetterExists(defaultLetter))
                _defaultReminderCoverLetter = defaultLetter;
            else
                _defaultReminderCoverLetter = string.Empty;

            return _defaultReminderCoverLetter;
        }

        private async Task<string> GetDefaultAttorneyCoverLetter()
        {
            //only called once
            //no need for class-level variable
            var amsSettings = await _amsSettings.GetSetting();
            var defaultLetter = amsSettings.AttorneySummaryCoverLetter;

            if (await _emailTypeService.IsAMSReminderCoverLetterExists(defaultLetter))
                return defaultLetter;

            return string.Empty;
        }

        public async Task<string> GetNewDecisionMakerNotification()
        {
            //only called once
            //no need for class-level variable
            var amsSettings = await _amsSettings.GetSetting();
            var defaultLetter = amsSettings.DecisionMakerNotification;

            if (await _emailTypeService.IsUserAccountEmailExists(defaultLetter))
                return defaultLetter;

            return string.Empty;
        }

        public async Task<byte[]> SaveReminderOption(int recipientID, ReminderOption option, bool value, byte[] tStamp, string userName)
        {
            var amsSettings = await _amsSettings.GetSetting();
            if (amsSettings.IsSendRemindersToAttorney)
                return await _attorneyService.SaveReminderOption(recipientID, option, value, tStamp, userName);
            else
                return await _clientContactService.SaveReminderOption(recipientID, option, value, tStamp, userName);
        }

        public async Task SaveLastReminderSentDate(int recipientID, DateTime sentDate, string userName)
        {
            var amsSettings = await _amsSettings.GetSetting();
            if (amsSettings.IsSendRemindersToAttorney)
                await _attorneyService.SaveLastReminderSentDate(recipientID, sentDate, userName);
            else
                await _clientContactService.SaveLastReminderSentDate(recipientID, sentDate, userName);
        }

        public async Task<List<AMSReminderRecipientViewModel>> GetPreviewRecipients(string code, IQueryable<AMSDue> amsDue, bool isAMSIntegrated)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var searchViewModel = (amsSettings.IsSendRemindersToAttorney ?
                await GetSearchResultByAttorneyViewModel(amsDue, isAMSIntegrated) :
                await GetSearchResultByClientViewModel(amsDue, isAMSIntegrated)).Distinct();

            var remLogDues = searchViewModel.Where(d => d.ClientCode == code).Select(d => new AMSRemLogDue()
            {
                CPIAttorney = d.ClientCode,
                CPIClient = d.ClientCode
            });

            return await GetRecipients(remLogDues);
        }

        //public async Task<ContactPerson> GetContactDetails(int contactId)
        //{
          
        //}
    }
}
