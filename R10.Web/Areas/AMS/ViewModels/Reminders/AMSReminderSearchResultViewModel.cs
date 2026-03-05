using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSReminderSearchResultViewModel
    {
        public int ClientContactID { get; set; }
        public string ClientCode { get; set; }
        public string ClientName { get; set; }
        public string ReminderCoverLetter { get; set; }

        public int ContactID { get; set; }
        [Display(Name = "Contact Person")]
        public string ContactName { get; set; }

        public string Email { get; set; }

        [Display(Name = "Online")]
        public bool? ReceiveReminderOnline { get; set; }
        [Display(Name = "Report")]
        public bool? ReceiveReminderReport { get; set; }
        [Display(Name = "Last Reminder Sent")]
        public DateTime? LastReminderSentDate { get; set; }

        public byte[] tStamp { get; set; }
    }
}
