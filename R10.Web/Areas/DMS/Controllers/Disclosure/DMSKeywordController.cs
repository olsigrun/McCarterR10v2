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
using R10.Core.Entities.DMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSKeywordController : BaseController
    {

        private readonly IDisclosureService _disclosureService;
        private readonly IChildEntityService<Disclosure, DMSKeyword> _keywordService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public DMSKeywordController(
                IDisclosureService disclosureService,
                IChildEntityService<Disclosure, DMSKeyword> keywordService,
                IMapper mapper,
                IStringLocalizer<SharedResource> localizer
            )
        {
            _disclosureService = disclosureService;
            _keywordService = keywordService;
            _mapper = mapper;
            _localizer = localizer;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _keywordService.QueryableList.Where(k => k.DMSId == parentId).ProjectTo<KeywordViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        //[Authorize(Policy = DMSAuthorizationPolicy.Inventor)]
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
                    _mapper.Map<List<DMSKeyword>>(updated),
                    _mapper.Map<List<DMSKeyword>>(added),
                    _mapper.Map<List<DMSKeyword>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Keyword has been saved successfully."].ToString() :
                    _localizer["Keywords have been saved successfully."].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        //[Authorize(Policy = DMSAuthorizationPolicy.Inventor)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] KeywordViewModel deleted)
        {
            if (deleted.KwdId > 0)
            {
                await _keywordService.Update(deleted.ParentId, User.GetUserName(), new List<DMSKeyword>(), new List<DMSKeyword>(), new List<DMSKeyword>() { _mapper.Map<DMSKeyword>(deleted) });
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