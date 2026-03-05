using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;
using R9.Core.Entities.DMS;
using R9.Core.Identity;
using R9.Core.Queries.DMS;

namespace R9.Web.Areas.DMS.ViewModels
{
    public class DMSReviewerViewModel_old 
    {
        public int ReviewerDMSID { get; set; }
        public int DMSId { get; set; }
        public string UserId { get; set; }
        public int RatingID { get; set; }
        public string RatingDescription { get; set; }
        public DateTime? RatingDate { get; set; }
        public string Remarks { get; set; }
        public string CreatedBy { get; set; }
        public string UpdatedBy { get; set; }
        public DateTime? DateCreated { get; set; }
        public DateTime? LastUpdate { get; set; }
        public byte[] tStamp { get; set; }
    }
}
