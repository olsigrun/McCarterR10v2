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
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatRelatedTrademarkController : BaseController
    {

        protected readonly ICountryApplicationService _countryApplicationService;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public PatRelatedTrademarkController(ICountryApplicationService countryApplicationService,
                                             ITmkTrademarkService trademarkService, IStringLocalizer<SharedResource> localizer)
        {
            _countryApplicationService = countryApplicationService;
            _trademarkService = trademarkService;
            _localizer = localizer;
        }

        public async Task<IActionResult> RelatedTrademarksRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var relatedTrademarks = (await _countryApplicationService.QueryableChildList<PatRelatedTrademark>().Where(rt => rt.AppId == parentId)
                                 .Select(rt => new RelatedTrademarkViewModel
                                 {
                                     RelatedTmkId = rt.RelatedTmkId,
                                     AppId = rt.AppId,
                                     TmkId = rt.TmkId,
                                     RelatedCaseNumber = rt.Trademark.CaseNumber,
                                     Country = rt.Trademark.Country,
                                     SubCase = rt.Trademark.SubCase,
                                     CaseType = rt.Trademark.CaseType,
                                     TrademarkName = rt.Trademark.TrademarkName,
                                     CreatedBy = rt.CreatedBy,
                                     DateCreated = rt.DateCreated,
                                     tStamp = rt.tStamp
                                 }).ToListAsync()).ToDataSourceResult(request);
            return Json(relatedTrademarks);
        }

        public async Task<IActionResult> GetTrademarkList([DataSourceRequest] DataSourceRequest request)
        {
            var result = await _trademarkService.TmkTrademarks.Select(t => new { t.TmkId, t.CaseNumber, t.Country, t.SubCase, t.CaseType, t.TrademarkName,
                                                              CountrySCase=t.Country + (!string.IsNullOrEmpty(t.SubCase) ? "/" : "") + t.SubCase})
                                        .OrderBy(t => t.CaseNumber).ThenBy(t => t.Country).ThenBy(t => t.SubCase).ToDataSourceResultAsync(request);
            return Json(result);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedTrademarksUpdate(int parentId,
            [Bind(Prefix = "updated")]IList<PatRelatedTrademark> updated,
            [Bind(Prefix = "new")]IList<PatRelatedTrademark> added,
            [Bind(Prefix = "deleted")]IList<PatRelatedTrademark> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.AppId = parentId);
                await _countryApplicationService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Related Trademark has been saved successfully."].ToString() :
                    _localizer["Related Trademarks have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedTrademarkDelete([Bind(Prefix = "deleted")] PatRelatedTrademark deleted)
        {
            if (deleted.RelatedTmkId >= 0)
            {
                await _countryApplicationService.UpdateChild(deleted.AppId, User.GetUserName(), new List<PatRelatedTrademark>(), new List<PatRelatedTrademark>(), new List<PatRelatedTrademark>() { deleted });
                return Ok(new { success = _localizer["Related Trademark has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_countryApplicationService.QueryableChildList<PatRelatedTrademark>(), request, property, text, filterType, requiredRelation);
        }
    }
}