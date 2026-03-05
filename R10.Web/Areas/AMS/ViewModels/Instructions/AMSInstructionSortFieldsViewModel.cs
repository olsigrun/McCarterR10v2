using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSInstructionSortFieldsViewModel
    {
        public int AnnId { get; set; }
        public int DueId { get; set; }
        public string CaseNumber { get; set; }
        public string CountryName { get; set; }
        public string CPIClient { get; set; }
        public DateTime? AnnuityDueDate { get; set; }
        public bool Instructable { get; set; } = true;        
        public decimal TotalCost { get; set; }
        public decimal CostToExpiration { get; set; }
    }
}
