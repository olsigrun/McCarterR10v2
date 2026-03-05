using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSInstrxCPiLogViewModel
    {
        public int SendId { get; set; }

        [Display(Name ="Sent Date")]
        public DateTime SendDate { get; set; }

        [Display(Name = "Sent By")]
        public string CreatedBy { get; set; }
    }
}
