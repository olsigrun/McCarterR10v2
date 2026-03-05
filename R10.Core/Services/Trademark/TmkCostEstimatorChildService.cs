using R10.Core.Interfaces;
using System.Threading.Tasks;
using System.Collections.Generic;
using System.Linq;
using R10.Core.Entities.Trademark;
using System;
using Microsoft.EntityFrameworkCore;
using R10.Core.DTOs;
using R10.Core.Entities;
using System.Transactions;
using R10.Core.Exceptions;
using System.Security.Claims;

namespace R10.Core.Services
{
    public class TmkCostEstimatorChildService<T> : ChildEntityService<TmkCostEstimator, T> where T : BaseEntity
    {
        protected readonly ITmkCostEstimatorService _costEstimatorService;

        public TmkCostEstimatorChildService(ICPiDbContext cpiDbContext, ClaimsPrincipal user, ITmkCostEstimatorService costEstimatorService) : base(cpiDbContext, user) 
        {
            _costEstimatorService = costEstimatorService; 
        }

        public override IQueryable<T> QueryableList
        {
            get
            {
                var queryableList = base.QueryableList;
                
                return queryableList;
            }
        }

        public override async Task<bool> Update(object key, string userName, IEnumerable<T> updated, IEnumerable<T> added, IEnumerable<T> deleted)
        {            
            return await base.Update(key, userName, updated, added, deleted);
        }

        protected async Task<TmkCostEstimator> ValidateEstimator(int keyId)
        {
            var estimator = await _costEstimatorService.GetByIdAsync(keyId);
            Guard.Against.NoRecordPermission(estimator != null);

            return estimator;
        }

        protected async Task ValidatePermission(List<string> roles, string respOffice)
        {
            Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Trademark, roles, respOffice));
        }
    }
}
