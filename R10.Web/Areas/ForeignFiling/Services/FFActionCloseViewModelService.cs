using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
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
    public class FFActionCloseViewModelService : IFFActionCloseViewModelService
    {
        private readonly IClientContactService _clientContactService;
        private readonly IAgentService _agentService;
        private readonly ISystemSettings<FFSetting> _ffSettings;

        public FFActionCloseViewModelService(IClientContactService clientContactService, IAgentService agentService, ISystemSettings<FFSetting> ffSettings)
        {
            _clientContactService = clientContactService;
            _agentService = agentService;
            _ffSettings = ffSettings;
        }

        public async Task<ActionCloseDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<PatDueDate> instructions)
        {
            var model = instructions.ProjectTo<FFActionCloseViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(d => d.DueDate);

            var ids = await model.Select(d => new { d.DueId, d.ClientInstructionType }).ToDictionaryAsync(d => d.DueId, d => d.ClientInstructionType);
            var data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync();
            return new ActionCloseDataSourceResult()
            {
                Data = data,
                Total = ids.Count,
                Ids = ids
            };
        }

        public async Task<List<FFConfirmationRecipientViewModel>> GetConfirmationLetterRecipients(IQueryable<string> entities)
        {
            var ffSettings = await _ffSettings.GetSetting();
            var defaultCoverLetter = ffSettings.ClientConfirmationCoverLetter;
            var viewModel = from client in entities
                            join cc in _clientContactService.QueryableList
                                on client equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            where cc != null && (cc.Client.FFGenerateConfirmationLetter ?? false) && (!string.IsNullOrEmpty(cc.Client.FFConfirmationCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((cc.FFReceiveConfirmationLetter ?? false) && !string.IsNullOrEmpty(cc.Contact.EMail))
                            select new FFConfirmationRecipientViewModel()
                            {
                                ClientContactID = cc.ClientContactID,
                                ClientCode = cc.Client.ClientCode,
                                ClientName = cc.Client.ClientName,
                                CoverLetter = string.IsNullOrEmpty(cc.Client.FFConfirmationCoverLetter) ? defaultCoverLetter : cc.Client.FFConfirmationCoverLetter,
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

        public async Task<List<FFAgentResponsibilityRecipientViewModel>> GetAgentResponsibilityLetterRecipients(IQueryable<string> agents)
        {
            var ffSettings = await _ffSettings.GetSetting();
            var defaultCoverLetter = ffSettings.AgentConfirmationCoverLetter;
            var viewModel = from agent in agents
                            join ac in _agentService.ChildService.QueryableList
                                on agent equals ac.Agent.AgentCode into grouping
                            from ac in grouping.DefaultIfEmpty()
                            where ac != null && (ac.Agent.FFGenerateAgentResponsibilityLetter ?? false) && (!string.IsNullOrEmpty(ac.Agent.FFAgentResponsibilityCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((ac.FFReceiveAgentResponsibilityLetter ?? false) && !string.IsNullOrEmpty(ac.Contact.EMail))
                            select new FFAgentResponsibilityRecipientViewModel()
                            {
                                AgentContactID = ac.AgentContactID,
                                AgentCode = ac.Agent.AgentCode,
                                AgentName = ac.Agent.AgentName,
                                CoverLetter = string.IsNullOrEmpty(ac.Agent.FFAgentResponsibilityCoverLetter) ? defaultCoverLetter : ac.Agent.FFAgentResponsibilityCoverLetter,
                                AgentLanguageCulture = ac.Agent.AgentLanguage.LanguageCulture,
                                Contact = ac.Contact.Contact,
                                ContactName = (ac.Contact.FirstName ?? "") + " " + (ac.Contact.LastName ?? ""),
                                ContactGreeting = ac.Contact.Greeting,
                                ContactID = ac.ContactID,
                                FirstName = ac.Contact.FirstName,
                                LastName = ac.Contact.LastName,
                                Email = ac.Contact.EMail,
                                LanguageCulture = string.IsNullOrEmpty(ac.Contact.ContactLanguage.LanguageCulture) ? ac.Agent.AgentLanguage.LanguageCulture : ac.Contact.ContactLanguage.LanguageCulture
                            };

            return await viewModel.ToListAsync();
        }
    }
}
