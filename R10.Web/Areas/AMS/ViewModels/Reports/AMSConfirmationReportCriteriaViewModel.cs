using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSConfirmationReportCriteriaViewModel : ReportBaseViewModel
    {
        public string? Token { get; set; }
        public int SendId { get; set; }
        public string? EntityType { get; set; } //Client | Agent
        public string? EntityCode { get; set; }
    }
}
