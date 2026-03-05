using R10.Web.Models.PageViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSReviewPageViewModel : PageViewModel
    {
        public bool IsReviewer { get; set; }
        public bool IsFullModify { get; set; }
        public List<DMSRatingViewModel> Ratings { get; set; }
    }
}
