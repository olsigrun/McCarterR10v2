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
using R10.Core.Entities.Clearance;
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
using R10.Core.Exceptions;

namespace R10.Web.Areas.Clearance.Controllers
{
    [Area("SearchRequest"), Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
    public class TmcKeywordController : BaseController
    {
        private readonly IChildEntityService<TmcClearance, TmcKeyword> _keywordService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IAuthorizationService _authService;

        public TmcKeywordController(
            IChildEntityService<TmcClearance, TmcKeyword> keywordService,
            IMapper mapper,
            IStringLocalizer<SharedResource> localizer,
            IAuthorizationService authService
            )
        {
            _keywordService = keywordService;
            _mapper = mapper;
            _localizer = localizer;
            _authService = authService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _keywordService.QueryableList.Where(k => k.TmcId == parentId).ProjectTo<KeywordViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        //[Authorize(Policy = SearchRequestAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int parentId,
            [Bind(Prefix = "updated")] IEnumerable<KeywordViewModel> updated,
            [Bind(Prefix = "new")] IEnumerable<KeywordViewModel> added,
            [Bind(Prefix = "deleted")] IEnumerable<KeywordViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                var canUpdate = User.IsAdmin() || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.FullModify)).Succeeded || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.Reviewer)).Succeeded;
                if (!canUpdate)
                    throw new NoRecordPermissionException();

                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.ParentId = parentId);
                await _keywordService.Update(parentId, User.GetUserName(),
                    _mapper.Map<List<TmcKeyword>>(updated),
                    _mapper.Map<List<TmcKeyword>>(added),
                    _mapper.Map<List<TmcKeyword>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Keyword has been saved successfully."].ToString() :
                    _localizer["Keywords have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = SearchRequestAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] KeywordViewModel deleted)
        {
            if (deleted.KwdId > 0)
            {
                var canDelete = User.IsAdmin() || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.FullModify)).Succeeded || (await _authService.AuthorizeAsync(User, SearchRequestAuthorizationPolicy.Reviewer)).Succeeded;
                if (!canDelete)
                    throw new NoRecordPermissionException();

                await _keywordService.Update(deleted.ParentId, User.GetUserName(), new List<TmcKeyword>(), new List<TmcKeyword>(), new List<TmcKeyword>() { _mapper.Map<TmcKeyword>(deleted) });
                return Ok(new { success = _localizer["Keyword has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            return await GetPicklistData(_keywordService.QueryableList, request, property, text, filterType);
        }
    }
}