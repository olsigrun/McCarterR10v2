using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class CountryViewModel
    {
        public string Country { get; set; }
        public string CountryName { get; set; }
        public bool Selected { get; set; }
        public bool Disabled { get; set; }
        public bool Generated { get; set; }
    }
}
