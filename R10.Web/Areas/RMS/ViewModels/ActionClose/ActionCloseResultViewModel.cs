using R10.Web.Interfaces.RMS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class ActionCloseResultViewModel
    {
        public bool Success { get; set; }
        public string Message { get; set; }
        public int StatusUpdateCount { get; set; }
        public bool SendConfirmationLetter { get; set; }
        public bool SendAgentResponsibilityLetter { get; set; }
        public RMSConfirmationEmailResult ConfirmationLetterResult { get; set; }
        public RMSConfirmationEmailResult AgentResponsibilityLetterResult { get; set; }
        public List<string> ActionCloseErrors { get; set; }
    }
}
