using Kendo.Mvc.UI;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.Helpers
{
    public class InstructionDataSourceRequest
    {
        public bool IsPaging { get; set; }
        public int Total { get; set; }
        public int[]? Ids { get; set; }
    }
}
