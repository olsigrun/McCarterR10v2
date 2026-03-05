using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.DMS.ViewModels
{
    public class DMSRecommendationViewModel_old
    {
        public int DMSId { get; set; }
        public int RecommendationID { get; set; }
        public string Recommendation { get; set; }
        public byte[] tStamp { get; set; }
    }
}
