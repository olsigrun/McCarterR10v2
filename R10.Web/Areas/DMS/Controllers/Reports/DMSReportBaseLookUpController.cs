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
    public class DMSReportBaseLookUpController : Microsoft.AspNetCore.Mvc.Controller
    {
        protected readonly IDisclosureService _disclosureService;
        private readonly IChildEntityService<Disclosure, DMSKeyword> _keywordService;
        private readonly IDMSInventorService _dmsInventorService;
        //protected readonly IEntityService<PatInventor> _inventorService;
        protected readonly IPatInventorService _inventorService;
        private readonly IClientService _clientService;
        private readonly IAttorneyService _attorneyService;
        private readonly IEntityService<DMSDisclosureStatus> _dmsDisclosureStatus;

        protected IQueryable<Disclosure> Disclosures;

        public DMSReportBaseLookUpController(IDisclosureService disclosureService
            , IChildEntityService<Disclosure, DMSKeyword> keywordService
            , IDMSInventorService dmsInventorService
            //, IEntityService<PatInventor> inventorService
            , IPatInventorService inventorService
            , IClientService clientService
            , IAttorneyService attorneyService
            , IEntityService<DMSDisclosureStatus> dmsDisclosureStatus)
        {
            _disclosureService = disclosureService;
            _keywordService = keywordService;
            _dmsInventorService = dmsInventorService;
            _inventorService = inventorService;
            _clientService = clientService;
            _attorneyService = attorneyService;
            _dmsDisclosureStatus = dmsDisclosureStatus;

            Disclosures = _disclosureService.QueryableList;
        }

        public async Task<IActionResult> GetDisclosureNumberList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var disclosures = Disclosures;
            var result = disclosures.Where(c => c.DisclosureNumber.StartsWith(text == null ? "" : text)).Select(c => new { DisclosureNumber = c.DisclosureNumber }).OrderBy(c => c.DisclosureNumber).Distinct();

            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var clients = _clientService.QueryableList.Where(c=> Disclosures.Any(d=>d.ClientID==c.ClientID));
            if (property.Equals("ClientCode"))
            {
                var result = clients.Where(c => c.ClientCode.StartsWith(text == null ? "" : text)).Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientCode).Distinct();
                if (request.PageSize > 0)
                {
                    request.Filters.Clear();
                    return Json(await result.ToDataSourceResultAsync(request));
                }

                var list = await result.ToListAsync();
                return Json(list);
            }
            else
            {
                var result = clients.Where(c => c.ClientName.StartsWith(text == null ? "" : text)).Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientName).Distinct();
                if (request.PageSize > 0)
                {
                    request.Filters.Clear();
                    return Json(await result.ToDataSourceResultAsync(request));
                }

                var list = await result.ToListAsync();
                return Json(list);
            }
        }

        public async Task<IActionResult> GetAttorneyList(string property, string text, FilterType filterType)
        {
            var attorneys = _attorneyService.QueryableList.Where(c => Disclosures.Any(d => d.AttorneyID == c.AttorneyID));

            if (property.Equals("AttorneyCode"))
                return Json(await attorneys.Select(c => new { AttorneyID = c.AttorneyID, AttorneyCode = c.AttorneyCode, AttorneyName = c.AttorneyName }).OrderBy(c => c.AttorneyCode).ToListAsync());
            else
                return Json(await attorneys.Select(c => new { AttorneyID = c.AttorneyID, AttorneyCode = c.AttorneyCode, AttorneyName = c.AttorneyName }).OrderBy(c => c.AttorneyName).ToListAsync());
        }

        public async Task<IActionResult> GetDisStatusList(string property, string text, FilterType filterType)
        {
            var disclosureStatus = _disclosureService.DisclosureStatuses.Where(s=> Disclosures.Any(d=>d.DisclosureStatus==s.DisclosureStatus));

            return Json(await disclosureStatus.Select(c => new { Status = c.DisclosureStatus }).OrderBy(c => c.Status).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetInventorList(string property, string text, FilterType filterType)
        {
            var inventors = _inventorService.QueryableList.Where(c => _dmsInventorService.QueryableList.Any(d => Disclosures.Any(disc=>disc.DMSId==d.DMSId&&d.InventorID == c.InventorID)));

            return Json(await inventors.Select(c => new { InventorID = c.InventorID, Inventor = c.Inventor }).OrderBy(c => c.Inventor).ToListAsync());
        }

        public async Task<IActionResult> GetKeywordList(string property, string text, FilterType filterType)
        {
            var keywords = _keywordService.QueryableList.Where(k=> Disclosures.Any(d=>d.DMSId==k.DMSId));

            return Json(await keywords.Select(c => new { Keyword = c.Keyword }).OrderBy(c => c.Keyword).Distinct().ToListAsync());
        }

    }
}
