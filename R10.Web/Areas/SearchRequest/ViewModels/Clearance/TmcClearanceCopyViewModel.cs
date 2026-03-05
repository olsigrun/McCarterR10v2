using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Clearance.ViewModels
{
    public class TmcClearanceCopyViewModel : TmcClearanceCopyEntity
    {
        public List<TmcQuestionTabViewModel>? TmcQuestionCopyList { get; set; }
    }

    public class TmcClearanceCopyEntity
    {
        public int CopyTmcId { get; set; }

        [Required]
        public string CaseNumber { get; set; }

        [Display(Name = "Case Info")]
        public bool CopyCaseInfo { get; set; }       

        [Display(Name = "Country Information")]
        public bool CopyCountries { get; set; }

        [Display(Name = "Requested Terms")]
        public bool CopyRequestedTerm { get; set; }

        [Display(Name = "Keywords")]
        public bool CopyKeywords { get; set; }

        [Display(Name = "Documents")]
        public bool CopyImages { get; set; }

        public string? CopiedQuestions { get; set; }
    }
}
