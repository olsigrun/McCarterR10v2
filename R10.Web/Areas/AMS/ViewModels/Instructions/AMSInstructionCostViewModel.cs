using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSInstructionCostViewModel
    {
        public string CaseNumber { get; set; }
        public decimal TotalCost { get; set; }
        public decimal CostToExpiration { get; set; }
        public string ClientInstructionType { get; set; }
    }
}
