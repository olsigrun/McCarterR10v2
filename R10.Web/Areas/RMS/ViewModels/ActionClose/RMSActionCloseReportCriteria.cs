using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class RMSActionCloseReportCriteria
    {
        public string Token { get; set; }
        public Dictionary<int, string> Ids { get; set; }
    }
}
