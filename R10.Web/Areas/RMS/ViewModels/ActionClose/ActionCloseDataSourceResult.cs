using Kendo.Mvc.UI;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class ActionCloseDataSourceResult : DataSourceResult
    {
        public Dictionary<int, string> Ids { get; set; }
    }
}
