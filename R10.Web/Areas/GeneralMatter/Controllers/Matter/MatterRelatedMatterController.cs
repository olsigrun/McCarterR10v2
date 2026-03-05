using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Entities.GeneralMatter;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Helpers;
using R10.Web.Areas.Shared.ViewModels;

namespace R10.Web.Areas.GeneralMatter.Controllers
{

    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class MatterRelatedMatterController : BaseController
    {

        protected readonly IChildEntityService<GMMatter, GMMatterRelatedMatter> _matterRelatedMatterService;
        private readonly IGMMatterService _gmMatterService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public MatterRelatedMatterController(IChildEntityService<GMMatter, GMMatterRelatedMatter> matterRelatedMatterService,
                                         IGMMatterService gmMatterService, IStringLocalizer<SharedResource> localizer)
        {
            _matterRelatedMatterService = matterRelatedMatterService;
            _gmMatterService = gmMatterService;
            _localizer = localizer;
        }       

        public async Task<IActionResult> RelatedMattersRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var MatterRelatedMatters = (await _matterRelatedMatterService.QueryableList.Where(rt => rt.MatId == id)
                                 .Select(rt => new GMMatterRelatedMatterViewModel
                                 {
                                     GMMId = rt.GMMId,
                                     MatId = rt.MatId,     
                                     RelatedId = rt.RelatedId,
                                     RelatedCaseNumber = rt.CaseNumber,
                                     MatterTitle = rt.MatterTitle,
                                     MatterStatus = rt.MatterStatus,                                    
                                     CreatedBy = rt.CreatedBy,
                                     DateCreated = rt.DateCreated,
                                     tStamp = rt.tStamp
                                 }).ToListAsync()).ToDataSourceResult(request);
            return Json(MatterRelatedMatters);
        }

        public async Task<IActionResult> GetMatterList([DataSourceRequest] DataSourceRequest request)
        {
            var result = await _gmMatterService.QueryableList.Select(t => new {
                RelatedId = t.MatId,
                t.CaseNumber,
                t.MatterTitle,
                t.MatterStatus, 
            }).OrderBy(t => t.CaseNumber).ToDataSourceResultAsync(request);
            return Json(result);
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedMattersUpdate(int id,
            [Bind(Prefix = "updated")] IList<GMMatterRelatedMatter> updated,
            [Bind(Prefix = "new")] IList<GMMatterRelatedMatter> added,
            [Bind(Prefix = "deleted")] IList<GMMatterRelatedMatter> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.MatId = id);
                await _matterRelatedMatterService.Update(id, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Related Case has been saved successfully."].ToString() :
                    _localizer["Related Cases have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedMatterDelete([Bind(Prefix = "deleted")] GMMatterRelatedMatter deleted)
        {
            if (deleted.GMMId >= 0)
            {
                await _matterRelatedMatterService.Update(deleted.MatId, User.GetUserName(), new List<GMMatterRelatedMatter>(), new List<GMMatterRelatedMatter>(), new List<GMMatterRelatedMatter>() { deleted });
                return Ok(new { success = _localizer["Related Case has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_matterRelatedMatterService.QueryableList, request, property, text, filterType, requiredRelation);
        }
    }
}
