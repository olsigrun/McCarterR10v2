using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class SendToCPiConfirmViewModel
    {
        public Dictionary<int, string> Instructions { get; set; }
        public bool SendConfirmationLetter { get; set; }
        public bool SendAgentResponsibilityLetter { get; set; }
        public string Token { get; set; }
    }
}
