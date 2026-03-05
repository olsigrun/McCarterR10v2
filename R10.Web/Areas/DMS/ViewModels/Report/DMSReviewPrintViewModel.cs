using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSReviewPrintViewModel : ReportBaseViewModel
    {
        public string? AttorneyCode { get; set; }
        public string? AttorneyName { get; set; }
        public string? ClientCode { get; set; }
        public string? ClientName { get; set; }
        public string? DisclosureNumber { get; set; }
        public string? DisclosureTitle { get; set; }
        public string? Inventor { get; set; }
        public string? Keyword { get; set; }
        public string? OwnerCode { get; set; }
        public string? OwnerName { get; set; }
        public string? Recommendation { get; set; }
        public DateTime? RatingDateFrom { get; set; }
        public DateTime? RatingDateTo { get; set; }
        public bool? ShowRated { get; set; }
        public DateTime? SubmittedDateFrom { get; set; }
        public DateTime? SubmittedDateTo { get; set; }
    }
}
