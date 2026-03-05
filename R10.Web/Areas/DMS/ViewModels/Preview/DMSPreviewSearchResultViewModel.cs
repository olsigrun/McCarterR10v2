using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{    
    public class DMSPreviewSearchResultViewModel
    {
        public int DMSId { get; set; }

        [Display(Name = "Disclosure Number")]
        public string DisclosureNumber { get; set; }

        [Display(Name = "Title")]
        public string DisclosureTitle { get; set; }

        [Display(Name = "Status")]
        public string DisclosureStatus { get; set; }

        [Display(Name = "Disclosure Date")]
        public DateTime? DisclosureDate { get; set; }

        public string ClientCode { get; set; }

        [Display(Name = "Client Name")]
        public string ClientName { get; set; }

        public string Inventors { get; set; }

        [Display(Name = "Submitted Date")]
        public DateTime? SubmittedDate { get; set; }

        public string Recommendation { get; set; }

        public string Remarks { get; set; }

        public DMSPreviewViewModel Preview { get; set; }

        public byte[] tStamp { get; set; }
    }

    public class DMSPreviewExportViewModel
    {
        [Display(Name = "Disclosure Number")]
        public string DisclosureNumber { get; set; }

        [Display(Name = "Title")]
        public string DisclosureTitle { get; set; }

        [Display(Name = "Status")]
        public string DisclosureStatus { get; set; }

        [Display(Name = "Disclosure Date")]
        public DateTime? DisclosureDate { get; set; }

        public string ClientCode { get; set; }

        [Display(Name = "Client Name")]
        public string ClientName { get; set; }

        public string Inventors { get; set; }

        [Display(Name = "Submitted Date")]
        public DateTime? SubmittedDate { get; set; }

        public string Recommendation { get; set; }

        public string Remarks { get; set; }
    }
}
