using Kendo.Mvc;
using R10.Web.Models.PageViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSInstructionPageViewModel : PageViewModel
    {
        public bool CanSendInstruction { get; set; }
        public SortDescriptor DefaultSort { get; set; }
        public bool IsDecisionManagementUser { get; set; }
    }
}
