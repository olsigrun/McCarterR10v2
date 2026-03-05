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
using R10.Core.Entities.PatClearance;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.PatClearance.Controllers
{
    [Area("PatClearance"), Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
    public class PacKeywordController : BaseController
    {
        private readonly IChildEntityService<PacClearance, PacKeyword> _keywordService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IAuthorizationService _authService;

        public PacKeywordController(IChildEntityService<PacClearance, PacKeyword> keywordService,
                                    IMapper mapper,
                                    IStringLocalizer<SharedResource> localizer,
                                    IAuthorizationService authService)
        {
            _keywordService = keywordService;
            _mapper = mapper;
            _localizer = localizer;
            _authService = authService;
        }
                
        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {          
            var result = await _keywordService.QueryableList.Where(k => k.PacId == parentId).ProjectTo<KeywordViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));            
        }

        //[Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int parentId, 
            [Bind(Prefix = "updated")]IEnumerable<KeywordViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<KeywordViewModel> added, 
            [Bind(Prefix = "deleted")]IEnumerable<KeywordViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                var canUpdate = User.IsAdmin() || (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.FullModify)).Succeeded || (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.Reviewer)).Succeeded;
                if (!canUpdate)
                    throw new NoRecordPermissionException();

                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _keywordService.Update(parentId, User.GetUserName(),
                    _mapper.Map<List<PacKeyword>>(updated),
                    _mapper.Map<List<PacKeyword>>(added),
                    _mapper.Map<List<PacKeyword>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Keyword has been saved successfully."].ToString() :
                    _localizer["Keywords have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        //[Authorize(Policy = PatentClearanceAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] KeywordViewModel deleted)
        {
            if (deleted.KwdId >= 0)
            {
                var canDelete = User.IsAdmin() || (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.FullModify)).Succeeded || (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.Reviewer)).Succeeded;
                if (!canDelete)
                    throw new NoRecordPermissionException();

                await _keywordService.Update(deleted.ParentId, User.GetUserName(), new List<PacKeyword>(), new List<PacKeyword>(), new List<PacKeyword>() { _mapper.Map<PacKeyword>(deleted) });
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