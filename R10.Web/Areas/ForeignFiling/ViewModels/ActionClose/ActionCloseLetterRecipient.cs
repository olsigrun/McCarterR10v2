using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class ActionCloseLetterRecipient
    {
        public string EntityType { get; set; } //Client : Agent
        public string EntityCode { get; set; }
        public string ContactName { get; set; }
    }
}
