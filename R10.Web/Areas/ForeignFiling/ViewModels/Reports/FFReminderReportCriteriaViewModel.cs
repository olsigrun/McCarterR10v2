using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class FFReminderReportCriteriaViewModel : ReportBaseViewModel
    {
        public string? Token { get; set; }
        public int RemID { get; set; }
        public string? Client { get; set; }
        public string? ClientRefLabel { get; set; }
        public bool ShowClientRef { get; set; }
    }
}
