using R10.Core.Entities.PatClearance;
using System;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class ClearanceDiscussionReplyViewModel: PacDiscussionReply
    {
        [NotMapped]
        public bool CanDelete { get; set; }

        [NotMapped]
        public bool CanEdit { get; set; }
    }
}
