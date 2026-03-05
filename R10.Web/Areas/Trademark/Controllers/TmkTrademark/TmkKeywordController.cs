using R10.Web.Helpers;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkKeywordController : BaseController
    {
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public TmkKeywordController(
            ITmkTrademarkService trademarkService,
            IMapper mapper,
            IStringLocalizer<SharedResource> localizer
            )
        {
            _trademarkService = trademarkService;
            _mapper = mapper;
            _localizer = localizer;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _trademarkService.QueryableChildList<TmkKeyword>().Where(k => k.TmkId == parentId).ProjectTo<KeywordViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int parentId, 
            [Bind(Prefix = "updated")]IEnumerable<KeywordViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<KeywordViewModel> added, 
            [Bind(Prefix = "deleted")]IEnumerable<KeywordViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.ParentId = parentId);
                await _trademarkService.UpdateChild(parentId, User.GetUserName(),
                    _mapper.Map<List<TmkKeyword>>(updated),
                    _mapper.Map<List<TmkKeyword>>(added),
                    _mapper.Map<List<TmkKeyword>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Keyword has been saved successfully."].ToString() :
                    _localizer["Keywords have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] KeywordViewModel deleted)
        {
            if (deleted.KwdId >= 0)
            {
                await _trademarkService.UpdateChild(deleted.ParentId, User.GetUserName(), new List<TmkKeyword>(), new List<TmkKeyword>(), new List<TmkKeyword>() { _mapper.Map<TmkKeyword>(deleted) });
                return Ok(new { success = _localizer["Keyword has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            return await GetPicklistData(_trademarkService.QueryableChildList<TmkKeyword>(), request, property, text, filterType);
        }
    }
}
