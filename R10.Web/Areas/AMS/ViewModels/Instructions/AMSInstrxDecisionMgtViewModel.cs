using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSInstrxDecisionMgtViewModel
    {
        public int DueID { get; set; }

        public int ContactID { get; set; }

        [Display(Name = "Name")]
        public string? ContactName { get; set; }

        [Display(Name = "Instruction")]
        public AMSInstructionTypeViewModel? InstructionType { get; set; }
        public string? ClientInstruction { get; set; } //for sorting InstructionType

        [Display(Name = "Instruction Date")]
        public DateTime? ClientInstructionDate { get; set; }

        [StringLength(1000)]
        [Display(Name = "Remarks")]
        public string? ClientInstrxRemarks { get; set; }

        [Display(Name = "Updated By")]
        public string? UpdatedBy { get; set; }

        public byte[]? tStamp { get; set; }
    }
}
