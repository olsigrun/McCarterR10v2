using DocumentFormat.OpenXml.Spreadsheet;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json.Linq;
using R10.Core.DTOs;
using R10.Core.Entities.Clearance;
using R10.Core.Entities.PatClearance;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.DashboardViewModels;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;

namespace R10.Web.Services
{
    public class PatClearanceWidgetDataService : WidgetDataService, IPatClearanceWidgetDataService
    {

        private readonly IPacClearanceService _clearanceService;        
        private readonly ISystemSettings<PacSetting> _pacSettings;
        private readonly ClaimsPrincipal _user;
        private readonly IStringLocalizer<PatentResource> _localizer;

        public PatClearanceWidgetDataService(ICPiDbContext dbContext,
            IPacClearanceService clearanceService,           
            ISystemSettings<PacSetting> pacSettings,
            ClaimsPrincipal user,
            IStringLocalizer<PatentResource> localizer
            ) : base(dbContext)
        {
            _clearanceService = clearanceService;

            _pacSettings = pacSettings;
            _user = user;
            _localizer = localizer;
        }

        public async Task<ChartDTO> YearToDateSearched(UserWidgetViewModel widget)
        {
            var pacSettings = await _pacSettings.GetSetting();

            int count = 0;
            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(pacSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(pacSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(pacSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(pacSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1);
                }
            }

            string displayStr = "";
            try
            {
                var submitted = await _clearanceService.QueryableList
                                        .Where(c => c.PacClearanceStatusesHistory.Any(d => d.NewStatus.ToLower() == "submitted"
                                            && d.DateChanged.Value.Date >= startDate.Date
                                            && d.DateChanged.Value.Date <= DateTime.Now.Date)
                                        )
                                        .Select(d => d.PacId)
                                        .Distinct()
                                        .CountAsync();
                var searched = await _clearanceService.QueryableList
                                        .Where(c => c.ClearanceStatus.ToLower() != "submitted" 
                                        && c.ClearanceStatus.ToLower() != "draft"
                                        && c.ClearanceStatusDate.Value.Date >= startDate.Date && c.ClearanceStatusDate.Value.Date <= DateTime.Now.Date
                                        )
                                        .CountAsync();
                count = (int)Math.Round((decimal)searched * 100 / submitted, 0);
                displayStr = _localizer["Submitted: "] + submitted + _localizer[" Searched: "] + searched;
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Group = "%", Category = displayStr, Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<ChartDTO> YearToDateSubmitted(UserWidgetViewModel widget)
        {
            var pacSettings = await _pacSettings.GetSetting();

            int count = 0;
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            var today = DateTime.Today;
            var firstDay = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(pacSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(pacSettings.FiscalCalendarYearEnd))
            {
                firstDay = DateTime.ParseExact(pacSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(pacSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (firstDay > endDate && today <= endDate)
                {
                    firstDay = firstDay.AddYears(-1);
                }
                else if (firstDay > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1);
                }
            }

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                count = await _clearanceService.QueryableList
                                            .Where(d => d.ClearanceStatus.ToLower() == "submitted" && d.ClearanceStatusDate.Value.Date >= firstDay.Date && d.ClearanceStatusDate.Value.Date <= today.Date
                                                && (!clientFilter.Any() || clientFilter.Contains(d.ClientID ?? 0))
                                            )
                                            .CountAsync();
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Submitted Requests", Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<IEnumerable<object>> PortfolioByStatus(UserWidgetViewModel widget)
        {            
            if (!widget.IsExport)
            {
                try
                {
                    var totalCount = await _clearanceService.QueryableList.CountAsync();

                    var data = await _clearanceService.QueryableList
                                            .GroupBy(ca => ca.ClearanceStatus)
                                            .Select(g => new ChartDTO()
                                            {
                                                Category = g.Key,
                                                Value = Decimal.Round(Convert.ToDecimal(g.Count() * 100.00) / Convert.ToDecimal(totalCount), 2)
                                            })
                                            .ToListAsync();
                    if (data.Count() > 10)
                    {
                        var data1 = data.Where(t => t.Value >= 1).ToList();
                        var data2Value = data.Where(t1 => t1.Value < 1).Sum(d => d.Value);
                        if (data2Value > 0)
                        {
                            var data2Explode = data.Where(t1 => t1.Value < 1).Max(t1 => t1.Explode);
                            var data2 = new List<ChartDTO>()
                            {
                                new ChartDTO()
                                {
                                    Category = "Other",
                                    Value = data2Value,
                                    Explode = data2Explode
                                }
                            };
                            return data1.Union(data2);
                        }
                    }
                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
            else
            {
                try
                {
                    var data = await _clearanceService.QueryableList
                        .Select(t => new PacPortfolioByStatusExportViewModel()
                        {
                            CaseNumber = t.CaseNumber,
                            ClearanceStatus = t.ClearanceStatus,
                            ClearanceStatusDate = t.ClearanceStatusDate,
                            ClearanceTitle = t.ClearanceTitle,
                            DateRequested = t.DateRequested,
                            Requestors = string.Join(", ", t.Inventors.Select(i => i.PatInventor.Inventor)),
                            ClientCode = t.Client.ClientCode,
                            AttorneyCode = t.Attorney.AttorneyCode                        
                        }).ToListAsync();

                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }

        }

        public async Task<IEnumerable<CaseListViewModel>> DraftRequests(UserWidgetViewModel widget)
        {
            try
            {
                var data = await _clearanceService.QueryableList
                                    .Where(c => c.ClearanceStatus.ToLower() == "draft"
                                    )
                                    .Select(g => new CaseListViewModel()
                                    {
                                        Id = g.PacId,
                                        IdType = "Clearance",
                                        System = "PatClearance",
                                        CaseNumber = g.CaseNumber,
                                        Title = g.ClearanceTitle,
                                        DueDate = g.DateRequested
                                    })
                                    .Distinct()
                                    .OrderBy(ty => ty.DueDate)
                                    .ToListAsync();
                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<CaseListViewModel>> SubmittedRequests(UserWidgetViewModel widget)
        {
            var searchedSwitch = widget.CPiUserWidget.GetSetting<int?>("SearchedSwitch");
            var includeSearched = searchedSwitch == null ? false : (searchedSwitch == -1);

            DateTime today = DateTime.Now;
            try
            {
                var data = await _clearanceService.QueryableList
                                    .Where(c => c.ClearanceStatus.ToLower() == "submitted"
                                    //&& (includeSearched || c.ClearanceStatus.ToLower() != "draft")
                                    )
                                    .Select(g => new CaseListViewModel()
                                    {
                                        Id = g.PacId,
                                        IdType = "Clearance",
                                        System = "PatClearance",
                                        CaseNumber = g.CaseNumber,
                                        Title = g.ClearanceTitle,
                                        DueDate = g.DateRequested,
                                        Status = g.ClearanceStatus
                                    })
                                    .Distinct()
                                    .OrderBy(ty => ty.DueDate)
                                    .ToListAsync();
                if (includeSearched)
                {
                    data.AddRange(await _clearanceService.QueryableList
                                    .Where(c => c.ClearanceStatus.ToLower() != "submitted" && c.ClearanceStatus.ToLower() != "draft"
                                    )
                                    .Select(g => new CaseListViewModel()
                                    {
                                        Id = g.PacId,
                                        IdType = "Clearance",
                                        System = "PatClearance",
                                        CaseNumber = g.CaseNumber,
                                        Title = g.PacQuestions.Where(q => q.PacQuestionGuide.PacQuestionGroup.OrderOfEntry == 1 && q.PacQuestionGuide.OrderOfEntry == 1).Select(q => q.Answer).FirstOrDefault(),
                                        DueDate = g.DateRequested,
                                        Status = g.ClearanceStatus
                                    })
                                    .Distinct()
                                    .OrderBy(ty => ty.DueDate)
                                    .ToListAsync());
                }

                foreach (var item in data)
                {
                    if (String.IsNullOrEmpty(item.Status))
                    {
                        item.IsNew = (int)(today - (item.DueDate != null ? item.DueDate : today)).Value.TotalDays;
                    }
                }

                return data.OrderBy(d => d.DueDate).ThenBy(d => d.CaseNumber);
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }
    }    
}