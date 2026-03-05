using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class InventionRelatedDisclosureController : BaseController
    {
        private readonly IChildEntityService<Invention, InventionRelatedDisclosure> _relatedDisclosureService;
        private readonly IDisclosureService _disclosureService;
        private readonly IInventionService _inventionService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public InventionRelatedDisclosureController(
            IChildEntityService<Invention, InventionRelatedDisclosure> relatedDisclosureService,
            IDisclosureService disclosureRepository,
            IInventionService inventionService,
            IMapper mapper,
            IStringLocalizer<SharedResource> localizer)
        {        
            _relatedDisclosureService = relatedDisclosureService;
            _disclosureService = disclosureRepository;
            _inventionService = inventionService;
            _mapper = mapper;
            _localizer = localizer;
        }
                
        public async Task<IActionResult> RelatedDisclosureRead([DataSourceRequest] DataSourceRequest request, int invId)
        {
            var result = await _relatedDisclosureService.QueryableList.Where(a => a.InvId == invId).ProjectTo<InventionRelatedDisclosureViewModel>().ToDataSourceResultAsync(request);
            return Json(result);            
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedDisclosureDelete(
            [Bind(Prefix = "deleted")] InventionRelatedDisclosure deleted)
        {
            if (deleted.KeyId > 0)
            {
                await _relatedDisclosureService.Update(deleted.InvId, User.GetUserName(), new List<InventionRelatedDisclosure>(), new List<InventionRelatedDisclosure>(), new List<InventionRelatedDisclosure>() { deleted });
                return Ok(new { success = _localizer["Related disclosure has been deleted successfully."].ToString() });
            }
            return Ok();
        }


        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedDisclosuresUpdate(int invId, 
            [Bind(Prefix = "updated")]IEnumerable<InventionRelatedDisclosureViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<InventionRelatedDisclosureViewModel> added, 
            [Bind(Prefix = "deleted")]IEnumerable<InventionRelatedDisclosureViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _relatedDisclosureService.Update(invId, User.GetUserName(),
                    _mapper.Map<List<InventionRelatedDisclosure>>(updated),
                    _mapper.Map<List<InventionRelatedDisclosure>>(added),
                    _mapper.Map<List<InventionRelatedDisclosure>>(deleted));

                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Related disclosure has been saved successfully."].ToString() :
                    _localizer["Related disclosures have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        private async Task<int> GetDMSId(string disclosureNumber)
        {
            var disclosure = await _disclosureService.QueryableList.Where(d => d.DisclosureNumber == disclosureNumber).FirstOrDefaultAsync();
            return disclosure.DMSId;
        }

        private IQueryable<Invention> Inventions => _inventionService.QueryableList;

        private IQueryable<InventionRelatedDisclosureViewModel> InventionRelatedDisclosures => _relatedDisclosureService.QueryableList
                                    .Where(a => Inventions.Any(i => i.InvId == a.InvId))
                                    .Select(s => new InventionRelatedDisclosureViewModel
                                    {
                                        DisclosureNumber = s.InventionDisclosure.DisclosureNumber,
                                        Recommendation = s.InventionDisclosure.Recommendation,
                                        ClientCode = s.InventionDisclosure.Client.ClientCode,
                                        ClientName = s.InventionDisclosure.Client.ClientName,
                                        DiscTitle = s.InventionDisclosure.DisclosureTitle
                                    });

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            return await GetPicklistData(InventionRelatedDisclosures, request, property, text, filterType);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            IQueryable<ClientListViewModel> clients = InventionRelatedDisclosures.Select(s => new ClientListViewModel { ClientCode = s.ClientCode, ClientName = s.ClientName });

            clients = clients.Distinct().OrderBy(property).BuildCriteria(property, text, filterType);
            return await GetPicklistData(clients, request);
        }

        public async Task<IActionResult> GetDisclosureList([DataSourceRequest] DataSourceRequest request)
        {
            var result = await _disclosureService.QueryableList.Select(d => new
            {
                d.DMSId,
                d.DisclosureNumber,
                d.DisclosureStatus,
                DisclosureDate =d.DisclosureDate.FormatToDisplay(),
                d.Client.ClientCode,
                d.DisclosureTitle,
                d.Recommendation
            })
            .OrderBy(t => t.DisclosureNumber).ToDataSourceResultAsync(request);
            return Json(result.Data);
        }

    }
}