using R10.Core.Entities.RMS;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class RMSReminderSetupDocViewModel : RMSReminderSetupDoc
    {
        [Display(Name = "Name")]
        public string? DocName { get; set; }

        [Display(Name = "Description")]
        public string? DocDescription { get; set; }
    }
}
