using R10.Core.Entities.DMS;
using System;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DisclosureDiscussionReplyViewModel: DMSDiscussionReply
    {
        [NotMapped]
        public bool CanDelete { get; set; }

        [NotMapped]
        public bool CanEdit { get; set; }
    }
}
