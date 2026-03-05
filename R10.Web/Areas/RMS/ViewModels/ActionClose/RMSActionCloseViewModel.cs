using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class RMSActionCloseViewModel
    {
        public int TmkId { get; set; }
        public int ActId { get; set; }
        public int DueId { get; set; } //DDId
        public int RMSDueId { get; set; }
        public string RespOffice { get; set; }

        public string CaseNumber { get; set; }
        [Display(Name = "Country")]
        public string Country { get; set; }
        [Display(Name = "Country")]
        public string CountryName { get; set; }
        [Display(Name = "Sub Case")]
        public string SubCase { get; set; }
        [Display(Name = "Case Type")]
        public string CaseType { get; set; }
        [Display(Name = "Trademark Name")]
        public string TrademarkName { get; set; }

        public string ClientCode { get; set; }
        public string ClientName { get; set; }
        public string ClientRef { get; set; }

        [Display(Name = "Action Due")]
        public string ActionDue { get; set; }
        [Display(Name = "Due Date")]
        public DateTime DueDate { get; set; }

        [Display(Name = "Instruction")]
        public string ClientInstructionType { get; set; }
        [Display(Name = "Instruction")]
        public string ClientInstruction { get; set; }
        [Display(Name = "Instruction Date")]
        public DateTime? ClientInstructionDate { get; set; }

        public bool IsRenewal { get; set; }
        public bool HasManualNextRenewalDate { get; set; }
        public DateTime? NextRenewalDate { get; set; }

        [Display(Name = "Exclude?")]
        public bool Exclude { get; set; }
        public bool CanInstructionClose { get; set; }

        public byte[] tStamp { get; set; }
    }

    public enum ActionCloseOption
    {
        Exclude
    }
}
