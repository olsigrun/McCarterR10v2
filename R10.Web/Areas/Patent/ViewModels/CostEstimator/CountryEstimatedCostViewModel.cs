using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Entities.Patent;

namespace R10.Web.Areas.Patent.ViewModels
{
    public class CountryEstimatedCostViewModel
    {
        public string Country { get; set; }

        public string CountryName { get; set; }

        public string? CaseType { get; set; }

        [Display(Name = "Estimated Cost")]
        public decimal EstimatedCost { get; set; }

        public decimal ConvertedCost { get; set; }
    }
}
