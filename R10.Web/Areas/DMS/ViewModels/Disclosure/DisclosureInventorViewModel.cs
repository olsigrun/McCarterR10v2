using R10.Core.Entities;
using System;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DisclosureInventorViewModel : BaseEntity
    {
        [Key]
        public int DMSInventorID { get; set; }

        public int DMSId { get; set; }

        public int InventorID { get; set; }

        public int OldInventorID { get; set; }              // Old Inventor ID - for update checking; if Inventor changed, clear initial and date

        [Display(Name = "Default Inventor")]
        public bool IsDefaultInventor { get; set; }

        [Display(Name = "Non-Employee")]
        public bool IsNonEmployee { get; set; }

        [Display(Name = "% of Invention")]
        [Range(0, 100, ErrorMessage = "Enter number between 0 to 100")]
        public double? Percentage { get; set; }

        [StringLength(15)]
        public string? Initial { get; set; }

        [Display(Name = "Initial Date")]
        public DateTime? InitialDate { get; set; }

        public int OrderOfEntry { get; set; }

        public string? Remarks { get; set; }

        [Display(Name = "Reviewed?")]
        public bool IsReviewed { get; set; }

        [UIHint("PatInventor")]
        public DMSInventorListViewModel? InventorDetail { get; set; }

        [NotMapped]
        public bool CanModifyName { get; set; }

        [NotMapped]
        public bool CanModifyInitials { get; set; }  

        [NotMapped]
        public bool CanModifyReview { get; set; }     

        [NotMapped]
        public bool CanSendSignature { get; set; } = false;

        [NotMapped]
        public string? DocuSignStatus { get; set; }

        [NotMapped]
        public string? DocuSignStatusDesc { get; set; }
    }
}
