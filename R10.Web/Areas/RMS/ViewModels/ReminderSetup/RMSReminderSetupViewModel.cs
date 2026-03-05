using R10.Core.Entities.RMS;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class RMSReminderSetupViewModel : RMSReminderSetupDetail
    {
        [Display(Name = "Country Name")]
        public string? CountryName { get; set; }
        public string? Description { get; set; }
    }
}
