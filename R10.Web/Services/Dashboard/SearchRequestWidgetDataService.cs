using DocumentFormat.OpenXml.Spreadsheet;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json.Linq;
using R10.Core.DTOs;
using R10.Core.Entities.Clearance;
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
    public class SearchRequestWidgetDataService : WidgetDataService, ISearchRequestWidgetDataService
    {

        private readonly ITmcClearanceService _clearanceService;        
        private readonly ISystemSettings<TmcSetting> _tmcSettings;
        private readonly ClaimsPrincipal _user;
        private readonly IStringLocalizer<TrademarkResource> _localizer;

        public SearchRequestWidgetDataService(ICPiDbContext dbContext,
            ITmcClearanceService clearanceService,           
            ISystemSettings<TmcSetting> tmcSettings,
            ClaimsPrincipal user,
            IStringLocalizer<TrademarkResource> localizer
            ) : base(dbContext)
        {
            _clearanceService = clearanceService;

            _tmcSettings = tmcSettings;
            _user = user;
            _localizer = localizer;
        }

        public async Task<ChartDTO> YearToDateSearched(UserWidgetViewModel widget)
        {
            var tmcSettings = await _tmcSettings.GetSetting();

            int count = 0;
            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(tmcSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(tmcSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(tmcSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(tmcSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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
                                        .Where(c => c.TmcClearanceStatusesHistory.Any(d => d.NewStatus.ToLower() == "submitted"
                                            && d.DateChanged.Value.Date >= startDate.Date
                                            && d.DateChanged.Value.Date <= DateTime.Now.Date)
                                        )
                                        .Select(d => d.TmcId)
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
            var tmcSettings = await _tmcSettings.GetSetting();

            int count = 0;
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            var today = DateTime.Today;
            var firstDay = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(tmcSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(tmcSettings.FiscalCalendarYearEnd))
            {
                firstDay = DateTime.ParseExact(tmcSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(tmcSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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
                        .Select(t => new TmcPortfolioByStatusExportViewModel()
                        {
                            CaseNumber = t.CaseNumber,
                            ClearanceStatus = t.ClearanceStatus,
                            ClearanceStatusDate = t.ClearanceStatusDate,
                            DateRequested = t.DateRequested,
                            Requestor = t.Requestor,
                            ClientCode = t.Client.ClientCode,
                            AttorneyCode = t.Attorney.AttorneyCode,
                            TrademarkTagline = t.TmcQuestions.Where(q => q.TmcQuestionGuide.TmcQuestionGroup.OrderOfEntry == 1 && q.TmcQuestionGuide.OrderOfEntry == 1).Select(q => q.Answer).FirstOrDefault(),
                            Country = (string.IsNullOrEmpty(t.NAmerica) ? "" : t.NAmerica) + 
                                        (string.IsNullOrEmpty(t.CSAmerica) ? "" : ", " + t.CSAmerica) +
                                        (string.IsNullOrEmpty(t.Europe) ? "" : ", " + t.Europe) +
                                        (string.IsNullOrEmpty(t.MiddleEast) ? "" : ", " + t.MiddleEast) +
                                        (string.IsNullOrEmpty(t.Africa) ? "" : ", " + t.Africa) +
                                        (string.IsNullOrEmpty(t.Asia) ? "" : ", " + t.Asia) +
                                        (string.IsNullOrEmpty(t.Oceana) ? "" : ", " + t.Oceana)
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
                                        Id = g.TmcId,
                                        IdType = "TmcClearance",
                                        System = "SearchRequest",
                                        CaseNumber = g.CaseNumber,
                                        Title = g.TmcQuestions.Where(q => q.TmcQuestionGuide.TmcQuestionGroup.OrderOfEntry == 1 && q.TmcQuestionGuide.OrderOfEntry == 1).Select(q => q.Answer).FirstOrDefault(),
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
                                        Id = g.TmcId,
                                        IdType = "TmcClearance",
                                        System = "SearchRequest",
                                        CaseNumber = g.CaseNumber,
                                        Title = g.TmcQuestions.Where(q => q.TmcQuestionGuide.TmcQuestionGroup.OrderOfEntry == 1 && q.TmcQuestionGuide.OrderOfEntry == 1).Select(q => q.Answer).FirstOrDefault(),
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
                                        Id = g.TmcId,
                                        IdType = "TmcClearance",
                                        System = "SearchRequest",
                                        CaseNumber = g.CaseNumber,
                                        Title = g.TmcQuestions.Where(q => q.TmcQuestionGuide.GroupId == 1 && q.TmcQuestionGuide.OrderOfEntry == 1).Select(q => q.Answer).FirstOrDefault(),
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