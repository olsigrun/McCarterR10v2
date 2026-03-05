using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class SendToCPiResultViewModel
    {
        public string Message { get; set; }
        public int StatusUpdateCount { get; set; }
        public bool SendConfirmationLetter { get; set; }
        public bool SendAgentResponsibilityLetter { get; set; }
        public ConfirmationEmailResult ConfirmationLetterResult { get; set; }
        public ConfirmationEmailResult AgentResponsibilityLetterResult { get; set; }
    }
}
