using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class QEAmsDueListViewModel
    {
        [Display(Name = "No")]
        public string AnnuityNoDue { get; set; }

        [Display(Name = "Due Date")]
        public DateTime? AnnuityDueDate { get; set; }

        [Display(Name = "Amount")]
        public decimal AnnuityCost { get; set; }

        [Display(Name = "Instruction")]
        public string ClientInstruction { get; set; }

        [Display(Name = "Instruction Date")]
        public DateTime? ClientInstructionDate { get; set; }
    }
}
