using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Text;

namespace R10.Core.Entities.DMS
{
    public class DMSDisclosureStatusHistory
    {
        [Key]
        public int LogID { get; set; }

        [Required]
        public int DMSId { get; set; }

        [StringLength(20)]
        [Required(ErrorMessage = "Disclosure Status is required.")]
        [Display(Name = "Disclosure Status")]
        public string? DisclosureStatus { get; set; }
        
        public DateTime? DisclosureDate { get; set; }

        public DateTime? DisclosureStatusDate { get; set; }

        public string? Recommendation { get; set; }

        public string? Remarks { get; set; }

        [StringLength(20)]
        [Display(Name = "Created By")]
        public string? CreatedBy { get; set; }
        
        [Display(Name = "Date Changed")]
        public DateTime? DateChanged { get; set; }

        public Disclosure? Disclosure { get; set; }
    }
}
