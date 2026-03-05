using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSActionDueDiscInfoViewModel
    {
        public int DMSId { get; set; }
        public string DisclosureNumber { get; set; }
        public string DisclosureStatus { get; set; }
        public DateTime? DisclosureDate { get; set; }
        public string DisclosureTitle { get; set; }

    }
}
