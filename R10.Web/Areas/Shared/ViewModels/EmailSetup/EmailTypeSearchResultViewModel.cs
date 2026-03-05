using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.Shared.ViewModels
{
    public class EmailTypeSearchResultViewModel
    {
        public int EmailTypeId { get; set; }

        public string? Name { get; set; }

        public string? Description { get; set; }

        [Display(Name = "Notification Type")]
        public string? ContentTypeDescription { get; set; }

        public string? Template { get; set; }
    }
}
