using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DisclosureCopyViewModel : DisclosureCopyEntity
    {
        public List<DMSQuestionTabViewModel>? DMSQuestionCopyList { get; set; }
    }

    public class DisclosureCopyEntity
    {
        public int CopyDMSId { get; set; }

        [Required]
        public string CaseNumber { get; set; }


        [Display(Name = "Case Info")]
        public bool CopyCaseInfo { get; set; } = true;

        [Display(Name = "Inventors")]
        public bool CopyInventors { get; set; } = true;

        [Display(Name = "Summary of Invention")]
        public bool CopyAbstract { get; set; } = true;

        [Display(Name = "Remarks")]
        public bool CopyRemarks { get; set; } = true;

        [Display(Name = "Keywords")]
        public bool CopyKeywords { get; set; } = true;

        [Display(Name = "Documents")]
        public bool CopyImages { get; set; } = true;

        public string? CopiedQuestions { get; set; }
    }
}
