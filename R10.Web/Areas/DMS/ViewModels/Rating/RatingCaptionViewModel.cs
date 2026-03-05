using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class RatingCaptionViewModel
    {
        public double MaxRating { get; set; }
        public int RatingCount { get; set; }
        public double RatingStep { get; set; }

        public List<RatingCaption> RatingCaptions {get; set;}
    }

    public class RatingCaption
    {
        public double RatingValue { get; set; }
        public string Rating { get; set; }
    }
}
