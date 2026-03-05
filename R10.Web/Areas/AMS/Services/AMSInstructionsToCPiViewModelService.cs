using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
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
using static R10.Web.Areas.AMS.Helpers.Delegates;

namespace R10.Web.Areas.AMS.Services
{
    public class AMSInstructionsToCPiViewModelService : IAMSInstructionsToCPiViewModelService
    {
        private readonly IAMSDueService _amsDueService;
        private readonly IClientContactService _clientContactService;
        private readonly IAttorneyService _attorneyService;
        private readonly IAgentService _agentService;
        private readonly IParentEntityService<EmailType, EmailSetup> _emailTypeService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        public AMSInstructionsToCPiViewModelService(
            IAMSDueService amsDueService,
            IClientContactService clientContactService,
            IAttorneyService attorneyService,
            IAgentService agentService,
            IParentEntityService<EmailType, EmailSetup> emailTypeService,
            ISystemSettings<AMSSetting> amsSettings)
        {
            _amsDueService = amsDueService;
            _clientContactService = clientContactService;
            _attorneyService = attorneyService;
            _agentService = agentService;
            _emailTypeService = emailTypeService;
            _amsSettings = amsSettings;
        }
        public async Task<IQueryable<AMSDue>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> instructions, bool isAMSIntegrated)
        {
            var amsSettings = await _amsSettings.GetSetting();


            if (mainSearchFilters.Count > 0)
            {
                //client ref
                var clientRef = mainSearchFilters.FirstOrDefault(f => f.Property == "ClientRef");
                if (clientRef != null)
                {
                    var clientRefFld = amsSettings.ClientRefFld;
                    var clientRefTbl = amsSettings.ClientRefTbl;

                    if (isAMSIntegrated)
                        instructions = instructions.Where(i => EF.Functions.Like(
                            i.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? i.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? i.AMSMain.CPIInvClientRef : i.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? i.AMSMain.CountryApplication.Invention.ClientRef : i.AMSMain.CountryApplication.AppClientRef
                            , clientRef.Value));
                    else
                        instructions = instructions.Where(i => EF.Functions.Like(
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? i.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? i.AMSMain.CPIInvClientRef : i.AMSMain.CPIClientRef1
                            , clientRef.Value));

                    mainSearchFilters.Remove(clientRef);
                }

                //integrated ams
                //use patent filters
                //if (isAMSIntegrated)
                //{
                //    var cpiClient = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.CPIClient");
                //    if (cpiClient != null)
                //    {
                //        instructions = instructions.Where(i => EF.Functions.Like(i.AMSMain.CountryApplication == null ? i.AMSMain.CPIClient : i.AMSMain.CountryApplication.Invention.Client.ClientCode, cpiClient.Value));
                //        mainSearchFilters.Remove(cpiClient);
                //    }
                //}

                var cpiClient = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.CPIClient");
                if (cpiClient != null)
                {
                    var clients = cpiClient.GetValueList();

                    //multi select client code
                    if (clients.Any())
                    {
                        if (isAMSIntegrated)
                            instructions = instructions.Where(i => clients.Contains(i.AMSMain.CountryApplication == null ? i.AMSMain.CPIClient : i.AMSMain.CountryApplication.Invention.Client.ClientCode));
                        else
                            instructions = instructions.Where(i => clients.Contains(i.AMSMain.CPIClient));

                        mainSearchFilters.Remove(cpiClient);
                    }
                    else if (isAMSIntegrated)
                    {
                        instructions = instructions.Where(i => EF.Functions.Like(i.AMSMain.CountryApplication == null ? i.AMSMain.CPIClient : i.AMSMain.CountryApplication.Invention.Client.ClientCode, cpiClient.Value));
                        mainSearchFilters.Remove(cpiClient);
                    }
                }

                //show if client payment is needed and client payment date is null
                var needsPayment = mainSearchFilters.FirstOrDefault(f => f.Property == "NeedsPayment");
                if (needsPayment != null)
                {
                    instructions = instructions.Where(_amsDueService.ClientPaymentNeeded.And(d => d.ClientPaymentDate == null));
                    mainSearchFilters.Remove(needsPayment);
                }

                if (mainSearchFilters.Count > 0)
                {
                    var countryOp = mainSearchFilters.GetFilterOperator("CountryOp");
                    var country = mainSearchFilters.FirstOrDefault(f => f.Property == "AMSMain.Country");
                    if (country != null)
                    {
                        country.Operator = countryOp;
                        var countries = country.GetValueList();

                        if (countries.Count > 0)
                        {
                            if (country.Operator == "eq")
                                instructions = instructions.Where(i => countries.Contains(i.AMSMain.Country));
                            else
                                instructions = instructions.Where(i => !countries.Contains(i.AMSMain.Country));

                            mainSearchFilters.Remove(country);
                        }
                    }

                    if (mainSearchFilters.Any())
                        instructions = QueryHelper.BuildCriteria<AMSDue>(instructions, mainSearchFilters);
                }
            }

            return instructions;
        }
        public async Task<SendToCPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSDue> instructions, MapperConfiguration config)
        {
            var model = instructions.ProjectTo<AMSInstructionsToCPiViewModel>(await _amsSettings.GetSetting(), _amsDueService.GetAnnuityCost, _amsDueService.IsInstructable, _amsDueService.IsInGracePeriod, _amsDueService.IsClientPaymentNeeded, config);
            var isSortByAmount = request.Sorts.Any(s => s.Member == "TotalCost");

            //TotalCost is a computed field
            //exec query first before sorting and paging
            if (isSortByAmount)
                model = (await model.ToListAsync()).AsQueryable();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(d => d.AnnuityDueDate);

            var ids = isSortByAmount ? model.Select(d => new { d.DueID, d.ClientInstructionType }).ToDictionary(d => d.DueID, d => d.ClientInstructionType) : await model.Select(d => new { d.DueID, d.ClientInstructionType }).ToDictionaryAsync(d => d.DueID, d => d.ClientInstructionType);
            var data = isSortByAmount ? model.ApplyPaging(request.Page, request.PageSize).ToList() : await model.ApplyPaging(request.Page, request.PageSize).ToListAsync();
            return new SendToCPiDataSourceResult()
            {
                Data = data,
                Total = ids.Count,
                Ids = ids
            };
        }

        public async Task<List<SendToCPiDataViewModel>> GetInstructionsToCPi(Dictionary<int, string> Instructions)
        {
            var dueIds = Instructions.Keys.ToList();
            var data = await (await _amsDueService.GetInstructionsToCPi())
                            .Where(d => dueIds.Contains(d.DueID))
                            .ProjectTo<SendToCPiDataViewModel>()
                            .ToListAsync();

            if (data.Any(d => Instructions[d.DueID] != d.Instruct))
                throw new Exception("Records have changed since your last search. Please review the instructions.");

            return data;
        }

        public async Task<List<AMSConfirmationRecipientViewModel>> GetConfirmationLetterRecipients(IQueryable<string> entities)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var defaultCoverLetter = amsSettings.ClientConfirmationCoverLetter;
            IQueryable<AMSConfirmationRecipientViewModel> viewModel;

            if (amsSettings.IsSendRemindersToAttorney)
                viewModel = from attorney in entities
                            join att in _attorneyService.QueryableList
                                on attorney equals att.AttorneyCode
                            //    into grouping
                            //from cc in grouping.DefaultIfEmpty()
                            //where att != null && (att.GenerateConfirmationLetter ?? false) && (!string.IsNullOrEmpty(att.ConfirmationCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                            where att != null && (!string.IsNullOrEmpty(att.ConfirmationCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((att.ReceiveConfirmationLetter ?? false) && !string.IsNullOrEmpty(att.EMail))
                            select new AMSConfirmationRecipientViewModel()
                            {
                                ClientContactID = att.AttorneyID,
                                ClientCode = att.AttorneyCode,
                                ClientName = att.AttorneyName,
                                CoverLetter = string.IsNullOrEmpty(att.ConfirmationCoverLetter) ? defaultCoverLetter : att.ConfirmationCoverLetter,
                                ClientLanguageCulture = att.AttorneyLanguage.LanguageCulture,
                                Contact = att.AttorneyCode,
                                ContactName = att.AttorneyName,
                                ContactGreeting = att.Greeting,
                                ContactID = att.AttorneyID,
                                FirstName = att.AttorneyName.SplitName().FirstName,
                                LastName = att.AttorneyName.SplitName().LastName,
                                Email = att.EMail,
                                LanguageCulture = att.AttorneyLanguage.LanguageCulture
                            };
            else
                viewModel = from client in entities
                            join cc in _clientContactService.QueryableList
                                on client equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            where cc != null && (cc.Client.GenerateConfirmationLetter ?? false) && (!string.IsNullOrEmpty(cc.Client.ConfirmationCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((cc.ReceiveConfirmationLetter ?? false) && !string.IsNullOrEmpty(cc.Contact.EMail))
                            select new AMSConfirmationRecipientViewModel()
                            {
                                ClientContactID = cc.ClientContactID,
                                ClientCode = cc.Client.ClientCode,
                                ClientName = cc.Client.ClientName,
                                CoverLetter = string.IsNullOrEmpty(cc.Client.ConfirmationCoverLetter) ? defaultCoverLetter : cc.Client.ConfirmationCoverLetter,
                                ClientLanguageCulture = cc.Client.ClientLanguage.LanguageCulture,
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

        public async Task<List<AMSAgentResponsibilityRecipientViewModel>> GetAgentResponsibilityLetterRecipients(IQueryable<string> agents)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var defaultCoverLetter = amsSettings.AgentConfirmationCoverLetter;
            var viewModel = from agent in agents
                            join ac in _agentService.ChildService.QueryableList
                                on agent equals ac.Agent.AgentCode into grouping
                            from ac in grouping.DefaultIfEmpty()
                            where ac != null && (ac.Agent.GenerateAgentResponsibilityLetter ?? false) && (!string.IsNullOrEmpty(ac.Agent.AgentResponsibilityCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((ac.ReceiveAgentResponsibilityLetter ?? false) && !string.IsNullOrEmpty(ac.Contact.EMail))
                            select new AMSAgentResponsibilityRecipientViewModel()
                            {
                                AgentContactID = ac.AgentContactID,
                                AgentCode = ac.Agent.AgentCode,
                                AgentName = ac.Agent.AgentName,
                                CoverLetter = string.IsNullOrEmpty(ac.Agent.AgentResponsibilityCoverLetter) ? defaultCoverLetter : ac.Agent.AgentResponsibilityCoverLetter,
                                AgentLanguageCulture = ac.Agent.AgentLanguage.LanguageCulture,
                                Contact = ac.Contact.Contact,
                                ContactName = (ac.Contact.FirstName ?? "") + " " + (ac.Contact.LastName ?? ""),
                                ContactID = ac.ContactID,
                                FirstName = ac.Contact.FirstName,
                                LastName = ac.Contact.LastName,
                                Email = ac.Contact.EMail,
                                LanguageCulture = string.IsNullOrEmpty(ac.Contact.ContactLanguage.LanguageCulture) ? ac.Agent.AgentLanguage.LanguageCulture : ac.Contact.ContactLanguage.LanguageCulture
                            };

            return await viewModel.ToListAsync();
        }

        public async Task<AMSInstructionTotal> GetPayTotal(List<int> payDueIds)
        {
            var amsSettings = await _amsSettings.GetSetting();

            var costs = await _amsDueService.QueryableList
                                .Where(d => payDueIds.Any(id => id == d.DueID))
                                .ProjectTo<AMSInstructionCostViewModel>(amsSettings, _amsDueService.GetAnnuityCost, AMSQueryableExtensions.DefaultAMSMapper())
                                .ToListAsync();

            var totals = costs.GroupBy(m => m.GetType())
                                .Select(d => new AMSInstructionTotal()
                                {
                                    TotalAmount = d.Sum(s => s.TotalCost)
                                })
                                .FirstOrDefault();

            return totals ?? new AMSInstructionTotal();
        }
    }
}
