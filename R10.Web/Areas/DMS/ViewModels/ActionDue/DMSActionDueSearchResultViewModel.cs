using System;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSActionDueSearchResultViewModel
    {
        public int ActId { get; set; }
        public string DisclosureNumber { get; set; }

        [Display(Name = "Status")]
        public string DisclosureStatus { get; set; }

        [Display(Name = "Action Type")]
        public string ActionType { get; set; }

        [Display(Name = "Base Date")]
        public DateTime BaseDate { get; set; }

        [Display(Name = "Due Date")]
        public DateTime? DueDate { get; set; }

        [Display(Name = "Created By")]
        public string CreatedBy { get; set; }

        [Display(Name = "Updated By")]
        public string UpdatedBy { get; set; }

        [Display(Name = "Date Created")]
        public DateTime? DateCreated { get; set; }

        [Display(Name = "Last Update")]
        public DateTime? LastUpdate { get; set; }

        [Display(Name = "Action Due")]
        public string? ActionDue { get; set; }

        [Display(Name = "Date Taken")]
        public DateTime? DateTaken { get; set; }

    }
}
