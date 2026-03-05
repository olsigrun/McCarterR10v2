using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class LicenseeExport
    {
        [Display(Name = "Licensee")]
        public string Licensee { get; set; } = "";

        [Display(Name = "Licensor")]
        public string Licensor { get; set; } = "";

        [Display(Name = "License No")]
        public string LicenseNo { get; set; } = "";

        [Display(Name = "License Start")]
        public DateTime? LicenseStart { get; set; }

        [Display(Name = "License Expire")]
        public DateTime? LicenseExpire { get; set; }

        public int LicenseRow { get; set; }

        public string LicenseRemarks { get; set; } = "";
    }
}
