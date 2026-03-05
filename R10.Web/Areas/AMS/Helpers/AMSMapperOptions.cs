using R10.Core.Entities.AMS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Helpers
{
    public class AMSMapperOptions
    {
        public AMSMapperOptions()
        {
        }

        public AMSMapperOptions(bool hasDecisionMgt, bool isDecisionManagementUser, int contactID, bool hasRespOfficeFilter, bool isPatentScoreOn)
        {
            HasDecisionMgt = hasDecisionMgt;
            IsDecisionManagementUser = isDecisionManagementUser;
            ContactID = contactID;
            HasRespOfficeFilter = hasRespOfficeFilter;
            IsPatentScoreOn = isPatentScoreOn;
        }

        public AMSMapperOptions(bool hasDecisionMgt, bool isDecisionManagementUser, int contactID, bool hasRespOfficeFilter, bool isPatentScoreOn, string webLinksBaseUrl)
        {
            HasDecisionMgt = hasDecisionMgt;
            IsDecisionManagementUser = isDecisionManagementUser;
            ContactID = contactID;
            HasRespOfficeFilter = hasRespOfficeFilter;
            IsPatentScoreOn = isPatentScoreOn;
            WebLinksBaseUrl = webLinksBaseUrl;
        }

        public bool HasDecisionMgt { get; set; }
        public bool IsDecisionManagementUser { get; set; }
        public int ContactID { get; set; }
        public bool HasRespOfficeFilter { get; set; }
        public bool IsPatentScoreOn { get; set; }
        public string? WebLinksBaseUrl { get; set; }
    }
}
