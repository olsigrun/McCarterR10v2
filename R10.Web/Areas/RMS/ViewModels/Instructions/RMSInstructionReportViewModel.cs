using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class RMSInstructionReportViewModel
    {
        public int DueId { get; set; } //DDId
        public string? CaseNumber { get; set; }
        public string? Country { get; set; }
        public string? CountryName { get; set; }
        public string? SubCase { get; set; }
        public string? CaseType { get; set; }
        public string? TrademarkName { get; set; }
        public string? Goods { get; set; }

        public string? ClientCode { get; set; }
        public string? ClientName { get; set; }
        public string? ClientRef { get; set; }

        public string? OwnerName { get; set; }

        public string? RegNumber { get; set; }
        public DateTime? RegDate { get; set; }

        public string? ActionDue { get; set; }
        public DateTime DueDate { get; set; }

        public string? ClientInstructionType { get; set; }
        public string? ClientInstruction { get; set; }
        public DateTime? ClientInstructionDate { get; set; }

        public string? ImageFile { get; set; }

        public bool HasTmkLicensee { get; set; }
        public bool HasTmkProducts { get; set; }
        public string? Products { get; set; }
        public List<LicenseeExport> Licensees { get; set; }
    }
}
