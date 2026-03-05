using R10.Core.Entities.AMS;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSVATRateSetupViewModel : AMSVATRateDetail
    {
        [Display(Name = "Country Name")]
        public string CountryName { get; set; }
    }
}
