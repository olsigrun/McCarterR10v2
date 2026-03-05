using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading.Tasks;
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
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DisclosureLookupController: BaseController
    {
        private readonly IDisclosureService _disclosureService;

        private readonly IClientService _clientService;
        private readonly IAttorneyService _attorneyService;
        private readonly IDMSInventorService _dmsInventorService;
        private readonly IOwnerService _ownerService;

        public DisclosureLookupController(
                IDisclosureService disclosureService, 
                IClientService clientService,
                IAttorneyService attorneyService, 
                IDMSInventorService dmsInventorService,
                IOwnerService ownerService
                )
        {
            _disclosureService = disclosureService;
            _clientService = clientService;
            _attorneyService = attorneyService;
            _dmsInventorService = dmsInventorService;
            _ownerService = ownerService;
        }

        private IQueryable<Disclosure> Disclosures => _disclosureService.QueryableList;

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var disclosures = this.Disclosures;
            if (request.PageSize > 0)
            {
                var list = QueryHelper.BuildQueryablePicklist(disclosures, property, text, filterType, requiredRelation);
                request.Filters.Clear();
                var result = await list.ToDataSourceResultAsync(request);
                result.Data = (result.Data as List<string>).Select(d => new Dictionary<string, string> { { property, d } });
                return Json(result);
            }
            return Json(await QueryHelper.GetPicklistDataAsync(disclosures, property, text, filterType, requiredRelation));
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Disclosures.Select(s => new ClientListViewModel { ClientID = s.Client.ClientID, ClientCode = s.Client.ClientCode, ClientName = s.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        //public async Task<IActionResult> GetOwnerList(string property, string text, FilterType filterType)
        //{
        //    var owners = _ownerService.QueryableList;
        //    var disclosures = this.Disclosures;
        //    owners = owners.Where(o => disclosures.Any(d => d.OwnerID == o.OwnerID));

        //    owners = owners.BuildCriteria(property, text, filterType);
        //    var list = await owners.Select(o => new { OwnerID = o.OwnerID, OwnerCode = o.OwnerCode, OwnerName = o.OwnerName }).OrderBy(o => o.OwnerCode).ToListAsync();
        //    return Json(list);
        //}

        public async Task<IActionResult> GetOwnerList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Disclosures.Select(s => new OwnerListViewModel { OwnerID = s.Owner.OwnerID, OwnerCode = s.Owner.OwnerCode, OwnerName = s.Owner.OwnerName }), request, property, text, filterType, requiredRelation, false);
        }


        //public async Task<IActionResult> GetAttorneyList(string property, string text, FilterType filterType)
        //{
        //    var attorneys = _attorneyService.QueryableList;
        //    var disclosures = this.Disclosures;
        //    attorneys = attorneys.Where(a => disclosures.Any(d => d.AttorneyID == a.AttorneyID));

        //    attorneys = attorneys.BuildCriteria(property, text, filterType);
        //    var list = await attorneys.Select(a => new { AttorneyID = a.AttorneyID, AttorneyCode = a.AttorneyCode, AttorneyName = a.AttorneyName }).ToListAsync();
        //    return Json(list);
        //}

        public async Task<IActionResult> GetAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Disclosures.Select(s => new AttorneyListViewModel { AttorneyID = s.Attorney.AttorneyID, AttorneyCode = s.Attorney.AttorneyCode, AttorneyName = s.Attorney.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public IActionResult GetInventorList(string property, string text, FilterType filterType)
        {
            var dmsInventors = _dmsInventorService.QueryableListWithEntityFilter;                     // this inventor already filtered by disclosures accessible by user

            dmsInventors = dmsInventors.BuildCriteria(property, text, filterType);
            var list = dmsInventors.Select(i => new { InventorID = i.InventorID, Inventor = i.PatInventor.Inventor}).OrderBy(i => i.Inventor).ToList();
            return Json(list);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> CaseNumberSearchValueMapper(string value)
        {
            var result = await _disclosureService.QueryableList.Where(i => i.DisclosureNumber == value)
                .Select(ct => new CaseNumberLookupViewModel { Id = ct.DMSId, CaseNumber = ct.DisclosureNumber }).FirstOrDefaultAsync();
            return Json(result);
        }

    }
}
