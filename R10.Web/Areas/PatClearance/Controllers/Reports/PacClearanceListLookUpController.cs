using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R10.Core.Entities.PatClearance;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.PatClearance.Controllers.Reports
{
    [Area("PatClearance"), Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
    public class PacClearanceListLookUpController : PacReportBaseLookUpController
    {
        public PacClearanceListLookUpController(
                IAttorneyService attorneyRepository,
                IClientService clientService,
                IPacClearanceService clearanceService,                
                IEntityService<PacClearanceStatus> statusService,
                IChildEntityService<PacClearance, PacKeyword> keywordService,
                //IEntityService<PatInventor> inventorService,
                IPatInventorService inventorService,
                IPacInventorService pacInventorService
            ) : base(attorneyRepository, clientService, clearanceService, statusService, keywordService, inventorService, pacInventorService)
        {
        }
    }
}
