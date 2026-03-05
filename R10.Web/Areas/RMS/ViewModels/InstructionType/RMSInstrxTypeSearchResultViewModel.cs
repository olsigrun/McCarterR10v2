using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class RMSInstrxTypeSearchResultViewModel
    {
        public int InstructionId { get; set; }
        public int InstrxTypeActionId { get; set; }
        public string InstructionType { get; set; }
        public string Description { get; set; }
        public string ClientDescription { get; set; }
        public Int16 OrderOfDisplay { get; set; }
        public bool InUse { get; set; }
        public bool Remind { get; set; }
        public bool HideToClient { get; set; }
        public bool CloseAction { get; set; }
        public bool SendToAgent { get; set; }
        public byte[] tStamp { get; set; }
    }
}
