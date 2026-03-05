using R10.Core.DTOs;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IAMSMainQuickEmailService
    {
        Task<List<QERecipientRoleDTO>> GetClientRecipients(int parentId);
        Task<List<QERecipientRoleDTO>> GetClientContactRecipients(int parentId);
        Task<List<QERecipientRoleDTO>> GetAttorneyRecipients(int parentId);
        Task<List<QERecipientRoleDTO>> GetAgentRecipients(int parentId);
        Task<List<QERecipientRoleDTO>> GetAgentContactRecipients(int parentId);
    }
}
