using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class FFAgentResponsibilityRecipientViewModel
    {
        public int AgentContactID { get; set; }
        public string AgentCode { get; set; }
        public string AgentName { get; set; }
        public string CoverLetter { get; set; }
        public string AgentLanguageCulture { get; set; }

        public string Contact { get; set; }
        public string ContactName { get; set; }
        public string ContactGreeting { get; set; }
        public string Email { get; set; }
        public string LanguageCulture { get; set; }

        public int ContactID { get; set; }
        public string FirstName { get; set; }
        public string LastName { get; set; }
    }
}
