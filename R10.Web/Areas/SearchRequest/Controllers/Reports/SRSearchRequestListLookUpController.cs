using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R10.Core.Entities.Clearance;
using R10.Core.Interfaces;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Clearance.Controllers.Reports
{
    [Area("SearchRequest"), Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
    public class SRSearchRequestListLookUpController : SRReportBaseLookUpController
    {
        public SRSearchRequestListLookUpController(
                IAttorneyService attorneyRepository,
                IClientService clientService,
                ITmcClearanceService clearanceService,
                IChildEntityService<TmcClearance, TmcKeyword> keywordService,
                IEntityService<TmcClearanceStatus> statusService
            ) : base(attorneyRepository, clientService, clearanceService, keywordService, statusService)
        {
        }
    }
}
