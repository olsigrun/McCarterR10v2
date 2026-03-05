using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Exceptions;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace R10.Core.Services
{
    public class DMSEntityReviewerService : IDMSEntityReviewerService
    {
        protected readonly ICPiDbContext _cpiDbContext;
        private readonly ISystemSettings<DMSSetting> _dmsSettings;
        public DMSEntityReviewerService(ICPiDbContext cpiDbContext, ISystemSettings<DMSSetting> dmsSettings)
        {
            _cpiDbContext = cpiDbContext;
            _dmsSettings = dmsSettings;
        }

        public IQueryable<DMSEntityReviewer> QueryableList => _cpiDbContext.GetRepository<DMSEntityReviewer>().QueryableList;

        public async Task<bool> Update(int entityId, CPiEntityType entityType, string userName, IEnumerable<DMSEntityReviewer> updated, IEnumerable<DMSEntityReviewer> added, IEnumerable<DMSEntityReviewer> deleted)
        {
            var lastUpdate = DateTime.Now;

            await ValidateParentEntity(entityId, entityType, userName);

            foreach (var item in updated)
            {
                Guard.Against.NullOrZero(item.ReviewerId, "Reviewer");

                item.EntityId = entityId;
                item.EntityType = entityType;
                item.UpdatedBy = userName;
                item.LastUpdate = lastUpdate;
            }

            foreach (var item in added)
            {
                Guard.Against.NullOrZero(item.ReviewerId, "Reviewer");

                item.EntityId = entityId;
                item.EntityType = entityType;
                item.CreatedBy = userName;
                item.DateCreated = lastUpdate;
                item.UpdatedBy = userName;
                item.LastUpdate = lastUpdate;
            }

            if (added.Any())
            {
                var startIndex = await GetNextOrderOfEntry(entityId, entityType);
                foreach (var item in added.AsEnumerable().Reverse())
                {
                    item.OrderOfEntry = startIndex++;
                }
            }

            var repository = _cpiDbContext.GetRepository<DMSEntityReviewer>();
            repository.Delete(deleted);
            repository.Update(updated);
            repository.Add(added);

            await _cpiDbContext.SaveChangesAsync();
            return true;
        }

        private async Task ValidateParentEntity(int entityId, CPiEntityType entityType, string userName)
        {
            switch (entityType)
            {
                case CPiEntityType.Client:
                    var client = await _cpiDbContext.GetRepository<Client>().GetByIdAsync(entityId);
                    Guard.Against.NoRecordPermission(client != null);
                    if (client != null)
                    {
                        _cpiDbContext.GetRepository<Client>().Attach(client);
                        client.UpdatedBy = userName;
                        client.LastUpdate = DateTime.Now;
                    }                    
                    break;

                case CPiEntityType.Owner:
                    var owner = await _cpiDbContext.GetRepository<Owner>().GetByIdAsync(entityId);
                    Guard.Against.NoRecordPermission(owner != null);
                    if (owner != null)
                    {
                        _cpiDbContext.GetRepository<Owner>().Attach(owner);
                        owner.UpdatedBy = userName;
                        owner.LastUpdate = DateTime.Now;
                    }                    
                    break;

                default:
                    Guard.Against.ValueNotAllowed(false, "EntityType");
                    break;
            }
        }

        private async Task<int> GetNextOrderOfEntry(int entityId, CPiEntityType entityType)
        {
            int lastOrderOfEntry = 0;
            try
            {
                lastOrderOfEntry = await QueryableList.Where(r => r.EntityId == entityId && r.EntityType == entityType).MaxAsync(r => r.OrderOfEntry);
            }
            catch { }

            return lastOrderOfEntry + 1;
        }

        public async Task Reorder(int id, string userName, int newIndex)
        {
            var reviewerSetting = await QueryableList.SingleOrDefaultAsync(r => r.DMSReviewerId == id);
            Guard.Against.NoRecordPermission(reviewerSetting != null);
            if (reviewerSetting == null) return;

            reviewerSetting.UpdatedBy = userName;
            reviewerSetting.LastUpdate = DateTime.Now;

            await ValidateParentEntity(reviewerSetting.EntityId ?? 0, reviewerSetting.EntityType, userName);

            int oldIndex = reviewerSetting.OrderOfEntry;

            List<DMSEntityReviewer> reviewers = new List<DMSEntityReviewer>();
            if (oldIndex > newIndex)
            {
                reviewers = await QueryableList.Where(r => r.EntityId == reviewerSetting.EntityId && r.EntityType == reviewerSetting.EntityType && r.OrderOfEntry >= newIndex && r.OrderOfEntry < oldIndex).ToListAsync();
                reviewers.ForEach(r => r.OrderOfEntry = r.OrderOfEntry + 1);
            }
            else
            {
                reviewers = await QueryableList.Where(r => r.EntityId == reviewerSetting.EntityId && r.EntityType == reviewerSetting.EntityType && r.OrderOfEntry <= newIndex && r.OrderOfEntry > oldIndex).ToListAsync();
                reviewers.ForEach(r => r.OrderOfEntry = r.OrderOfEntry - 1);
            }
            reviewerSetting.OrderOfEntry = newIndex;
            reviewers.Add(reviewerSetting);

            _cpiDbContext.GetRepository<DMSEntityReviewer>().Update(reviewers);
            await _cpiDbContext.SaveChangesAsync();
        }

        public async Task<bool> IsDefaultReviewer(CPiEntityType reviewerType, int reviewerId)
        {
            return await QueryableList.AnyAsync(d => d.EntityType == CPiEntityType.None && d.EntityId == null
                                                                        && d.ReviewerType == reviewerType && d.ReviewerId == reviewerId);
        }

        public async Task UpdateDefaultReviewer(CPiEntityType reviewerType, int reviewerId, string userName, bool isReviewer)
        {

            var reviewer = await QueryableList.SingleOrDefaultAsync(d => d.EntityType == CPiEntityType.None && d.EntityId == null
                                                                        && d.ReviewerType == reviewerType && d.ReviewerId == reviewerId);
            if (isReviewer)
            {
                if (reviewer == null)
                {
                    var newReviewer = new DMSEntityReviewer()
                    {
                        EntityType = CPiEntityType.None,
                        EntityId = null,
                        ReviewerType = reviewerType,
                        ReviewerId = reviewerId,
                        IsDefaultReviewer = false,
                        OrderOfEntry = 0,
                        Remarks = null,
                        CreatedBy = userName,
                        UpdatedBy = userName,
                        DateCreated = DateTime.Now,
                        LastUpdate = DateTime.Now
                    };
                    _cpiDbContext.GetRepository<DMSEntityReviewer>().Add(newReviewer);
                    await _cpiDbContext.SaveChangesAsync();
                }
            }
            else
            {
                if (reviewer != null)
                {
                    _cpiDbContext.GetRepository<DMSEntityReviewer>().Delete(reviewer);
                    await _cpiDbContext.SaveChangesAsync();
                }
            }
        }
    }
}
