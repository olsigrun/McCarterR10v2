using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class TicklerExport
    {
        [Display(Name = "Image")]
        public string? ImageFile { get; set; }

        [Display(Name = "LabelCaseNumber")]
        public string? CaseNumber { get; set; }

        [Display(Name = "Country")]
        public string? Country { get; set; }

        [Display(Name = "Country")]
        public string? CountryName { get; set; }

        [Display(Name = "Sub Case")]
        public string? SubCase { get; set; }

        [Display(Name = "Case Type")]
        public string? CaseType { get; set; }

        [Display(Name = "Trademark Name")]
        public string? TrademarkName { get; set; }

        [Display(Name = "LabelClient")]
        public string? ClientCode { get; set; }

        [Display(Name = "LabelClientName")]
        public string? ClientName { get; set; }

        [Display(Name = "LabelClientRef")]
        public string? ClientRef { get; set; }

        [Display(Name = "LabelOwner")]
        public string? OwnerName { get; set; }

        [Display(Name = "Registration No.")]
        public string? RegNumber { get; set; }

        [Display(Name = "Registration Date")]
        public DateTime? RegDate { get; set; }

        [Display(Name = "Action Due")]
        public string? ActionDue { get; set; }

        [Display(Name = "Due Date")]
        public DateTime DueDate { get; set; }

        [Display(Name = "Instruction")]
        public string? ClientInstruction { get; set; }

        [Display(Name = "Instruction Date")]
        public DateTime? ClientInstructionDate { get; set; }

        [Display(Name = "Remarks")]
        public string? ClientInstrxRemarks { get; set; }

        public string? Products { get; set; }

        [Display(Name = "Licensor{{,}} Licensee{{,}} License No{{,}} Start Date{{,}} Expiration Date")]
        public string? Licensees { get; set; }

        [Display(Name = "Goods")]
        public string? Goods { get; set; }

    }
}
