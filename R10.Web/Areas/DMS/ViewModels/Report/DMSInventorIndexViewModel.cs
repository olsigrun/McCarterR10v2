using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels.Report
{
    public class DMSInventorIndexViewModel : ReportBaseViewModel
    {
        public bool PrintInventors { get; set; }
        public bool PrintRelatedApp { get; set; }
        public bool PrintShowCriteria { get; set; }
        public bool PrintShowCriteriaOnFirstPage { get; set; }
        public string? Client { get; set; }
        public string? Clients { get; set; }
        public string? ClientName { get; set; }
        public string? ClientNames { get; set; }
        public string? Attorney { get; set; }
        public string? Attorneys { get; set; }
        public string? AttorneyName { get; set; }
        public string? AttorneyNames { get; set; }
        public string? Inventor { get; set; }
        public string? Inventors { get; set; }
        public string? DisclosureStatusesOp { get; set; }
        public string? DisclosureStatuses { get; set; }
    }
}
