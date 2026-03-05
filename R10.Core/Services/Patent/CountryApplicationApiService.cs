using System;
using R10.Core.Interfaces;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces.Patent;
using Microsoft.EntityFrameworkCore;
using System.Threading.Tasks;
using R10.Core.Entities;
using System.Collections.Generic;
using System.Security.Claims;
using System.Linq;
using R10.Core.Helpers;
using R10.Core.Exceptions;

namespace R10.Core.Services
{
    public class CountryApplicationApiService : WebApiBaseService<CountryApplicationWebSvc>, IWebApiBaseService<CountryApplicationWebSvc, CountryApplication>
    {
        private readonly ICountryApplicationService _countryAppService;
        private readonly IPatTaxStartExpirationService _taxStartExpirationService;
        private readonly ISystemSettings<PatSetting> _settings;

        public CountryApplicationApiService(
            ICountryApplicationService countryAppService,
            IPatTaxStartExpirationService taxStartExpirationService,
            ISystemSettings<PatSetting> settings,
            ICPiDbContext cpiDbContext,
            ClaimsPrincipal user)  : base(cpiDbContext, user)
        {
            _countryAppService = countryAppService;
            _taxStartExpirationService = taxStartExpirationService;
            _settings = settings;
        }

        IQueryable<CountryApplication> IWebApiBaseService<CountryApplicationWebSvc, CountryApplication>.QueryableList => _countryAppService.CountryApplications;

        public async Task<int> Add(CountryApplicationWebSvc webApiCountryApplication, DateTime runDate)
        {
            var countryApplication = new CountryApplication();

            await ValidateCountryApplication(0, webApiCountryApplication, true);
            await SetData(webApiCountryApplication, countryApplication, runDate);
            await _countryAppService.AddCountryApplication(countryApplication, null, runDate, false, false);

            return countryApplication.AppId;
        }

        public async Task<List<int>> Import(List<CountryApplicationWebSvc> webApiCountryApplications, DateTime runDate)
        {
            var appIds = new List<int>();

            await ValidateCountryApplications(webApiCountryApplications, true);

            foreach (var webApiCountryApplication in webApiCountryApplications)
            {
                var countryApplication = new CountryApplication();

                await SetData(webApiCountryApplication, countryApplication, runDate);
                await _countryAppService.AddCountryApplication(countryApplication, null, runDate, false, false);

                appIds.Add(countryApplication.AppId);
            }

            return appIds;
        }

        public async Task Update(int id, CountryApplicationWebSvc webApiCountryApplication, DateTime runDate)
        {
            await ValidateCountryApplication(id, webApiCountryApplication);

            var countryApplication = await _countryAppService.CountryApplications.Where(ca => ca.AppId == id).FirstOrDefaultAsync();

            if (countryApplication != null)
            {
                await SetData(webApiCountryApplication, countryApplication, runDate);
                await _countryAppService.UpdateCountryApplication(countryApplication, null, runDate);
            }
        }

        public async Task Update(List<CountryApplicationWebSvc> webApiCountryApplications, DateTime runDate)
        {
            await ValidateCountryApplications(webApiCountryApplications);

            foreach (var webApiCountryApplication in webApiCountryApplications)
            {
                var countryApplication = await _countryAppService.CountryApplications
                                    .Where(ca => ca.CaseNumber == webApiCountryApplication.CaseNumber && ca.Country == webApiCountryApplication.Country && ca.SubCase == webApiCountryApplication.SubCase)
                                    .FirstOrDefaultAsync();

                if (countryApplication == null)
                    continue;

                await SetData(webApiCountryApplication, countryApplication, runDate);
                await _countryAppService.UpdateCountryApplication(countryApplication, null, runDate);
            }
        }

