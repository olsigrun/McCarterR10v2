using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime;
using System.Security.Claims;
using System.Text;
using System.Threading.Tasks;

namespace R10.Core.Services.Patent
{    
    public class PatCostTrackingApiService : WebApiBaseService<PatCostTrackWebSvc>, IWebApiBaseService<PatCostTrackWebSvc, PatCostTrack>
    {
        protected readonly ICostTrackingService<PatCostTrack> _costTrackingService;

        public PatCostTrackingApiService(
            ICostTrackingService<PatCostTrack> costTrackingService,
            ICPiDbContext cpiDbContext, 
            ClaimsPrincipal user) : base(cpiDbContext, user)
        {
            _costTrackingService = costTrackingService;
        }

        IQueryable<PatCostTrack> IWebApiBaseService<PatCostTrackWebSvc, PatCostTrack>.QueryableList => _costTrackingService.QueryableList;

        public async Task<int> Add(PatCostTrackWebSvc webApiCostTracking, DateTime runDate)
        {
            var cotTracking = new PatCostTrack();

            await ValidateCostTracking(0, webApiCostTracking, true);
            await SetData(webApiCostTracking, cotTracking, runDate);
            await _costTrackingService.Add(cotTracking);

            return cotTracking.CostTrackId;
        }

        public async Task<List<int>> Import(List<PatCostTrackWebSvc> webApiCostTrackingList, DateTime runDate)
        {
            var costTrackIds = new List<int>();

            await ValidateCostTracking(webApiCostTrackingList, true);

            foreach (var webApiCostTracking in webApiCostTrackingList)
            {
                var cotTracking = new PatCostTrack();

                await SetData(webApiCostTracking, cotTracking, runDate);
                await _costTrackingService.Add(cotTracking);

                costTrackIds.Add(cotTracking.CostTrackId);
            }

            return costTrackIds;
        }

        public async Task Update(int id, PatCostTrackWebSvc webApiCostTracking, DateTime runDate)
        {
            await ValidateCostTracking(id, webApiCostTracking);

            var costTracking = await _costTrackingService.QueryableList.Where(c => c.CostTrackId == id).FirstOrDefaultAsync();

            if (costTracking != null)
            {
                await SetData(webApiCostTracking, costTracking, runDate);
                await _costTrackingService.Update(costTracking);
            }
        }

        public async Task Update(List<PatCostTrackWebSvc> webApiCostTrackingList, DateTime runDate)
        {
            await ValidateCostTracking(webApiCostTrackingList);

            foreach (var webApiCostTracking in webApiCostTrackingList)
            {
                var costTracking = await _costTrackingService.QueryableList
                                    .Where(c => c.CaseNumber == webApiCostTracking.CaseNumber && c.Country == webApiCostTracking.Country && c.SubCase == webApiCostTracking.SubCase &&
                                                c.CostType == webApiCostTracking.CostType && c.InvoiceDate == webApiCostTracking.InvoiceDate && c.InvoiceNumber == webApiCostTracking.InvoiceNumber)
                                    .FirstOrDefaultAsync();

                if (costTracking == null)
                    continue;

                await SetData(webApiCostTracking, costTracking, runDate);
                await _costTrackingService.Update(costTracking);
            }
        }

        private async Task ValidateCostTracking(int id, PatCostTrackWebSvc webApiCostTracking, bool forInsert = false)
        {
            try
            {
                await ValidateData(webApiCostTracking, id, forInsert);
            }
            catch (Exception ex)
            {
                throw new WebApiValidationException(FormatErrorMessage(id, ex.Message, webApiCostTracking.CaseNumber, webApiCostTracking.Country, webApiCostTracking.SubCase, webApiCostTracking.CostType));
            }

            _cpiDbContext.GetRepository<PatCostTrackWebSvc>().Add(webApiCostTracking);
            await _cpiDbContext.SaveChangesAsync();
        }

        private async Task ValidateCostTracking(List<PatCostTrackWebSvc> webApiCostTrackingList, bool forInsert = false)
        {
            var errors = new List<string>();
            var duplicates = webApiCostTrackingList.GroupBy(c => new { c.CaseNumber, c.Country, c.SubCase, c.CostType, c.InvoiceNumber, c.InvoiceDate }).Where(g => g.Count() > 1).ToList();

            if (duplicates.Count() > 0)
                throw new WebApiValidationException("Duplicate records found.", duplicates.Select(d => $"{d.Key}").ToList());

            for (int i = 0; i < webApiCostTrackingList.Count; i++)
            {
                var webApiCostTracking = webApiCostTrackingList[i];

                try
                {
                    await ValidateData(webApiCostTracking, 0, forInsert);
                }
                catch (Exception ex)
                {
                    errors.Add(FormatErrorMessage(i, ex.Message, webApiCostTracking.CaseNumber, webApiCostTracking.Country, webApiCostTracking.SubCase, webApiCostTracking.CostType));
                }
            }

            if (errors.Count > 0)
                throw new WebApiValidationException(errors);

            _cpiDbContext.GetRepository<PatCostTrackWebSvc>().Add(webApiCostTrackingList);
            await _cpiDbContext.SaveChangesAsync();
        }

