using R10.Core.Entities.RMS;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class RMSDueDocUploadLogViewModel : RMSDueDocUploadLog
    {
        [Display(Name = "Document")]
        public string? DocName { get; set; }

        [Display(Name = "Description")]
        public string? DocDescription { get; set; }
    }
}
