using R10.Core.Entities.DMS;
using R10.Web.Areas.Shared.ViewModels;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using R10.Core.Entities;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DisclosureRelatedDisclosureViewModel : BaseEntity
    {
        public int RelatedId { get; set; }
        public int DMSId { get; set; }
        public int RelatedDMSId { get; set; }

        [Required]
        public string? RelatedDisclosureNumber { get; set; }

        [Display(Name = "Title")]
        public string? DisclosureTitle { get; set; }

        [Display(Name = "Disclosure Status")]
        public string? DisclosureStatus { get; set; }

        [Display(Name = "Disclosure Date")]
        public DateTime? DisclosureDate { get; set; }
    }
}
