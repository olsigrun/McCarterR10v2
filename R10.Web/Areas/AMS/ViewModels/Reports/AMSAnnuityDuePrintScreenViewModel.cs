using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSAnnuityDuePrintScreenViewModel
    {
        public int AnnID { get; set; }
        public int DueID { get; set; }
        public string CaseNumber { get; set; }
        public string CountryName { get; set; }
        public string Country { get; set; }
        public string SubCase { get; set; }
        public string CPICaseType { get; set; }
        public string CPIStatus { get; set; }
        public string CPITitle { get; set; }
        public string CPIAppNo { get; set; }
        public string CPIPubNo { get; set; }
        public string CPIPatNo { get; set; }
        public DateTime? CPIFilDate { get; set; }
        public DateTime? CPIPubDate { get; set; }
        public DateTime? CPIIssDate { get; set; }
        public DateTime? AnnuityDueDate { get; set; }
        public string PaymentType { get; set; }
        public DateTime? CPIExpireDate { get; set; }
        public decimal TotalCost { get; set; }
        public decimal CostToExpiration { get; set; }
        public string AnnuityYear { get; set; }
        public string AnnuityNoDue { get; set; }
        public decimal CPIExchangeRate { get; set; }
        public decimal CPIExchangeRateAmt { get; set; }
        public decimal ServiceFee { get; set; }
        public decimal VATAmount { get; set; }
        public decimal AnnuityCost { get; set; }
        public string CPIInstructionType { get; set; }
        public DateTime? CPIInstructionDate { get; set; }
        public string CPIInvoiceNo { get; set; }

        public DateTime? CPIInvoiceDate { get; set; }
        public DateTime? CPIInvoicePaidDate { get; set; }
        public DateTime? CPIPaymentDate { get; set; }
        public DateTime? CPIReceiptPostDate { get; set; }
        public string CPISettleNo { get; set; }

        public DateTime? CPISettleDate { get; set; }
        public decimal CPISettleAmount { get; set; }
        public DateTime? CPISettlePaidDate { get; set; }

        public string ClientInstructionType { get; set; }
        public DateTime? ClientInstructionDate { get; set; }
        public DateTime? ClientInstructionSentToCPI { get; set; }
        public DateTime? ClientReceiptLetterSentDate { get; set; }
        public string ClientReceiptSentToAgent { get; set; }
        public bool PayBeforeSending { get; set; }
        public string ClientPaymentDate { get; set; }
    }
}
