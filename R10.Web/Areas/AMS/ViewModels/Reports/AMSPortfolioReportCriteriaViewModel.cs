using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSPortfolioReportCriteriaViewModel : ReportBaseViewModel
    {
        public string? Token { get; set; }
        public string? ParameterId { get; set; }
        public string? Sort { get; set; }
        public int SortDirection { get; set; }
        public bool IncludeServiceFee { get; set; }
        public bool ShowClientRef { get; set; }
        public bool ShowCostToExpiration { get; set; }
    }
}
