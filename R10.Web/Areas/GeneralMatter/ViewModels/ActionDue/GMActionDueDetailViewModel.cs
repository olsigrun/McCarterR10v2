using R10.Core.Entities.GeneralMatter;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMActionDueDetailViewModel : GMActionDueDetail
    {
        [Display(Name = "Matter Type")]
        public string?  MatterType { get; set; }

        [Display(Name = "Status")]
        public string?  MatterStatus { get; set; }

        [Display(Name = "Responsible Attorney")]
        public string?  ResponsibleCode { get; set; }

        [Display(Name = "Attorney Name")]
        public string?  ResponsibleName { get; set; }

        public bool CanModifyAttorney { get; set; } = true;

        public string?  RespOffice { get; set; }
        public string?  CopyOptions { get; set; }

        public bool CanVerifyAction { get; set; } = false;
        public bool ShowVerifyAction { get; set; } = false;
        public int? ActionTypeID { get; set; }
    }
}
