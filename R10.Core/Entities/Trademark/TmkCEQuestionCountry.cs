using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;

namespace R10.Core.Entities.Trademark
{
    public class TmkCEQuestionCountry: TmkCEQuestionCountryDetail
    {
        public TmkCostEstimator? CostEstimator { get; set; }
        public TmkCECountryCost? TmkCECountryCost { get; set; }
        public TmkCECountryCostChild? TmkCECountryCostChild { get; set; }
    }

    public class TmkCEQuestionCountryDetail : BaseEntity
    {
        [Key]
        public int EntityId { get; set; }
        public int KeyId { get; set; }
        public int CostId { get; set; }
        public int? CCId { get; set; }
        public string? Answer { get; set; }        
    }
}
