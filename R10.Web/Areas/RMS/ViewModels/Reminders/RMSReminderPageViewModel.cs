using R10.Web.Models.PageViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class RMSReminderPageViewModel : PageViewModel
    {
        public bool CanSendReminder { get; set; }
    }
}
