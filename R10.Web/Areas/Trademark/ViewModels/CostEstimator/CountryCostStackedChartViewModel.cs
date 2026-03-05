using R10.Core.DTOs;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Trademark.ViewModels
{
    public class CountryCostStackedChartViewModel
    {
        public string Country { get; set; }
        public string CountryName { get; set; }
        public string CaseType { get; set; }
        public decimal EstimatedCost { get; set; }
        public decimal BudgetAmount { get; set; }        
    }
}
