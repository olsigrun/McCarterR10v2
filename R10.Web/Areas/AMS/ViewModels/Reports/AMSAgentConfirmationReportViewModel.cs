using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSAgentConfirmationReportViewModel
	{
		public int AnnID { get; set; }
		public int DueID { get; set; }
		public string CPIClientCode { get; set; }
		public string CaseNumber { get; set; }
		public string Country { get; set; }
		public string SubCase { get; set; }
		public string CPIAgent { get; set; }
		public string CPIAgentRef { get; set; }
		public string CPIClient { get; set; }
		public string ClientName { get; set; }
		public string CPITitle { get; set; }
		public string CPIOwner { get; set; }
		public string CPIInventors { get; set; }
		public string CPIAppNo { get; set; }
		public string CPIPubNo { get; set; }
		public string CPIPatNo { get; set; }
		public DateTime? CPIFilDate { get; set; }
		public DateTime? CPIPubDate { get; set; }
		public DateTime? CPIIssDate { get; set; }
		public string PaymentType { get; set; }
		public DateTime? AnnuityDueDate { get; set; }
		public string ClientInstructionType { get; set; }
		public string ClientInstructionDesc { get; set; }
		public DateTime? ClientInstructionDate { get; set; }
	}
}
