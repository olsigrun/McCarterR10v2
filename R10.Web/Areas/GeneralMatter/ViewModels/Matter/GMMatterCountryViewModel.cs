using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMMatterCountryViewModel : GMMatterCountry
    {
        [Display(Name ="Country Name")]
        public string? CountryName { get; set; }
    }
}
