using R10.Web.Helpers;
using System;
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
using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.GeneralMatter.Controllers
{

    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessProducts)]
    public class MatterProductController : BaseController
    {

        private readonly IAuthorizationService _authService;
        protected readonly IChildEntityService<GMMatter, GMProduct> _matterProductService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;

        public MatterProductController(
            IAuthorizationService authService, IChildEntityService<GMMatter, GMProduct> matterProductService, IStringLocalizer<SharedResource> localizer, IMapper mapper)
        {
            _authService = authService;
            _matterProductService = matterProductService;
            _localizer = localizer;
            _mapper = mapper;
        }

        public async Task<IActionResult> ProductsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _matterProductService.QueryableList.Where(a => a.MatId == parentId)
                 .ProjectTo<ProductViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }


        [Authorize(Policy = GeneralMatterAuthorizationPolicy.ProductsModify)]
        public async Task<IActionResult> ProductsUpdate(int parentId,
            [Bind(Prefix = "updated")]IList<GMProduct> updated,
            [Bind(Prefix = "new")]IList<GMProduct> added,
            [Bind(Prefix = "deleted")]IList<GMProduct> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                //no delete validation
                var canDelete = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.ProductsCanDelete)).Succeeded;
                if (deleted.Any() && !canDelete)
                    return Forbid("Not authorized.");

                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.MatId = parentId);
                updated.Each(a => a.MatId = parentId);
                await _matterProductService.Update(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Product has been saved successfully."].ToString() :
                    _localizer["Products have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.ProductsCanDelete)]
        public async Task<IActionResult> ProductDelete([Bind(Prefix = "deleted")] ProductViewModel deleted)
        {
            if (deleted.Id > 0)
            {
                var product = _mapper.Map<GMProduct>(deleted);
                await _matterProductService.Update(product.MatId, User.GetUserName(), new List<GMProduct>(), new List<GMProduct>(), new List<GMProduct>() { product });
                return Ok(new { success = _localizer["Product has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_matterProductService.QueryableList, request, property, text, filterType, requiredRelation);
        }
    }
}