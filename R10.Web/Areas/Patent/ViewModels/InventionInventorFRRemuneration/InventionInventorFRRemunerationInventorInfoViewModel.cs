using System.ComponentModel.DataAnnotations;
using R10.Core.Entities.Patent;

namespace R10.Web.Areas.Patent.ViewModels
{
    public class InventionInventorFRRemunerationInventorInfoViewModel : PatInventorInv
    {
        public string? Inventor { get; set; }
        [Display(Name = "Employee Position")]
        public string? Position { get; set; }
        //public decimal? Percentage { get; set; }
        public int? SumABC { get; set; }
        [Display(Name = "% of Ownership")]
        public int? InventorPosition { get; set; }
    }
}
