using R10.Web.Areas.RMS.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces.RMS
{
    public interface IActionCloseLetterService
    {
        Task<RMSConfirmationEmailResult> SendClientConfirmationLetter(int logId, string token);
        Task<RMSConfirmationEmailResult> SendAgentResponsibilityLetter(int logId, string token);
    }

    public class RMSConfirmationEmailResult
    {
        public RMSConfirmationEmailResult()
        {
            Errors = new List<string>();
            Recipients = new List<ActionCloseLetterRecipient>();
        }

        public List<string> Errors { get; set; }
        public DateTime LetterSentDate { get; set; }
        public List<ActionCloseLetterRecipient> Recipients { get; set; }
    }
}
