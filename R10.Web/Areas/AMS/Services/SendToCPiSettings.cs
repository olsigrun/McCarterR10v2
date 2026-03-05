using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Services
{
    public class SendToCPiSettings
    {
        public string EndpointUrl { get; set; }
        public int TimeoutInSeconds { get; set; }
        public string ErrorNotificationRecipients { get; set; }
        public bool DebugMode { get; set; }
    }
}
