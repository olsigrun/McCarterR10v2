using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSMainPrintScreenCriteriaViewModel : ReportBaseViewModel
    {
        public string? token { get; set; }
        public string? IDs { get; set; }
        public bool PrintRemarks { get; set; }
        public bool PrintAnnuities { get; set; }
        public bool PrintGenDocs { get; set; }
        public bool PrintProducts { get; set; }
        public bool PrintLicensee { get; set; }
    }
}
