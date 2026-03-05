namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSDecisionManagementConflictReportViewModel
    {
        public int DueID { get; set; }
        public string? CPIClient { get; set; }
        public string? ClientName { get; set; }
        public string? ClientRef { get; set; }
        public string? CPIClientCode { get; set; }
        public string? CaseNumber { get; set; }
        public string? Country { get; set; }
        public string? CountryName { get; set; }
        public string? SubCase { get; set; }
        public string? CPICaseType { get; set; }
        public string? CPIStatus { get; set; }
        public string? CPITitle { get; set; }
        public string? AnnuityNoDue { get; set; }
        public DateTime? CPIExpireDate { get; set; }
        public DateTime? AnnuityDueDate { get; set; }
        public string? AnnuityCostFlag { get; set; }
        public decimal TotalCost { get; set; }
        public List<AMSInstrxDecisionMgtViewModel>? Instructions { get; set; }
    }
}
