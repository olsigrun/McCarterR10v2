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
    public class GMMatterOtherPartyTrademarkViewModel : BaseEntity
    {
        public int GMOPTId { get; set; }
        public int MatId { get; set; }

        [Required]
        [Display(Name = "Country")]
        public string? Country { get; set; }

        [Required]
        [Display(Name = "Other Party's Trademark")]
        public string? OtherPartyTrademark { get; set; }

        [Display(Name = "Application No.")]
        public string? AppNumber { get; set; }

        [Display(Name = "Registration No.")]
        public string? RegNumber { get; set; }

        [Display(Name = "Publication No.")]
        public string? PubNumber { get; set; }

        [Display(Name = "Filing Date")]
        public DateTime? FilDate { get; set; }

        [Display(Name = "Registration Date")]
        public DateTime? RegDate { get; set; }

        [Display(Name = "Publication Date")]
        public DateTime? PubDate { get; set; }
    }

}
