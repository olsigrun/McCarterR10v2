using R10.Core.Entities.DMS;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DisclosureDiscussionViewModel: DMSDiscussion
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
