using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Text;

namespace R10.Core.Entities.DMS
{
    public class DMSRecommendation : BaseEntity
    {
        public int RecommendationId { get; set; }

        [Key]
        [Required, StringLength(50)]
        public string? Recommendation { get; set; }

        public string? Description { get; set; }

        [Display(Name = "Generate Invention?")]
        public bool IsGenInvention { get; set; }

        [Display(Name = "Reset Status?")]
        public bool IsResetStatus { get; set; }

        [Display(Name = "Send Email")]
        public bool IsSendEmail { get; set; }

        [Display(Name = "Disclosure Status")]
        public string? DisclosureStatus { get; set; }
    }
}
