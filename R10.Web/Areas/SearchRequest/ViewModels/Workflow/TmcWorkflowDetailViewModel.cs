using R10.Core.Entities.Clearance;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.Clearance.ViewModels
{
    public class TmcWorkflowDetailViewModel : TmcWorkflow
    {
        [Display(Name = "Trigger")]
        public string Trigger { get; set; }

        [Display(Name = "Trigger Value")]
        public string TriggerValue { get; set; }
    }
}
