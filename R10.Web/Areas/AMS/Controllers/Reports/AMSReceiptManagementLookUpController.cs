using Microsoft.AspNetCore.Mvc;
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
    public class AMSReceiptManagementLookUpController : AMSReportBaseLookUpController
    {
        public AMSReceiptManagementLookUpController(IAMSDueService amsDueService,
            ClaimsPrincipal user,
            IMultipleEntityService<PatOwnerApp> patOwnerAppService,
            IChildEntityService<AMSMain, AMSProduct> amsProductService
            ) : base(amsDueService, user, patOwnerAppService, amsProductService)
        {

        }
    }
}