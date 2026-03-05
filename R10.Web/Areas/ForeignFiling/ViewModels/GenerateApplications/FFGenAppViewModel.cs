using R10.Core.Entities.ForeignFiling;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class FFGenAppViewModel : FFDueCountry
    {
        public int InvId { get; set; }
        public int AppId { get; set; }

        public string? CaseNumber { get; set; }

        public string? ParentCountry { get; set; }

        [Display(Name = "Case Type")]
        public string? ParentCaseType { get; set; }

        [Display(Name = "Des Case Type")]
        public string? DesCaseType { get; set; }

        public string? Title { get; set; }

        public string? ClientCode { get; set; }

        [Display(Name = "Application No.")]
        public string? AppNumber { get; set; }

        [Display(Name = "Filing Date")]
        public DateTime? FilDate { get; set; }

        [Display(Name = "Patent No.")]
        public string? PatNumber { get; set; }

        [Display(Name = "Issue Date")]
        public DateTime? IssDate { get; set; }

        [Display(Name = "Close Date")]
        public DateTime? CloseDate { get; set; }
    }

    public enum GenAppOption
    {
        GenApp,
        Exclude
    }
}
