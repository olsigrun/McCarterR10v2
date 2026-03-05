using System;
using R10.Core.Interfaces;
using System.Threading.Tasks;
using System.Collections.Generic;
using R10.Core.Entities;
using System.Linq;
using R10.Core.Interfaces.DMS;
using R10.Core.Entities.DMS;
using R10.Core.Identity;
using System.Linq.Expressions;
using System.Security.Claims;
using Microsoft.AspNetCore.Identity;
using R10.Core.Entities.Patent;
using Microsoft.EntityFrameworkCore;
using R10.Core.Helpers;
using R10.Core.Exceptions;
using R10.Core.DTOs;
using System.Transactions;
using System.ComponentModel;

namespace R10.Core.Services
{
    public class DMSQuestionnaireService : IDMSQuestionnaireService
    {
        private readonly IApplicationDbContext _repository;

        public DMSQuestionnaireService(IApplicationDbContext repository)

        {
            _repository = repository;
        }

        public async Task AddQuestionGroup(DMSQuestionGroup questionGroup)
        {
            _repository.DMSQuestionGroups.Add(questionGroup);
            await _repository.SaveChangesAsync();
        }

        public async Task UpdateQuestionGroup(DMSQuestionGroup questionGroup)
        {
            _repository.DMSQuestionGroups.Update(questionGroup);
            await _repository.SaveChangesAsync();
        }

        public async Task DeleteQuestionGroup(DMSQuestionGroup questionGroup)
        {
            _repository.DMSQuestionGroups.Remove(questionGroup);
            await _repository.SaveChangesAsync();
        }

        public async Task UpdateChild<T>(int parentId, string userName, IEnumerable<DMSQuestionGuide> updated, IEnumerable<DMSQuestionGuide> added, IEnumerable<T> deleted) where T : BaseEntity
        {
            var addToDMSList = new List<DMSQuestionGuide>();

            if (updated.Any())
            {
                _repository.Set<DMSQuestionGuide>().UpdateRange(updated);

                addToDMSList.AddRange(updated.Where(u => u.AddCurrent).ToList());
            }               

            if (added.Any())
            {                
                var startIndex = await GetQuestionNextOrderOfEntry(parentId);
                foreach (var item in added.AsEnumerable().Reverse())
                {
                    item.OrderOfEntry = startIndex++;
                }
                _repository.Set<DMSQuestionGuide>().AddRange(added);

                addToDMSList.AddRange(added.Where(a => a.AddCurrent).ToList());
            }                

            if (deleted.Any())
                _repository.Set<T>().RemoveRange(deleted);

            await UpdateParentStampsAsync(parentId, userName);
            await _repository.SaveChangesAsync();

            if (addToDMSList.Count > 0)
            {
                //Add new questions to existing DMS records
                foreach(var questionGuide in addToDMSList)
                {
                    await GenerateNewQuestions(questionGuide);
                }
            }
        }

        #region Question Guide
        public async Task DeleteQuestionGuide(int parentId, string userName, IEnumerable<DMSQuestionGuide> deleted)
        {
            if (deleted.Any())
            {
                await UpdateChild(parentId, userName, new List<DMSQuestionGuide>(), new List<DMSQuestionGuide>(), deleted);
            }
        }

        public async Task<List<DMSQuestionGuide>> GetQuestionGuides(int GroupId)
        {
            return await _repository.DMSQuestionGuides.Where(c => c.GroupId == GroupId).AsNoTracking().ToListAsync();
        }

        public async Task<DMSQuestionGuide> GetQuestionGuide(int QuestionId)
        {
            var questionGuide = await _repository.DMSQuestionGuides.Where(c => c.QuestionId == QuestionId)
                                              .AsNoTracking().Include(c => c.DMSQuestionGroup).FirstOrDefaultAsync();
            return questionGuide;
        }

        public async Task QuestionGuideUpdate(DMSQuestionGuide questionGuide)
        {
            using (var scope = new TransactionScope(TransactionScopeOption.Required, new TransactionOptions { IsolationLevel = System.Transactions.IsolationLevel.ReadCommitted }, TransactionScopeAsyncFlowOption.Enabled))
            {

                if (questionGuide.QuestionId > 0)
                {
                    _repository.DMSQuestionGuides.Update(questionGuide);
                }
                else
                {
                    _repository.DMSQuestionGuides.Add(questionGuide);
                }

                await UpdateParentStampsAsync(questionGuide.GroupId, questionGuide.UpdatedBy);

                await _repository.SaveChangesAsync(); //we need to get the QuestionId

                scope.Complete();
            }
        }

