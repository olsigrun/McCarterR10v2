using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text;

namespace R10.Core.Entities.Trademark
{
    public class TmkCECountryCostChild : BaseEntity
    {
        [Key]
        public int CCId { get; set; }
        public int CostId { get; set; }

        [Required]        
        public string CDescription { get; set; }

        //VALID OPTIONS: (using C# value type names)
        //string | DateTime | DateTime Range | bool | numeric
        [Required]
        public TmkCECostDataType CDataType { get; set; }

        [Display(Name = "Value")]
        public string? CDefaultValue { get; set; }

        [Display(Name = "Alt Value")]
        public string? CAltValue { get; set; }

        [Display(Name = "Operator")]
        public string? COpts { get; set; }

        [Display(Name = "Alt Operator")]
        public string? CAltOpts { get; set; }

        [Display(Name = "Default Cost")]        
        public decimal CCost { get; set; }

        [Display(Name = "Alternate Cost")]
        public decimal CAltCost { get; set; }

        [Display(Name = "Multiplier Cost")]
        public decimal CMultCost { get; set; }

        public int COrderOfEntry { get; set; }

        [Display(Name = "Calculate?")]
        public bool CActiveSwitch { get; set; }

        [Display(Name = "CPI Cost")]
        public bool CCPICost { get; set; }

        [Display(Name = "Currency Type")]
        public string? CurrencyType { get; set; }

        public TmkCECountryCost? TmkCECountryCost { get; set; }
        
        public List<TmkCEQuestionCountry>? TmkCEQuestionCountries { get; set; }

        public CurrencyType? TmkCurrencyType { get; set; }

        [NotMapped]
        public string? CDataTypeDisplay { get; set; }
    }
}