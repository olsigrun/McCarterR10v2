using R10.Core.Entities.Clearance;
using System;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.Clearance.ViewModels
{
    public class ClearanceDiscussionReplyViewModel: TmcDiscussionReply
    {
        [NotMapped]
        public bool CanDelete { get; set; }

        [NotMapped]
        public bool CanEdit { get; set; }
    }
}
