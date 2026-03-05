using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers.Reports
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PLOpponentIndexReportLookUpController : PatReportBaseLookUpController
    {
        private readonly IRTSService _rtsService;
        private IEntityService<LSDText> _lsdTextService;

        public PLOpponentIndexReportLookUpController(
            IMultipleEntityService<Invention, PatInventorInv> patInventorInvService,
            IMultipleEntityService<PatInventorApp> patInventorAppService,
            IMultipleEntityService<Invention, PatOwnerInv> patOwnerInvService,
            IMultipleEntityService<PatOwnerApp> patOwnerAppService,
            IPatInventorService inventorService,
            IChildEntityService<Invention, PatKeyword> keywordService,
            IParentEntityService<PatArea, PatAreaCountry> patAreaService,
            IInventionService inventionService,
            ICountryApplicationService applicationService,
            IRTSService rtsService,
            IEntityService<LSDText> lsdTextService,
            ISystemSettings<PatSetting> settings,
            IEntityService<PatDisclosureStatus> disclosureStatusService,
            IEntityService<PatApplicationStatus> applicationStatusService,
            IProductService productService
) : base(patInventorInvService, patInventorAppService, patOwnerInvService, patOwnerAppService, inventorService, keywordService, patAreaService, inventionService, applicationService, settings, disclosureStatusService, applicationStatusService, productService)
        {
            _rtsService = rtsService;
            _lsdTextService = lsdTextService;
        }

        public IActionResult GetOpponentList(string property, string text, FilterType filterType)
        {
            string startingText = "Opponent:";
            var texts = _lsdTextService.QueryableList.Where(t=>t.LETEXT.StartsWith(startingText));
            var results = new List<OpponentText>();
            foreach(LSDText t in texts)
            {
                string withoutPrefix = t.LETEXT.Substring(startingText.Length, t.LETEXT.Length - startingText.Length);
                withoutPrefix = withoutPrefix.Contains(";") ? withoutPrefix.Substring(0, withoutPrefix.Length - withoutPrefix.IndexOf(";")-1) : withoutPrefix;
                results.Add(new OpponentText { Opponent = withoutPrefix.Trim() });
            }
            

            return Json(results.Select(t=> new { Opponent = t.Opponent }).Distinct().OrderBy(a=> a.Opponent));
        }

        private class OpponentText
        {
            public string Opponent { get; set; }
        }
    }
}
