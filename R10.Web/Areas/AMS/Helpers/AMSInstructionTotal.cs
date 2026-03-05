using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Helpers
{
    public class AMSInstructionTotal
    {
        public string CaseNumber { get; set; }
        public decimal TotalAmount { get; set; }
        public decimal TotalCostToExpiration { get; set; }
        public decimal SavingsAmount { get; set; }
        public decimal SavingsCostToExpiration { get; set; }
    }
}
