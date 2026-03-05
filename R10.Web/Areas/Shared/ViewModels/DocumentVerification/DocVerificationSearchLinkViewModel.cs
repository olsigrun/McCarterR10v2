using R10.Core.DTOs;
using R10.Core.Entities;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.Shared.ViewModels
{
    public class DocVerificationSearchLinkViewModel : GSSearchDTO
    {
        public bool IsActRequired { get; set; }
        public string? Responsible { get; set; }

        [Display(Name = "Responsible")]
        public string[]? Responsibles { get; set; }
    }

    public class DocVerificationSearchFieldViewModel
    {
        public int KeyId { get; set; }
        public int EntryOrder { get; set; }
        public string? System { get; set; }
        public string? FieldLabel { get; set; }
        public bool IsEnabled { get; set; }
    }
}
