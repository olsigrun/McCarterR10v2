using R10.Core.Entities;
using System;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class ClearanceInventorViewModel : BaseEntity
    {
        [Key]
        public int PacInventorID { get; set; }

        public int PacId { get; set; }

        public int InventorID { get; set; }

        public int OldInventorID { get; set; }              // Old Inventor ID - for update checking; if Inventor changed, clear initial and date

        [StringLength(15)]
        public string? Initial { get; set; }

        [Display(Name = "Initial Date")]
        public DateTime? InitialDate { get; set; }

        public int OrderOfEntry { get; set; }

        public string? Remarks { get; set; }

        [UIHint("PatInventor")]
        public PacInventorListViewModel InventorDetail { get; set; }

        [NotMapped]
        public bool CanModifyName { get; set; }

        [NotMapped]
        public bool CanModifyInitials { get; set; }

        [NotMapped]
        public bool CanLookup { get; set; }

        
    }
}
