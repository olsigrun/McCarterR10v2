using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatKeywordController : BaseController
    {
        private readonly IChildEntityService<Invention, PatKeyword> _keywordService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public PatKeywordController(IChildEntityService<Invention, PatKeyword> keywordService,
                                    IMapper mapper,
                                    IStringLocalizer<SharedResource> localizer)
        {
            _keywordService = keywordService;
            _mapper = mapper;
            _localizer = localizer;
        }
                
        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {          
            var result = await _keywordService.QueryableList.Where(k => k.InvId == parentId).ProjectTo<KeywordViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));            
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int parentId, 
            [Bind(Prefix = "updated")]IEnumerable<KeywordViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<KeywordViewModel> added, 
            [Bind(Prefix = "deleted")]IEnumerable<KeywordViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _keywordService.Update(parentId, User.GetUserName(),
                    _mapper.Map<List<PatKeyword>>(updated),
                    _mapper.Map<List<PatKeyword>>(added),
                    _mapper.Map<List<PatKeyword>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Keyword has been saved successfully."].ToString() :
                    _localizer["Keywords have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] KeywordViewModel deleted)
        {
            if (deleted.KwdId >= 0)
            {
                await _keywordService.Update(deleted.ParentId, User.GetUserName(), new List<PatKeyword>(), new List<PatKeyword>(), new List<PatKeyword>() { _mapper.Map<PatKeyword>(deleted) });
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