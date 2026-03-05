using R10.Core.Entities;
using R10.Core.Identity;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSReviewerViewModel : BaseEntity
    {
        public int DMSReviewerId { get; set; }
        public CPiEntityType EntityType { get; set; }
        public int EntityId { get; set; }

        [Display(Name = "Default?")]
        public bool IsDefaultReviewer { get; set; }

        public int OrderOfEntry { get; set; }

        [Display(Name = "Reviewer Type")]
        public DMSReviewerTypeViewModel ReviewerType { get; set; }

        [Display(Name = "Reviewer")]
        public DMSReviewerLookupViewModel Reviewer { get; set; }
    }
}
