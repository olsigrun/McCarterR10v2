using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Interfaces;
using R10.Web.Models;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Services
{
    public class AMSMainQuickEmailService : IAMSMainQuickEmailService
    {
        private readonly IAMSMainService _amsMainService;
        private readonly IClientService _clientService;
        private readonly IAttorneyService _attorneyService;
        private readonly IAgentService _agentService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly IStringLocalizer<QuickEmailResource> _localizer;

        public AMSMainQuickEmailService(
            IAMSMainService amsMainService, 
            IClientService clientService,
            IAttorneyService attorneyService, 
            IAgentService agentService, 
            ISystemSettings<AMSSetting> amsSettings,
            IStringLocalizer<QuickEmailResource> localizer)
        {
            _amsMainService = amsMainService;
            _clientService = clientService;
            _attorneyService = attorneyService;
            _agentService = agentService;
            _amsSettings = amsSettings;
            _localizer = localizer;
        }

        public async Task<List<QERecipientRoleDTO>> GetAgentContactRecipients(int parentId)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var agentId = _amsMainService.QueryableList.Where(m => m.AnnID == parentId)
                .Select(m => m.CountryApplication == null ? m.Agent.AgentID : m.CountryApplication.AgentID);

            return await _agentService.ChildService.QueryableList.Where(a => agentId.Any(id => id == a.AgentID) && !string.IsNullOrEmpty(a.Contact.EMail))
                .Select(c => new QERecipientRoleDTO()
                {
                    EntityCode = c.Contact.Contact,
                    EntityEmail = c.Contact.EMail,
                    EntityFullName = c.Contact.ContactName,
                    EntityTitle = _localizer[$"{amsSettings.LabelAgent} Contact"].Value,
                    TableLevel = 2,
                    ParentTable = "AM",
                    ParentID = parentId,
                    RoleType = "C",
                    RoleClass = 1
                })
                .ToListAsync();
        }

        public async Task<List<QERecipientRoleDTO>> GetAgentRecipients(int parentId)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var agentId = _amsMainService.QueryableList.Where(m => m.AnnID == parentId)
                .Select(m => m.CountryApplication == null ? m.Agent.AgentID : m.CountryApplication.AgentID);

            return await _agentService.QueryableList.Where(a => agentId.Any(id => id == a.AgentID) && !string.IsNullOrEmpty(a.EMail))
                .Select(a => new QERecipientRoleDTO()
                {
                    EntityCode = a.AgentCode,
                    EntityEmail = a.EMail,
                    EntityFullName = a.AgentName,
                    EntityTitle = _localizer[amsSettings.LabelAgent].Value,
                    TableLevel = 1,
                    ParentTable = "AM",
                    ParentID = parentId,
                    RoleType = "G",
                    RoleClass = 1
                })
                .ToListAsync();
        }

        public async Task<List<QERecipientRoleDTO>> GetAttorneyRecipients(int parentId)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var attorneyId = _amsMainService.QueryableList.Where(m => m.AnnID == parentId)
                .Select(m => m.CountryApplication == null ? m.Attorney.AttorneyID : m.CountryApplication.Invention.Attorney1ID);

            return await _attorneyService.QueryableList.Where(a => attorneyId.Any(id => id == a.AttorneyID) && !string.IsNullOrEmpty(a.EMail))
                .Select(a => new QERecipientRoleDTO()
                {
                    EntityCode = a.AttorneyCode,
                    EntityEmail = a.EMail,
                    EntityFullName = a.AttorneyName,
                    EntityTitle = _localizer["Attorney"].Value,
                    TableLevel = 1,
                    ParentTable = "AM",
                    ParentID = parentId,
                    RoleType = "A",
                    RoleClass = 1
                })
                .ToListAsync();
        }

        public async Task<List<QERecipientRoleDTO>> GetClientContactRecipients(int parentId)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var clientId = _amsMainService.QueryableList.Where(m => m.AnnID == parentId)
                .Select(m => m.CountryApplication == null ? m.Client.ClientID : m.CountryApplication.Invention.ClientID);

            return await _clientService.ChildService.QueryableList.Where(c => clientId.Any(id => id == c.ClientID) && !string.IsNullOrEmpty(c.Contact.EMail))
                .Select(c => new QERecipientRoleDTO()
                {
                    EntityCode = c.Contact.Contact,
                    EntityEmail = c.Contact.EMail,
                    EntityFullName = c.Contact.ContactName,
                    EntityTitle = _localizer[$"{amsSettings.LabelClient} Contact"].Value,
                    TableLevel = 2,
                    ParentTable = "AM",
                    ParentID = parentId,
                    RoleType = "C",
                    RoleClass = 1
                })
                .ToListAsync();
        }

        public async Task<List<QERecipientRoleDTO>> GetClientRecipients(int parentId)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var clientId = _amsMainService.QueryableList.Where(m => m.AnnID == parentId)
                .Select(m => m.CountryApplication == null ? m.Client.ClientID : m.CountryApplication.Invention.ClientID);

            return await _clientService.QueryableList.Where(c => clientId.Any(id => id == c.ClientID) && !string.IsNullOrEmpty(c.EMail))
                .Select(c => new QERecipientRoleDTO()
                {
                    EntityCode = c.ClientCode,
                    EntityEmail = c.EMail,
                    EntityFullName = c.ClientName,
                    EntityTitle = _localizer[amsSettings.LabelClient].Value,
                    TableLevel = 1,
                    ParentTable = "AM",
                    ParentID = parentId,
                    RoleType = "C",
                    RoleClass = 1
                })
                .ToListAsync();
        }
    }
}
