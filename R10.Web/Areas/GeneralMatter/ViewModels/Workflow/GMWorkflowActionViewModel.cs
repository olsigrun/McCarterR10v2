using R10.Core.Entities.GeneralMatter;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMWorkflowActionViewModel : GMWorkflowAction
    {
        [Required, Display(Name = "Action Type")]
        public string? ActionType { get; set; }

        [Required, Display(Name = "Action Value")]
        public string? ActionValue { get; set; }
    }
}