        private async Task ValidateCountryApplication(int id, CountryApplicationWebSvc webApiCountryApplication, bool forInsert = false)
        {
            try
            {
                await ValidateData(webApiCountryApplication, id, forInsert);
            }
            catch (Exception ex)
            {
                throw new WebApiValidationException(FormatErrorMessage(id, ex.Message, webApiCountryApplication.CaseNumber, webApiCountryApplication.Country, webApiCountryApplication.SubCase));
            }

            _cpiDbContext.GetRepository<CountryApplicationWebSvc>().Add(webApiCountryApplication);
            await _cpiDbContext.SaveChangesAsync();
        }

        private async Task ValidateCountryApplications(List<CountryApplicationWebSvc> webApiCountryApplications, bool forInsert = false)
        {
            var errors = new List<string>();
            var duplicates = webApiCountryApplications.GroupBy(c => new { c.CaseNumber, c.Country, c.SubCase }).Where(g => g.Count() > 1).ToList();

            if (duplicates.Count() > 0)
                throw new WebApiValidationException("Duplicate records found.", duplicates.Select(d => $"{d.Key}").ToList());

            for (int i = 0; i < webApiCountryApplications.Count; i++)
            {
                var webApiCountryApplication = webApiCountryApplications[i];

                try
                {
                    await ValidateData(webApiCountryApplication, 0, forInsert);
                }
                catch (Exception ex)
                {
                    errors.Add(FormatErrorMessage(i, ex.Message, webApiCountryApplication.CaseNumber, webApiCountryApplication.Country, webApiCountryApplication.SubCase));
                }
            }

            if (errors.Count > 0)
                throw new WebApiValidationException(errors);

            _cpiDbContext.GetRepository<CountryApplicationWebSvc>().Add(webApiCountryApplications);
            await _cpiDbContext.SaveChangesAsync();
        }

