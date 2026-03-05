using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkRelatedPatentController : BaseController
    {
        private readonly ITmkTrademarkService _trademarkService;
        protected readonly ICountryApplicationService _countryApplicationService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public TmkRelatedPatentController(ITmkTrademarkService trademarkService,
            ICountryApplicationService countryApplicationService, IStringLocalizer<SharedResource> localizer)
        {
            _trademarkService = trademarkService;
            _countryApplicationService = countryApplicationService;
            _localizer = localizer;
        }

        public async Task<IActionResult> RelatedPatentsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = (await _trademarkService.QueryableChildList<PatRelatedTrademark>().Where(a => a.TmkId == parentId)
                 .Select(rt => new RelatedPatentViewModel
                 {
                     RelatedAppId = rt.RelatedTmkId,
                     AppId = rt.AppId,
                     TmkId = rt.TmkId,
                     RelatedCaseNumber = rt.Application.CaseNumber,
                     Country = rt.Application.Country,
                     SubCase = rt.Application.SubCase,
                     CaseType = rt.Application.CaseType,
                     Title = rt.Application.AppTitle,
                     CreatedBy = rt.CreatedBy,
                     DateCreated = rt.DateCreated,
                     tStamp = rt.tStamp
                 }).ToListAsync()).ToDataSourceResult(request);
            return Json(result);
        }

        public async Task<IActionResult> GetApplicationList([DataSourceRequest] DataSourceRequest request)
        {
            var result = await _countryApplicationService.CountryApplications.Select(t => new {
                                t.AppId,  t.CaseNumber, t.Country,  t.SubCase,   t.CaseType,
                                Title = t.AppTitle,
                                CountrySCase = t.Country + (!string.IsNullOrEmpty(t.SubCase) ? "/" : "") + t.SubCase
                            }).OrderBy(t => t.CaseNumber).ThenBy(t => t.Country).ThenBy(t => t.SubCase).ToDataSourceResultAsync(request);
            return Json(result);
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedPatentsUpdate(int parentId, 
            [Bind(Prefix = "updated")]IList<PatRelatedTrademark> updated,
            [Bind(Prefix = "new")]IList<PatRelatedTrademark> added, 
            [Bind(Prefix = "deleted")]IList<PatRelatedTrademark> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.TmkId = parentId);
                await _trademarkService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Related Patent has been saved successfully."].ToString() :
                    _localizer["Related Patents have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedPatentDelete([Bind(Prefix = "deleted")] PatRelatedTrademark deleted)
        {
            if (deleted.RelatedTmkId >= 0)
            {
                await _trademarkService.UpdateChild(deleted.TmkId, User.GetUserName(), new List<PatRelatedTrademark>(), new List<PatRelatedTrademark>(), new List<PatRelatedTrademark>() { deleted });
                return Ok(new { success = _localizer["Related Patent has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_trademarkService.QueryableChildList<PatRelatedTrademark>(), request, property, text, filterType, requiredRelation);
        }

    }
}
