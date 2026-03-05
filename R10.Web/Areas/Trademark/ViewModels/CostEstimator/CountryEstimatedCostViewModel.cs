using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Entities.Trademark;

namespace R10.Web.Areas.Trademark.ViewModels
{
    public class CountryEstimatedCostViewModel
    {
        public string Country { get; set; }

        public string CountryName { get; set; }

        [Display(Name = "Estimated Cost")]
        public decimal EstimatedCost { get; set; }

        public decimal ConvertedCost { get; set; }
    }
}
