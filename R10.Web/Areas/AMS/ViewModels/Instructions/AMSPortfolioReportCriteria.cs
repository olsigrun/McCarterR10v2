using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSPortfolioReportCriteria : TicklerExportCriteria
    {
        public string Token { get; set; }
        public bool FamilyLayout { get; set; }
    }
}
