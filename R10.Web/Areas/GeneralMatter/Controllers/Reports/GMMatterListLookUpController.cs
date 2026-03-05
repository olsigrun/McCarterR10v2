using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Interfaces;
using R10.Core.Interfaces.GeneralMatter;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class GMMatterListLookUpController : GMReportBaseLookUpController
    {
        public GMMatterListLookUpController(
            IParentEntityService<GMArea, GMAreaCountry> gmAreaService,
            IParentEntityService<GMCountry, GMAreaCountry> gmCountryService,
            IGMMatterCountryService matterCountryService,
            IMultipleEntityService<GMMatter, GMMatterAttorney> matterAttorneyService,
            IAttorneyService attorneyRepository,
                IClientService clientService,
                IAgentService agentService,
            IGMMatterService gmMatterService,
            IEntityService<GMMatterStatus> matterStatusService,
            IChildEntityService<GMMatter, GMMatterKeyword> keywordService,
            IProductService productService,
            IChildEntityService<GMMatter, GMProduct> matterProductService
            ) :base(gmAreaService, gmCountryService, matterCountryService, matterAttorneyService, attorneyRepository, clientService, agentService, gmMatterService, matterStatusService, keywordService, productService, matterProductService)
        {
            
        }

        
    }
}