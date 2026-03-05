using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSDisclosurePrintViewModel : ReportBaseViewModel
    {
        public string? IDs { get; set; }
        public string PrintQuestionnaire { get; set; }
        public bool PrintRemarks { get; set; }
        public bool PrintInventors { get; set; }
        public bool ShowNonEmployeeInDifferentRow { get; set; }
        public bool PrintAbstract { get; set; }
        public bool PrintImage { get; set; }
        public bool PrintImageDetail { get; set; }
        public bool PrintKeywords { get; set; }
        public bool PrintGenDocs { get; set; }
        public bool PrintReviewers { get; set; }
        public bool PrintRelatedInv { get; set; }
        public bool PrintRelatedApp { get; set; }
        public bool PrintRelatedDisclosures { get; set; }
        public bool PrintActions { get; set; }
        public bool PrintActionsAll { get; set; }
        public bool PrintDueDateRemarks { get; set; }
        public bool PrintDiscussions { get; set; }
    }
}
