using R10.Web.Models.PageViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class FFReminderPageViewModel : PageViewModel
    {
        public bool CanSendReminder { get; set; }
    }
}
