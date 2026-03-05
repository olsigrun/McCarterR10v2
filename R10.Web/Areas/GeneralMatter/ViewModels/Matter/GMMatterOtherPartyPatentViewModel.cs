using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMMatterOtherPartyPatentViewModel : BaseEntity
    {
        public int GMOPPId { get; set; }
        public int MatId { get; set; }

        [Required]
        [Display(Name = "Country")]
        public string? Country { get; set; }

        [Required]
        [Display(Name = "Other Party's Patent")]
        public string? OtherPartyPatent { get; set; }

        [Display(Name = "Application No.")]
        public string? AppNumber { get; set; }

        [Display(Name = "Patent No.")]
        public string? PatNumber { get; set; }

        [Display(Name = "Publication No.")]
        public string? PubNumber { get; set; }

        [Display(Name = "Filing Date")]
        public DateTime? FilDate { get; set; }

        [Display(Name = "Issue Date Date")]
        public DateTime? IssDate { get; set; }

        [Display(Name = "Publication Date")]
        public DateTime? PubDate { get; set; }
    }

}
