using R10.Core.Entities;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.Shared.ViewModels
{
    public class FormIFWActionMapViewModel : BaseEntity
    {
        [Key]
        public int MapHdrId { get; set; }

        public int DocTypeId { get; set; }

        [Display(Name = "Auto-Generate Action?")]
        public bool IsGenActionDE { get; set; }

        [Display(Name = "Compare Action?")]
        public bool IsCompareDE { get; set; }

        [Display(Name = "IFW Document Type")]
        public string? DocDesc { get; set; }
    }
}
