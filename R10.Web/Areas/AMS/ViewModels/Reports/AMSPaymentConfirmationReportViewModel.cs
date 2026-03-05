using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSPaymentConfirmationReportViewModel
    {
        public int AnnID { get; set; }
        public int DueID { get; set; }

        public string CPIClientCode { get; set; }
        public string CaseNumber { get; set; }
        public string CountryName { get; set; }
        public string Country { get; set; }
        public string SubCase { get; set; }
        public string CPICaseType { get; set; }
        public string CPIStatus { get; set; }
        public string CPITitle { get; set; }
        public string ClientStatus { get; set; }
        public string CPIClient { get; set; }
        public string ClientName { get; set; }
        public string ClientRef { get; set; }

        public string CPIOwner { get; set; }
        public string CPIAttorney { get; set; }
        public string CPIAppPatNo { get; set; }
        public string CPIAppNo { get; set; }
        public string CPIPubNo { get; set; }
        public string CPIPatNo { get; set; }
        public DateTime? CPIFilDate { get; set; }
        public DateTime? CPIPubDate { get; set; }
        public DateTime? CPIIssDate { get; set; }
        public DateTime? CPIExpireDate { get; set; }
        public DateTime? CPIPaymentDate { get; set; }
        public string PaymentType { get; set; }
        public string AnnuityYear { get; set; }
        public string AnnuityNoDue { get; set; }
        public DateTime? AnnuityDueDate { get; set; }

        public decimal CPIInvoiceAmount { get; set; }
        public decimal CPIReviewAmount { get; set; }
        public decimal CostToExpiration { get; set; }
        public decimal ServiceFee { get; set; }
        public string AnnuityCostFlag { get; set; }
        public decimal TotalCost { get; set; }
        public decimal VATAmount { get; set; }
        public string CurrencySymbol { get; set; }
    }
}
