using R10.Core.Entities;
using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Patent.ViewModels
{
    public class TerminalDisclaimerViewModel: PatTerminalDisclaimer
    {
        [Display(Name = "Case Number")]
        public string? RelatedCaseNumber { get; set; }

        [Display(Name = "Sub Case")]
        public string? SubCase { get; set; }

        [Display(Name = "Case Type")]
        public string? CaseType { get; set; }

        [Display(Name = "Title")]
        public string? AppTitle { get; set; }

        [Display(Name = "Issue Date")]
        public DateTime? IssDate { get; set; }

        public bool ActiveSwitch { get; set; } = true;
    }


}
