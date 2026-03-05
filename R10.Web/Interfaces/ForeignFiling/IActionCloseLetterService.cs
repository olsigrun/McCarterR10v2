using R10.Web.Areas.ForeignFiling.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces.ForeignFiling
{
    public interface IActionCloseLetterService
    {
        Task<FFConfirmationEmailResult> SendClientConfirmationLetter(int logId, string token);
        Task<FFConfirmationEmailResult> SendAgentResponsibilityLetter(int logId, string token);
    }

    public class FFConfirmationEmailResult
    {
        public FFConfirmationEmailResult()
        {
            Errors = new List<string>();
            Recipients = new List<ActionCloseLetterRecipient>();
        }

        public List<string> Errors { get; set; }
        public DateTime LetterSentDate { get; set; }
        public List<ActionCloseLetterRecipient> Recipients { get; set; }
    }
}
