using R10.Core.Entities.DMS;
using System;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSActionDueDetailViewModel : DMSActionDueDetail
    {
        [Display(Name = "Disclosure Status")]
        public string? DisclosureStatus { get; set; }

        [Display(Name = "Disclosure Date")]
        public DateTime? DisclosureDate { get; set; }

        [Display(Name = "Responsible Attorney")]
        public string? ResponsibleCode { get; set; }

        [Display(Name = "Attorney Name")]
        public string? ResponsibleName { get; set; }

        public bool CanModifyAttorney { get; set; } = true;
        
        public DetailPagePermission? DMSActionPagePermission { get; set; }               // action has different permission setting than the main disclosure record
    }
}
