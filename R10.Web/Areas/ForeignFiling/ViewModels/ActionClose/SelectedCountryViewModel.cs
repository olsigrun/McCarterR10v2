using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class SelectedCountryViewModel
    {
        public string Country { get; set; }
        public string CountryName { get; set; }
        public string Source { get; set; }

        [Display(Name = "Generated?")]
        public bool IsGenerated { get; set; }
    }
}
