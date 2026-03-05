using R10.Core.Entities.AMS;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSDueDetailViewModel : AMSDueDetail
    {
        public string CaseNumber { get; set; }
        [Display(Name = "Country")]
        public string Country { get; set; }
        [Display(Name = "Country")]
        public string CountryName { get; set; }
        [Display(Name = "Sub Case")]
        public string SubCase { get; set; }
        [Display(Name = "Case Type")]
        public string CPICaseType { get; set; }
        [Display(Name = "Status")]
        public string CPIStatus { get; set; }
        [Display(Name = "CPI Code")]
        public string CPIClientCode { get; set; }
        public string AnnuityCostFlag { get; set; }
        [Display(Name = "Title")]
        public string CPITitle { get; set; }
        public string CPIClient { get; set; }
        public string ClientName { get; set; }
        public string ClientRef { get; set; }
        [Display(Name = "Application No")]
        public string CPIAppNo { get; set; }
        [Display(Name = "Patent No")]
        public string CPIPatNo { get; set; }

        [Display(Name = "Filing Date")]
        public DateTime? CPIFilDate { get; set; }
        [Display(Name = "Issue Date")]
        public DateTime? CPIIssDate { get; set; }

        [Display(Name = "Expiration Date")]
        public DateTime? CPIExpireDate { get; set; }
        [Display(Name = "Amount")]
        public decimal AnnuityCost { get; set; }
        [Display(Name = "Instruction")]
        public string ClientInstruction { get; set; }

        [Display(Name = "Payment Needed?")]
        public bool PayBeforeSending { get; set; }

        public bool UseDecisionMgt { get; set; }
    }
}
