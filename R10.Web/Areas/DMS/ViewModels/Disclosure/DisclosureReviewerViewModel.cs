using R9.Core.Entities.DMS;
using R9.Web.Areas.DMS.Controllers;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.DMS.ViewModels
{
    public class DisclosureReviewerViewModel 
    {
        public int DMSReviewerID { get; set; }
        public int DMSId { get; set; }

        public int ContactID { get; set; }

        [Display(Name = "Default Reviewer")]
        public bool? IsDefaultReviewer { get; set; }

        public int RatingId { get; set; }

        public DateTime? RatingDate { get; set; }

        public int OrderOfEntry { get; set; }

        public string Remarks { get; set; }

        public string ReviewerName { get; set; }

        [Display(Name = "Rating")]
        public double RatingValue { get; set; }

        public string Rating { get; set; }

    }
}
