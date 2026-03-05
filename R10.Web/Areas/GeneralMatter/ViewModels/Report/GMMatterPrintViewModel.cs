using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMMatterPrintViewModel : ReportBaseViewModel
    {
        public string? IDs { get; set; }
        public bool PrintRemarks { get; set; }

        public bool PrintImage { get; set; }

        public bool PrintImageDetail { get; set; }

        public bool PrintGenDocs { get; set; }
        public bool PrintOtherParties { get; set; }

        public bool PrintTrademarks { get; set; }

        public bool PrintPatents { get; set; }

        public bool PrintKeywords { get; set; }
        public bool PrintActions { get; set; }

        public bool PrintCost { get; set; }
        public bool PrintDueDateRemarks { get; set; }
        public bool PrintRelatedMatter { get; set; }
        public bool PrintCustomFields { get; set; }
        public bool PrintProducts { get; set; }
    }
}
