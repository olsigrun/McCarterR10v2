using R10.Web.Helpers;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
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
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Trademark.Controllers
{

    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessProducts)]
    public class TmkProductController : BaseController
    {

        private readonly IAuthorizationService _authService;
        protected readonly ITmkTrademarkService _trademarkService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;

        public TmkProductController(
            IAuthorizationService authService, ITmkTrademarkService trademarkService, IStringLocalizer<SharedResource> localizer, IMapper mapper)
        {
            _authService = authService;
            _trademarkService = trademarkService;
            _localizer = localizer;
            _mapper = mapper;
        }

        public async Task<IActionResult> ProductsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _trademarkService.QueryableChildList<TmkProduct>().Where(a => a.TmkId == parentId)
                            .ProjectTo<ProductViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }


        [Authorize(Policy = TrademarkAuthorizationPolicy.ProductsModify)]
        public async Task<IActionResult> ProductsUpdate(int parentId,
            [Bind(Prefix = "updated")]IList<TmkProduct> updated,
            [Bind(Prefix = "new")]IList<TmkProduct> added,
            [Bind(Prefix = "deleted")]IList<TmkProduct> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                //no delete validation
                var canDelete = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.ProductsCanDelete)).Succeeded;
                if (deleted.Any() && !canDelete)
                    return Forbid("Not authorized.");

                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.TmkId = parentId);
                updated.Each(a => a.TmkId = parentId);
                await _trademarkService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Product has been saved successfully."].ToString() :
                    _localizer["Products have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.ProductsCanDelete)]
        public async Task<IActionResult> ProductDelete([Bind(Prefix = "deleted")] ProductViewModel deleted)
        {
            if (deleted.Id > 0)
            {
                var product = _mapper.Map<TmkProduct>(deleted);
                await _trademarkService.UpdateChild(product.TmkId, User.GetUserName(), new List<TmkProduct>(), new List<TmkProduct>(), new List<TmkProduct>() { product });
                return Ok(new { success = _localizer["Product has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_trademarkService.QueryableChildList<TmkProduct>(), request, property, text, filterType, requiredRelation);
        }
    }
}