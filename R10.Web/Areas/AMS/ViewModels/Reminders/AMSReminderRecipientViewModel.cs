using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSReminderRecipientViewModel //: LocalizedMailAddress
    {
        //public AMSReminderRecipientViewModel(string address, string displayName, string locale) : base(address, displayName, locale)
        //{
        //}

        public int ClientContactID { get; set; }
        public string ClientCode { get; set; }
        public string ClientName { get; set; }
        public string ReminderCoverLetter { get; set; }
        public string AttorneySummaryCoverLetter { get; set; }
        public string ClientLanguageCulture { get; set; }

        public string Contact { get; set; }
        public string ContactName { get; set; }
        public string Email { get; set; }
        public string LanguageCulture { get; set; }

        public int ContactID { get; set; }
        public string Greeting { get; set; }
        public string FirstName { get; set; }
        public string LastName { get; set; }

        public bool? ReceiveReminderOnline { get; set; }
        public bool? ReceiveReminderReport { get; set; }
        public bool? GenerateCcRemToAtty { get; set; }
    }
}
