using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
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
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.CanAccessSystem)]
    public class AMSLicenseeController : BaseController
    {
        private readonly IChildEntityService<AMSMain, AMSLicensee> _amsLicenseeService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public AMSLicenseeController(IChildEntityService<AMSMain, AMSLicensee> amsLicenseeService, IStringLocalizer<SharedResource> localizer)
        {
            _amsLicenseeService = amsLicenseeService;
            _localizer = localizer;
        }

        public async Task<IActionResult> LicenseesRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _amsLicenseeService.QueryableList.Where(a => a.AnnID == parentId).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> LicenseesUpdate(int parentId,
            [Bind(Prefix = "updated")] IList<AMSLicensee> updated,
            [Bind(Prefix = "new")] IList<AMSLicensee> added,
            [Bind(Prefix = "deleted")] IList<AMSLicensee> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.AnnID = parentId);
                await _amsLicenseeService.Update(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Licensee has been saved successfully."].ToString() :
                    _localizer["Licensees have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = AMSAuthorizationPolicy.RemarksOnlyModify)]
        public async Task<IActionResult> LicenseesUpdateRemarksOnly(int parentId,
            [Bind(Prefix = "updated")] IList<AMSLicensee> updated)
        {
            if (updated.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _amsLicenseeService.Update(parentId, User.GetUserName(), updated, new List<AMSLicensee>(), new List<AMSLicensee>());
                var success = updated.Count() == 1 ?
                    _localizer["Licensee has been saved successfully."].ToString() :
                    _localizer["Licensees have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = AMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> LicenseeDelete([Bind(Prefix = "deleted")] AMSLicensee deleted)
        {
            if (deleted.LicenseeId >= 0)
            {
                await _amsLicenseeService.Update(deleted.AnnID, User.GetUserName(), new List<AMSLicensee>(), new List<AMSLicensee>(), new List<AMSLicensee>() { deleted });
                return Ok(new { success = _localizer["Licensee has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_amsLicenseeService.QueryableList, request, property, text, filterType, requiredRelation);
        }
    }
}
