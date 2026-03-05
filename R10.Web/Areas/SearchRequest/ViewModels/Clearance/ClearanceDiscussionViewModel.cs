using R10.Core.Entities.Clearance;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.Clearance.ViewModels
{
    public class ClearanceDiscussionViewModel : TmcDiscussion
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
