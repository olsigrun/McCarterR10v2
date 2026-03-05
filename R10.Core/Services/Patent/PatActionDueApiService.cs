using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Services.GeneralMatter;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Security.Claims;
using System.Text;
using System.Threading.Tasks;

namespace R10.Core.Services.Patent
{
    public class PatActionDueApiService : WebApiBaseService<PatActionDueWebSvc>, IPatActionDueApiService
    {
        private readonly IActionDueDeDocketService<PatActionDue, PatDueDate> _actionDueService;
        private readonly IDueDateService<PatActionDue, PatDueDate> _dueDateService;

        public IQueryable<PatDueDate> DueDates => _dueDateService.QueryableList;

        IQueryable<PatActionDue> IWebApiBaseService<PatActionDueWebSvc, PatActionDue>.QueryableList => _actionDueService.QueryableList;

        public PatActionDueApiService(
            IActionDueDeDocketService<PatActionDue, PatDueDate> actionDueService, 
            IDueDateService<PatActionDue, 
            PatDueDate> dueDateService,
            ICPiDbContext cpiDbContext, 
            ClaimsPrincipal user) : base(cpiDbContext, user)
        {
            _actionDueService = actionDueService;
            _dueDateService = dueDateService;
        }

        public async Task<int> Add(PatActionDueWebSvc webApiActionDue, DateTime runDate)
        {
            var actionDue = new PatActionDue();

            await ValidateActionDue(0, webApiActionDue, true);
            await SetData(webApiActionDue, actionDue, runDate);
            await _actionDueService.Add(actionDue);

            return actionDue.ActId;
        }

        public async Task<List<int>> Import(List<PatActionDueWebSvc> webApiActionsDue, DateTime runDate)
        {
            var actIds = new List<int>();

            await ValidateActionsDue(webApiActionsDue, true);

            foreach (var webApiActionDue in webApiActionsDue)
            {
                var actionDue = new PatActionDue();

                await SetData(webApiActionDue, actionDue, runDate);
                await _actionDueService.Add(actionDue);

                actIds.Add(actionDue.ActId);
            }

            return actIds;
        }

        public async Task Update(int id, PatActionDueWebSvc webApiActionDue, DateTime runDate)
        {
            await ValidateActionDue(id, webApiActionDue);

            var actionDue = await _actionDueService.QueryableList.Where(a => a.ActId == id).FirstOrDefaultAsync();

            if (actionDue != null)
            {
                await SetData(webApiActionDue, actionDue, runDate);
                await _actionDueService.Update(actionDue);
            }
        }

        public async Task Update(List<PatActionDueWebSvc> webApiActionsDue, DateTime runDate)
        {
            await ValidateActionsDue(webApiActionsDue);

            foreach (var webApiCostTracking in webApiActionsDue)
            {
                var actionDue = await _actionDueService.QueryableList
                                    .Where(c => c.CaseNumber == webApiCostTracking.CaseNumber && c.Country == webApiCostTracking.Country && c.SubCase == webApiCostTracking.SubCase &&
                                                c.ActionType == webApiCostTracking.ActionType && c.BaseDate == webApiCostTracking.BaseDate)
                                    .FirstOrDefaultAsync();

                if (actionDue == null)
                    continue;

                await SetData(webApiCostTracking, actionDue, runDate);
                await _actionDueService.Update(actionDue);
            }
        }

        public async Task<List<int>> AddDueDates(int actId, List<PatDueDateWebSvc> webApiDueDates, DateTime runDate)
        {
            var ddIds = new List<int>();

            await ValidateDueDates(actId, webApiDueDates, true);

            foreach (var webApiDueDate in webApiDueDates)
            {
                var dueDate = new PatDueDate();

                await SetDueDateData(actId, webApiDueDate, dueDate, runDate);
                await _dueDateService.Add(dueDate);

                ddIds.Add(dueDate.ActId);
            }

            return ddIds;
        }

