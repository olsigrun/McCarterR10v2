using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.RMS;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Core.Interfaces.RMS;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces.RMS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using static R10.Web.Areas.RMS.Helpers.Delegates;

namespace R10.Web.Areas.RMS.Services
{
    public class RMSActionCloseViewModelService : IRMSActionCloseViewModelService
    {
        private readonly IClientContactService _clientContactService;
        private readonly IAgentService _agentService;
        private readonly ISystemSettings<RMSSetting> _rmsSettings;
        private readonly IMapper _mapper;

        public RMSActionCloseViewModelService(IClientContactService clientContactService, IAgentService agentService, ISystemSettings<RMSSetting> rmsSettings,
            IMapper mapper)
        {
            _clientContactService = clientContactService;
            _agentService = agentService;
            _rmsSettings = rmsSettings;
            _mapper = mapper;
        }

        public async Task<ActionCloseDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<TmkDueDate> instructions, GetTrademarkRenewalDate GetTrademarkRenewalDate)
        {
            var model = _mapper.ProjectTo<RMSActionCloseViewModel>(instructions, new {
                GetTrademarkRenewalDate = GetTrademarkRenewalDate
            });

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

        public async Task<List<RMSConfirmationRecipientViewModel>> GetConfirmationLetterRecipients(IQueryable<string> entities)
        {
            var rmsSettings = await _rmsSettings.GetSetting();
            var defaultCoverLetter = rmsSettings.ClientConfirmationCoverLetter;
            var viewModel = from client in entities
                            join cc in _clientContactService.QueryableList
                                on client equals cc.Client.ClientCode into grouping
                            from cc in grouping.DefaultIfEmpty()
                            where cc != null && (cc.Client.RMSGenerateConfirmationLetter ?? false) && (!string.IsNullOrEmpty(cc.Client.RMSConfirmationCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((cc.RMSReceiveConfirmationLetter ?? false) && !string.IsNullOrEmpty(cc.Contact.EMail))
                            select new RMSConfirmationRecipientViewModel()
                            {
                                ClientContactID = cc.ClientContactID,
                                ClientCode = cc.Client.ClientCode,
                                ClientName = cc.Client.ClientName,
                                CoverLetter = string.IsNullOrEmpty(cc.Client.RMSConfirmationCoverLetter) ? defaultCoverLetter : cc.Client.RMSConfirmationCoverLetter,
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

        public async Task<List<RMSAgentResponsibilityRecipientViewModel>> GetAgentResponsibilityLetterRecipients(IQueryable<string> agents)
        {
            var rmsSettings = await _rmsSettings.GetSetting();
            var defaultCoverLetter = rmsSettings.AgentConfirmationCoverLetter;
            var viewModel = from agent in agents
                            join ac in _agentService.ChildService.QueryableList
                                on agent equals ac.Agent.AgentCode into grouping
                            from ac in grouping.DefaultIfEmpty()
                            where ac != null && (ac.Agent.RMSGenerateAgentResponsibilityLetter ?? false) && (!string.IsNullOrEmpty(ac.Agent.RMSAgentResponsibilityCoverLetter) || !string.IsNullOrEmpty(defaultCoverLetter)) &&
                                ((ac.RMSReceiveAgentResponsibilityLetter ?? false) && !string.IsNullOrEmpty(ac.Contact.EMail))
                            select new RMSAgentResponsibilityRecipientViewModel()
                            {
                                AgentContactID = ac.AgentContactID,
                                AgentCode = ac.Agent.AgentCode,
                                AgentName = ac.Agent.AgentName,
                                CoverLetter = string.IsNullOrEmpty(ac.Agent.RMSAgentResponsibilityCoverLetter) ? defaultCoverLetter : ac.Agent.RMSAgentResponsibilityCoverLetter,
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
