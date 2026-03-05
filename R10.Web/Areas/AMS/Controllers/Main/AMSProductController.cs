using R10.Web.Helpers;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Controllers.Main
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.CanAccessProducts)]
    public class AMSProductController : BaseController
    {
        private readonly IAuthorizationService _authService;
        protected readonly IChildEntityService<AMSMain, AMSProduct> _amsProductService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;

        public AMSProductController(
            IAuthorizationService authService, IChildEntityService<AMSMain, AMSProduct> amsProductService, IStringLocalizer<SharedResource> localizer, IMapper mapper)
        {
            _authService = authService;
            _amsProductService = amsProductService;
            _localizer = localizer;
            _mapper = mapper;
        }

        public async Task<IActionResult> ProductsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _amsProductService.QueryableList.Where(a => a.AnnID == parentId)
                 .ProjectTo<ProductViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }


        [Authorize(Policy = AMSAuthorizationPolicy.ProductsModify)]
        public async Task<IActionResult> ProductsUpdate(int parentId,
            [Bind(Prefix = "updated")] IList<AMSProduct> updated,
            [Bind(Prefix = "new")] IList<AMSProduct> added,
            [Bind(Prefix = "deleted")] IList<AMSProduct> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                //no delete validation
                var canDelete = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.ProductsCanDelete)).Succeeded;
                if (deleted.Any() && !canDelete)
                    return Forbid("Not authorized.");

                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.AnnID = parentId);
                updated.Each(a => a.AnnID = parentId);
                await _amsProductService.Update(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Product has been saved successfully."].ToString() :
                    _localizer["Products have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = AMSAuthorizationPolicy.ProductsCanDelete)]
        public async Task<IActionResult> ProductDelete([Bind(Prefix = "deleted")] ProductViewModel deleted)
        {
            if (deleted.Id > 0)
            {
                var product = _mapper.Map<AMSProduct>(deleted);
                await _amsProductService.Update(product.AnnID, User.GetUserName(), new List<AMSProduct>(), new List<AMSProduct>(), new List<AMSProduct>() { product });
                return Ok(new { success = _localizer["Product has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetProductList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_amsProductService.QueryableList.Select(p => new { ProductId = p.ProductId, ProductName = p.Product.ProductName }), request, property, text, filterType, requiredRelation, false);
        }
    }
}
