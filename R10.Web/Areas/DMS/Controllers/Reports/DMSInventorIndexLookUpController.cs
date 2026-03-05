using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSInventorIndexLookUpController : DMSReportBaseLookUpController
    {
        public DMSInventorIndexLookUpController(IDisclosureService disclosureService
            , IChildEntityService<Disclosure, DMSKeyword> keywordService
            , IDMSInventorService dmsInventorService
            //, IEntityService<PatInventor> inventorService
            , IPatInventorService inventorService
            , IClientService clientService
            , IAttorneyService attorneyService
            , IEntityService<DMSDisclosureStatus> dmsDisclosureStatus)
        : base(disclosureService, keywordService, dmsInventorService, inventorService, clientService, attorneyService, dmsDisclosureStatus)
        {
            Disclosures = disclosureService.QueryableList.Where(d => dmsInventorService.QueryableList.Any(i => i.DMSId == d.DMSId));
        }
    }
}
