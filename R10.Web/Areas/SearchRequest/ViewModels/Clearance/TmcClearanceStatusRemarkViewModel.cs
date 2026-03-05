using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.Clearance.ViewModels
{
    public class TmcClearanceStatusRemarkViewModel
    {
        public int TmcId { get; set; }
        public int LogId { get; set; }

        [Required]
        public string Remarks { get; set; }
    }
}