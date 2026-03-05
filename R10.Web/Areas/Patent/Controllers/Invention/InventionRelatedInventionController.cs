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
    public class InventionRelatedInventionController : BaseController
    {
        private readonly IInventionService _inventionService;
        private readonly IChildEntityService<Invention, InventionRelatedInvention> _relatedInventionService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public InventionRelatedInventionController(IInventionService inventionService, IChildEntityService<Invention, InventionRelatedInvention> relatedInventionService, IStringLocalizer<SharedResource> localizer)
        {
            _inventionService = inventionService;
            _relatedInventionService = relatedInventionService;
            _localizer = localizer;
        }

        public async Task<IActionResult> RelatedInventionsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var relatedInventions = (await _relatedInventionService.QueryableList.Where(ri => ri.InvId == parentId)
                                 .Select(ri => new InventionRelatedInventionViewModel
                                 {
                                     RelatedId = ri.RelatedId,
                                     InvId = ri.InvId,
                                     RelatedInvId = ri.RelatedInvId,
                                     RelatedCaseNumber = ri.RelatedInvention.CaseNumber,
                                     InvTitle = ri.RelatedInvention.InvTitle,
                                     DisclosureStatus = ri.RelatedInvention.DisclosureStatus,
                                     DisclosureDate = ri.RelatedInvention.DisclosureDate,
                                     CreatedBy = ri.CreatedBy,
                                     DateCreated = ri.DateCreated,
                                     tStamp = ri.tStamp
                                 }).ToListAsync());

            var relatedInventions2 = (await _relatedInventionService.QueryableList.Where(ri => ri.RelatedInvId == parentId)
                                 .Select(ri => new InventionRelatedInventionViewModel
                                 {
                                     RelatedId = ri.RelatedId,
                                     InvId = ri.RelatedInvId,
                                     RelatedInvId = ri.InvId,
                                     RelatedCaseNumber = ri.Invention.CaseNumber,
                                     InvTitle = ri.Invention.InvTitle,
                                     DisclosureStatus = ri.Invention.DisclosureStatus,
                                     DisclosureDate = ri.Invention.DisclosureDate,
                                     CreatedBy = ri.CreatedBy,
                                     DateCreated = ri.DateCreated,
                                     tStamp = ri.tStamp
                                 }).ToListAsync());
            relatedInventions.AddRange(relatedInventions2);

            var relatedInventionsAll = relatedInventions.ToDataSourceResult(request);
            return Json(relatedInventionsAll);
        }

        public async Task<IActionResult> GetInventionList([DataSourceRequest] DataSourceRequest request)
        {
            var result = await _inventionService.QueryableList
                                .Select(i => new {
                                    i.InvId, 
                                    i.CaseNumber, 
                                    i.InvTitle, 
                                    i.DisclosureStatus, 
                                    i.DisclosureDate,
                                    CaseNumberTitle = i.CaseNumber+ (!string.IsNullOrEmpty(i.InvTitle) ? " - " : "") + i.InvTitle
                                })
                               .OrderBy(i => i.CaseNumber).ThenBy(i => i.InvTitle).ToDataSourceResultAsync(request);

            return Json(result);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedInventionsUpdate(int parentId,
            [Bind(Prefix = "updated")] IList<InventionRelatedInvention> updated,
            [Bind(Prefix = "new")] IList<InventionRelatedInvention> added,
            [Bind(Prefix = "deleted")] IList<InventionRelatedInvention> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.InvId = parentId);
                await _relatedInventionService.Update(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Related Invention has been saved successfully."].ToString() :
                    _localizer["Related Inventions have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedInventionDelete([Bind(Prefix = "deleted")] InventionRelatedInvention deleted)
        {
            if (deleted.RelatedInvId >= 0)
            {
                await _relatedInventionService.Update(deleted.InvId, User.GetUserName(), new List<InventionRelatedInvention>(), new List<InventionRelatedInvention>(), new List<InventionRelatedInvention>() { deleted });
                return Ok(new { success = _localizer["Related Invention has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        private IQueryable<Invention> Inventions => _inventionService.QueryableList;
        //private IQueryable<InventionRelatedInventionViewModel> InventionRelatedInventions => _relatedInventionService.QueryableList
        //                            .Where(a => Inventions.Any(i => i.InvId == a.InvId))
        //                            .Select(s => new InventionRelatedInventionViewModel
        //                            {
        //                                RelatedCaseNumber = s.RelatedInvention.CaseNumber,
        //                                InvTitle = s.RelatedInvention.InvTitle,
        //                                DisclosureStatus = s.RelatedInvention.DisclosureStatus,
        //                                DisclosureDate = s.RelatedInvention.DisclosureDate
        //                            });

        private IQueryable<InventionRelatedInventionViewModel> InventionRelatedInventions => _relatedInventionService.QueryableList
                            .Where(a => Inventions.Any(i => i.InvId == a.RelatedInvId))
                            .Select(s => new InventionRelatedInventionViewModel
                            {
                                RelatedCaseNumber = s.RelatedInvention.CaseNumber,
                                InvTitle = s.RelatedInvention.InvTitle,
                                DisclosureStatus = s.RelatedInvention.DisclosureStatus,
                                DisclosureDate = s.RelatedInvention.DisclosureDate
                            }).Union(

            _relatedInventionService.QueryableList
                            .Where(a => Inventions.Any(i => i.InvId == a.InvId))
                            .Select(s => new InventionRelatedInventionViewModel
                            {
                                RelatedCaseNumber = s.Invention.CaseNumber,
                                InvTitle = s.Invention.InvTitle,
                                DisclosureStatus = s.Invention.DisclosureStatus,
                                DisclosureDate = s.Invention.DisclosureDate
                            })
            );

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(InventionRelatedInventions, request, property, text, filterType, requiredRelation);
        }
    }
}