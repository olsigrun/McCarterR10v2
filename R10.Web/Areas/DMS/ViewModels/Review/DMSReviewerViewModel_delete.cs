using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.DMS.ViewModels
{
    public class DMSReviewerViewModel_delete
    {
        //FROM DMSDisclosureReviewerDTO

        public int DMSReviewerID { get; set; }
        public int DMSId { get; set; }

        [Display(Name = "Default Reviewer")]
        public bool? IsDefaultReviewer { get; set; }

        public string ReviewerType { get; set; }
        public int ReviewerID { get; set; }
        public string ReviewerName { get; set; }

        [Display(Name = "Rating")]
        public double RatingValue { get; set; }

        public string Remarks { get; set; }

        //public string Rating { get; set; }
        //public int RatingId { get; set; }
        //public DateTime? RatingDate { get; set; }
        //public int OrderOfEntry { get; set; }
    }
}
