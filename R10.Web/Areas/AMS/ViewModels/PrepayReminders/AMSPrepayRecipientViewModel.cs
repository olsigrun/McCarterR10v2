using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSPrepayRecipientViewModel
    {

        public int ClientContactID { get; set; }
        public string ClientCode { get; set; }
        public string ClientName { get; set; }
        public string PrepayCoverLetter { get; set; }
        public string ClientLanguageCulture { get; set; }

        public string Contact { get; set; }
        public string ContactName { get; set; }
        public string Email { get; set; }
        public string LanguageCulture { get; set; }

        public int ContactID { get; set; }
        public string Greeting { get; set; }
        public string FirstName { get; set; }
        public string LastName { get; set; }

        public bool? ReceivePrepayReminder { get; set; }

        public byte[] tStamp { get; set; }
    }
}
