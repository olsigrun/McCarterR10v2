using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class FFConfirmationReportCriteriaViewModel : ReportBaseViewModel
    {
        public string? Token { get; set; }
        public int LogId { get; set; }
        public string? EntityType { get; set; } //Client | Agent
        public string? EntityCode { get; set; }
    }
}
