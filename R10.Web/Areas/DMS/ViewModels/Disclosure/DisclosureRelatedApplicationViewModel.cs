using System;
using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DisclosureRelatedApplicationViewModel
    {
        //public int DMSRelatedId { get; set; }

        //public int DMSId { get; set; }

        public int AppId { get; set; }
        public string CaseNumber { get; set; }
        public string Country { get; set; }
        public string SubCase { get; set; }
        public string CaseType { get; set; }

        [Display(Name = "Application Status")]
        public string ApplicationStatus { get; set; }

        public string AppNumber { get; set; }
        public DateTime? FilDate { get; set; }

        public string PatNumber { get; set; }
        public DateTime? IssDate { get; set; }

        //public DisclosureApplicationDetailViewModel ApplicationDetail { get; set; }
    }

    //public class DisclosureApplicationDetailViewModel
    //{
    //    public int AppId { get; set; }
    //    public string CaseNumber { get; set; }
    //    public string Country { get; set; }
    //    public string SubCase { get; set; }
    //    public string CaseType { get; set; }

    //    [Display(Name = "Application Status")]
    //    public string ApplicationStatus { get; set; }

    //    public string AppNumber { get; set; }
    //    public DateTime? FilDate { get; set; }

    //    public string PatNumber { get; set; }
    //    public DateTime? IssDate { get; set; }

    //}
}
