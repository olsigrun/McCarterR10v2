using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSReminderReportViewModel
    {
        public int DueID { get; set; }
		public string CPIClientCode { get; set; }
		public string CaseNumber { get; set; }
		public string CountryName { get; set; }
		public string Country { get; set; }
		public string SubCase { get; set; }
		public string CPIClient { get; set; }
		public string ClientName { get; set; }
		public string ClientRef { get; set; }
		public string CPIAttorney { get; set; }
		public string CPITitle { get; set; }
		public string CPIAppNo { get; set; }
		public string CPIPatNo { get; set; }
		public DateTime? CPIFilDate { get; set; }
		public DateTime? CPIIssDate { get; set; }
		public string AnnuityNoDue { get; set; }
		public DateTime? AnnuityDueDate { get; set; }
		public decimal CostToExpiration { get; set; }
		public string AnnuityCostFlag { get; set; }
		public decimal TotalCost { get; set; }
		public string ClientInstruction { get; set; }
		public string ClientInstructionType { get; set; }
		public bool ClientShowCostToExpiration { get; set; }
	}
}
