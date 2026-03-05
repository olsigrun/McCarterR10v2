using R10.Web.Interfaces.ForeignFiling;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class ActionCloseResultViewModel
    {
        public bool Success { get; set; }
        public string Message { get; set; }
        public int GenAppCount { get; set; }
        public bool SendConfirmationLetter { get; set; }
        public bool SendAgentResponsibilityLetter { get; set; }
        public FFConfirmationEmailResult ConfirmationLetterResult { get; set; }
        public FFConfirmationEmailResult AgentResponsibilityLetterResult { get; set; }
    }
}
