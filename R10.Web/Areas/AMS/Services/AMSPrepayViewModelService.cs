using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using R10.Web.Models;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Services
{
    public class AMSPrepayViewModelService : IAMSPrepayViewModelService
    {
        private readonly IClientContactService _clientContactService;
        private readonly IAttorneyService _attorneyService;
        private readonly IAMSInstructionViewModelService _amsInstructionViewModelService;
        private readonly IParentEntityService<EmailType, EmailSetup> _emailTypeService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        private string _defaultPrepayCoverLetter;

        public AMSPrepayViewModelService(
            IClientContactService clientContactService,
            IAttorneyService attorneyService, 
            IAMSInstructionViewModelService amsInstructionViewModelService, 
            IParentEntityService<EmailType, EmailSetup> emailTypeService, 
            ISystemSettings<AMSSetting> amsSettings)
        {
            _clientContactService = clientContactService;
            _attorneyService = attorneyService;
            _amsInstructionViewModelService = amsInstructionViewModelService;
            _emailTypeService = emailTypeService;
            _amsSettings = amsSettings;
        }

        public async Task<IQueryable<AMSDue>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> instructables, bool isAMSIntegrated)
        {
            //Prepay Reminders
            var payBeforeSending = mainSearchFilters.FirstOrDefault(f => f.Property == "PayBeforeSending");
            if (payBeforeSending != null)
            {
                if (isAMSIntegrated)
                    instructables = instructables.Where(i => (i.AMSMain.CountryApplication == null ? i.AMSMain.Client.PayBeforeSending : i.AMSMain.CountryApplication.Invention.Client.PayBeforeSending) ?? false);
                else
                    instructables = instructables.Where(i => i.AMSMain.Client.PayBeforeSending ?? false);

                mainSearchFilters.Add(new QueryFilterViewModel() { Property = "IncludeInstructed", Value = "1", Operator = "eq" });
                mainSearchFilters.Add(new QueryFilterViewModel() { Property = "ClientInstructionType", Value = "Y", Operator = "eq" });
                mainSearchFilters.Add(new QueryFilterViewModel() { Property = "ClientPaymentDateFlag", Value = "1", Operator = "eq" });

                mainSearchFilters.Remove(payBeforeSending);
            }

            //TODO: CREATE BASE AMSDUE ADDCRITERIA METHOD ??
            return await _amsInstructionViewModelService.AddCriteria(mainSearchFilters, instructables, isAMSIntegrated);
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSDue> amsDue, bool isAMSIntegrated)
        {
            var defaultCoverLetter = await GetDefaultPrepayCoverLetter();
            IQueryable<AMSPrepaySearchResultViewModel> viewModel;

            if (isAMSIntegrated)
                viewModel = from d in amsDue
                            join cc in _clientContactService.QueryableList
                                on d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            select new AMSPrepaySearchResultViewModel
                            {
                                ClientContactID = cc == null ? 0 : cc.ClientContactID,
                                ClientCode = d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode,
                                ClientName = d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientName : d.AMSMain.CountryApplication.Invention.Client.ClientName,
                                PrePayCoverLetter = d.AMSMain.CountryApplication == null ?
                                                            string.IsNullOrEmpty(d.AMSMain.Client.PrePayCoverLetter) ? defaultCoverLetter : d.AMSMain.Client.PrePayCoverLetter :
                                                            string.IsNullOrEmpty(d.AMSMain.CountryApplication.Invention.Client.PrePayCoverLetter) ? defaultCoverLetter : d.AMSMain.CountryApplication.Invention.Client.PrePayCoverLetter,
                                ContactID = cc == null ? 0 : cc.ContactID,
                                ContactName = cc == null ? "" : cc.Contact.ContactName,
                                Email = cc == null ? "" : cc.Contact.EMail,
                                LastReminderSentDate = cc.LastPrepayReminderSentDate,
                                ReceivePrepayReminder = cc == null ? false : cc.ReceivePrepayReminder,
                                tStamp = cc == null ? null : cc.tStamp
                            };
            else
                viewModel = from d in amsDue
                            join cc in _clientContactService.QueryableList
                                on d.AMSMain.CPIClient equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            select new AMSPrepaySearchResultViewModel
                            {
                                ClientContactID = cc == null ? 0 : cc.ClientContactID,
                                ClientCode = d.AMSMain.CPIClient,
                                ClientName = d.AMSMain.Client.ClientName,
                                PrePayCoverLetter = string.IsNullOrEmpty(d.AMSMain.Client.PrePayCoverLetter) ? defaultCoverLetter : d.AMSMain.Client.PrePayCoverLetter,
                                ContactID = cc == null ? 0 : cc.ContactID,
                                ContactName = cc == null ? "" : cc.Contact.ContactName,
                                Email = cc == null ? "" : cc.Contact.EMail,
                                LastReminderSentDate = cc.LastPrepayReminderSentDate,
                                ReceivePrepayReminder = cc == null ? false : cc.ReceivePrepayReminder,
                                tStamp = cc == null ? null : cc.tStamp
                            };

            viewModel = viewModel.Distinct();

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

        public async Task<IQueryable<AMSDue>> GetAMSDueWithValidContacts(List<AMSReminderValidContactsViewModel> validContacts, IQueryable<AMSDue> instructables, bool isAMSIntegrated)
        {
            var validClients = validContacts.Select(c => c.Client).Distinct().ToList();
            return instructables.Where(d => validClients.Contains(!isAMSIntegrated || d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode));
        }

        public async Task<List<AMSPrepayRecipientViewModel>> GetRecipients(IQueryable<AMSRemLogDue> remLogDue)
        {
            var defaultCoverLetter = await GetDefaultPrepayCoverLetter();

            var viewModel = from client in remLogDue.Select(d => d.CPIClient).Distinct()
                            join cc in _clientContactService.QueryableList
                                on client equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            where cc != null && (!string.IsNullOrEmpty(cc.Client.PrePayCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                (cc.ReceivePrepayReminder ?? false) && !string.IsNullOrEmpty(cc.Contact.EMail)
                            select new AMSPrepayRecipientViewModel()
                            {
                                ClientContactID = cc.ClientContactID,
                                ClientCode = cc.Client.ClientCode,
                                ClientName = cc.Client.ClientName,
                                PrepayCoverLetter = string.IsNullOrEmpty(cc.Client.PrePayCoverLetter) ? defaultCoverLetter : cc.Client.PrePayCoverLetter,
                                ClientLanguageCulture = cc.Client.ClientLanguage.LanguageCulture,
                                ReceivePrepayReminder = cc.ReceivePrepayReminder,
                                Contact = cc.Contact.Contact,
                                ContactName = (cc.Contact.FirstName ?? "") + " " + (cc.Contact.LastName ?? ""),
                                ContactID = cc.ContactID,
                                Greeting = cc.Contact.Greeting,
                                FirstName = cc.Contact.FirstName,
                                LastName = cc.Contact.LastName,
                                Email = cc.Contact.EMail,
                                LanguageCulture = string.IsNullOrEmpty(cc.Contact.ContactLanguage.LanguageCulture) ? cc.Client.ClientLanguage.LanguageCulture : cc.Contact.ContactLanguage.LanguageCulture,
                                tStamp = cc.tStamp
                            };

            return await viewModel.ToListAsync();
        }

        public async Task<List<AMSReminderValidContactsViewModel>> GetValidContacts(IQueryable<AMSDue> amsDue, bool isAMSIntegrated)
        {
            var defaultCoverLetter = await GetDefaultPrepayCoverLetter();
            var viewModel = from d in amsDue
                            join cc in _clientContactService.QueryableList
                                on !isAMSIntegrated || d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            where cc != null && (!string.IsNullOrEmpty(cc.Client.PrePayCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                (cc.ReceivePrepayReminder ?? false) && !string.IsNullOrEmpty(cc.Contact.EMail)
                            select new AMSReminderValidContactsViewModel { Client = cc.Client.ClientCode, ClientContactID = cc.ClientContactID };

            return await viewModel.Distinct().ToListAsync();
        }

        private async Task<string> GetDefaultPrepayCoverLetter()
        {
            if (!string.IsNullOrEmpty(_defaultPrepayCoverLetter))
                return _defaultPrepayCoverLetter;

            var amsSettings = await _amsSettings.GetSetting();
            var defaultLetter = amsSettings.PrepayReminderCoverLetter;

            if (await _emailTypeService.IsAMSReminderCoverLetterExists(defaultLetter))
                _defaultPrepayCoverLetter = defaultLetter;
            else
                _defaultPrepayCoverLetter = string.Empty;

            return _defaultPrepayCoverLetter;
        }
    }
}
