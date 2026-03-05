using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.ViewModels.Report
{
    public class GMMatterListReportViewModel: ReportBaseViewModel, IValidatableObject
    {
        public int SortOrder { get; set; }
        public bool PrintRemarks { get; set; }
        public bool PrintImage { get; set; }
        public bool PrintImageDetail { get; set; }
        public bool PrintShowCriteria { get; set; }
        public bool PrintShowCriteriaOnFirstPage { get; set; }
        public string? PrintActions { get; set; }
        public bool PrintOtherParty { get; set; }
        public bool PrintKeywords { get; set; }
        public bool PrintTrademark { get; set; }
        public bool PrintOtherPartyTrademark { get; set; }
        public bool PrintPatent { get; set; }
        public bool PrintOtherPartyPatent { get; set; }
        public bool PrintRelatedCases { get; set; }
        public bool PrintProducts { get; set; }
        public int DateType { get; set; }
        public DateTime? FromDate { get; set; }
        public DateTime? ToDate { get; set; }
        public string? Area { get; set; }
        public string? CaseNumber { get; set; }
        public string? CaseNumbers { get; set; }
        public string? CountryOp { get; set; }
        public string? Countries { get; set; }
        public string? CountryName { get; set; }
        public string? CountryNames { get; set; }
        public string? MatterTypesOp { get; set; }
        public string? MatterTypes { get; set; }
        public string? ActiveSwitch { get; set; }
        public string? MatterStatusesOp { get; set; }
        public string? MatterStatuses { get; set; }
        public string? RespOffice { get; set; }
        public string? RespOffices { get; set; }
        public string? MatterTitle { get; set; }
        public string? MatterTitles { get; set; }
        public string? Client { get; set; }
        public string? Clients { get; set; }
        public string? ClientName { get; set; }
        public string? ClientNames { get; set; }
        public string? Attorney { get; set; }
        public string? Attorneys { get; set; }
        public string? AttorneyName { get; set; }
        public string? AttorneyNames { get; set; }
        public string? Agent { get; set; }
        public string? Agents { get; set; }
        public string? AgentName { get; set; }
        public string? AgentNames { get; set; }
        public string? Product { get; set; }
        public string? Products { get; set; }
        public string? Keyword { get; set; }
        public string? Keywords { get; set; }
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
