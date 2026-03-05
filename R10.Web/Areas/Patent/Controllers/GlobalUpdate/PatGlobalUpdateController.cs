using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.AccessControl;
using System.Threading.Tasks;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.DTOs;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.InternalFullModify)]
    public class PatGlobalUpdateController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IStringLocalizer<SharedResource> _localizer; //for setting page titles
        private readonly IPatGlobalUpdateService _globalUpdateService;

        public PatGlobalUpdateController(
                    IAuthorizationService authService,
                    ISystemSettings<PatSetting> settings,
                    IStringLocalizer<SharedResource> localizer,
                    IPatGlobalUpdateService globalUpdateService)
        {
            _authService = authService;
            _settings = settings;
            _localizer = localizer;
            _globalUpdateService = globalUpdateService;
        }

        public IActionResult Index()
        {
            return View();
        }

        public async Task<IActionResult> GetPicklistUpdateFields()
        {
            var result = await _globalUpdateService.GetUpdateFields();
            var settings = await _settings.GetSetting();

            ReplaceUpdateLabel(ref result, "Client", settings.LabelClient.ToString());
            ReplaceUpdateLabel(ref result, "Agent", settings.LabelAgent.ToString());

            ReplaceUpdateLabel(ref result, "Attorney", settings.LabelAttorney.ToString());
            ReplaceUpdateLabel(ref result, "Attorney1", settings.LabelAttorney1.ToString());
            ReplaceUpdateLabel(ref result, "Attorney2", settings.LabelAttorney2.ToString());
            ReplaceUpdateLabel(ref result, "Attorney3", settings.LabelAttorney3.ToString());
            ReplaceUpdateLabel(ref result, "Attorney4", settings.LabelAttorney4.ToString());
            ReplaceUpdateLabel(ref result, "Attorney5", settings.LabelAttorney5.ToString());

            ReplaceUpdateLabel(ref result, "InvOwner", settings.LabelOwner.ToString() + " (Invention)");
            ReplaceUpdateLabel(ref result, "AppOwner", settings.LabelOwner.ToString() + " (Application)");

            ReplaceUpdateLabel(ref result, "Owner", settings.LabelOwner.ToString());


            result.ForEach(f => f.Text = _localizer[f.Text].ToString());
            return Json(result);
        }

        private void ReplaceUpdateLabel(ref List<LookupDTO> fieldList, string value, string text)
        {
            int index = fieldList.FindIndex(f => f.Value == value);
            if (index > -1)
                fieldList[index].Text = text;
        }

        public async Task<IActionResult> GetPicklistFromData(string updateField, string fieldValue)
        {
            if (updateField.ToLower() == "paydate")
                return Ok();

            var result = await _globalUpdateService.GetFromData(updateField);

            var data = result.Select(t => new GlobalUpdateLookupDTO
            {
                EntityCode = t.EntityCode,
                EntityId = t.EntityId,
                EntityName = t.EntityName
            });

            if (!string.IsNullOrEmpty(fieldValue))
            {
                data = data.Where(t => t.EntityCode.ToLower().Contains(fieldValue.ToLower()) || t.EntityName.ToLower().Contains(fieldValue.ToLower()));
            }
            return Json(data);
        }

        public async Task<IActionResult> GetPicklistToData(string updateField, string fieldValue)
        {
            var result = await _globalUpdateService.GetToData(updateField);

            var data = result.Select(t => new GlobalUpdateLookupDTO
            {
                EntityCode = t.EntityCode,
                EntityId = t.EntityId,
                EntityName = t.EntityName
            });

            if (!string.IsNullOrEmpty(fieldValue))
            {
                data = data.Where(t => t.EntityCode.ToLower().Contains(fieldValue.ToLower()) || t.EntityName.ToLower().Contains(fieldValue.ToLower()));
            }
            return Json(data);
        }

        public async Task<IActionResult> ReadPreviewList([DataSourceRequest] DataSourceRequest request, PatGlobalUpdateCriteriaDTO? mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                if (mainSearchFilters.UpdateField.ToLower() == "attorney" && mainSearchFilters.AttorneyPosition == 2 &&
                   !(mainSearchFilters.AttorneyFilter1 == 1 || mainSearchFilters.AttorneyFilter2 == 1 || mainSearchFilters.AttorneyFilter3 == 1 ||
                    mainSearchFilters.AttorneyFilter4 == 1 || mainSearchFilters.AttorneyFilter5 == 1 || mainSearchFilters.AttorneyFilterR == 1 || mainSearchFilters.AttorneyFilterD == 1))
                {
                    return BadRequest(_localizer["Please select an attorney position to update."].ToString());
                }

                if (mainSearchFilters.UpdateField.ToLower() == "inventor" && mainSearchFilters.InventorLevel == 2 &&
                   !(mainSearchFilters.InventorInv == 1 || mainSearchFilters.InventorApp == 1))
                {
                    return BadRequest(_localizer["Please select an inventor level to update."].ToString());
                }

                if (mainSearchFilters.UpdateField.ToLower() == "owner" && mainSearchFilters.OwnerLevel == 2 &&
                   !(mainSearchFilters.OwnerInv == 1 || mainSearchFilters.OwnerApp == 1))
                {
                    return BadRequest(_localizer["Please select an owner level to update."].ToString());
                }

                var data = await _globalUpdateService.GetPreviewList(mainSearchFilters, request.Page, request.PageSize);

                var result = new DataSourceResult()
                {
                    Data = data.Item1,
                    Total = data.Item2
                };
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [Authorize(Policy = PatentAuthorizationPolicy.InternalFullModify)]
        [HttpPost]
        public async Task<IActionResult> RunUpdate(PatGlobalUpdateCriteriaDTO mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                if (mainSearchFilters.UpdateField.ToLower() == "attorney" && mainSearchFilters.AttorneyPosition == 2 &&
                   !(mainSearchFilters.AttorneyFilter1 == 1 || mainSearchFilters.AttorneyFilter2 == 1 || mainSearchFilters.AttorneyFilter3 == 1 ||
                     mainSearchFilters.AttorneyFilter4 == 1 || mainSearchFilters.AttorneyFilter5 == 1 || mainSearchFilters.AttorneyFilterR == 1 || mainSearchFilters.AttorneyFilterD == 1))
                {
                    return BadRequest(_localizer["Please select an attorney position to update."].ToString());
                }

                if (mainSearchFilters.UpdateField.ToLower() == "inventor" && mainSearchFilters.InventorLevel == 2 &&
                   !(mainSearchFilters.InventorInv == 1 || mainSearchFilters.InventorApp == 1))
                {
                    return BadRequest(_localizer["Please select an inventor level to update."].ToString());
                }

                if (mainSearchFilters.UpdateField.ToLower() == "owner" && mainSearchFilters.OwnerLevel == 2 &&
                   !(mainSearchFilters.OwnerInv == 1 || mainSearchFilters.OwnerApp == 1))
                {
                    return BadRequest(_localizer["Please select an owner level to update."].ToString());
                }

                mainSearchFilters.UserName = User.GetUserName();
                var result = await _globalUpdateService.RunUpdate(mainSearchFilters);
                return Ok(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        public async Task<IActionResult> ReadUpdateLog([DataSourceRequest] DataSourceRequest request)
        {
            var result = await _globalUpdateService.PatGlobalUpdateLogs.OrderByDescending(g => g.UpdatedOn).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }
    }
}
