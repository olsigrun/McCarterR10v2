using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;
using R10.Web.Areas.Shared.ViewModels;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMMatterSearchResultViewModel
    {
        public int MatId { get; set; }

        public string? CaseNumber { get; set; }

        [Display(Name = "Sub Case")]
        public string? SubCase { get; set; }

        [Display(Name = "Matter Type")]
        public string? MatterType { get; set; }

        [Display(Name = "Matter Status")]
        public string? MatterStatus { get; set; }

        [Display(Name = "Title")]
        public string? MatterTitle { get; set; }

        [Display(Name = "LabelClient")]
        public string? ClientCode { get; set; }

        [Display(Name = "Countries")]
        public string? Countries { get; set; }
    }

    #region Export
    public class GMMatterSearchResultExportViewModel
    {
        public int MatId { get; set; }
        public string? CaseNumber { get; set; }
        public string? SubCase { get; set; }
        public string? MatterType { get; set; }
        public string? MatterStatus { get; set; }
        public string? MatterTitle { get; set; }
        public string? ClientCode { get; set; }
        public string? ClientName { get; set; }
        public string? ClientRef { get; set; }
        public string? AgentName { get; set; }
        public string? AgentRef { get; set; }
        public DateTime? EffectiveOpenDate { get; set; }
        public DateTime? TerminationEndDate { get; set; }
        public string? ResultRoyalty { get; set; }
        public string? AgreementType { get; set; }
        public string? Extent { get; set; }
        public List<ActionDueExportViewModel>? ActionDues { get; set; }
        public string? NextActionDues { get; set; }
        public List<string>? AllCountries { get; set; }
        public string? Countries { get; set; }
        public List<string>? AllAttorneys { get; set; }
        public string? Attorneys { get; set; }        
        public string? ProjectName { get; set; }
        public string? Program { get; set; }
        public bool? IsNDA { get; set; }
        public bool? IsAmendment { get; set; }
        public string? OtherReferenceNumber { get; set; }
        public string? CreatedBy { get; set; }
        public string? UpdatedBy { get; set; }
        public DateTime? DateCreated { get; set; }
        public DateTime? LastUpdate { get; set; }

    }

    public class GMMatterSearchResultExportOutputViewModel
    {
        [Display(Name = "LabelCaseNumber")]
        public string? CaseNumber { get; set; }

        [Display(Name = "Sub Case")]
        public string? SubCase { get; set; }

        [Display(Name = "Matter Type")]
        public string? MatterType { get; set; }

        [Display(Name = "Matter Status")]
        public string? MatterStatus { get; set; }

        [Display(Name = "Title")]
        public string? MatterTitle { get; set; }

        [Display(Name = "LabelClient")]
        public string? ClientCode { get; set; }

        [Display(Name = "LabelClientName")]
        public string? ClientName { get; set; }

        [Display(Name = "LabelClientRef")]
        public string? ClientRef { get; set; }

        [Display(Name = "LabelAgentName")]
        public string? AgentName { get; set; }

        [Display(Name = "Agent Reference")]
        public string? AgentRef { get; set; }

        [Display(Name = "Effective Open Date")]
        public DateTime? EffectiveOpenDate { get; set; }

        [Display(Name = "Termination/End Date")]
        public DateTime? TerminationEndDate { get; set; }

        [Display(Name = "Result/Royalty Description")]
        public string? ResultRoyalty { get; set; }

        [Display(Name = "Agreement")]
        public string? AgreementType { get; set; }

        [Display(Name = "Extent")]
        public string? Extent { get; set; }

        [Display(Name = "Countries")]
        public string? Countries { get; set; }

        [Display(Name = "Attorneys")]
        public string? Attorneys { get; set; }

        [Display(Name = "Next Action Due")]
        public string? NextActionDues { get; set; }

        [Display(Name = "Project Name")]
        public string? ProjectName { get; set; }

        [Display(Name = "Program")]
        public string? Program { get; set; }

        [Display(Name = "NDA")]
        public bool? IsNDA { get; set; }

        [Display(Name = "Amendment")]
        public bool? IsAmendment { get; set; }

        [Display(Name = "Other Reference No.")]
        public string? OtherReferenceNumber { get; set; }

        [Display(Name = "Created By")]
        public string? CreatedBy { get; set; }

        [Display(Name = "Updated By")]
        public string? UpdatedBy { get; set; }

        [Display(Name = "Date Created")]
        public DateTime? DateCreated { get; set; }

        [Display(Name = "Last Update")]
        public DateTime? LastUpdate { get; set; }
    }
    #endregion
}
