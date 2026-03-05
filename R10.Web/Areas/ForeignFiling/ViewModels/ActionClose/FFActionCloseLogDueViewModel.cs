using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class FFActionCloseLogDueViewModel
    {
        public int AppId { get; set; }
        public int ActId { get; set; }

        public int LogDueId { get; set; }
        public int LogId { get; set; }
        public int DueId { get; set; } //DDId
        public int FFDueId { get; set; }

        [Display(Name = "Instruction")]
        public string ClientInstruction { get; set; }

        public string CaseNumber { get; set; }

        [Display(Name = "Country")]
        public string Country { get; set; }

        [Display(Name = "Sub Case")]
        public string SubCase { get; set; }

        public DateTime? DueDate { get; set; }
        public string ActionDue { get; set; }

        [Display(Name = "Confirmation Sent")]
        public DateTime? ClientReceiptLetterSentDate { get; set; }

        [Display(Name = "Agent Responsibility Sent")]
        public DateTime? ClientInstructionSentToAgent { get; set; }

        [Display(Name = "Countries")]
        public string Countries { get; set; }

        public string ClientCode { get; set; }
        public string AgentCode { get; set; }
    }
}
