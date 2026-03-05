using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Microsoft.Graph;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Services.DocumentStorage;
using R10.Web.ViewComponents;
using static Microsoft.EntityFrameworkCore.DbLoggerCategory;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatTerminalDisclaimerController : BaseController
    {

        private readonly ICountryApplicationService _countryApplicationService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<PatSetting> _settings;

        public PatTerminalDisclaimerController(ICountryApplicationService countryApplicationService,
                                       IStringLocalizer<SharedResource> localizer,
                                       ISystemSettings<PatSetting> settings)
        {
            _countryApplicationService = countryApplicationService;
            _localizer = localizer;
            _settings = settings;
        }

        public async Task<IActionResult> TerminalDisclaimersRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _countryApplicationService.QueryableChildList<PatTerminalDisclaimer>().Where(a => a.AppId == parentId)
            .Select(td => new TerminalDisclaimerViewModel
            {
                TerminalDisclaimerId = td.TerminalDisclaimerId,
                AppId = td.AppId,
                TerminalDisclaimerAppId = td.TerminalDisclaimerAppId,
                RelatedCaseNumber = td.TerminalDiscCountryApplication != null ? td.TerminalDiscCountryApplication.CaseNumber : "",
                Country = td.TerminalDiscCountryApplication != null ? td.TerminalDiscCountryApplication.Country : td.Country ?? "",
                SubCase = td.TerminalDiscCountryApplication != null ? td.TerminalDiscCountryApplication.SubCase : "",
                CaseType = td.TerminalDiscCountryApplication != null ? td.TerminalDiscCountryApplication.CaseType : "",
                PatNumber = td.TerminalDiscCountryApplication != null ? td.TerminalDiscCountryApplication.PatNumber : td.PatNumber ?? "",
                ExpDate = td.TerminalDiscCountryApplication != null ? td.TerminalDiscCountryApplication.ExpDate : td.ExpDate,
                ApplicationStatus = td.TerminalDiscCountryApplication != null ? td.TerminalDiscCountryApplication.ApplicationStatus : td.ApplicationStatus ?? "",
                CreatedBy = td.CreatedBy,
                DateCreated = td.DateCreated,
                tStamp = td.tStamp
            })
           .ToListAsync();

            var applicationStatusList = await _countryApplicationService.ApplicationStatuses.ToListAsync();
            foreach (var item in result) {
                var applicationStatus = applicationStatusList.FirstOrDefault(s=> s.ApplicationStatus.ToLower()==item.ApplicationStatus.ToLower());
                if (applicationStatus !=null) {
                    item.ActiveSwitch = applicationStatus.ActiveSwitch;
                }
            }
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> TerminalDisclaimersUpdate(int parentId,
            [Bind(Prefix = "updated")] IList<PatTerminalDisclaimer> updated,
            [Bind(Prefix = "new")] IList<PatTerminalDisclaimer> added,
            [Bind(Prefix = "deleted")] IList<PatTerminalDisclaimer> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var emptyAdded = added.Where(a => a.TerminalDisclaimerAppId == 0 && string.IsNullOrEmpty(a.Country) && string.IsNullOrEmpty(a.PatNumber) && a.ExpDate == null).ToList();
                foreach (var item in emptyAdded) { added.Remove(item); }

                var emptyUpdated = updated.Where(a => a.TerminalDisclaimerAppId == 0 && string.IsNullOrEmpty(a.Country) && string.IsNullOrEmpty(a.PatNumber) && a.ExpDate == null).ToList();
                foreach (var item in emptyUpdated) { updated.Remove(item); }

                added.Each(a => { a.AppId = parentId; if (a.TerminalDisclaimerAppId == 0) { a.TerminalDisclaimerAppId = null; } });
                updated.Each(a => { if (a.TerminalDisclaimerAppId == 0) { a.TerminalDisclaimerAppId = null; } });

                await _countryApplicationService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["TerminalDisclaimer has been saved successfully."].ToString() :
                    _localizer["TerminalDisclaimers have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }


        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> TerminalDisclaimerDelete([Bind(Prefix = "deleted")] PatTerminalDisclaimer deleted)
        {
            if (deleted.TerminalDisclaimerId >= 0)
            {
                await _countryApplicationService.UpdateChild(deleted.AppId, User.GetUserName(), new List<PatTerminalDisclaimer>(), new List<PatTerminalDisclaimer>(), new List<PatTerminalDisclaimer>() { deleted });
                return Ok(new { success = _localizer["Terminal Disclaimer has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetTerminalDisclaimerList([DataSourceRequest] DataSourceRequest request, int appId, string caseNumber)
        {
            var settings = await _settings.GetSetting();
            DataSourceResult? result;

            if (settings.IsTerminalDisclaimerWithinFamily)
            {
                var invention = await _countryApplicationService.CountryApplications.Where(c => c.AppId == appId).Select(c => c.Invention).FirstOrDefaultAsync();
                result = await _countryApplicationService.CountryApplications
                        .Where(ca => ca.PatApplicationStatus != null && ca.PatApplicationStatus.ActiveSwitch && ca.AppId != appId &&
                               (invention != null && ((settings.IsFamilyNumberOn && ca.Invention != null && !string.IsNullOrEmpty(ca.Invention.FamilyNumber) && ca.Invention.FamilyNumber == invention.FamilyNumber) || ca.InvId == invention.InvId)))
                        .Select(t => new
                        {
                            t.AppId,
                            t.CaseNumber,
                            t.Country,
                            t.SubCase,
                            t.CaseType,
                            t.PatNumber,
                            t.ExpDate,
                            CountrySCase = t.Country + (!string.IsNullOrEmpty(t.SubCase) ? "/" : "") + t.SubCase,
                            t.ApplicationStatus
                        }).OrderBy(t => t.CaseNumber).ThenBy(t => t.Country).ThenBy(t => t.SubCase).ToDataSourceResultAsync(request);
            }
            else {
                result = await _countryApplicationService.CountryApplications.Where(ca => ca.PatApplicationStatus != null && ca.PatApplicationStatus.ActiveSwitch && ca.AppId != appId).Select(t => new
                {
                    t.AppId,
                    t.CaseNumber,
                    t.Country,
                    t.SubCase,
                    t.CaseType,
                    t.PatNumber,
                    t.ExpDate,
                    CountrySCase = t.Country + (!string.IsNullOrEmpty(t.SubCase) ? "/" : "") + t.SubCase,
                    t.ApplicationStatus
                }).OrderBy(t => t.CaseNumber).ThenBy(t => t.Country).ThenBy(t => t.SubCase).ToDataSourceResultAsync(request);
            }
            return Json(result);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_countryApplicationService.QueryableChildList<PatTerminalDisclaimer>(), request, property, text, filterType, requiredRelation);
        }

    }
}