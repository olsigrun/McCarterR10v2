using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class FFActionCloseReportCriteriaViewModel : ReportBaseViewModel
    {
        public string? Token { get; set; }
        public string? ParameterId { get; set; }
    }
}