        private async Task ValidateData(PatCostTrackWebSvc webApiCostTracking, int id = 0, bool forInsert = false)
        {
            webApiCostTracking.SubCase = webApiCostTracking.SubCase ?? "";

            Guard.Against.NullOrEmpty(webApiCostTracking.CaseNumber, "CaseNumber");
            Guard.Against.NullOrEmpty(webApiCostTracking.Country, "Country");
            Guard.Against.NullOrEmpty(webApiCostTracking.CostType, "CostType");
            Guard.Against.Null(webApiCostTracking.InvoiceDate, "InvoiceDate");
            Guard.Against.NullOrEmpty(webApiCostTracking.InvoiceNumber, "InvoiceNumber");

            if (!string.IsNullOrEmpty(webApiCostTracking.CostType))
                Guard.Against.ValueNotAllowed(await _cpiDbContext.GetReadOnlyRepositoryAsync<PatCostType>().QueryableList
                    .AnyAsync(t => t.CostType == webApiCostTracking.CostType), "CostType");

            //query table without validation to check if record exists
            var costs = forInsert ? _cpiDbContext.GetReadOnlyRepositoryAsync<PatCostTrack>().QueryableList : _costTrackingService.QueryableList;
            var cost = await costs
                                .Where(c => (id == 0 || c.CostTrackId == id) && 
                                    c.CaseNumber == webApiCostTracking.CaseNumber && c.Country == webApiCostTracking.Country && c.SubCase == webApiCostTracking.SubCase &&
                                    c.CostType == webApiCostTracking.CostType && c.InvoiceDate == webApiCostTracking.InvoiceDate && c.InvoiceNumber == webApiCostTracking.InvoiceNumber)
                                .Select(c => new { c.CostTrackId, c.CountryApplication.RespOffice })
                                .FirstOrDefaultAsync();

            if (forInsert)
            {
                Guard.Against.RecordExists(cost != null && cost.CostTrackId > 0);

                var ctrApp = await _cpiDbContext.GetReadOnlyRepositoryAsync<CountryApplication>().QueryableList
                    .Where(ca => (ca.CaseNumber == webApiCostTracking.CaseNumber && ca.Country == webApiCostTracking.Country && ca.SubCase == webApiCostTracking.SubCase))
                    .Select(ca => new { ca.AppId, ca.RespOffice })
                    .FirstOrDefaultAsync();

                Guard.Against.ValueNotAllowed(ctrApp != null && ctrApp.AppId > 0, "Country Application");
                Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Patent, CPiPermissions.FullModify, ctrApp?.RespOffice ?? ""));
            }
            else
            {
                Guard.Against.RecordNotFound(cost != null && cost.CostTrackId > 0);
                Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Patent, CPiPermissions.FullModify, cost?.RespOffice ?? ""));
            }
        }

        private async Task SetData(PatCostTrackWebSvc webApiCostTracking, PatCostTrack costTracking, DateTime runDate)
        {
            if (costTracking.CostTrackId == 0)
            {
                costTracking.CaseNumber = webApiCostTracking.CaseNumber ?? "";
                costTracking.Country = webApiCostTracking.Country ?? "";
                costTracking.SubCase = webApiCostTracking.SubCase ?? "";
                costTracking.CostType = webApiCostTracking.CostType ?? "";
                costTracking.InvoiceDate = webApiCostTracking.InvoiceDate;
                costTracking.InvoiceNumber = webApiCostTracking.InvoiceNumber ?? "";
            }

            if (webApiCostTracking.InvoiceAmount != null) costTracking.InvoiceAmount = webApiCostTracking.InvoiceAmount ?? 0;

            var emptyDate = new DateTime(1900, 1, 1);
            if (webApiCostTracking.PayDate != null && webApiCostTracking.PayDate != emptyDate) costTracking.PayDate = webApiCostTracking.PayDate;
            else if (webApiCostTracking.PayDate == emptyDate) costTracking.PayDate = null;

            if (!string.IsNullOrEmpty(webApiCostTracking.Agent))
                costTracking.AgentID = await GetAgentID(webApiCostTracking.Agent, runDate);
            else if (webApiCostTracking.Agent == "")
                costTracking.AgentID = null;

            costTracking.UpdatedBy = _user.GetUserName();
            costTracking.LastUpdate = runDate;

            if (costTracking.CostTrackId == 0)
            {
                costTracking.CreatedBy = _user.GetUserName();
                costTracking.DateCreated = runDate;
            }
        }
    }
}
