using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Trademark;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Trademark.Controllers
{

    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkRelatedTrademarkController : BaseController
    {
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public TmkRelatedTrademarkController(ITmkTrademarkService trademarkService, IStringLocalizer<SharedResource> localizer)
        {
            _trademarkService = trademarkService;
            _localizer = localizer;
        }

        public async Task<IActionResult> RelatedTrademarksRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var relatedTrademarks = (await _trademarkService.QueryableChildList<TmkRelatedTrademark>().Where(rt => rt.TmkId == parentId)
                                  .Select(rt => new TmkRelatedTrademarkViewModel
                                  {
                                      RelatedId = rt.RelatedId,
                                      TmkId = rt.TmkId,
                                      RelatedTmkId = rt.RelatedTmkId,
                                      RelatedCaseNumber = rt.RelatedTrademark.CaseNumber,
                                      Country = rt.RelatedTrademark.Country,
                                      SubCase = rt.RelatedTrademark.SubCase,
                                      CaseType = rt.RelatedTrademark.CaseType,
                                      TrademarkStatus = rt.RelatedTrademark.TrademarkStatus,
                                      TrademarkName = rt.RelatedTrademark.TrademarkName,
                                      CreatedBy = rt.CreatedBy,
                                      DateCreated = rt.DateCreated,
                                      tStamp = rt.tStamp
                                  })
                                  .Union(
                                    _trademarkService.QueryableChildList<TmkRelatedTrademark>().Where(rt => rt.RelatedTmkId == parentId)
                                    .Select(rt => new TmkRelatedTrademarkViewModel
                                    {
                                        RelatedId = rt.RelatedId,
                                        TmkId = rt.RelatedTmkId,
                                        RelatedTmkId = rt.TmkId,
                                        RelatedCaseNumber = rt.Trademark.CaseNumber,
                                        Country = rt.Trademark.Country,
                                        SubCase = rt.Trademark.SubCase,
                                        CaseType = rt.Trademark.CaseType,
                                        TrademarkStatus = rt.Trademark.TrademarkStatus,
                                        TrademarkName = rt.Trademark.TrademarkName,
                                        CreatedBy = rt.CreatedBy,
                                        DateCreated = rt.DateCreated,
                                        tStamp = rt.tStamp
                                    }
                                  )).ToListAsync()).ToDataSourceResult(request);
            return Json(relatedTrademarks);
        }

        public async Task<IActionResult> GetTrademarkList([DataSourceRequest] DataSourceRequest request)
        {
            var result = await _trademarkService.TmkTrademarks.Select(t => new { t.TmkId, t.CaseNumber, t.Country, t.SubCase, t.CaseType, t.TrademarkStatus, t.TrademarkName,
                                                              CountrySCase=t.Country + (!string.IsNullOrEmpty(t.SubCase) ? "/" : "") + t.SubCase})
                                        .OrderBy(t => t.CaseNumber).ThenBy(t => t.Country).ThenBy(t => t.SubCase).ToDataSourceResultAsync(request);
            return Json(result);
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedTrademarksUpdate(int parentId,
            [Bind(Prefix = "updated")]IList<TmkRelatedTrademark> updated,
            [Bind(Prefix = "new")]IList<TmkRelatedTrademark> added,
            [Bind(Prefix = "deleted")]IList<TmkRelatedTrademark> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.TmkId = parentId);
                await _trademarkService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Related Trademark has been saved successfully."].ToString() :
                    _localizer["Related Trademarks have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedTrademarkDelete([Bind(Prefix = "deleted")] TmkRelatedTrademark deleted)
        {
            if (deleted.RelatedTmkId >= 0)
            {
                await _trademarkService.UpdateChild(deleted.TmkId, User.GetUserName(), new List<TmkRelatedTrademark>(), new List<TmkRelatedTrademark>(), new List<TmkRelatedTrademark>() { deleted });
                return Ok(new { success = _localizer["Related Trademark has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_trademarkService.QueryableChildList<TmkRelatedTrademark>(), request, property, text, filterType, requiredRelation);
        }
    }
}