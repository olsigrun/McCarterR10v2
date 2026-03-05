using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSReminderCcAttorneyViewModel : LocalizedMailAddress
    {
        public AMSReminderCcAttorneyViewModel(string address, string displayName, string locale, string attorney, string greeting) : base(address, displayName, locale)
        {
            AttorneyCode = attorney;
            Greeting = greeting;
        }

        public string AttorneyCode { get; set; }
        public string Greeting { get; set; }
    }
}