        public async Task ReorderQuestionGuide(int id, string userName, int newIndex)
        {
            var questionGuide = await DMSQuestionGuides.SingleOrDefaultAsync(a => a.QuestionId == id);
            Guard.Against.NoRecordPermission(questionGuide != null);
            questionGuide.UpdatedBy = userName;
            questionGuide.LastUpdate = DateTime.Now;

            int groupId = questionGuide.GroupId;
            int oldIndex = questionGuide.OrderOfEntry;

            var questionGroup = await DMSQuestionGroups.Where(w => w.GroupId == groupId).FirstOrDefaultAsync();
            Guard.Against.NoRecordPermission(questionGroup != null);
            questionGroup.UpdatedBy = questionGuide.UpdatedBy;
            questionGroup.LastUpdate = questionGuide.LastUpdate;

            List<DMSQuestionGuide> questionGuides = new List<DMSQuestionGuide>();
            if (oldIndex > newIndex)
            {
                questionGuides = await DMSQuestionGuides.Where(w => w.GroupId == groupId && w.OrderOfEntry >= newIndex && w.OrderOfEntry < oldIndex).ToListAsync();
                questionGuides.ForEach(m => m.OrderOfEntry = m.OrderOfEntry + 1);
            }
            else
            {
                questionGuides = await DMSQuestionGuides.Where(w => w.GroupId == groupId && w.OrderOfEntry <= newIndex && w.OrderOfEntry > oldIndex).ToListAsync();
                questionGuides.ForEach(m => m.OrderOfEntry = m.OrderOfEntry - 1);
            }
            questionGuide.OrderOfEntry = newIndex;
            questionGuides.Add(questionGuide);

            _repository.Set<DMSQuestionGuide>().UpdateRange(questionGuides);
            _repository.DMSQuestionGroups.Update(questionGroup);
            await _repository.SaveChangesAsync();
        }

        private async Task<int> GetQuestionNextOrderOfEntry(int groupId)
        {
            int lastOrderOfEntry = 0;
            try
            {
                lastOrderOfEntry = await DMSQuestionGuides.Where(ma => ma.GroupId == groupId).MaxAsync(ma => ma.OrderOfEntry);
            }
            catch { }

            return lastOrderOfEntry + 1;
        }

        protected async Task UpdateParentStampsAsync(int groupId, string userName)
        {
            var questionGroup = await _repository.DMSQuestionGroups.Where(w => w.GroupId == groupId).FirstOrDefaultAsync();
            //var questionGroup = new DMSQuestionGroup() { GroupId = groupId, UpdatedBy = userName, LastUpdate = DateTime.Now, tStamp = tStamp };
            questionGroup.UpdatedBy = userName;
            questionGroup.LastUpdate = DateTime.Now;

            var entity = _repository.DMSQuestionGroups.Attach(questionGroup);
            entity.Property(c => c.UpdatedBy).IsModified = true;
            entity.Property(c => c.LastUpdate).IsModified = true;
        }

        #endregion

        #region Question Guide Child
        public async Task QuestionGuideChildUpdate<T>(int parentId, string userName, IEnumerable<DMSQuestionGuideChild> updated, IEnumerable<DMSQuestionGuideChild> added, IEnumerable<T> deleted) where T : BaseEntity
        {
            if (updated.Any())
            {
                _repository.Set<DMSQuestionGuideChild>().UpdateRange(updated);
            }

            if (added.Any())
            {
                var startIndex = await GetQuestionGuideChildNextOrderOfEntry(parentId);
                foreach (var item in added.AsEnumerable().Reverse())
                {
                    item.OrderOfEntry = startIndex++;
                }
                _repository.Set<DMSQuestionGuideChild>().AddRange(added);
            }

            if (deleted.Any())
                _repository.Set<T>().RemoveRange(deleted);

            await UpdateChildParentStampsAsync(parentId, userName);
            await _repository.SaveChangesAsync();
        }

