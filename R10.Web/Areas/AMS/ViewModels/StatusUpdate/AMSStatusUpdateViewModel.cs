using R10.Core.Entities.AMS;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSStatusUpdateViewModel : AMSStatusChangeLog
    {
        //CASE INFO
        public int ClientID { get; set; }
        public string ClientCode { get; set; }
        public string CaseNumber { get; set; }
        [Display(Name = "Country")]
        public string Country { get; set; }
        [Display(Name = "Sub Case")]
        public string SubCase { get; set; }

        //ANNUITY DUE INFO
        [Display(Name = "Type")]
        public string PaymentType { get; set; }
        [Display(Name = "Year")]
        public string AnnuityYear { get; set; }
        [Display(Name = "No")]
        public string AnnuityNoDue { get; set; }
        [Display(Name = "Due Date")]
        public DateTime? AnnuityDueDate { get; set; }
        public string ClientInstruction { get; set; }

        //AMS INFO
        [Display(Name = "Application No")]
        public string CPIAppNo { get; set; }
        [Display(Name = "Filing Date")]
        public DateTime? CPIFilDate { get; set; }
        [Display(Name = "Patent No")]
        public string CPIPatNo { get; set; }
        [Display(Name = "Issue Date")]
        public DateTime? CPIIssDate { get; set; }

        //PATENT INFO
        public int AppId { get; set; }
        [Display(Name = "Application No.")]
        public string AppNumber { get; set; }
        [Display(Name = "Filing Date")]
        public DateTime? FilDate { get; set; }
        [Display(Name = "Patent No.")]
        public string PatNumber { get; set; }
        [Display(Name = "Issue Date")]
        public DateTime? IssDate { get; set; }

        //STATUS INFO
        [Display(Name = "Status")]
        public string ApplicationStatus { get; set; }
        [Display(Name = "Update To")]
        public string UpdateStatus { get; set; }
    }
}
