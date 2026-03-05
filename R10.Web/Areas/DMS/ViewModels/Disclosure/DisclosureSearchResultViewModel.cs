using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DisclosureSearchResultViewModel
    {
        public int DMSId { get; set; }

        public string DisclosureNumber { get; set; }

        [Display(Name = "Disclosure Status")]
        public string DisclosureStatus { get; set; }

        [Display(Name = "Disclosure Date")]
        public DateTime? DisclosureDate { get; set; }

        [Display(Name = "Disclosure Title")]
        public string DisclosureTitle { get; set; }

        public string ClientCode { get; set; }

        public string Recommendation { get; set; }

        //EXCLUDE FOR FASTER SEARCHING
        //public string Inventors { get; set; }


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
