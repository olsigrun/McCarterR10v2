using R10.Core.Identity;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSPreviewViewModel
    {
        public int DMSId { get; set; }
        public int DMSPreviewId { get; set; }
        public CPiEntityType PreviewerType { get; set; }
        public int? PreviewerId { get; set; }
        public string PreviewerName { get; set; }       
        [Display(Name = "Preview Remarks")]
        public string Remarks { get; set; }
        public byte[] tStamp { get; set; }
        public string UserId { get; set; }
    }
}
