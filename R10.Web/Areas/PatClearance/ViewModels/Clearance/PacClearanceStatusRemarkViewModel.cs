using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class PacClearanceStatusRemarkViewModel
    {
        public int PacId { get; set; }
        public int LogId { get; set; }

        [Required]
        public string Remarks { get; set; }
    }
}