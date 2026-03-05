using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Controllers.Reports
{
    public class AMSPaymentConfirmationLookUpController : AMSReportBaseLookUpController
    {
        public AMSPaymentConfirmationLookUpController(IAMSDueService amsDueService,
            ClaimsPrincipal user,
            IMultipleEntityService<PatOwnerApp> patOwnerAppService,
            IChildEntityService<AMSMain, AMSProduct> amsProductService
            ) : base(amsDueService, user, patOwnerAppService, amsProductService)
        {
            AMSProjections = _amsDueService.ProjectionList.Where(d => d.CPIPaymentDate != null && (d.PaymentType.StartsWith("Ann") || d.PaymentType.Equals("Working")));
        }
    }
}
