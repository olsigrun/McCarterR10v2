using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Patent;
using R10.Core.Identity;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Core.Interfaces.DMS
{
    public interface IDMSQuestionnaireService
    {
        Task AddQuestionGroup(DMSQuestionGroup questionGroup);
        Task UpdateQuestionGroup(DMSQuestionGroup questionGroup);
        Task DeleteQuestionGroup(DMSQuestionGroup questionGroup);
        Task UpdateChild<T>(int parentId, string userName, IEnumerable<DMSQuestionGuide> updated, IEnumerable<DMSQuestionGuide> added, IEnumerable<T> deleted) where T : BaseEntity;
        Task DeleteQuestionGuide(int parentId, string userName, IEnumerable<DMSQuestionGuide> deleted);

        Task<List<DMSQuestionGuide>> GetQuestionGuides(int GroupId);
        Task<DMSQuestionGuide> GetQuestionGuide(int QuestionId);

        Task QuestionGuideUpdate(DMSQuestionGuide questionGuide);
        Task ReorderQuestionGuide(int id, string userName, int newIndex);

        Task QuestionGuideChildUpdate<T>(int parentId, string userName, IEnumerable<DMSQuestionGuideChild> updated, IEnumerable<DMSQuestionGuideChild> added, IEnumerable<T> deleted) where T : BaseEntity;
        Task ReorderQuestionGuideChild(int id, string userName, int newIndex);

        IQueryable<DMSQuestionGroup> DMSQuestionGroups { get; }
        IQueryable<DMSQuestionGuide> DMSQuestionGuides { get; }
        IQueryable<DMSQuestionGuideChild> DMSQuestionGuideChildren { get; }

    }
}
