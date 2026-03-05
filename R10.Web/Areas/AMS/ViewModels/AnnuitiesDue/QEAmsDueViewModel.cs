using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class QEAmsDueViewModel
    {
        public string CaseNumber { get; set; }
        public string Country { get; set; }
        public string CountryName { get; set; }
        public string SubCase { get; set; }
        public string CPICaseType { get; set; }
        public string CPIStatus { get; set; }
        public string CPITitle { get; set; }
        public string CPIClient { get; set; }
        public string ClientName { get; set; }

        public string CPIAppNo { get; set; }
        public string CPIPatNo { get; set; }
        public DateTime? CPIFilDate { get; set; }
        public DateTime? CPIIssDate { get; set; }
        public DateTime? CPIExpireDate { get; set; }

        //Annuity Info
        public string PaymentType { get; set; }
        public string AnnuityYear { get; set; }
        public string AnnuityNoDue { get; set; }
        public DateTime? AnnuityDueDate { get; set; }
        public string AnnuityCostFlag { get; set; }
        public decimal AnnuityCost { get; set; }

        //CPI Data
        public string CPIInstructionType { get; set; }
        public DateTime? CPIInstructionDate { get; set; }
        public string CPIInvoiceNo { get; set; }
        public DateTime? CPIInvoiceDate { get; set; }
        public DateTime? CPIInvoicePaidDate { get; set; }
        public DateTime? CPIPaymentDate { get; set; }
        public DateTime? CPIReceiptPostDate { get; set; }
        public DateTime? CPISettleDate { get; set; }
        public decimal CPISettleAmount { get; set; }
        public string CPISettleNo { get; set; }
        public DateTime? CPISettlePaidDate { get; set; }

        //Client Data
        public string ClientInstruction { get; set; }
        public DateTime? ClientInstructionDate { get; set; }
        public DateTime? ClientPaymentDate { get; set; }
        public DateTime? ClientInstructionSentToCPI { get; set; }
        public string ClientInstrxRemarks { get; set; }
        public DateTime? ClientReceiptLetterSentDate { get; set; }
        public DateTime? ClientInstructionSentToAgent { get; set; }
    }
}
