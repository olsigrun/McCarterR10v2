using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DisclosureRelatedInventionViewModel
    {
        
        public int DMSRelatedId { get; set; }

        public int InvId { get; set; }

        public int DMSId { get; set; }

        public string CaseNumber { get; set; }

        [Display(Name = "Disclosure Status")]
        public string DisclosureStatus { get; set; }

        public string Owner { get; set; }

        [Display(Name = "Attorney 1")]
        public string Attorney1 { get; set; }

        [Display(Name = "Attorney 2")]
        public string Attorney2 { get; set; }

        [Display(Name = "Attorney 3")]
        public string Attorney3 { get; set; }

        [Display(Name = "Title")]
        public string InvTitle { get; set; }
    }
}
