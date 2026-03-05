using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Services
{
    public class ReportSettings
    {
        public string ReportServiceUrl { get; set; }
        public string ReportDeployServiceUrls { get; set; }
        public bool UseNtlmAuthentication { get; set; }
        public string UserName { get; set; }
        public string Password { get; set; }
        public string Domain { get; set; }
        public string ClientFolder { get; set; }
        public string ClientApiUrl { get; set; }
        public int MaxFileSizeInMB { get; set; }
        public string ReportServerDomain { get; set; }

    }
}
