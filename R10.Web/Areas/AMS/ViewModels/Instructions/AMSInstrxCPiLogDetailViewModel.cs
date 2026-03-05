using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSInstrxCPiLogDetailViewModel
    {
        public int AnnId { get; set; }

        public int SendDetailId { get; set; }
        public int SendId { get; set; }
        public int DueId { get; set; }

        [Display(Name = "Sent Instruction")]
        public string SentInstruction { get; set; }

        public string CaseNumber { get; set; }

        [Display(Name = "Country")]
        public string Country { get; set; }

        [Display(Name = "Sub Case")]
        public string SubCase { get; set; }

        [Display(Name = "Due Date")]
        public DateTime? AnnuityDueDate { get; set; }

        [Display(Name = "Confirmation Sent")]
        public DateTime? ClientReceiptLetterSentDate { get; set; }

        [Display(Name = "Agent Responsibility Sent")]
        public DateTime? ClientInstructionSentToAgent { get; set; }

        [Display(Name = "Amount")]
        public decimal TotalCost { get; set; }
        public string AnnuityCostFlag { get; set; }
    }
}
