using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.DMS.ViewModels
{
    public class DisclosureRemarksViewModel
    {
        public int DMSId { get; set; }
        public string Remarks { get; set; }
        public byte[] tStamp { get; set; }
    }
}