        public async Task ReorderQuestionGuideChild(int id, string userName, int newIndex)
        {
            var questionGuideChild = await DMSQuestionGuideChildren.SingleOrDefaultAsync(a => a.ChildId == id);
            Guard.Against.NoRecordPermission(questionGuideChild != null);
            questionGuideChild.UpdatedBy = userName;
            questionGuideChild.LastUpdate = DateTime.Now;

            int questionId = questionGuideChild.QuestionId;
            int oldIndex = questionGuideChild.OrderOfEntry;

            var questionGuide = await DMSQuestionGuides.Where(w => w.QuestionId == questionId).FirstOrDefaultAsync();
            Guard.Against.NoRecordPermission(questionGuide != null);
            questionGuide.UpdatedBy = questionGuideChild.UpdatedBy;
            questionGuide.LastUpdate = questionGuideChild.LastUpdate;

            List<DMSQuestionGuideChild> questionGuideChildren = new List<DMSQuestionGuideChild>();
            if (oldIndex > newIndex)
            {
                questionGuideChildren = await DMSQuestionGuideChildren.Where(w => w.QuestionId == questionId && w.OrderOfEntry >= newIndex && w.OrderOfEntry < oldIndex).ToListAsync();
                questionGuideChildren.ForEach(m => m.OrderOfEntry = m.OrderOfEntry + 1);
            }
            else
            {
                questionGuideChildren = await DMSQuestionGuideChildren.Where(w => w.QuestionId == questionId && w.OrderOfEntry <= newIndex && w.OrderOfEntry > oldIndex).ToListAsync();
                questionGuideChildren.ForEach(m => m.OrderOfEntry = m.OrderOfEntry - 1);
            }
            questionGuideChild.OrderOfEntry = newIndex;
            questionGuideChildren.Add(questionGuideChild);

            _repository.Set<DMSQuestionGuideChild>().UpdateRange(questionGuideChildren);
            _repository.DMSQuestionGuides.Update(questionGuide);
            await _repository.SaveChangesAsync();
        }

        private async Task<int> GetQuestionGuideChildNextOrderOfEntry(int questionId)
        {
            int lastOrderOfEntry = 0;
            try
            {
                lastOrderOfEntry = await DMSQuestionGuideChildren.Where(ma => ma.QuestionId == questionId).MaxAsync(ma => ma.OrderOfEntry);
            }
            catch { }

            return lastOrderOfEntry + 1;
        }

        protected async Task UpdateChildParentStampsAsync(int questionId, string userName)
        {
            var questionGuide = await _repository.DMSQuestionGuides.Where(w => w.QuestionId == questionId).FirstOrDefaultAsync();            
            questionGuide.UpdatedBy = userName;
            questionGuide.LastUpdate = DateTime.Now;

            var entity = _repository.DMSQuestionGuides.Attach(questionGuide);
            entity.Property(c => c.UpdatedBy).IsModified = true;
            entity.Property(c => c.LastUpdate).IsModified = true;
        }

        #endregion

        public IQueryable<DMSQuestionGroup> DMSQuestionGroups => _repository.DMSQuestionGroups.AsNoTracking();
        public IQueryable<DMSQuestionGuide> DMSQuestionGuides => _repository.DMSQuestionGuides;
        public IQueryable<DMSQuestionGuideChild> DMSQuestionGuideChildren => _repository.DMSQuestionGuideChildren;

        protected async Task GenerateNewQuestions(DMSQuestionGuide questionGuide)
        {
            //To list of dmsId to add new question - disclosure status with CanSubmit=true and dms record doesn't have this question yet
            var dmsIds = await _repository.Disclosures
                                            .Where(d => d.DMSDisclosureStatus.CanSubmit && !d.DMSQuestions.Any(q => q.QuestionId == questionGuide.QuestionId))
                                            .Select(d => d.DMSId).ToListAsync();
            if (dmsIds.Count > 0)
            {
                foreach (var dmsId in dmsIds)
                {
                    var newDMSQuestion = new DMSQuestion()
                    {
                        DMSId = dmsId,
                        QuestionId = questionGuide.QuestionId,
                        CreatedBy = questionGuide.CreatedBy,
                        UpdatedBy = questionGuide.UpdatedBy,
                        DateCreated = questionGuide.DateCreated,
                        LastUpdate = questionGuide.LastUpdate
                    };
                    _repository.Set<DMSQuestion>().Add(newDMSQuestion);
                }
                await _repository.SaveChangesAsync();
            }
        }
    }
}

