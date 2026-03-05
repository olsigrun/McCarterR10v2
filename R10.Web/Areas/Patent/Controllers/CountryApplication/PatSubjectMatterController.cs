using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatSubjectMatterController : BaseController
    {

        protected readonly ICountryApplicationService _countryApplicationService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public PatSubjectMatterController(ICountryApplicationService countryApplicationService, IStringLocalizer<SharedResource> localizer)
        {
            _countryApplicationService = countryApplicationService;
            _localizer = localizer;
        }

        public async Task<IActionResult> SubjectMattersRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _countryApplicationService.QueryableChildList<PatSubjectMatter>().Where(a => a.AppId == parentId).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }


        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> SubjectMattersUpdate(int parentId,
            [Bind(Prefix = "updated")]IList<PatSubjectMatter> updated,
            [Bind(Prefix = "new")]IList<PatSubjectMatter> added,
            [Bind(Prefix = "deleted")]IList<PatSubjectMatter> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.AppId = parentId);
                await _countryApplicationService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Subject Matter has been saved successfully."].ToString() :
                    _localizer["Subject Matters have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> SubjectMatterDelete([Bind(Prefix = "deleted")] PatSubjectMatter deleted)
        {
            if (deleted.SubjectMatterId >= 0)
            {
                await _countryApplicationService.UpdateChild(deleted.AppId, User.GetUserName(), new List<PatSubjectMatter>(), new List<PatSubjectMatter>(), new List<PatSubjectMatter>() { deleted });
                return Ok(new { success = _localizer["Subject Matter has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_countryApplicationService.QueryableChildList<PatSubjectMatter>(), request, property, text, filterType, requiredRelation);
        }
    }
}