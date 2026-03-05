using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class FFAgentConfirmationReportViewModel
    {
        public string CaseNumber { get; set; }
        public string Country { get; set; }
        public string SubCase { get; set; }
        public string Title { get; set; }

        public string AgentCode { get; set; }
        public string AgentRef { get; set; }
        public string ClientCode { get; set; }
        public string ClientName { get; set; }

        public string AppNo { get; set; }
        public DateTime? FilDate { get; set; }
        public string PubNo { get; set; }
        public DateTime? PubDate { get; set; }
        public string PatNo { get; set; }
        public DateTime? IssDate { get; set; }

        public string ActionDue { get; set; }
        public DateTime DueDate { get; set; }

        public string ClientInstructionType { get; set; }
        public string ClientInstructionDesc { get; set; }
        public DateTime? ClientInstructionDate { get; set; }
        public string DesCountries { get; set; }
    }
}
