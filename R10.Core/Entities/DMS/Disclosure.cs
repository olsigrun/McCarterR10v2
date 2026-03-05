using R10.Core.DTOs;
using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Core.Entities.DMS
{
    public class Disclosure: DisclosureDetail
    {
        public DMSDisclosureStatus? DMSDisclosureStatus { get; set; }
        public Client? Client { get; set; }
        public Owner? Owner { get; set; }
        public Attorney? Attorney { get; set; }

        public List<DMSInventor>? Inventors { get; set; }        
        public List<DMSKeyword>? Keywords { get; set; }
        public List<DMSReview>? Reviews { get; set; }
        public List<DMSPreview>? Previews { get; set; }
        public List<DMSValuation>? Valuations { get; set; }

        public List<DMSActionDue>? ActionDues { get; set; }

        public List<DMSQuestion>? DMSQuestions { get; set; }

        public List<DMSDiscussion>? Discussions { get; set; }

        public List<DMSDisclosureStatusHistory>? DMSDisclosureStatusesHistory { get; set; }
        public List<DMSRecommendationHistory>? DMSRecommendationsHistory { get; set; }
        //public List<DMSImage>? Images { get; set; }
        public List<PatInventorDMSAward>? Awards { get; set; }

        //public List<DMSAbstract> Abstracts { get; set; }          // per Carlo, DMS only has 1 abstract field (not multiple)
        public List<InventionRelatedDisclosure>? InventionRelatedDisclosures { get; set; }

        public List<DisclosureRelatedDisclosure>? DisclosureRelatedDisclosures { get; set; }
        public List<DisclosureRelatedDisclosure>? DisclosureRelateds { get; set; }

        public DMSAverageRatingDTO? AverageRating { get; set; }

        [NotMapped]
        public string? CopyOptions { get; set; }
    }

    public class DisclosureDetail : BaseEntity
    {
        [Key]
        public int DMSId { get; set; }

        [Required, StringLength(25)]
        [Display(Name = "Disclosure Number")]
        public string? DisclosureNumber { get; set; }

        [Required]
        [Display(Name = "Disclosure Title")]
        [StringLength(255)]
        public string? DisclosureTitle { get; set; }

        [Required, StringLength(20)]
        [Display(Name = "Disclosure Status")]
        public string? DisclosureStatus { get; set; }

        [Display(Name = "Status Date")]
        public DateTime? DisclosureStatusDate { get; set; }

        //[Required]
        [Display(Name = "Disclosure Date")]
        public DateTime? DisclosureDate { get; set; }

        public int? ClientID { get; set; }             

        public int? OwnerID { get; set; }
                                
        public int? AttorneyID { get; set; }  
        
        public string? Abstract { get; set; }

        public string? Remarks { get; set; }

        public DateTime? SubmittedDate { get; set; }

        public DateTime? AuthorizedDate { get; set; }

        public string? Recommendation { get; set; }

        public DateTime? RecommendationDate { get; set; }

        public string? RemarksPlus { get; set; }

        public int? PacId { get; set; }

        //For esignature
        public int? SignatureFileId { get; set; }
    }
}