        public async Task UpdateDueDates(int actId, List<PatDueDateWebSvc> webApiDueDates, DateTime runDate)
        {
            await ValidateDueDates(actId, webApiDueDates);

            foreach (var webApiDueDate in webApiDueDates)
            {
                var dueDate = await _dueDateService.QueryableList
                                    .Where(d => d.ActId == actId && d.ActionDue == webApiDueDate.ActionDue && d.DueDate == webApiDueDate.DueDate)
                                    .FirstOrDefaultAsync();

                if (dueDate == null)
                    continue;

                await SetDueDateData(actId, webApiDueDate, dueDate, runDate);
                await _dueDateService.Update(dueDate);
            }
        }

        private async Task ValidateActionDue(int id, PatActionDueWebSvc webApiActionDue, bool forInsert = false)
        {
            try
            {
                await ValidateData(webApiActionDue, id, forInsert);
            }
            catch (Exception ex)
            {
                throw new WebApiValidationException(FormatErrorMessage(id, ex.Message, webApiActionDue.CaseNumber, webApiActionDue.Country, webApiActionDue.SubCase, webApiActionDue.ActionType));
            }

            _cpiDbContext.GetRepository<PatActionDueWebSvc>().Add(webApiActionDue);
            await _cpiDbContext.SaveChangesAsync();
        }

        private async Task ValidateActionsDue(List<PatActionDueWebSvc> webApiActionsDue, bool forInsert = false)
        {
            var errors = new List<string>();
            var duplicates = webApiActionsDue.GroupBy(a => new { a.CaseNumber, a.Country, a.SubCase, a.ActionType, a.BaseDate }).Where(g => g.Count() > 1).ToList();

            if (duplicates.Count() > 0)
                throw new WebApiValidationException("Duplicate records found.", duplicates.Select(d => $"{d.Key}").ToList());

            for (int i = 0; i < webApiActionsDue.Count; i++)
            {
                var webApiActionDue = webApiActionsDue[i];

                try
                {
                    await ValidateData(webApiActionDue, 0, forInsert);
                }
                catch (Exception ex)
                {
                    errors.Add(FormatErrorMessage(i, ex.Message, webApiActionDue.CaseNumber, webApiActionDue.Country, webApiActionDue.SubCase, webApiActionDue.ActionType));
                }
            }

            if (errors.Count > 0)
                throw new WebApiValidationException(errors);

            _cpiDbContext.GetRepository<PatActionDueWebSvc>().Add(webApiActionsDue);
            await _cpiDbContext.SaveChangesAsync();
        }

        private async Task ValidateData(PatActionDueWebSvc webApiActionDue, int id = 0, bool forInsert = false)
        {
            webApiActionDue.SubCase = webApiActionDue.SubCase ?? "";

            Guard.Against.NullOrEmpty(webApiActionDue.CaseNumber, "CaseNumber");
            Guard.Against.NullOrEmpty(webApiActionDue.Country, "Country");
            Guard.Against.NullOrEmpty(webApiActionDue.ActionType, "ActionType");
            Guard.Against.Null(webApiActionDue.BaseDate, "BaseDate");

            //query table without validation to check if record exists
            var actions = forInsert ? _cpiDbContext.GetReadOnlyRepositoryAsync<PatActionDue>().QueryableList : _actionDueService.QueryableList;
            var actionDue = await actions
                                .Where(a => (id == 0 || a.ActId == id) &&
                                    a.CaseNumber == webApiActionDue.CaseNumber && a.Country == webApiActionDue.Country && a.SubCase == webApiActionDue.SubCase &&
                                    a.ActionType == webApiActionDue.ActionType && a.BaseDate == webApiActionDue.BaseDate)
                                .Select(a => new { a.ActId, a.CountryApplication.RespOffice })
                                .FirstOrDefaultAsync();

            if (forInsert)
            {
                Guard.Against.RecordExists(actionDue != null && actionDue.ActId > 0);

                var ctrApp = await _cpiDbContext.GetReadOnlyRepositoryAsync<CountryApplication>().QueryableList
                    .Where(ca => (ca.CaseNumber == webApiActionDue.CaseNumber && ca.Country == webApiActionDue.Country && ca.SubCase == webApiActionDue.SubCase))
                    .Select(ca => new { ca.AppId, ca.RespOffice })
                    .FirstOrDefaultAsync();

                Guard.Against.ValueNotAllowed(ctrApp != null && ctrApp.AppId > 0, "Country Application");
                Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Patent, CPiPermissions.FullModify, ctrApp?.RespOffice ?? ""));

