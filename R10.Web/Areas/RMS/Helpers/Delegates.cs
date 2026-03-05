using R10.Core;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.Helpers
{
    public static class Delegates
    {
        public delegate DateTime? GetTrademarkRenewalDate(TmkTrademarkRenewalParameters param);
    }
}
