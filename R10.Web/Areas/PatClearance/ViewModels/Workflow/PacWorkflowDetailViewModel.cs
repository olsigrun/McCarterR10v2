using R10.Core.Entities.PatClearance;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class PacWorkflowDetailViewModel : PacWorkflow
    {
        [Display(Name = "Trigger")]
        public string Trigger { get; set; }

        [Display(Name = "Trigger Value")]
        public string TriggerValue { get; set; }
    }
}
