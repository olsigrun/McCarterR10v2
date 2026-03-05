using Kendo.Mvc;
using R10.Web.Models.PageViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class InstructionPageViewModel : PageViewModel
    {
        public bool CanSendInstruction { get; set; }
        public SortDescriptor DefaultSort { get; set; }
        public List<FFInstructionTypeActionDueViewModel>? InstructionTypes { get; set; }
    }
}
