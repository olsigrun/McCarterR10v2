using R10.Core.Entities.PatClearance;
using R10.Web.Areas.Shared.ViewModels;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class PacClearanceDetailViewModel : PacClearanceDetail
    {
        public string? ClientCode { get; set; }
        public string? ClientName { get; set; }

        [NotMapped]
        public List<PacQuestionTabViewModel>? PacQuestionTabList { get; set; }

        public bool? IsActive { get; set; }

        public string? AttorneyCode { get; set; }
        public string? AttorneyName { get; set; }

        [NotMapped]
        public List<StepperStatusViewModel>? StatusStepperList { get; set; }
        
    }

}