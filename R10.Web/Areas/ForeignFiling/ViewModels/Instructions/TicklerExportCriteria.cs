using Kendo.Mvc;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class TicklerExportCriteria
    {
        public int[] Ids { get; set; }
        public SortDescriptor Sort { get; set; }
        //public bool IncludeServiceFee { get; set; }
    }
}
