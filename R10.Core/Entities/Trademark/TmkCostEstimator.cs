using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Core.Entities.Trademark
{
    public class TmkCostEstimator: TmkCostEstimatorDetail
    {     
        public List<TmkCostEstimatorCountry>? TmkCostEstimatorCountries { get; set; }        
        public TmkTrademark? BaseTmkTrademark { get; set; }
        public TmkDueDate? TmkDueDate { get; set; }
        public List<TmkCEQuestionCountry>? TmkCEQuestionCountries { get; set; }
        public List<TmkCEQuestionGeneral>? TmkCEQuestionGenerals { get; set; }

        [NotMapped]
        public string? CopyOptions { get; set; }
    }

    public class TmkCostEstimatorDetail : BaseEntity
    {
        [Key]
        public int KeyId { get; set; }

        [StringLength(60)]
        [Display(Name = "Cost Estimator Name")]
        [Required]
        public string Name { get; set; }        

        //0 = Patent; 1 = PCT National Phase; 2 = EPO Validation
        public int? ApplicationType { get; set; }

        public int? TmkId { get; set; }        
        public int? DDId { get; set; }

        [Display(Name = "Projected Filing Date")]
        public DateTime? ProjectedFilDate { get; set; }
       
        public string? Remarks { get; set; }

        [StringLength(450)]
        public string? UserId { get; set; }

        [Display(Name = "Estimated Cost")]
        public decimal EstimatedCost { get; set; }
    }
}
