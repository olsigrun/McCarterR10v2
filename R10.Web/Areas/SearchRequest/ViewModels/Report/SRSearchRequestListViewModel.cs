using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Clearance.ViewModels.Report
{
    public class SRSearchRequestListViewModel : ReportBaseViewModel, IValidatableObject
    {
        public int SortOrder { get; set; }
        public string? PrintQuestionnaire { get; set; }
        public string? PrintQuestionnaireText { get; set; }
        public bool PrintCountryInformaiton { get; set; }
        public bool PrintRequestedTerms { get; set; }
        public bool PrintKeywords { get; set; }
        public bool PrintImage { get; set; }
        public bool PrintImageDetail { get; set; }
        public bool PrintRelatedTrademarks { get; set; }
        public bool PrintList { get; set; }
        public bool PrintRemarks { get; set; }
        public bool PrintStatusHistory { get; set; }
        public bool PrintShowCriteria { get; set; }
        public bool PrintShowCriteriaOnFirstPage { get; set; }
        public int DateType { get; set; }
        public DateTime? FromDate { get; set; }
        public DateTime? ToDate { get; set; }
        public string? CaseNumber { get; set; }
        public string? CaseNumbers { get; set; }
        public string? RequestorName { get; set; }
        public string? RequestorNames { get; set; }
        public string? ClearanceStatusesOp { get; set; }
        public string? ClearanceStatuses { get; set; }
        public string? Keyword { get; set; }
        public string? Keywords { get; set; }
        public string? Client { get; set; }
        public string? Clients { get; set; }
        public string? ClientName { get; set; }
        public string? ClientNames { get; set; }
        public string? Attorney { get; set; }
        public string? Attorneys { get; set; }
        public string? AttorneyName { get; set; }
        public string? AttorneyNames { get; set; }
        public string? MarkName { get; set; }
        public string? MarkNames { get; set; }
        IEnumerable<ValidationResult> IValidatableObject.Validate(ValidationContext validationContext)
        {
            List<ValidationResult> res = new List<ValidationResult>();
            if (ToDate != null && FromDate != null && ToDate - FromDate < TimeSpan.FromDays(0))
            {
                ValidationResult mss = new ValidationResult("The To Date should be later than the From Date.");
                res.Add(mss);

            }
            return res;
        }
    }
}
