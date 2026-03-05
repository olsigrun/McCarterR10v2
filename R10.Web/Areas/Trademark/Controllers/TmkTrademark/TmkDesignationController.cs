using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Security;
using R10.Web.Services.SharePoint;
using R10.Web.Services;
using Microsoft.Extensions.Options;
using R10.Web.Areas.Shared.ViewModels;
using Microsoft.EntityFrameworkCore;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkDesignationController : BaseController
    {
        private readonly ITmkTrademarkService _trademarkService;
        private readonly ITmkDesignationService _designationService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly ISystemSettings<TmkSetting> _settings;

        public TmkDesignationController(ITmkTrademarkService trademarkService, ITmkDesignationService designationService, ISystemSettings<TmkSetting> settings,
            ISharePointService sharePointService, IOptions<GraphSettings> graphSettings)
        {
            _trademarkService = trademarkService;
            _designationService = designationService;
            _settings = settings;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
        }

        public async Task<IActionResult> GetPossibleFamilyReferences(int tmkId, string trademarkName)
        {
            var parentCases = await _trademarkService.GetPossibleFamilyReferences(tmkId, trademarkName);
            return Json(parentCases);
        }

        public async Task<IActionResult> GetSelectableDesignatedCountries(string country, string caseType, int tmkId)
        {
            var list = await _designationService.GetSelectableDesignatedCountries(country, caseType, tmkId);
            return Json(list);
        }

        public async Task<IActionResult> GetSelectableDesignatedCaseTypes(string country, string caseType)
        {
            var list = await _designationService.GetSelectableDesignatedCaseTypes(country, caseType);
            return Json(list);
        }

        [HttpPost]
        public async Task DesignateCountries(int tmkId, bool fromCountryLaw)
        {
            var userName = User.GetUserName();
            await _designationService.DesignateCountries(tmkId, fromCountryLaw, userName);
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> SelectCountries(int tmkId)
        {
            ViewBag.TmkId = tmkId;
            var selectable = await _designationService.GetSelectableCountries(tmkId);

            if (selectable.Count == 0)
            {
                return new RecordDoesNotExistResult("No designated country to generate.");
            }
            return PartialView("_SelectCountries", selectable);
        }

        [HttpPost]
        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GenerateTrademarks(int parentTmkId, string desCountries, int desId)
        {
            var settings = await _settings.GetSetting();
            await _designationService.GenerateTrademarks(parentTmkId, desCountries, User.GetUserName());
            if (desId > 0)
            {
                var desCountry = await _designationService.GetDesignatedCountry(desId);
                if (settings.IsSharePointIntegrationOn)
                {

                    var dtnRecKey = SharePointViewModelService.BuildDesignationRecKey(desCountry.DesCountry, desCountry.GenSubCase);

                    var sourceTrademark = await _trademarkService.GetByIdAsync(parentTmkId);
                    var sourceRecKey = SharePointViewModelService.BuildRecKey(sourceTrademark.CaseNumber, sourceTrademark.Country, sourceTrademark.SubCase);

                    var graphClient = _sharePointService.GetGraphClient();
                    if (settings.IsSharePointIntegrationByMetadataOn && settings.IsSharePointCopyDocsOnDesignation)
                    {
                        await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Trademark, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field), dtnRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                    }
                    else
                    {
                        await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Trademark, sourceRecKey, dtnRecKey);
                    }
                }
                return Json(desCountry);
            }
            else
            {
                if (settings.IsSharePointIntegrationOn && settings.IsSharePointCopyDocsOnDesignation)
                {
                    var graphClient = _sharePointService.GetGraphClient();

                    var sourceTrademark = await _trademarkService.GetByIdAsync(parentTmkId);
                    var sourceRecKey = SharePointViewModelService.BuildRecKey(sourceTrademark.CaseNumber, sourceTrademark.Country, sourceTrademark.SubCase);

                    var allGeneratedCountries = await _trademarkService.QueryableChildList<TmkDesignatedCountry>().Where(d => d.TmkId == parentTmkId && d.GenTmkId > 0).ToListAsync();
                    if (allGeneratedCountries.Count > 0)
                    {
                        var generatedCountries = allGeneratedCountries.Where(gc => desCountries.Contains($"|{gc.DesCountry}_|")).ToList();
                        foreach (var item in generatedCountries)
                        {
                            var dtnRecKey = SharePointViewModelService.BuildDesignationRecKey(item.DesCountry, item.GenSubCase);
                            if (settings.IsSharePointIntegrationByMetadataOn)
                            {
                                await graphClient.CopyDocumentsByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Trademark, sourceRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field), dtnRecKey.Replace(SharePointSeparator.Folder, SharePointSeparator.Field));
                            }
                            else
                            {
                                await graphClient.CopyDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, SharePointDocLibraryFolder.Trademark, sourceRecKey, dtnRecKey);
                            }
                            
                        }
                    }
                }
                return Ok();
            }
        }

        public async Task<IActionResult> DesignatedCountriesRead([DataSourceRequest] DataSourceRequest request, int tmkId)
        {
            var result = (await _designationService.GetDesignatedCountries(tmkId)).ToDataSourceResult(request);
            return Json(result);
        }


        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> DesignatedCountriesUpdate([DataSourceRequest] DataSourceRequest request, int parentId, [Bind(Prefix = "updated")]IList<TmkDesignatedCountry> updatedDesignatedCountries,
            [Bind(Prefix = "new")]IList<TmkDesignatedCountry> newDesignatedCountries, [Bind(Prefix = "deleted")]IList<TmkDesignatedCountry> deletedDesignatedCountries)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            foreach (var item in updatedDesignatedCountries)
            {
                UpdateEntityStamps(item, item.DesId);
            }

            foreach (var item in newDesignatedCountries)
            {
                item.TmkId = parentId;
                item.GenApp = true;
                UpdateEntityStamps(item, item.DesId);
            }
            if (deletedDesignatedCountries.Any() || updatedDesignatedCountries.Any() || newDesignatedCountries.Any())
                await _designationService.DesignatedCountriesUpdate(parentId, User.GetUserName(), updatedDesignatedCountries, newDesignatedCountries, deletedDesignatedCountries);

            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.RemarksOnlyModify)]
        public async Task<IActionResult> DesignatedCountriesUpdateRemarksOnly([DataSourceRequest] DataSourceRequest request, int parentId, [Bind(Prefix = "updated")] IList<TmkDesignatedCountry> updated)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (updated.Any())
                await _designationService.DesignatedCountriesUpdate(parentId, User.GetUserName(), updated, new List<TmkDesignatedCountry>(), new List<TmkDesignatedCountry>());
            
            return Ok();

        }


        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> DesignatedCountriesDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] TmkDesignatedCountry deletedDesignatedCountries)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deletedDesignatedCountries.DesId > 0)
            {
                UpdateEntityStamps(deletedDesignatedCountries, deletedDesignatedCountries.DesId);
                await _designationService.DesignatedCountriesDelete(deletedDesignatedCountries);
            }

            return Ok();
        }
    }
}
