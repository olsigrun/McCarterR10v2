using R10.Core.Entities;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMMatterRelatedMatterViewModel : BaseEntity
    {
        public int GMMId { get; set; }
        public int MatId { get; set; }
        public int? RelatedId { get; set; }

        [Required]
        [Display(Name = "Related Case")]
        public string? RelatedCaseNumber { get; set; }

        [Display(Name = "Title")]
        public string? MatterTitle { get; set; }

        [Display(Name = "Status")]
        public string? MatterStatus { get; set; }        

    }

}
