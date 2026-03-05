using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMCostTrackingMatterInfoViewModel
    {
        public int MatId { get; set; }
        public string CaseNumber { get; set; }
        public string SubCase { get; set; }
        public string MatterTitle { get; set; }
        public string MatterType { get; set; }
        public string MatterStatus { get; set; }
        public DateTime? EffectiveOpenDate { get; set; }
        public DateTime? TerminationEndDate { get; set; }
        public int AgentID { get; set; }
        public string AgentName { get; set; }
        public string AgentCode { get; set; }
    }
}
