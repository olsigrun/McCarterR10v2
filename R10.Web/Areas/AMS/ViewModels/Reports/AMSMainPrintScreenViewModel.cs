using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSMainPrintScreenViewModel
    {
        public int AnnID { get; set; }
        public string CaseNumber { get; set; }
        public string Country { get; set; }
        public string SubCase { get; set; }
        public string CPITitle { get; set; }
        public string CPIClient { get; set; }
        public string CPIClientName { get; set; }
        public string CPIClientCode { get; set; }
        public string CPIOwner { get; set; }
        public string CPIAgent { get; set; }
        public string CPIAgentName { get; set; }
        public string CPIAttorney { get; set; }
        public string CPIAttorneyName { get; set; }
        public string CPIAppNo { get; set; }
        public DateTime? CPIFilDate { get; set; }
        public string CPIPubNo { get; set; }
        public DateTime? CPIPubDate { get; set; }
        public string CPIPatNo { get; set; }
        public DateTime? CPIIssDate { get; set; }
        public DateTime? CPIExpireDate { get; set; }
        public string CPIEPOCerNo { get; set; }
        public string CPIEPONatNo { get; set; }
        public string CPICaseType { get; set; }
        public string PatCaseType { get; set; }
        public string CPIStatus { get; set; }
        public string PatAppStatus { get; set; }
        public string ClientRef { get; set; }
        public string CPIClientRef2 { get; set; }//
        public string CPITaxSchedule { get; set; }
        public string PatTaxSchedule { get; set; }
        public string CPIInventors { get; set; }
        public string CPILocTitle { get; set; }
        public string CPIPrioCountry { get; set; }
        public string CPIPrioNo { get; set; }
        public DateTime? CPIPrioDate { get; set; }
        public string CPIPCTNo { get; set; }
        public DateTime? CPIPCTDate { get; set; }
        public string Remarks { get; set; }
        public string AbstractSourceData { get; set; }
        public string Abstract { get; set; }
        public string CreatedBy { get; set; }
        public DateTime? DateCreated { get; set; }
        public string UpdatedBy { get; set; }
        public DateTime? LastUpdate { get; set; }

        public int DueID { get; set; }
        public string AnnuityNoDue { get; set; }
        public DateTime? AnnuityDueDate { get; set; }
        public decimal AnnuityCost { get; set; }
        public decimal CostToExpiration { get; set; }
        public string ClientInstructionType { get; set; }
        public string ClientInstructionDate { get; set; }
        public DateTime? CPIPaymentDate { get; set; }
        public DateTime? CPIReceiptPostDate { get; set; }
        public string CPIInstructionType { get; set; }
        public string PaidThru { get; set; }

        public string DocType { get; set; }
        public string DocDesc { get; set; }
        public DateTime? GenDate { get; set; }
        public string GenBy { get; set; }

    }
}
