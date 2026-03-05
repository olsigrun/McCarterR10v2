using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class RMSActionCloseReportCriteriaViewModel : ReportBaseViewModel
    {
        public string? Token { get; set; }
        public string? ParameterId { get; set; }
    }
}
