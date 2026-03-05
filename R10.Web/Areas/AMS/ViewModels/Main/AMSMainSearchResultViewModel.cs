using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSMainSearchResultViewModel
    {
        public int AnnID { get; set; }

        public string CaseNumber { get; set; }
        [Display(Name = "Country")]
        public string Country { get; set; }
        [Display(Name = "Sub Case")]
        public string SubCase { get; set; }
        [Display(Name = "Title")]
        public string CPITitle { get; set; }
        [Display(Name = "Case Type")]
        public string CPICaseType { get; set; }
        [Display(Name = "CPI Code")]
        public string CPIClientCode { get; set; }
        public string CPIClient { get; set; }
        [Display(Name = "Status")]
        public string CPIStatus { get; set; }
        [Display(Name = "App Number")]
        public string CPIAppNo { get; set; }
        [Display(Name = "Pat Number")]
        public string CPIPatNo { get; set; }
        [Display(Name = "Filing Date")]
        public DateTime? CPIFilDate { get; set; }
        [Display(Name = "Issue Date")]
        public DateTime? CPIIssDate { get; set; }
    }
}
