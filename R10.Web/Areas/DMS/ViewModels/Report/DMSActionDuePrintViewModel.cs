using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSActionDuePrintViewModel : ReportBaseViewModel
    {
        public string? IDs { get; set; }

        public bool PrintActionDueRemarks { get; set; }

        public bool PrintDueDateRemarks { get; set; }

        public bool PrintGenDocs { get; set; }
    }
}
