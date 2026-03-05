using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSInstructionsToCPiReportCriteriaViewModel : ReportBaseViewModel
    {
        public string? Token { get; set; }
        public string? ParameterId { get; set; }
        public string? ClientRefLabel { get; set; }
        public bool ShowClientRef { get; set; }
        public bool ShowClientPaymentDate { get; set; }
    }
}
