using R10.Web.Models.PageViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSPreviewPageViewModel : PageViewModel
    {
        public bool IsPreviewer { get; set; }
        public bool IsFullModify { get; set; }        
    }
}
