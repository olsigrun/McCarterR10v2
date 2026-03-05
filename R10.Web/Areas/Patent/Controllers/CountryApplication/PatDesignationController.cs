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
using Microsoft.Extensions.Options;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Services;
using R10.Web.Services.SharePoint;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatDesignationController : BaseController
    {
        
        private readonly ICountryApplicationService _applicationService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;

        public PatDesignationController(ICountryApplicationService applicationService, IStringLocalizer<SharedResource> localizer,
                                        ISystemSettings<PatSetting> settings,
                                        ISharePointService sharePointService, IOptions<GraphSettings> graphSettings)
        {
            _applicationService = applicationService;
            _localizer = localizer;
            _settings = settings;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
        }

        public async Task<IActionResult> GetPossibleFamilyReferences(int appId, string caseNumber)
        {
            var parentCases = await _applicationService.GetPossibleFamilyReferences(appId, caseNumber);
            return Json(parentCases);
        }

        public async Task<IActionResult> GetPossibleTerminalDisclaimer(int appId, string caseNumber)
        {
            var settings = await _settings.GetSetting();

            var source = new List<PatParentCaseDTO>();

            if (settings.IsTerminalDisclaimerWithinFamily)
            {
                source = (await _applicationService.GetPossibleFamilyReferences(appId, caseNumber));
            }
            else {
                source = (await _applicationService.GetAllPossibleTerminalDisclaimer(appId));
            }
            
            var parentCases = source.Where(s=> !string.IsNullOrEmpty(s.PatNumber)).Select(p => new { RelatedTerminalDisclaimer = p.ParentCase, TerminalDisclaimerAppId = p.ParentId });
            return Json(parentCases);
        }

        public async Task<IActionResult> GetSelectableDesignatedCountries(string country, string caseType, int appId)
        {
                var list = await _applicationService.GetSelectableDesignatedCountries(country, caseType, appId);
                return Json(list);
        }
        
        public async Task<IActionResult> GetSelectableDesignatedCaseTypes(string country, string caseType)
        {
            var list = await _applicationService.GetSelectableDesignatedCaseTypes(country, caseType);
            return Json(list);
        }

        [HttpPost]
        public async Task DesignateCountries(int appId, bool fromCountryLaw)
        {
            var userName = User.GetUserName();
            await _applicationService.DesignateCountries(appId,fromCountryLaw,userName);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> SelectCountries(int appId)
        {
            ViewBag.AppId = appId;
            var selectable = await _applicationService.GetSelectableCountries(appId);

            if (selectable.Count == 0)
            {
                return new RecordDoesNotExistResult("No designated country to generate.");
            }
            return PartialView("_SelectCountries", selectable);
        }

        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GenerateApplications(int parentAppId, string desCountries, int desId)
        {
            var settings = await _settings.GetSetting();
            await _applicationService.GenerateApplications(parentAppId, desCountries, User.GetUserName());
            if (desId > 0)
            {
                var desCountry = await _applicationService.QueryableChildList<PatDesignatedCountry>().FirstOrDefaultAsync(d => d.DesId == desId);
                if (settings.IsSharePointIntegrationOn && settings.IsSharePointCopyDocsOnDesignation) {

                    var sourceApplication = await _applicationService.GetById(parentAppId);
                    var sourceRecKey = SharePointViewModelService.BuildRecKey(sourceApplication.CaseNumber, sourceApplication.Country, sourceApplication.SubCase);

                    var graphClient = _sharePointService.GetGraphClient();
                    if (settings.IsSharePointIntegrationByMetadataOn)
                    {
                        var dtnRecKey = SharePointViewModelService.BuildRecKey(sourceApplication.CaseNumber,desCountry.DesCountry, desCountry.GenSubCase);
                        await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Application, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field), dtnRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                    }
                    else {
                        var dtnRecKey = SharePointViewModelService.BuildDesignationRecKey(desCountry.DesCountry, desCountry.GenSubCase);
                        await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Application, sourceRecKey, dtnRecKey);
                    }
                }
                return Json(desCountry);
            }
            else
            {
                if (settings.IsSharePointIntegrationOn && settings.IsSharePointCopyDocsOnDesignation) {
                    var graphClient = _sharePointService.GetGraphClient();

                    var sourceApplication = await _applicationService.GetById(parentAppId);
                    var sourceRecKey = SharePointViewModelService.BuildRecKey(sourceApplication.CaseNumber, sourceApplication.Country, sourceApplication.SubCase);

                    var allGeneratedCountries = await _applicationService.QueryableChildList<PatDesignatedCountry>().Where(d => d.AppId == parentAppId && d.GenAppId > 0).ToListAsync();
                   if (allGeneratedCountries.Count > 0)
                    {
                        var generatedCountries = allGeneratedCountries.Where(gc => desCountries.Contains($"|{gc.DesCountry}|")).ToList();
                        foreach (var item in generatedCountries) {
                            if (settings.IsSharePointIntegrationByMetadataOn)
                            {
                                var dtnRecKey = SharePointViewModelService.BuildRecKey(sourceApplication.CaseNumber, item.DesCountry, item.GenSubCase);
                                await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Application, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field), dtnRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                            }
                            else {
                                var dtnRecKey = SharePointViewModelService.BuildDesignationRecKey(item.DesCountry, item.GenSubCase);
                                await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Application, sourceRecKey, dtnRecKey);
                            }
                            
                        }
                    }
                }
                return Ok();
            }
        }

        [HttpPost]
        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GenerateUnitaryPatentApplications(int parentAppId)
        {
            var countries = await _applicationService.QueryableChildList<PatDesignatedCountry>().Where(d => d.AppId == parentAppId && !_applicationService.CountryApplications.Any(ca => ca.CaseNumber == d.GenCaseNumber && ca.Country == d.DesCountry && ca.SubCase == d.GenSubCase)).Select(d => d.DesCountry).ToListAsync();
            var desCountries = "|" + String.Join("|", countries) + "|";
            await _applicationService.GenerateApplications(parentAppId, desCountries, User.GetUserName());
            return Ok();
        }

        public async Task<IActionResult> DesignatedCountriesRead([DataSourceRequest] DataSourceRequest request, int appId)
        {
            var list = await _applicationService.GetDesignatedCountries(appId);
            var result = list.ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> DesignatedCountriesUpdate([DataSourceRequest] DataSourceRequest request, int parentId, [Bind(Prefix = "updated")]IList<PatDesignatedCountry> updated,
            [Bind(Prefix = "new")]IList<PatDesignatedCountry> added, [Bind(Prefix = "deleted")]IList<PatDesignatedCountry> deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            foreach (var item in updated) {
                item.GenSubCase = item.GenSubCase ?? "";
            }

            if (added.Any()) {
                var application = await _applicationService.GetById(parentId);
                foreach (var item in added)
                {
                    item.AppId = parentId;
                    item.GenApp = true;
                    item.GenCaseNumber = application.CaseNumber;
                    item.GenSubCase = item.GenSubCase ?? "";
                    item.GenAppId = 0;
                }
            }
            await _applicationService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);

            var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                 _localizer["Designated country has been saved successfully."].ToString() :
                 _localizer["Designated countries have been saved successfully."].ToString();
            return Ok(new { success = success });
            
        }

        [Authorize(Policy = PatentAuthorizationPolicy.RemarksOnlyModify)]
        public async Task<IActionResult> DesignatedCountriesUpdateRemarksOnly([DataSourceRequest] DataSourceRequest request, int parentId, [Bind(Prefix = "updated")] IList<PatDesignatedCountry> updated)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            await _applicationService.UpdateChild(parentId, User.GetUserName(), updated, new List<PatDesignatedCountry>(), new List<PatDesignatedCountry>());

            var success = updated.Count() == 1 ?
                 _localizer["Designated country has been saved successfully."].ToString() :
                 _localizer["Designated countries have been saved successfully."].ToString();
            return Ok(new { success = success });
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> DesignatedCountriesDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] PatDesignatedCountry deleted)
        {
            if (deleted.DesId >= 0)
            {
                await _applicationService.UpdateChild(deleted.AppId, User.GetUserName(),new List<PatDesignatedCountry>(), new List<PatDesignatedCountry>(), new List<PatDesignatedCountry>() { deleted});
                return Ok(new { success = _localizer["Designated country has been deleted successfully."].ToString() });
            }
            return Ok();
        }
    }
}