using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSValuationMatrixCopyViewModel
    {
        public int CopyValId { get; set; }

        [Required, StringLength(255)]
        public string CopyCategory { get; set; }

        [Display(Name = "Rating System")]
        [StringLength(50)]
        public string? CopyRatingSystem { get; set; }


        [Display(Name = "Rating")]
        public bool CopyRating { get; set; } = true;

    }
}
