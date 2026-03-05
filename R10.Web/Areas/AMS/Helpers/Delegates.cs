using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Helpers
{
    public static class Delegates
    {
        public delegate decimal GetAnnuityCost(string paymentType, decimal? invoiceAmount, decimal? reviewAmount, 
            decimal? reminderFaxAmount, decimal? settleAmount, decimal? secondReminderFaxAmount, decimal? serviceFee, decimal? vatAmount);
        
        public delegate bool IsInGracePeriod(DateTime? graceDate, DateTime? paymentDate);
        
        public delegate bool IsInstructable(DateTime? dueDate, DateTime? paymentDate, DateTime? stopDate, 
            DateTime? graceDate, string caseType, DateTime? issDate, string country, string status, DateTime? taxStartDate);
        
        public delegate bool IsClientPaymentNeeded(string instructionType, bool? payBeforeSending);

        public delegate string GetNewStatus(string instructionType, string instructionStatus
            , DateTime? filDate, DateTime? pubDate, DateTime? issDate);
    }
}
