using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.Controllers
{
    [Area("RMS"), Authorize(Policy = RMSAuthorizationPolicy.CanAccessSystem)]
    public class TrademarkController : BaseController
    {
        protected readonly ITmkTrademarkService _trademarkService;

        public TrademarkController(ITmkTrademarkService trademarkService)
        {
            _trademarkService = trademarkService;
        }

        public async Task<IActionResult> ProductsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _trademarkService.QueryableChildList<TmkProduct>().Where(a => a.TmkId == parentId).ProjectTo<ProductLatestTopSaleViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> LicenseesRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _trademarkService.QueryableChildList<TmkLicensee>().Where(a => a.TmkId == parentId).ProjectTo<LicenseeViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }
    }
}
