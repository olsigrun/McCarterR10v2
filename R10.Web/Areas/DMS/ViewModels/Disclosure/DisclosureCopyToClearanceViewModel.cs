using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DisclosureCopyClearanceViewModel : DisclosureCopyClearanceEntity
    {
        public List<DMSQuestionTabViewModel>? DMSQuestionCopyList { get; set; }
    }

    public class DisclosureCopyClearanceEntity
    {
        public int CopyDMSId { get; set; }

        //[Required]
        //public string CaseNumber { get; set; }

        [Display(Name = "Case Info")]
        public bool CopyCaseInfo { get; set; }

        [Display(Name = "Keywords")]
        public bool CopyKeywords { get; set; }
    }
}
