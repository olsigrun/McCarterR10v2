using R10.Web.Areas.AMS.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface ISendToCPiLetterService
    {
        Task<ConfirmationEmailResult> SendClientConfirmationLetter(int sendId, string token);
        Task<ConfirmationEmailResult> SendAgentResponsibilityLetter(int sendId, string token);
    }

    public class ConfirmationEmailResult
    {
        public ConfirmationEmailResult()
        {
            Errors = new List<string>();
            Recipients = new List<SendToCPiLetterRecipient>();
        }

        public List<string> Errors { get; set; }
        public DateTime LetterSentDate { get; set; }
        public List<SendToCPiLetterRecipient> Recipients { get; set; }
    }
}
