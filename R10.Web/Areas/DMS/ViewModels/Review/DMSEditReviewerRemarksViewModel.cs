using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.DMS.ViewModels
{
    public class DMSEditReviewerRemarksViewModel
    {
        public int DMSReviewerId { get; set; }

        [Display(Name = "Rating")]
        public double RatingValue { get; set; }

        public string Remarks { get; set; }

        [Column(TypeName = "timestamp")]
        [MaxLength(8)]
        [ConcurrencyCheck]
        public byte[] tStamp { get; set; }
    }
}
