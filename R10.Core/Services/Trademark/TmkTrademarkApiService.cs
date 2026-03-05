using System;
using R10.Core.Interfaces;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces.Trademark;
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
    public class TmkTrademarkApiService : WebApiBaseService<TmkTrademarkWebSvc>, IWebApiBaseService<TmkTrademarkWebSvc, TmkTrademark>
    {
        private readonly ITmkTrademarkService _trademarkService;

        public TmkTrademarkApiService(
            ITmkTrademarkService trademarkService,
            ICPiDbContext cpiDbContext,
            ClaimsPrincipal user) : base(cpiDbContext, user)
        {
            _trademarkService = trademarkService;
        }

        IQueryable<TmkTrademark> IWebApiBaseService<TmkTrademarkWebSvc, TmkTrademark>.QueryableList => _trademarkService.TmkTrademarks;

        public async Task<int> Add(TmkTrademarkWebSvc webApiTrademark, DateTime runDate)
        {
            var trademark = new TmkTrademark();

            await ValidateTrademark(0, webApiTrademark, true);
            await SetData(webApiTrademark, trademark, runDate);
            await _trademarkService.AddTrademark(trademark, runDate);

            return trademark.TmkId;
        }

        public async Task<List<int>> Import(List<TmkTrademarkWebSvc> webApiTrademarks, DateTime runDate)
        {
            var tmkIds = new List<int>();

            await ValidateTrademarks(webApiTrademarks, true);

            foreach (var webApiTrademark in webApiTrademarks)
            {
                var trademark = new TmkTrademark();

                await SetData(webApiTrademark, trademark, runDate);
                await _trademarkService.AddTrademark(trademark, runDate);

                tmkIds.Add(trademark.TmkId);
            }

            return tmkIds;
        }

        public async Task Update(int id, TmkTrademarkWebSvc webApiTrademark, DateTime runDate)
        {
            await ValidateTrademark(id, webApiTrademark);

            var trademark = await _trademarkService.TmkTrademarks.Where(tmk => tmk.TmkId == id).FirstOrDefaultAsync();

            if (trademark != null)
            {
                await SetData(webApiTrademark, trademark, runDate);
                await _trademarkService.UpdateTrademark(trademark, runDate);
            }
        }

        public async Task Update(List<TmkTrademarkWebSvc> webApiTrademarks, DateTime runDate)
        {
            await ValidateTrademarks(webApiTrademarks);

            foreach (var webApiTrademark in webApiTrademarks)
            {
                var trademark = await _trademarkService.TmkTrademarks
                                    .Where(tmk => tmk.CaseNumber == webApiTrademark.CaseNumber && tmk.Country == webApiTrademark.Country && tmk.SubCase == webApiTrademark.SubCase)
                                    .FirstOrDefaultAsync();

                if (trademark == null)
                    continue;

                await SetData(webApiTrademark, trademark, runDate);
                await _trademarkService.UpdateTrademark(trademark, runDate);
            }
        }

        private async Task ValidateTrademark(int id, TmkTrademarkWebSvc webApiTrademark, bool forInsert = false)
        {
            try
            {
                await ValidateData(webApiTrademark, id, forInsert);
            }
            catch (Exception ex)
            {
                throw new WebApiValidationException(FormatErrorMessage(id, ex.Message, webApiTrademark.CaseNumber, webApiTrademark.Country, webApiTrademark.SubCase));
            }

            _cpiDbContext.GetRepository<TmkTrademarkWebSvc>().Add(webApiTrademark);
            await _cpiDbContext.SaveChangesAsync();
        }

        private async Task ValidateTrademarks(List<TmkTrademarkWebSvc> webApiTrademarks, bool forInsert = false)
        {
            var errors = new List<string>();
            var duplicates = webApiTrademarks.GroupBy(c => new { c.CaseNumber, c.Country, c.SubCase }).Where(g => g.Count() > 1).ToList();

            if (duplicates.Count() > 0)
                throw new WebApiValidationException("Duplicate records found.", duplicates.Select(d => $"{d.Key}").ToList());

            for (int i = 0; i < webApiTrademarks.Count; i++)
            {
                var webApiTrademark = webApiTrademarks[i];

                try
                {
                    await ValidateData(webApiTrademark, 0, forInsert);
                }
                catch (Exception ex)
                {
                    errors.Add(FormatErrorMessage(i, ex.Message, webApiTrademark.CaseNumber, webApiTrademark.Country, webApiTrademark.SubCase));
                }
            }

            if (errors.Count > 0)
                throw new WebApiValidationException(errors);

            _cpiDbContext.GetRepository<TmkTrademarkWebSvc>().Add(webApiTrademarks);
            await _cpiDbContext.SaveChangesAsync();
        }

        private async Task ValidateData(TmkTrademarkWebSvc webApiTrademark, int id = 0, bool forInsert = false)
        {
            webApiTrademark.SubCase = webApiTrademark.SubCase ?? "";

            Guard.Against.NullOrEmpty(webApiTrademark.CaseNumber, "CaseNumber");
            Guard.Against.NullOrEmpty(webApiTrademark.Country, "Country");

            if (!string.IsNullOrEmpty(webApiTrademark.CaseType))
                Guard.Against.ValueNotAllowed(await _cpiDbContext.GetReadOnlyRepositoryAsync<TmkCountryLaw>().QueryableList
                    .AnyAsync(cl => cl.Country == webApiTrademark.Country && cl.CaseType == webApiTrademark.CaseType), "CaseType");

            if (!string.IsNullOrEmpty(webApiTrademark.TrademarkStatus))
                Guard.Against.ValueNotAllowed(await _cpiDbContext.GetReadOnlyRepositoryAsync<TmkTrademarkStatus>().QueryableList
                    .AnyAsync(s => s.TrademarkStatus == webApiTrademark.TrademarkStatus), "TrademarkStatus");

            if (!string.IsNullOrEmpty(webApiTrademark.RespOffice))
                Guard.Against.ValueNotAllowed(await CPiUserSystemRoles
                    .AnyAsync(r => r.UserId == _user.GetUserIdentifier() && r.SystemId == SystemType.Trademark && CPiPermissions.FullModify.Contains(r.RoleId) && r.RespOffice == webApiTrademark.RespOffice), "RespOffice");

            //query table without validation to check if record exists
            var tmks = forInsert ? _cpiDbContext.GetReadOnlyRepositoryAsync<TmkTrademark>().QueryableList : _trademarkService.TmkTrademarks;
            var tmk = await tmks
                                .Where(tmk => (id == 0 || tmk.TmkId == id) && tmk.CaseNumber == webApiTrademark.CaseNumber && tmk.Country == webApiTrademark.Country && tmk.SubCase == webApiTrademark.SubCase)
                                .Select(t => new { t.TmkId, t.RespOffice })
                                .FirstOrDefaultAsync();

            if (forInsert)
            {
                if (_user.HasRespOfficeFilter(SystemType.Trademark))
                    Guard.Against.NullOrEmpty(webApiTrademark.RespOffice, "RespOffice");

                Guard.Against.NullOrEmpty(webApiTrademark.CaseType, "CaseType");
                Guard.Against.NullOrEmpty(webApiTrademark.TrademarkStatus, "TrademarkStatus");
                Guard.Against.NullOrEmpty(webApiTrademark.TrademarkName, "TrademarkName");
                Guard.Against.RecordExists(tmk != null && tmk.TmkId > 0);
                Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Trademark, CPiPermissions.FullModify, webApiTrademark.RespOffice ?? ""));
            }
            else
            {
                Guard.Against.RecordNotFound(tmk != null && tmk.TmkId > 0); 
                Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Trademark, CPiPermissions.FullModify, tmk?.RespOffice ?? ""));
            }
        }

        private async Task SetData(TmkTrademarkWebSvc webApiTrademark, TmkTrademark trademark, DateTime runDate)
        {
            if (trademark.TmkId == 0)
            {
                trademark.CaseNumber = webApiTrademark.CaseNumber ?? "";
                trademark.Country = webApiTrademark.Country ?? "";
                trademark.SubCase = webApiTrademark.SubCase ?? "";
            }

            //required fields
            if (!string.IsNullOrEmpty(webApiTrademark.CaseType)) trademark.CaseType = webApiTrademark.CaseType;
            if (!string.IsNullOrEmpty(webApiTrademark.TrademarkStatus)) trademark.TrademarkStatus = webApiTrademark.TrademarkStatus;
            if (!string.IsNullOrEmpty(webApiTrademark.TrademarkName)) trademark.TrademarkName = webApiTrademark.TrademarkName;
            if (!string.IsNullOrEmpty(webApiTrademark.RespOffice)) trademark.RespOffice = webApiTrademark.RespOffice;

            if (!string.IsNullOrEmpty(webApiTrademark.PubNumber)) trademark.PubNumber = webApiTrademark.PubNumber;
            else if (webApiTrademark.PubNumber == "") trademark.PubNumber = null;

            var emptyDate = new DateTime(1900, 1, 1);
            if (webApiTrademark.PubDate != null && webApiTrademark.PubDate != emptyDate) trademark.PubDate = webApiTrademark.PubDate;
            else if (webApiTrademark.PubDate == emptyDate) trademark.PubDate = null;

            if (!string.IsNullOrEmpty(webApiTrademark.Agent))
                trademark.AgentID = await GetAgentID(webApiTrademark.Agent, runDate);
            else if (webApiTrademark.Agent == "")
                trademark.AgentID = null;

            trademark.UpdatedBy = _user.GetUserName();
            trademark.LastUpdate = runDate;

            if (trademark.TmkId == 0)
            {
                trademark.CreatedBy = _user.GetUserName();
                trademark.DateCreated = runDate;
            }
        }
    }
}