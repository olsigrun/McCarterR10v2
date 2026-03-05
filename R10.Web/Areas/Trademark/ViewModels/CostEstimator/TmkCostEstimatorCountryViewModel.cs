using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Entities.Trademark;

namespace R10.Web.Areas.Trademark.ViewModels
{
    public class TmkCostEstimatorCountryViewModel:TmkCostEstimatorCountry
    {
        [Display(Name = "Country Name")]
        public string? CountryName { get; set; }
    }
}