        private async Task ValidateData(CountryApplicationWebSvc webApiCountryApplication, int id = 0, bool forInsert = false)
        {
            webApiCountryApplication.SubCase = webApiCountryApplication.SubCase ?? "";

            Guard.Against.NullOrEmpty(webApiCountryApplication.CaseNumber, "CaseNumber");
            Guard.Against.NullOrEmpty(webApiCountryApplication.Country, "Country");

            if (!string.IsNullOrEmpty(webApiCountryApplication.CaseType))
                Guard.Against.ValueNotAllowed(await _cpiDbContext.GetReadOnlyRepositoryAsync<PatCountryLaw>().QueryableList
                    .AnyAsync(cl => cl.Country == webApiCountryApplication.Country && cl.CaseType == webApiCountryApplication.CaseType), "CaseType");

            if (!string.IsNullOrEmpty(webApiCountryApplication.ApplicationStatus))
                Guard.Against.ValueNotAllowed(await _cpiDbContext.GetReadOnlyRepositoryAsync<PatApplicationStatus>().QueryableList
                    .AnyAsync(s => s.ApplicationStatus == webApiCountryApplication.ApplicationStatus), "ApplicationStatus");

            if (!string.IsNullOrEmpty(webApiCountryApplication.RespOffice))
                Guard.Against.ValueNotAllowed(await CPiUserSystemRoles
                    .AnyAsync(r => r.UserId == _user.GetUserIdentifier() && r.SystemId == SystemType.Patent && CPiPermissions.FullModify.Contains(r.RoleId) && r.RespOffice == webApiCountryApplication.RespOffice), "RespOffice");

            //query table without validation to check if record exists
            var ctryApps = forInsert ? _cpiDbContext.GetReadOnlyRepositoryAsync<CountryApplication>().QueryableList : _countryAppService.CountryApplications;
            var ctryApp = await ctryApps
                                .Where(ca => (id == 0 || ca.AppId == id) && ca.CaseNumber == webApiCountryApplication.CaseNumber && ca.Country == webApiCountryApplication.Country && ca.SubCase == webApiCountryApplication.SubCase)
                                .Select(ca => new { ca.AppId, ca.RespOffice })
                                .FirstOrDefaultAsync();

            if (forInsert)
            {
                if (_user.HasRespOfficeFilter(SystemType.Patent))
                    Guard.Against.NullOrEmpty(webApiCountryApplication.RespOffice, "RespOffice");

                Guard.Against.NullOrEmpty(webApiCountryApplication.CaseType, "CaseType");
                Guard.Against.NullOrEmpty(webApiCountryApplication.ApplicationStatus, "ApplicationStatus");
                Guard.Against.RecordExists(ctryApp != null && ctryApp.AppId > 0);
                Guard.Against.ValueNotAllowed(await _cpiDbContext.GetReadOnlyRepositoryAsync<Invention>().QueryableList.AnyAsync(i => (i.CaseNumber == webApiCountryApplication.CaseNumber)), "CaseNumber");
                Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Patent, CPiPermissions.FullModify, webApiCountryApplication.RespOffice ?? ""));
            }
            else
            {
                Guard.Against.RecordNotFound(ctryApp != null && ctryApp.AppId > 0);
                Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Patent, CPiPermissions.FullModify, ctryApp?.RespOffice ?? ""));
            }
        }

        private async Task SetData(CountryApplicationWebSvc webApiCountryApplication, CountryApplication countryApplication, DateTime runDate)
        {
            if (countryApplication.AppId == 0)
            {
                countryApplication.CaseNumber = webApiCountryApplication.CaseNumber ?? "";
                countryApplication.Country = webApiCountryApplication.Country ?? "";
                countryApplication.SubCase = webApiCountryApplication.SubCase ?? "";
            }

            //required fields
            if (!string.IsNullOrEmpty(webApiCountryApplication.CaseType)) countryApplication.CaseType = webApiCountryApplication.CaseType;
            if (!string.IsNullOrEmpty(webApiCountryApplication.ApplicationStatus)) countryApplication.ApplicationStatus = webApiCountryApplication.ApplicationStatus;
            if (!string.IsNullOrEmpty(webApiCountryApplication.RespOffice)) countryApplication.RespOffice = webApiCountryApplication.RespOffice;

            if (!string.IsNullOrEmpty(webApiCountryApplication.AppTitle)) countryApplication.AppTitle = webApiCountryApplication.AppTitle;
            else if (webApiCountryApplication.AppTitle == "") countryApplication.AppTitle = null;

            if (!string.IsNullOrEmpty(webApiCountryApplication.PubNumber)) countryApplication.PubNumber = webApiCountryApplication.PubNumber;
            else if (webApiCountryApplication.PubNumber == "") countryApplication.PubNumber = null;

            var emptyDate = new DateTime(1900, 1, 1);
            if (webApiCountryApplication.PubDate != null && webApiCountryApplication.PubDate != emptyDate) countryApplication.PubDate = webApiCountryApplication.PubDate;
            else if (webApiCountryApplication.PubDate == emptyDate) countryApplication.PubDate = null;

            //generate tax start date
            var settings = await _settings.GetSetting();
            if (settings.IsTaxStartCalcOn && countryApplication.TaxStartDate == null)
            {
                var taxStartInfo = await _taxStartExpirationService.ComputeTaxStart(countryApplication.AppId);
                if (taxStartInfo.ExpTaxDate.HasValue)
                    countryApplication.TaxStartDate = taxStartInfo.ExpTaxDate;
            }

            //generate expiration date
            if (countryApplication.ExpDate == null)
            {
                var expireInfo = await _taxStartExpirationService.ComputeExpiration(countryApplication.AppId);
                if (expireInfo.ExpTaxDate.HasValue)
                    countryApplication.ExpDate = expireInfo.ExpTaxDate;
            }

            if (!string.IsNullOrEmpty(webApiCountryApplication.Agent))
                countryApplication.AgentID = await GetAgentID(webApiCountryApplication.Agent, runDate);
            else if (webApiCountryApplication.Agent == "")
                countryApplication.AgentID = null;

            countryApplication.UpdatedBy = _user.GetUserName();
            countryApplication.LastUpdate = runDate;

            if (countryApplication.AppId == 0)
            {
                countryApplication.CreatedBy = _user.GetUserName();
                countryApplication.DateCreated = runDate;
            }
        }
    }
}