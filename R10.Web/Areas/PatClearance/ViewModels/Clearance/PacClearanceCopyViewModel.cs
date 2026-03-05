using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class PacClearanceCopyViewModel : PacClearanceCopyEntity
    {
        public List<PacQuestionTabViewModel>? PacQuestionCopyList { get; set; }
    }

    public class PacClearanceCopyEntity
    {
        public int CopyPacId { get; set; }

        [Required]
        public string CaseNumber { get; set; }

        [Display(Name = "Case Info")]
        public bool CopyCaseInfo { get; set; }

        [Display(Name = "Keywords")]
        public bool CopyKeywords { get; set; }

        [Display(Name = "Documents")]
        public bool CopyImages { get; set; }

        public string? CopiedQuestions { get; set; }
    }
}
