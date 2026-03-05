using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class FFActionCloseReportCriteria
    {
        public string Token { get; set; }
        public Dictionary<int, string> Ids { get; set; }
    }
}
