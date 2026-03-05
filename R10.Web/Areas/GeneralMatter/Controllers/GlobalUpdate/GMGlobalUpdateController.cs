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
using R10.Core.Entities.GeneralMatter;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.GeneralMatter;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Security;

namespace R10.Web.Areas.GeneralMatter.Controllers
{

    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.InternalFullModify)]
    public class GMGlobalUpdateController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly ISystemSettings<GMSetting> _settings;
        private readonly IStringLocalizer<SharedResource> _localizer; //for setting page titles
        private readonly IGMGlobalUpdateService _globalUpdateService;

        public GMGlobalUpdateController(
                    IAuthorizationService authService, 
                    ISystemSettings<GMSetting> settings,
                    IStringLocalizer<SharedResource> localizer,
                    IGMGlobalUpdateService globalUpdateService)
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

            result.ForEach(f => f.Text = _localizer[f.Text].ToString());       
            return Json(result);
        }

        private void ReplaceUpdateLabel (ref List<LookupDTO> fieldList, string value, string text )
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

        public async Task<IActionResult> ReadPreviewList([DataSourceRequest] DataSourceRequest request, GMGlobalUpdateCriteriaDTO mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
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

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.InternalFullModify)]
        public async Task<IActionResult> RunUpdate(GMGlobalUpdateCriteriaDTO mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                mainSearchFilters.UserName = User.GetUserName();
                var result = await _globalUpdateService.RunUpdate(mainSearchFilters);
                return Ok(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        public async Task<IActionResult> ReadUpdateLog([DataSourceRequest] DataSourceRequest request)
        {
            var result = await _globalUpdateService.GMGlobalUpdateLogs.OrderByDescending(g => g.UpdatedOn).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }
    }
}
