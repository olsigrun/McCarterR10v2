using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMActionDueMatterInfoViewModel
    {
        public int MatId { get; set; }
        public string?  CaseNumber { get; set; }
        public string?  SubCase { get; set; }
        public string?  MatterType { get; set; }
        public string?  MatterStatus { get; set; }
    }
}
