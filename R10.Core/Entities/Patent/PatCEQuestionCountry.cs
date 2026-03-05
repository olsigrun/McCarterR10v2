using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;

namespace R10.Core.Entities.Patent
{
    public class PatCEQuestionCountry: PatCEQuestionCountryDetail
    {
        public PatCostEstimator? CostEstimator { get; set; }
        public PatCECountryCost? PatCECountryCost { get; set; }
        public PatCECountryCostChild? PatCECountryCostChild { get; set; }
    }

    public class PatCEQuestionCountryDetail : BaseEntity
    {
        [Key]
        public int EntityId { get; set; }
        public int KeyId { get; set; }
        public int CostId { get; set; }
        public int? CCId { get; set; }
        public string? Answer { get; set; }        
    }
}
