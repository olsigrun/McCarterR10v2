using R10.Core.Interfaces;
using System.Threading.Tasks;
using System.Collections.Generic;
using System.Linq;
using R10.Core.Entities.Patent;
using System;
using Microsoft.EntityFrameworkCore;
using R10.Core.DTOs;
using R10.Core.Entities;
using System.Transactions;
using R10.Core.Exceptions;
using System.Security.Claims;

namespace R10.Core.Services
{
    public class PatCostEstimatorChildService<T> : ChildEntityService<PatCostEstimator, T> where T : BaseEntity
    {
        protected readonly IPatCostEstimatorService _costEstimatorService;

        public PatCostEstimatorChildService(ICPiDbContext cpiDbContext, ClaimsPrincipal user, IPatCostEstimatorService costEstimatorService) : base(cpiDbContext, user) 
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
            //TODO:
            //  Validation is no longer necessary since controller action already has authorization policy ??
            //  Child entity may have separate permission from parent (i.e. Product)
            //if (updated.Any() || added.Any())
            //    await _matterService.ValidatePermission((int)key, CPiPermissions.FullModify);

            //if (deleted.Any())
            //    await _matterService.ValidatePermission((int)key, CPiPermissions.CanDelete);

            return await base.Update(key, userName, updated, added, deleted);
        }

        protected async Task<PatCostEstimator> ValidateEstimator(int keyId)
        {
            var estimator = await _costEstimatorService.GetByIdAsync(keyId);
            Guard.Against.NoRecordPermission(estimator != null);

            return estimator;
        }

        protected async Task ValidatePermission(List<string> roles, string respOffice)
        {
            Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Patent, roles, respOffice));
        }
    }
}
