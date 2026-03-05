using R10.Core.Entities.DMS;
using R10.Core.Identity;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace R10.Core.Interfaces.DMS
{
    public interface IDMSEntityReviewerService
    {
        IQueryable<DMSEntityReviewer> QueryableList { get; }

        Task<bool> Update(int entityId, CPiEntityType entityType, string userName,
            IEnumerable<DMSEntityReviewer> updated,
            IEnumerable<DMSEntityReviewer> added,
            IEnumerable<DMSEntityReviewer> deleted);

        Task Reorder(int id, string userName, int newIndex);

        Task<bool> IsDefaultReviewer(CPiEntityType reviewerType, int reviewerId);

        Task UpdateDefaultReviewer(CPiEntityType reviewerType, int reviewerId, string userName, bool isReviewer);
    }
}
