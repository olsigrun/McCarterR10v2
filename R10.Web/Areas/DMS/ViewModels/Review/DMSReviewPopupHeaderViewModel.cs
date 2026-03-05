using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.DMS.ViewModels
{
    public class DMSReviewPopupHeaderViewModel
    {
        public int DMSId { get; set; }

        [Display(Name = "Disclosure Number")]
        public string DisclosureNumber { get; set; }

        [Display(Name = "Disclosure Status")]
        public string DisclosureStatus { get; set; }

        //public string ClientCode { get; set; }
        //public string AttorneyCode { get; set; }
        //public string OwnerCode { get; set; }

        public string ClientName { get; set; }
        public string OwnerName { get; set; }
        public string AttorneyName { get; set; }

        [Display(Name = "Disclosure Title")]
        public string DisclosureTitle { get; set; }

        public string Inventors { get; set; }
        public string Reviewers { get; set; }

    }
}
