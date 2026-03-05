using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSDueSearchResultViewModel
    {
        public int DueID { get; set; }

        public string CaseNumber { get; set; }
        [Display(Name = "Country")]
        public string Country { get; set; }
        [Display(Name = "Sub Case")]
        public string SubCase { get; set; }
        [Display(Name = "Status")]
        public string CPIStatus { get; set; }
        public string CPIClientCode { get; set; }

        [Display(Name = "Application No")]
        public string CPIAppNo { get; set; }
        [Display(Name = "Filing Date")]
        public DateTime? CPIFilDate { get; set; }

        [Display(Name = "Year")]
        public string AnnuityYear { get; set; }
        [Display(Name = "No")]
        public string AnnuityNoDue { get; set; }
        [Display(Name = "Due Date")]
        public DateTime? AnnuityDueDate { get; set; }
        [Display(Name = "Amount")]
        public decimal AnnuityCost { get; set; }
        public string AnnuityCostFlag { get; set; }

        [Display(Name = "CPI Payment Date")]
        public DateTime? CPIPaymentDate { get; set; }
    }
}
