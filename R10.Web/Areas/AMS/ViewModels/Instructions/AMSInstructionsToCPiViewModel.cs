using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSInstructionsToCPiViewModel
    {
        public int AnnID { get; set; }
        public int DueID { get; set; }
        [Display(Name = "CPI Code")]
        public string CPIClientCode { get; set; }

        public string CaseNumber { get; set; }
        [Display(Name = "Country")]
        public string Country { get; set; }
        [Display(Name = "Country")]
        public string CountryName { get; set; }
        [Display(Name = "Sub Case")]
        public string SubCase { get; set; }
        [Display(Name = "Case Type")]
        public string CPICaseType { get; set; }

        public string CPIClient { get; set; }
        public string ClientName { get; set; }
        public string ClientRef { get; set; }

        //IsSendRemindersToAttorney
        [Display(Name = "Attorney")]
        public string CPIAttorney { get; set; }
        [Display(Name = "Attorney Name")]
        public string AttorneyName { get; set; }

        [Display(Name = "No")]
        public string AnnuityNoDue { get; set; }
        [Display(Name = "Due Date")]
        public DateTime? AnnuityDueDate { get; set; }
        [Display(Name = "Amount")]
        public decimal TotalCost { get; set; }
        public string AnnuityCostFlag { get; set; }

        [Display(Name = "Instruction")]
        public string ClientInstructionType { get; set; }
        [Display(Name = "Instruction")]
        public string ClientInstruction { get; set; }
        [Display(Name = "Instruction Date")]
        public DateTime? ClientInstructionDate { get; set; }

        [Display(Name = "Remarks")]
        public string ClientInstrxRemarks { get; set; }
        [Display(Name = "Tax Sched")]
        public string CPITaxSchedule { get; set; }

        [Display(Name = "Payment Needed?")]
        public bool PayBeforeSending { get; set; }
        [Display(Name = "Payment Date")]
        public DateTime? ClientPaymentDate { get; set; }

        public bool IsInstructable { get; set; }
        public bool IsInGracePeriod { get; set; }
        public bool IsClientPaymentNeeded { get; set; }

        public byte[] tStamp { get; set; }
    }
}
