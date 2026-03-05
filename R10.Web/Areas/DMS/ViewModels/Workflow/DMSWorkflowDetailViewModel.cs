using R10.Core.Entities.DMS;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSWorkflowDetailViewModel : DMSWorkflow
    {
        [Display(Name = "Trigger")]
        public string Trigger { get; set; }

        [Display(Name = "Trigger Value")]
        public string TriggerValue { get; set; }
    }
}
