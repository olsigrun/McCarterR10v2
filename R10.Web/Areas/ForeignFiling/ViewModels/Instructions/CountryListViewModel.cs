using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class CountryListViewModel
    {
        public CountryListViewModel(string country)
        {
            Country = country;
            All = new List<CountryViewModel>();
            EP = new List<CountryViewModel>();
            WO = new List<CountryViewModel>();
        }

        public string Country { get; set; }
        public List<CountryViewModel> All { get; set; }
        public List<CountryViewModel> EP { get; set; }
        public List<CountryViewModel> WO { get; set; }
    }
}
