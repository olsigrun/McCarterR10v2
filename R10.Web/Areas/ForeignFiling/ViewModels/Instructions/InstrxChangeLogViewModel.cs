using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class InstrxChangeLogViewModel
    {
        public int LogID { get; set; }
        public int DueID { get; set; }

        [StringLength(20)]
        [Display(Name = "Instruction")]
        public string ClientInstruction { get; set; }
        [StringLength(5)]
        [Display(Name = "Instruction")]
        public string ClientInstructionType { get; set; }
        [Display(Name = "Instruction Date")]
        public DateTime ClientInstructionDate { get; set; }
        [StringLength(1)]
        public string ClientInstructionSource { get; set; }

        [StringLength(140)]
        [Display(Name = "Reason For Change")]
        public string ReasonForChange { get; set; }
        [Display(Name = "Date Changed")]
        public DateTime DateChanged { get; set; }

        [StringLength(20)]
        [Display(Name = "Changed By")]
        public string CreatedBy { get; set; }

        [Display(Name = "Source")]
        public string ClientInstructionSourceDescription { get; set; }

        //TODO: SENT TO AGENT DATE ???
        [Display(Name = "Sent To CPI")]
        public DateTime? SentToCPiDate { get; set; }
    }
}
