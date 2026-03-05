using R10.Core.Entities.PatClearance;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class ClearanceDiscussionViewModel : PacDiscussion
    {
        [NotMapped]
        public int noOfReplies { get; set; }

        [NotMapped]
        public bool CanDelete { get; set; }

        [NotMapped]
        public bool CanEdit { get; set; }

        [NotMapped]
        public bool CanEditRecord { get; set; }
    }
}
