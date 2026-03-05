using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class PacClearanceCopyDisclosureViewModel : PacClearanceCopyDisclosureEntity
    {
        public List<PacQuestionTabViewModel>? PacQuestionCopyList { get; set; }
    }

    public class PacClearanceCopyDisclosureEntity
    {
        public int CopyPacId { get; set; }

        //[Required]
        //public string CaseNumber { get; set; }

        //[Required]
        //[Display(Name = "Disclosure Title")]
        //[StringLength(255)]
        //public string DisclosureTitle { get; set; }

        [Display(Name = "Case Info")]
        public bool CopyCaseInfo { get; set; }

        [Display(Name = "Keywords")]
        public bool CopyKeywords { get; set; }
    }
}
