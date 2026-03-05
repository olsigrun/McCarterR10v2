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
    public class GMMatterTrademarkViewModel : BaseEntity
    {
        public int GMTId { get; set; }
        public int MatId { get; set; }
        public int? TmkId { get; set; }

        [Required]
        [Display(Name = "Our Trademark")]
        public string? RelatedCaseNumber { get; set; }

        [Display(Name = "Country")]
        public string? Country { get; set; }

        [Display(Name = "Sub Case")]
        public string? SubCase { get; set; }

        [Display(Name = "Case Type")]
        public string? CaseType { get; set; }

        [Display(Name = "Trademark Name")]
        public string? Trademark { get; set; }

        [Display(Name = "Application No.")]
        public string? AppNumber { get; set; }

        [Display(Name = "Registration No.")]
        public string? RegNumber { get; set; }

        [Display(Name = "Publication No.")]
        public string? PubNumber { get; set; }

    }
}
