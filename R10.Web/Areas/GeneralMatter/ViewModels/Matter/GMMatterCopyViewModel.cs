using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMMatterCopyViewModel
    {
        public int CopyMatId { get; set; }

        [Required]
        public string? CaseNumber { get; set; }

        [Display(Name = "Sub Case")]
        public string? SubCase { get; set; }


        [Display(Name = "Case Info")]
        public bool CopyCaseInfo { get; set; } = true;

        [Display(Name = "Countries")]
        public bool CopyCountries { get; set; } = true;

        [Display(Name = "Attorneys")]
        public bool CopyAttorney { get; set; } = true;

        [Display(Name = "Other Parties")]
        public bool CopyOtherParties { get; set; } = true;

        [Display(Name = "Trademarks")]
        public bool CopyTrademarks { get; set; } = true;

        [Display(Name = "Patents")]
        public bool CopyPatents { get; set; } = true;

        [Display(Name = "Keywords")]
        public bool CopyKeywords { get; set; } = true;

        [Display(Name = "Documents")]
        public bool CopyImages { get; set; } = true;

        [Display(Name = "Related Cases")]
        public bool CopyRelatedCases { get; set; } = true;

        [Display(Name = "Products")]
        public bool CopyProducts { get; set; } = true;

    }
}
