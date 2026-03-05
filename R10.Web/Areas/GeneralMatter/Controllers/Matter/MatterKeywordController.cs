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
using R10.Core.Entities.GeneralMatter;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.GeneralMatter.Controllers.Matter
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class MatterKeywordController : BaseController
    {
        private readonly IChildEntityService<GMMatter, GMMatterKeyword> _matterKeywordService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;

        public MatterKeywordController(IChildEntityService<GMMatter, GMMatterKeyword> matterKeywordService, IStringLocalizer<SharedResource> localizer, IMapper mapper)
        {
            _matterKeywordService = matterKeywordService;
            _localizer = localizer;
            _mapper = mapper;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _matterKeywordService.QueryableList.Where(p => p.MatId == parentId).ProjectTo<KeywordViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int parentId,
            [Bind(Prefix = "updated")]IEnumerable<KeywordViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<KeywordViewModel> added,
            [Bind(Prefix = "deleted")]IEnumerable<KeywordViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _matterKeywordService.Update(parentId, User.GetUserName(),
                    _mapper.Map<List<GMMatterKeyword>>(updated),
                    _mapper.Map<List<GMMatterKeyword>>(added),
                    _mapper.Map<List<GMMatterKeyword>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Keyword has been saved successfully."].ToString() :
                    _localizer["Keywords have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] KeywordViewModel deleted)
        {
            if (deleted.KwdId >= 0)
            {
                await _matterKeywordService.Update(deleted.ParentId, User.GetUserName(), new List<GMMatterKeyword>(), new List<GMMatterKeyword>(), new List<GMMatterKeyword>() { _mapper.Map<GMMatterKeyword>(deleted) });
                return Ok(new { success = _localizer["Keyword has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            return await GetPicklistData(_matterKeywordService.QueryableList, request, property, text, filterType);
        }
    }
}