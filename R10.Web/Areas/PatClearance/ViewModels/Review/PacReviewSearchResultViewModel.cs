using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class PacReviewSearchResultViewModel
    {
        public int PacId { get; set; }

        [Display(Name = "Docket Number")]
        public string CaseNumber { get; set; }

        [Display(Name = "Date Requested")]
        public DateTime? DateRequested { get; set; }

        [Display(Name = "Division/Segment")]
        public string ClientCode { get; set; }

        public string ClientName { get; set; }
        
        [Display(Name = "Status")]
        public string ClearanceStatus { get; set; }

        public string Remarks { get; set; }

        public byte[] tStamp { get; set; }

        public string Keywords { get; set; }
    }
}
