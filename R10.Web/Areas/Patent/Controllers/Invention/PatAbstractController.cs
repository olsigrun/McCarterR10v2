using R10.Web.Helpers;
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
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;
using System.Net;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatAbstractController : BaseController
    {
        private readonly IChildEntityService<Invention, PatAbstract> _abstractService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public PatAbstractController(IChildEntityService<Invention, PatAbstract> abstractService,
                                     IStringLocalizer<SharedResource> localizer)
        {
            _abstractService = abstractService;
            _localizer = localizer;
        }

        public async Task<IActionResult> Gridread([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _abstractService.QueryableList.Where(a => a.InvId == id).ProjectTo<InventionAbstractViewModel>().ToListAsync();

            foreach (var  item in result)
            {
                if (!string.IsNullOrEmpty(item.Abstract) && item.Abstract.StartsWith("&#"))
                    item.Abstract = WebUtility.HtmlDecode(item.Abstract);
            }

            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int invId, 
            [Bind(Prefix = "updated")]IEnumerable<PatAbstract> updated,
            [Bind(Prefix = "new")]IEnumerable<PatAbstract> added, 
            [Bind(Prefix = "deleted")]IEnumerable<PatAbstract> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                if (updated.Any())
                {
                    updated.Each(u => {
                        u.Invention = null;
                        u.AbstractLanguage = null;
                    });
                }


                await _abstractService.Update(invId, User.GetUserName(),updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Abstract country has been saved successfully."].ToString() :
                    _localizer["Abstracts have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] PatAbstract deleted)
        {
            if (deleted.AbstractId >= 0)
            {
                await _abstractService.Update(deleted.InvId, User.GetUserName(), new List<PatAbstract>(), new List<PatAbstract>(), new List<PatAbstract>() { deleted });
                return Ok(new { success = _localizer["Abstract has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            return await GetPicklistData(_abstractService.QueryableList, request, property, text, filterType);
        }
    }
}