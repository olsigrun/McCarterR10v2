using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class FFInstructionReportViewModel
    {
        public int DueId { get; set; } //DDId
        public string CaseNumber { get; set; }
        public string Country { get; set; }
        public string CountryName { get; set; }
        public string SubCase { get; set; }
        public string CaseType { get; set; }
        public string ApplicationStatus { get; set; }
        public string Title { get; set; }
        public string Abstract { get; set; }

        public string Inventors { get; set; }

        public string ClientCode { get; set; }
        public string ClientName { get; set; }
        public string ClientRef { get; set; }

        public string AppNumber { get; set; }
        public DateTime? FilDate { get; set; }
        public string PatNumber { get; set; }
        public DateTime? IssDate { get; set; }
        public DateTime? ExpDate { get; set; }

        public string ActionDue { get; set; }
        public DateTime DueDate { get; set; }

        public string ClientInstruction { get; set; }
        public DateTime? ClientInstructionDate { get; set; }
        public string DesCountries { get; set; }

        public bool HasPatLicensee { get; set; }
        public bool HasPatProducts { get; set; }

        public string Products { get; set; }
        public List<LicenseeExport> Licensees { get; set; }

        public double PatentScore { get; set; }
    }
}
