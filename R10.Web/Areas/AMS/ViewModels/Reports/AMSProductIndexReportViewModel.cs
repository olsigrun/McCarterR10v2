using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSProductIndexReportViewModel
    {
        public int ProductId { get; set; }
        public int AnnID { get; set; }
        public string? Product { get; set; }
        public string? CaseNumber { get; set; }
        public string? Country { get; set; }
        public string? CountryName { get; set; }
        public string? SubCase { get; set; }
        public string? Status { get; set; }
        public string? ClientName { get; set; }
        public string? ClientRef { get; set; }
        public string? Attorney { get; set; }
        public string? Title { get; set; }
        public string? OwnerName { get; set; }
        public string? Products { get; set; }
    }
}
