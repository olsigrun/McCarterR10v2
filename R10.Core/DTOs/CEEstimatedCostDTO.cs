using Microsoft.EntityFrameworkCore;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Text;

namespace R10.Core.DTOs
{
    [Keyless]
    public class CEEstimatedCostDTO
    {
        public int KeyId { get; set; }

        public string? Country { get; set; }

        public string? CountryName { get; set; }

        public string? CaseType { get; set; }

        [Display(Name = "Estimated Cost")]
        public double EstimatedCost { get; set; }
    }
}
