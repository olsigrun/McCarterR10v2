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
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Entities.DMS;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSRelatedDisclosureController : BaseController
    {
        private readonly IDisclosureService _disclosureService;
        private readonly IChildEntityService<Disclosure, DisclosureRelatedDisclosure> _relatedDisclosureService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public DMSRelatedDisclosureController(
                IDisclosureService disclosureService, 
                IChildEntityService<Disclosure, DisclosureRelatedDisclosure> relatedDisclosureService, 
                IStringLocalizer<SharedResource> localizer
                )
        {
            _disclosureService = disclosureService;
            _relatedDisclosureService = relatedDisclosureService;
            _localizer = localizer;
        }

        public async Task<IActionResult> RelatedDisclosuresRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var relatedDisclosures = (await _relatedDisclosureService.QueryableList.Where(ri => ri.DMSId == parentId)
                                 .Select(ri => new DisclosureRelatedDisclosureViewModel
                                 {
                                     RelatedId = ri.RelatedId,
                                     DMSId = ri.DMSId,
                                     RelatedDMSId = ri.RelatedDMSId,
                                     RelatedDisclosureNumber = ri.RelatedDisclosure.DisclosureNumber,
                                     DisclosureTitle = ri.RelatedDisclosure.DisclosureTitle,
                                     DisclosureStatus = ri.RelatedDisclosure.DisclosureStatus,
                                     DisclosureDate = ri.RelatedDisclosure.DisclosureDate,
                                     CreatedBy = ri.CreatedBy,
                                     DateCreated = ri.DateCreated,
                                     tStamp = ri.tStamp
                                 }).ToListAsync()).ToDataSourceResult(request);

            return Json(relatedDisclosures);
        }

        //[Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedDisclosuresUpdate(int parentId,
            [Bind(Prefix = "updated")] IList<DisclosureRelatedDisclosure> updated,
            [Bind(Prefix = "new")] IList<DisclosureRelatedDisclosure> added,
            [Bind(Prefix = "deleted")] IList<DisclosureRelatedDisclosure> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.DMSId = parentId);
                await _relatedDisclosureService.Update(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Related Disclosure has been saved successfully."].ToString() :
                    _localizer["Related Disclosures have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        //[Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedDisclosureDelete([Bind(Prefix = "deleted")] DisclosureRelatedDisclosure deleted)
        {
            if (deleted.RelatedDMSId >= 0)
            {
                await _relatedDisclosureService.Update(deleted.DMSId, User.GetUserName(), new List<DisclosureRelatedDisclosure>(), new List<DisclosureRelatedDisclosure>(), new List<DisclosureRelatedDisclosure>() { deleted });
                return Ok(new { success = _localizer["Related Disclosure has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        private IQueryable<Disclosure> Disclosures => _disclosureService.QueryableList;
        private IQueryable<DisclosureRelatedDisclosureViewModel> DisclosureRelatedDisclosures => _relatedDisclosureService.QueryableList
                                    .Where(a => Disclosures.Any(i => i.DMSId == a.DMSId))
                                    .Select(s => new DisclosureRelatedDisclosureViewModel
                                    {
                                        RelatedDisclosureNumber = s.RelatedDisclosure.DisclosureNumber,
                                        DisclosureTitle = s.RelatedDisclosure.DisclosureTitle,
                                        DisclosureStatus = s.RelatedDisclosure.DisclosureStatus,
                                        DisclosureDate = s.RelatedDisclosure.DisclosureDate
                                    });

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(DisclosureRelatedDisclosures, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetDisclosureList([DataSourceRequest] DataSourceRequest request)
        {
            var result = await _disclosureService.QueryableList
                                .Select(i => new {
                                    i.DMSId,
                                    i.DisclosureNumber,
                                    i.DisclosureTitle,
                                    i.DisclosureStatus,
                                    i.DisclosureDate,
                                    DisclosureNumberTitle = i.DisclosureNumber + (!string.IsNullOrEmpty(i.DisclosureTitle) ? " - " : "") + i.DisclosureTitle
                                })
                               .OrderBy(i => i.DisclosureNumber).ThenBy(i => i.DisclosureTitle).ToDataSourceResultAsync(request);

            return Json(result);
        }

    }
}
