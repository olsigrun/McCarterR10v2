using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMCostTrackingDetailViewModel: GMCostTrackDetail
    {
        [Display(Name = "Matter Type")]
        public string? MatterType { get; set; }

        [Display(Name = "Matter Status")]
        public string? MatterStatus { get; set; }

        [Display(Name = "Title")]
        public string? MatterTitle { get; set; }

        [Display(Name = "Effective Open Date")]
        public DateTime? EffectiveOpenDate { get; set; }

        [Display(Name = "Termination/End Date")]
        public DateTime? TerminationEndDate { get; set; }

        [Display(Name = "Agent")]
        public string? AgentCode { get; set; }

        [Display(Name = "Agent Name")]
        public string? AgentName { get; set; }

        public bool CanModifyAgent { get; set; } = true;

        public string? RespOffice { get; set; }
        public string? CopyOptions { get; set; }
        public string? BillingAttorneyCode { get; set; }

        [Display(Name = "Billing Attorney Name")]
        public string? BillingAttorneyName { get; set; }
        [Display(Name = "Billing User Name")]
        public string? BillingUserName { get; set; }
    }
}
