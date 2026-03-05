using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class PacInventorListViewModel
    {
        public int InventorID { get; set; }

        [Display(Name = "Last Name")]
        public string? LastName { get; set; }

        [Display(Name = "First Name")]
        public string? FirstName { get; set; }

        [Display(Name = "Middle")]
        public string? MiddleInitial { get; set; }

        public string? Inventor { get; set; }

        public string? Email { get; set; }
    }
}
