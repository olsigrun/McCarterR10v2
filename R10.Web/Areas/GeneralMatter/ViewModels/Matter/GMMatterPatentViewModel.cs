using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMMatterPatentViewModel : BaseEntity
    {
        public int GMPId { get; set; }
        public int MatId { get; set; }
        public int? InvID { get; set; }
        public int? AppID { get; set; }

        [Required]
        [Display(Name = "Our Patent")]
        public string? RelatedCaseNumber { get; set; }

        //[Display(Name = "Country")]
        //public string? Country { get; set; }

        [Display(Name = "Country")]
        public string? RelatedCountry { get; set; } = "";

        [Display(Name = "Sub Case")]
        public string? SubCase { get; set; } = "";

        [Display(Name = "Case Type")]
        public string? CaseType { get; set; } = "";

        [Display(Name = "Patent")]
        public string? Patent { get; set; }

        [Display(Name = "Application No.")]
        public string? AppNumber { get; set; }

        [Display(Name = "Patent No.")]
        public string? PatNumber { get; set; }

        [Display(Name = "Publication No.")]
        public string? PubNumber { get; set; }

    }

}
