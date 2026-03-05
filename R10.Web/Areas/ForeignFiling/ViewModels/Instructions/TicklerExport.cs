using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class TicklerExport
    {
        [Display(Name = "LabelCaseNumber")]
        public string CaseNumber { get; set; }

        [Display(Name = "Country")]
        public string Country { get; set; }

        [Display(Name = "Country")]
        public string CountryName { get; set; }

        [Display(Name = "Sub Case")]
        public string SubCase { get; set; }

        [Display(Name = "Case Type")]
        public string CaseType { get; set; }

        [Display(Name = "Application Status")]
        public string ApplicationStatus { get; set; }

        [Display(Name = "Title")]
        public string Title { get; set; }

        [Display(Name = "LabelClient")]
        public string ClientCode { get; set; }

        [Display(Name = "LabelClientRef")]
        public string ClientRef { get; set; }

        [Display(Name = "Inventors")]
        public string Inventors { get; set; }

        [Display(Name = "Application No.")]
        public string AppNumber { get; set; }

        [Display(Name = "Filing Date")]
        public DateTime? FilDate { get; set; }

        [Display(Name = "Patent No.")]
        public string PatNumber { get; set; }

        [Display(Name = "Issue Date")]
        public DateTime? IssDate { get; set; }

        [Display(Name = "Expiration Date")]
        public DateTime? ExpDate { get; set; }

        [Display(Name = "Action Due")]
        public string ActionDue { get; set; }

        [Display(Name = "Due Date")]
        public DateTime DueDate { get; set; }

        [Display(Name = "Instruction")]
        public string ClientInstruction { get; set; }

        [Display(Name = "Instruction Date")]
        public DateTime? ClientInstructionDate { get; set; }

        [Display(Name = "Remarks")]
        public string ClientInstrxRemarks { get; set; }

        [Display(Name = "Countries")]
        public string DesCountries { get; set; }

        public string Products { get; set; }

        [Display(Name = "Licensor{{,}} Licensee{{,}} License No{{,}} Start Date{{,}} Expiration Date")]
        public string Licensees { get; set; }

        [Display(Name = "Patent Score")]
        public double PatentScore { get; set; }

        [Display(Name = "Abstract")]
        public string Abstract { get; set; }

    }
}
