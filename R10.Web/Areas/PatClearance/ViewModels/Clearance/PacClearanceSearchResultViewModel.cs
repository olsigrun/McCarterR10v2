using R10.Web.Helpers;
using System;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class PacClearanceSearchResultViewModel
    {
        [NoExport]
        public int PacId { get; set; }

        [Display(Name = "LabelCaseNumber")]
        public string CaseNumber { get; set; }
        
        [Display(Name = "Status")]
        public string ClearanceStatus { get; set; }

        [Display(Name = "Status Date")]
        public DateTime? ClearanceStatusDate { get; set; }
        
        [Display(Name = "Clearance Title")]
        public string? ClearanceTitle { get; set; }

        [Display(Name = "Date Requested")]
        public DateTime? DateRequested { get; set; }

        
        [Display(Name = "Division/Segment")]
        public string ClientCode { get; set; }

        [Display(Name = "Division/Segment Name")]
        public string ClientName { get; set; }


        [Display(Name = "Created By")]
        public string CreatedBy { get; set; }

        [Display(Name = "Updated By")]
        public string UpdatedBy { get; set; }

        [Display(Name = "Date Created")]
        public DateTime? DateCreated { get; set; }

        [Display(Name = "Last Update")]
        public DateTime? LastUpdate { get; set; }

    }
}
