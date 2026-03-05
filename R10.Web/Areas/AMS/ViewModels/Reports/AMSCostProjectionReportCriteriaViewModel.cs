using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSCostProjectionReportCriteriaViewModel: ReportBaseViewModel,IValidatableObject
    {
        public string? token { get; set; }
        public int SortOrder { get; set; }
        [Required]
        public DateTime? FromDate { get; set; }
        [Required]
        public DateTime? ToDate { get; set; }
        IEnumerable<ValidationResult> IValidatableObject.Validate(ValidationContext validationContext)
        {
            List<ValidationResult> res = new List<ValidationResult>();
            if (ToDate - FromDate > TimeSpan.FromDays(366))
            {
                ValidationResult mss = new ValidationResult("The date range should be within one year.");
                res.Add(mss);

            }
            if (ToDate - FromDate < TimeSpan.FromDays(0))
            {
                ValidationResult mss = new ValidationResult("The To Date should be later than the From Date.");
                res.Add(mss);

            }
            return res;
        }
        public string? CaseNumber { get; set; }
        public string? Client { get; set; }
        public string? Attorney { get; set; }
        public string? Owner { get; set; }
        public string? CaseNumbers { get; set; }
        public string? Clients { get; set; }
        public string? Attorneys { get; set; }
        public string? Owners { get; set; }
        public string? CountryOp { get; set; }
        public string? Country { get; set; }
        public string? Countries { get; set; }
        public string? ClientInstructions { get; set; }
        public string? ActiveSwitch { get; set; }
        public bool IncludeServiceFee { get; set; }
        public bool IncludeVAT { get; set; }
        public bool IncludeFamily { get; set; }
        public bool PrintLicenses { get; set; }
        public bool PrintShowCriteria { get; set; }
        public bool PrintShowCriteriaOnFirstPage { get; set; }
        public string? RespOffice { get; set; }
        public string? RespOffices { get; set; }
        public string? Product { get; set; }
        public string? Products { get; set; }
    }
}
