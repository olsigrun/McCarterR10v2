using R10.Core.Identity;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSReviewViewModel
    {
        public int DMSId { get; set; }
        public int DMSReviewId { get; set; }
        public CPiEntityType ReviewerType { get; set; }
        public int? ReviewerId { get; set; }
        public string ReviewerName { get; set; }
        public bool? IsDefaultReviewer { get; set; }
        [Display(Name = "Rating")]
        public int RatingId { get; set; }
        [Display(Name = "Rating")]
        public double RatingValue { get; set; }
        [Display(Name = "Rating Remarks")]
        public string Remarks { get; set; }
        public byte[] tStamp { get; set; }
        public string UserId { get; set; }
    }
}