                if (webApiActionDue.DueDates != null)
                {
                    if (webApiActionDue.DueDates.Any(a => string.IsNullOrEmpty(a.ActionDue)))
                        Guard.Against.NullOrEmpty("", "ActionDue");

                    if (webApiActionDue.DueDates.Any(a => a.DueDate == null))
                        Guard.Against.NullOrEmpty("", "DueDate");

                    if (webApiActionDue.DueDates.Any(a => string.IsNullOrEmpty(a.Indicator)))
                        Guard.Against.NullOrEmpty("", "Indicator");

                    //validate indicator
                    var indicators = webApiActionDue.DueDates.Select(d => d.Indicator).Distinct().ToList();
                    if (indicators.Any())
                        Guard.Against.ValueNotAllowed(indicators.Intersect(await _cpiDbContext.GetReadOnlyRepositoryAsync<PatIndicator>().QueryableList.Select(i => i.Indicator).Distinct().ToListAsync()).Count() == indicators.Count(), "Indicator");
                }
            }
            else
            {
                Guard.Against.RecordNotFound(actionDue != null && actionDue.ActId > 0);
                Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Patent, CPiPermissions.FullModify, actionDue?.RespOffice ?? ""));
            }
        }

        private async Task ValidateDueDates(int actId, List<PatDueDateWebSvc> webApiDueDates, bool forInsert = false)
        {
            var errors = new List<string>();
            var duplicates = webApiDueDates.GroupBy(d => new { d.ActionDue, d.DueDate }).Where(g => g.Count() > 1).ToList();

            if (duplicates.Count() > 0)
                throw new WebApiValidationException("Duplicate records found.", duplicates.Select(d => $"{d.Key}").ToList());

            for (int i = 0; i < webApiDueDates.Count; i++)
            {
                var webApiDueDate = webApiDueDates[i];

                try
                {
                    await ValidateDueDateData(actId, webApiDueDate, forInsert);
                }
                catch (Exception ex)
                {
                    errors.Add(FormatErrorMessage(i, ex.Message, webApiDueDate.ActionDue, webApiDueDate.DueDate.ToString()));
                }
            }

            if (errors.Count > 0)
                throw new WebApiValidationException(errors);

            _cpiDbContext.GetRepository<PatDueDateWebSvc>().Add(webApiDueDates);
            await _cpiDbContext.SaveChangesAsync();
        }

        private async Task ValidateDueDateData(int actId, PatDueDateWebSvc webApiDueDate, bool forInsert = false)
        {
            Guard.Against.NullOrEmpty(webApiDueDate.ActionDue, "ActionDue");
            Guard.Against.Null(webApiDueDate.DueDate, "DueDate");
            Guard.Against.NullOrEmpty(webApiDueDate.Indicator, "Indicator");
            Guard.Against.ValueNotAllowed(await _cpiDbContext.GetReadOnlyRepositoryAsync<PatIndicator>().QueryableList.AnyAsync(i => i.Indicator == webApiDueDate.Indicator), "Indicator");

            var actionDue = await _cpiDbContext.GetReadOnlyRepositoryAsync<PatActionDue>().QueryableList
                .Where(a => (a.ActId == actId && !a.ComputerGenerated)) //todo: check additional requirements if update is allowed
                .Select(a => new { a.ActId, a.CountryApplication.RespOffice })
                .FirstOrDefaultAsync();

            Guard.Against.NoRecordPermission(actionDue != null && actionDue.ActId > 0);

            //query table without validation to check if record exists
            var dueDates = forInsert ? _cpiDbContext.GetReadOnlyRepositoryAsync<PatDueDate>().QueryableList : _dueDateService.QueryableList;
            var dueDate = await dueDates
                                .Where(d => d.ActId == actId &&
                                    d.ActionDue == webApiDueDate.ActionDue && d.DueDate == webApiDueDate.DueDate)
                                .Select(a => new { a.DDId, a.PatActionDue.CountryApplication.RespOffice })
                                .FirstOrDefaultAsync();

            if (forInsert)
            {
                Guard.Against.RecordExists(dueDate != null && dueDate.DDId > 0);
                Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Patent, CPiPermissions.FullModify, actionDue.RespOffice ?? ""));
            }
            else
            {
                Guard.Against.RecordNotFound(dueDate != null && dueDate.DDId > 0);
                Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Patent, CPiPermissions.FullModify, dueDate?.RespOffice ?? ""));
            }
        }

        private async Task SetData(PatActionDueWebSvc webApiActionDue, PatActionDue actionDue, DateTime runDate)
        {
            if (actionDue.ActId == 0)
            {
                actionDue.CaseNumber = webApiActionDue.CaseNumber ?? "";
                actionDue.Country = webApiActionDue.Country ?? "";
                actionDue.SubCase = webApiActionDue.SubCase ?? "";
                actionDue.ActionType = webApiActionDue.ActionType ?? "";
                actionDue.BaseDate = webApiActionDue.BaseDate;
                actionDue.CreatedBy = _user.GetUserName();
                actionDue.DateCreated = runDate;

                if (webApiActionDue.DueDates != null)
                {
                    var dueDates = new List<PatDueDate>();
                    foreach (var dueDate in webApiActionDue.DueDates)
                    {
                        dueDates.Add(new PatDueDate()
                        {
                            ActionDue = dueDate.ActionDue,
                            DueDate = (DateTime)dueDate.DueDate,
                            Indicator = dueDate.Indicator,
                            DateTaken = dueDate.DateTaken,
                            AttorneyID = string.IsNullOrEmpty(dueDate.Attorney) ? null : await GetAttorneyID(dueDate.Attorney, runDate),
                            CreatedBy = actionDue.CreatedBy,
                            DateCreated = actionDue.DateCreated,
                            UpdatedBy = actionDue.UpdatedBy,
                            LastUpdate = actionDue.LastUpdate
                        });
                    }
                    actionDue.DueDates = dueDates;
                }
            }

            var emptyDate = new DateTime(1900, 1, 1);
            if (webApiActionDue.ResponseDate != null && webApiActionDue.ResponseDate != emptyDate) actionDue.ResponseDate = webApiActionDue.ResponseDate;
            else if (webApiActionDue.ResponseDate == emptyDate) actionDue.ResponseDate = null;

            if (!string.IsNullOrEmpty(webApiActionDue.Attorney))
                actionDue.ResponsibleID = await GetAttorneyID(webApiActionDue.Attorney, runDate);
            else if (webApiActionDue.Attorney == "")
                actionDue.ResponsibleID = null;

            actionDue.UpdatedBy = _user.GetUserName();
            actionDue.LastUpdate = runDate;
        }

        private async Task SetDueDateData(int actId, PatDueDateWebSvc webApiDueDate, PatDueDate dueDate, DateTime runDate)
        {
            if (dueDate.DDId == 0)
            {
                dueDate.ActId = actId;
                dueDate.ActionDue = webApiDueDate.ActionDue ?? "";
                dueDate.DueDate = webApiDueDate.DueDate;
                dueDate.CreatedBy = _user.GetUserName();
                dueDate.DateCreated = runDate;
            }

            dueDate.Indicator = webApiDueDate.Indicator ?? "";

            var emptyDate = new DateTime(1900, 1, 1);
            if (webApiDueDate.DateTaken != null && webApiDueDate.DateTaken != emptyDate) dueDate.DateTaken = webApiDueDate.DateTaken;
            else if (webApiDueDate.DateTaken == emptyDate) dueDate.DateTaken = null;

            if (!string.IsNullOrEmpty(webApiDueDate.Attorney))
                dueDate.AttorneyID = await GetAttorneyID(webApiDueDate.Attorney, runDate);
            else if (webApiDueDate.Attorney == "")
                dueDate.AttorneyID = null;

            dueDate.UpdatedBy = _user.GetUserName();
            dueDate.LastUpdate = runDate;
        }
    }

    public interface IPatActionDueApiService : IWebApiBaseService<PatActionDueWebSvc, PatActionDue>
    {
        IQueryable<PatDueDate> DueDates { get; }
        Task<List<int>> AddDueDates(int actId, List<PatDueDateWebSvc> webApiDueDates, DateTime runDate);
        Task UpdateDueDates(int actId, List<PatDueDateWebSvc> webApiDueDates, DateTime runDate);
    }
}
