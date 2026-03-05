using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Claims;
using System.Text;
using System.Threading.Tasks;

namespace R10.Core.Services
{
    public class WebApiBaseService<T> : EntityService<T> where T : class
    {
        public WebApiBaseService(ICPiDbContext cpiDbContext, ClaimsPrincipal user) : base(cpiDbContext, user)
        {
        }

        public async Task<int> GetAgentID(string agentCode, DateTime runDate)
        {
            var agents = _cpiDbContext.GetReadOnlyRepositoryAsync<Agent>().QueryableList;
            var agentId = await agents.Where(a => a.AgentCode == agentCode).Select(a => a.AgentID).FirstOrDefaultAsync();

            if (agentId == 0)
            {
                var agent = new Agent()
                {
                    AgentCode = agentCode,
                    AgentName = agentCode,
                    CreatedBy = _user.GetUserName(),
                    UpdatedBy = _user.GetUserName(),
                    DateCreated = runDate,
                    LastUpdate = runDate
                };
                _cpiDbContext.GetRepository<Agent>().Add(agent);
                await _cpiDbContext.SaveChangesAsync();
                agentId = agent.AgentID;
            }

            return agentId;
        }

        public async Task<int> GetAttorneyID(string attorneyCode, DateTime runDate)
        {
            var attorneys = _cpiDbContext.GetReadOnlyRepositoryAsync<Attorney>().QueryableList;
            var attorneyId = await attorneys.Where(a => a.AttorneyCode == attorneyCode).Select(a => a.AttorneyID).FirstOrDefaultAsync();

            if (attorneyId == 0)
            {
                var attorney = new Attorney()
                {
                    AttorneyCode = attorneyCode,
                    AttorneyName = attorneyCode,
                    CreatedBy = _user.GetUserName(),
                    UpdatedBy = _user.GetUserName(),
                    DateCreated = runDate,
                    LastUpdate = runDate
                };
                _cpiDbContext.GetRepository<Attorney>().Add(attorney);
                await _cpiDbContext.SaveChangesAsync();
                attorneyId = attorney.AttorneyID;
            }

            return attorneyId;
        }

        public string FormatErrorMessage(int index, string message, params string?[] keys)
        {
            return $"[{index}] {String.Join("|", keys.Where(k => !string.IsNullOrEmpty(k)))} : {message}";
        }
    }
}
