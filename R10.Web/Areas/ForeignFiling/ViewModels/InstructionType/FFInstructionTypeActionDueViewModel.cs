using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class FFInstructionTypeActionDueViewModel
    {
        public string ActionType { get; set; }
        public string InstructionType { get; set; }
        public string ClientDescription { get; set; }
        public bool GetCountries { get; set; }
    }
}
