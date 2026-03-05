using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using R10.Core.Entities.Patent;

namespace R10.Web.Areas.Patent.ViewModels
{
    public class InventionInventorRemunerationInventorInfoViewModel : PatInventorInv
    {
        public string? Inventor { get; set; }
        [Display(Name = "Employee Position")]
        public string? Position { get; set; }
        //public decimal? Percentage { get; set; }
        public int? SumABC { get; set; }
        [Display(Name = "% of Ownership")]
        public int? InventorPosition { get; set; }
        [NotMapped]
        public bool IsDirty { get; set; }
    }
}
