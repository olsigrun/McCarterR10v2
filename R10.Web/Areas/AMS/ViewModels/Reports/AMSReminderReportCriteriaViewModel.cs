using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSReminderReportCriteriaViewModel : ReportBaseViewModel
    {
        public string? Token { get; set; }
        public int RemID { get; set; }
        public string? Client { get; set; }
        public string? Attorney { get; set; }
        public string? ClientRefLabel { get; set; }
        public bool ShowClientRef { get; set; }
        public bool ShowCostToExpiration { get; set; }
        public bool IsFamilyLayout { get; set; }
    }
}
