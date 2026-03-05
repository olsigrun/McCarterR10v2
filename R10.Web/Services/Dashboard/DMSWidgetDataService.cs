using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using MsgKit.Enums;
using Newtonsoft.Json.Linq;
using R10.Core.DTOs;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.DashboardViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;

namespace R10.Web.Services
{
    public class DMSWidgetDataService : WidgetDataService, IDMSWidgetDataService
    {
        private readonly IAuthorizationService _authorizationService;
        private readonly IDisclosureService _disclosureService;
        private readonly ICountryApplicationService _countryApplicationService;
        private readonly IEntityService<DMSRecommendation> _recommendationService;
        private readonly IDMSEntityReviewerService _entityReviewerService;
        protected readonly ICPiDbContext _cpiDbContext;
        private readonly ClaimsPrincipal _user;
        private readonly ISystemSettings<DMSSetting> _dmsSettings;
        private readonly IStringLocalizer<PatentResource> _localizer;
        private readonly IChildEntityService<Disclosure, InventionRelatedDisclosure> _relInventionService;
        private readonly IDocumentService _documentService;
        private readonly IPatInventorService _patInventorService;

        public DMSWidgetDataService(ICPiDbContext dbContext,
            IAuthorizationService authorizationService,
            IDisclosureService disclosureService,
            ICountryApplicationService countryApplicationService,
            IEntityService<DMSRecommendation> recommendationService,
            IDMSEntityReviewerService entityReviewerService,
            ICPiDbContext cpiDbContext,
            ClaimsPrincipal user,
            ISystemSettings<DMSSetting> dmsSettings,
            IStringLocalizer<PatentResource> localizer,
            IChildEntityService<Disclosure, InventionRelatedDisclosure> relInventionService,
            IDocumentService documentService,
            IPatInventorService patInventorService
            ) : base(dbContext)
        {
            _disclosureService = disclosureService;
            _countryApplicationService = countryApplicationService;
            _recommendationService = recommendationService;
            _entityReviewerService = entityReviewerService;
            _relInventionService = relInventionService;
            _cpiDbContext = cpiDbContext;

            _authorizationService = authorizationService;
            _user = user;
            _dmsSettings = dmsSettings;
            _localizer = localizer;

            _documentService = documentService;
            _patInventorService = patInventorService;
        }       

        public async Task<ChartDTO> YearToDateGrantedPatents(UserWidgetViewModel widget)
        {
            var dmsSettings = await _dmsSettings.GetSetting();

            var reviewerId = await _disclosureService.GetUserReviewerId(_user.GetEntityFilterType());

            int count = 0;
            var activeSwitch = widget.CPiUserWidget.GetSetting<int?>("ActiveSwitch");
            var includeInactive = activeSwitch == null ? false : (activeSwitch == -1);

            DateTime today = DateTime.Now.Date;
            DateTime startDate = DateTime.Now.FirstDayOfYear();
            DateTime endDate = DateTime.Now.LastDayOfYear();
            
            if (!string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(dmsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(dmsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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

            try
            {
                if (reviewerId != 0)
                {
                    //Reviewer can be from Owner or Client
                    var entityFilter = await _entityReviewerService.QueryableList
                                            .Where(r => r.EntityType == dmsSettings.ReviewerEntityType && r.ReviewerId == reviewerId)
                                            .Select(r => new { EntityType = r.EntityType, EntityId = r.EntityId })
                                            .Distinct()
                                            .ToListAsync();

                    count = await _cpiDbContext.GetRepository<CountryApplication>().QueryableList
                                           .Where(ca => (includeInactive || ca.PatApplicationStatus.ActiveSwitch == true)
                                               && (ca.IssDate >= startDate && ca.IssDate <= endDate)
                                               && (!entityFilter.Any() || entityFilter.Any(r => r.EntityType == CPiEntityType.Client && ca.Invention.ClientID == r.EntityId)
                                                                       || entityFilter.Any(r => r.EntityType == CPiEntityType.Owner && ca.Owners.Any(ow => ow.OwnerID == r.EntityId))
                                                    )
                                            )
                                            .CountAsync();
                }
                else
                {
                    //No need to filter inventorId, CountryApplications already has entity filter for inventor
                    count = await _countryApplicationService.CountryApplications
                                            .Where(ca => (includeInactive || ca.PatApplicationStatus.ActiveSwitch == true)
                                                && (ca.IssDate >= startDate && ca.IssDate <= endDate)
                                            )
                                            .CountAsync();
                }    
                
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Active Cases", Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<ChartDTO> TotalGrantedPatents(UserWidgetViewModel widget)
        {
            var reviewerId = await _disclosureService.GetUserReviewerId(_user.GetEntityFilterType());

            int count = 0;
            var activeSwitch = widget.CPiUserWidget.GetSetting<int?>("ActiveSwitch");
            var includeInactive = activeSwitch == null ? false : (activeSwitch == -1);

            try
            {
                if (reviewerId != 0)
                {
                    //Reviewer can be from Owner or Client
                    var entityFilter = await _entityReviewerService.QueryableList
                                            .Where(r => r.EntityType == CPiEntityType.Client && r.ReviewerId == reviewerId)
                                            .Select(r => new { EntityType = r.EntityType, EntityId = r.EntityId })
                                            .Distinct()
                                            .ToListAsync();

                    count = await _cpiDbContext.GetRepository<CountryApplication>().QueryableList
                                           .Where(ca => (includeInactive || ca.PatApplicationStatus.ActiveSwitch == true)
                                               && ((ca.PatNumber != null && !ca.PatNumber.Equals(string.Empty)) || ca.IssDate != null)
                                               && (!entityFilter.Any() || entityFilter.Any(r => r.EntityType == CPiEntityType.Client && ca.Invention.ClientID == r.EntityId)
                                                                       || entityFilter.Any(r => r.EntityType == CPiEntityType.Owner && ca.OwnerID == r.EntityId)
                                                                       || entityFilter.Any(r => r.EntityType == CPiEntityType.Owner && ca.Owners.Any(ow => ow.OwnerID == r.EntityId))
                                                    )
                                            )
                                            .CountAsync();
                }
                else
                {
                    //No need to filter inventorId, CountryApplications already has entity filter for inventor
                    count = await _countryApplicationService.CountryApplications
                                            .Where(ca => (includeInactive || ca.PatApplicationStatus.ActiveSwitch == true)
                                                && ((ca.PatNumber != null && !ca.PatNumber.Equals(string.Empty)) || ca.IssDate != null) 
                                            )
                                            .CountAsync();
                }                
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Active Cases", Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<IEnumerable<object>> PortfolioByStatus(UserWidgetViewModel widget)
        {            
            var entityFilterType = _user.GetEntityFilterType();
            var reviewerId = await _disclosureService.GetUserReviewerId(entityFilterType);

            //No need to filter inventorId, CountryApplications already has entity filter for inventor
            var countryApps = _countryApplicationService.CountryApplications;

            try
            {
                if (reviewerId != 0)
                {
                    //Reviewer can be from Owner or Client
                    var entityFilter = await _entityReviewerService.QueryableList
                                            .Where(r => r.EntityType == CPiEntityType.Client && r.ReviewerId == reviewerId)
                                            .Select(r => new { EntityType = r.EntityType, EntityId = r.EntityId })
                                            .Distinct()
                                            .ToListAsync();

                    countryApps = _cpiDbContext.GetRepository<CountryApplication>().QueryableList
                                           .Where(ca => (entityFilter.Count > 0 && (entityFilter.Any(r => r.EntityType == CPiEntityType.Client && ca.Invention != null && ca.Invention.ClientID == r.EntityId)
                                                                       || entityFilter.Any(r => r.EntityType == CPiEntityType.Owner && ca.OwnerID == r.EntityId)
                                                                       || entityFilter.Any(r => r.EntityType == CPiEntityType.Owner && ca.Owners != null && ca.Owners.Any(ow => ow.OwnerID == r.EntityId))))
                                                    || (entityFilterType == CPiEntityType.Inventor && ca.Inventors != null && ca.Inventors.Any(i => i.InventorID == reviewerId))
                                            );
                }                
            }
            catch (Exception e)
            {
                var error = e.Message;
                return new List<ChartDTO>();
            }           

            if (!widget.IsExport)
            {
                try
                {
                    var data = await countryApps.GroupBy(ca => ca.ApplicationStatus)
                                            .Select(g => new ChartDTO()
                                            {
                                                Category = g.Key,
                                                Value = Decimal.Round(Convert.ToDecimal(g.Count() * 100.00) / Convert.ToDecimal(countryApps.Count()), 2)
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
                    return new List<ChartDTO>();
                }
            }
            else
            {
                try
                {
                    var data = await countryApps
                            .Select(t => new DMSPatentPortfolioByStatusExportViewModel()
                            {
                                DisclosureNumber = t.Invention != null && t.Invention.DMSId > 0 ? _cpiDbContext.GetRepository<Disclosure>().QueryableList.Where(dms => dms.DMSId == t.Invention.DMSId).Select(dms => dms.DisclosureNumber).FirstOrDefault() : "",
                                CaseNumber = t.CaseNumber,
                                Country = t.Country,
                                SubCase = t.SubCase ?? "",
                                CaseType = t.CaseType ?? "",
                                AppTitle = t.AppTitle ?? "",
                                Status = t.ApplicationStatus ?? "",
                                AppNumber = t.AppNumber ?? "",
                                FilDate = t.FilDate,
                                PubNumber = t.PubNumber ?? "",
                                PubDate = t.PubDate,
                                PatNumber = t.PatNumber ?? "",
                                IssDate = t.IssDate,
                                ExpDate = t.ExpDate
                            }).ToListAsync();

                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<DMSPatentPortfolioByStatusExportViewModel>();
                }
            }
        }

        public async Task<IEnumerable<CaseListViewModel>> DraftDisclosures(UserWidgetViewModel widget)
        {
            var draftStatus = await _disclosureService.GetDraftStatus();
            try
            { 
                var data = await _disclosureService.QueryableList
                                    .Where(dms => dms.DisclosureStatus.ToLower() == draftStatus.ToLower()
                                    )
                                    .Select(g => new CaseListViewModel()
                                    {
                                        Id = g.DMSId,
                                        IdType = "Disclosure",
                                        System = "DMS",
                                        CaseNumber = g.DisclosureNumber,
                                        Title = g.DisclosureTitle,
                                        DueDate = g.DisclosureDate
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

        public async Task<IEnumerable<CaseListViewModel>> SubmittedDisclosures(UserWidgetViewModel widget)
        {           
            var recommendationSwitch = widget.CPiUserWidget.GetSetting<int?>("RecommendationSwitch");
            var includeRecommendation = recommendationSwitch == null ? false : (recommendationSwitch == -1);

            DateTime today = DateTime.Now;
            try
            {
                var data = await _disclosureService.QueryableList
                                    .Where(dms =>                                        
                                        dms.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted")                                        
                                        && (includeRecommendation || dms.Recommendation == null)
                                    )
                                    .Select(g => new CaseListViewModel()
                                    {
                                        Id = g.DMSId,
                                        IdType = "Disclosure",
                                        System = "DMS",
                                        CaseNumber = g.DisclosureNumber,
                                        Title = g.DisclosureTitle,
                                        DueDate = g.SubmittedDate,
                                        Status = g.Recommendation,
                                        IsNew = String.IsNullOrEmpty(g.Recommendation) ? (int)(today - (g.SubmittedDate != null ? g.SubmittedDate : today)).Value.TotalDays : 0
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

        public async Task<ChartDTO> YearToDateSubmittedDisclosures(UserWidgetViewModel widget)
        {
            var dmsSettings = await _dmsSettings.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var inventors = widget.CPiUserWidget.GetSetting<JArray>("Inventors");

            var today = DateTime.Today;
            var firstDay = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearEnd))
            {
                firstDay = DateTime.ParseExact(dmsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(dmsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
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

            int count = 0;

            try
            {
                var inventorFilter = inventors == null ? new List<int>() : inventors.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                
                count = await _disclosureService.QueryableList
                                            .Where(d => d.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted" && h.DisclosureStatusDate.Value.Date >= firstDay.Date && h.DisclosureStatusDate.Value.Date <= today.Date) 
                                                && (!clientFilter.Any() || clientFilter.Contains(d.ClientID ?? 0))
                                                && (!inventorFilter.Any() || d.Inventors.Any(i => inventorFilter.Contains(i.InventorID)))
                                            )
                                            .CountAsync();                
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Submitted Disclosures", Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<ChartDTO> YearToDateDisclosureReviewed(UserWidgetViewModel widget)
        {
            var dmsSettings = await _dmsSettings.GetSetting();

            int count = 0;
            var today = DateTime.Today;
            var firstDay = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearEnd))
            {
                firstDay = DateTime.ParseExact(dmsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(dmsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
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

            string displayStr = "";
            try
            {
                var submitted = await _disclosureService.QueryableList
                                        .Where(dms =>                                         
                                            dms.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted" 
                                                                                && h.DisclosureStatusDate.Value.Date >= firstDay.Date 
                                                                                && h.DisclosureStatusDate.Value.Date <= today.Date)
                                        )
                                        .CountAsync();
                var reviewed = await _disclosureService.QueryableList
                                        .Where(dms =>
                                            dms.Recommendation != null
                                            && dms.Reviews.Any(rev => rev.DMSId == dms.DMSId && rev.Rating.RatingValue > 0)
                                            && dms.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted" && h.DisclosureStatusDate.Value.Date >= firstDay.Date && h.DisclosureStatusDate.Value.Date <= today.Date)
                                        )
                                        .CountAsync();
                count = (int)Math.Round((decimal)reviewed * 100 / submitted, 0);
                displayStr = _localizer["Submitted: "] + submitted + _localizer[" Reviewed: "] + reviewed;
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Group = "%", Category = displayStr , Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<ChartDTO> YearToDateDisclosureApproved(UserWidgetViewModel widget)
        {
            var dmsSettings = await _dmsSettings.GetSetting();

            int count = 0;
            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(dmsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(dmsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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
                var genInvention = await _recommendationService.QueryableList
                                        .Where(rec => rec.IsGenInvention == true)
                                        .Select(rec => rec.Recommendation).ToListAsync();

                var reviewed = await _disclosureService.QueryableList
                                        .Where(dms =>                                        
                                            dms.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted" && h.DisclosureStatusDate.Value.Date >= startDate.Date && h.DisclosureStatusDate.Value.Date <= today.Date)
                                            && dms.Reviews.Any(rev => rev.DMSId == dms.DMSId && rev.Rating.RatingValue > 0) 
                                            && dms.Recommendation != null
                                        )
                                        .CountAsync();
                var approved = await _disclosureService.QueryableList
                                        .Where(dms =>                                        
                                            dms.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted" && h.DisclosureStatusDate.Value.Date >= startDate.Date && h.DisclosureStatusDate.Value.Date <= today.Date)
                                            && dms.Reviews.Any(rev => rev.DMSId == dms.DMSId && rev.Rating.RatingValue > 0) 
                                            && dms.Recommendation != null
                                            && genInvention.Contains(dms.Recommendation)
                                        )
                                        .CountAsync();

                count = (int)Math.Round((decimal)approved * 100 / reviewed, 0);
                displayStr = _localizer["Reviewed: "] + reviewed + _localizer[" Approved: "] + approved;
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Group = "%", Category = displayStr, Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<IEnumerable<CaseListViewModel>> DisclosuresUnderReview(UserWidgetViewModel widget)
        {            
            try
            {
                var data = await _disclosureService.QueryableList
                                    .Where(dms =>                                    
                                        dms.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted")
                                        && (!dms.Reviews.Any() || !dms.Reviews.Any(r => r.DMSId == dms.DMSId && r.Rating.RatingValue > 0))
                                        && dms.Recommendation == null                                    
                                    )
                                    .Select(g => new CaseListViewModel()
                                    {
                                        Id = g.DMSId,
                                        IdType = "Disclosure",
                                        System = "DMS",
                                        CaseNumber = g.DisclosureNumber,
                                        Title = g.DisclosureTitle,
                                        DueDate = g.SubmittedDate,
                                        Status = g.Recommendation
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

        public async Task<IEnumerable<StackedChartViewModel>> DisclosurePortfolio(UserWidgetViewModel widget)
        {
            var dmsSettings = await _dmsSettings.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var inventors = widget.CPiUserWidget.GetSetting<JArray>("Inventors");

            var today = DateTime.Today;
            var fiveYearsAgo = today.FirstDayOfYear().AddYears(-5);
            var endDate = today;

            if (!string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearEnd))
            {
                fiveYearsAgo = DateTime.ParseExact(dmsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(dmsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                //Calculate FY
                if (fiveYearsAgo > endDate && today <= endDate)
                {
                    fiveYearsAgo = fiveYearsAgo.AddYears(-6);
                }
                else if (fiveYearsAgo > endDate && today > endDate)
                {
                    fiveYearsAgo = fiveYearsAgo.AddYears(-5);
                }
                else
                {
                    fiveYearsAgo = fiveYearsAgo.AddYears(-5);
                }
            }

            try
            {
                var inventorFilter = inventors == null ? new List<int>() : inventors.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                var submittedCount = _disclosureService.QueryableList
                                            .Where(d =>                                                
                                                d.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted" && h.DisclosureStatusDate.Value.Date >= fiveYearsAgo.Date && h.DisclosureStatusDate.Value.Date <= today.Date)
                                                && (!clientFilter.Any() || clientFilter.Contains(d.ClientID ?? 0))
                                                && (!inventorFilter.Any() || d.Inventors.Any(i => inventorFilter.Contains(i.InventorID)))
                                            )
                                            .Select(d => new
                                            {
                                                SubmittedDate = d.DMSDisclosureStatusesHistory.Where(st => st.DisclosureStatus.ToLower() == "submitted").Select(d => d.DisclosureStatusDate).Min().Value.Year
                                            })
                                            .AsEnumerable()
                                            .GroupBy(grp => new { Year = grp.SubmittedDate })
                                            .Select(d => new StackedChartViewModel()
                                            {
                                                Category = d.Key.Year.ToString(),
                                                StackLayer1 = d.Count()
                                            })
                                            .ToList();
                
                var genInvention = await _recommendationService.QueryableList
                                        .Where(rec => rec.IsGenInvention == true)
                                        .Select(rec => rec.Recommendation).ToListAsync();

                var approvedCount = _disclosureService.QueryableList
                                        .Where(dms =>                                            
                                            dms.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted" && h.DisclosureStatusDate.Value.Date >= fiveYearsAgo.Date && h.DisclosureStatusDate.Value.Date <= today.Date)
                                            && dms.Reviews.Any(rev => rev.DMSId == dms.DMSId && rev.Rating.RatingValue > 0) && dms.Recommendation != null
                                            && genInvention.Contains(dms.Recommendation)
                                            && (!clientFilter.Any() || clientFilter.Contains(dms.ClientID ?? 0))
                                            && (!inventorFilter.Any() || dms.Inventors.Any(i => inventorFilter.Contains(i.InventorID)))
                                        )
                                        .Select(d => new
                                        {
                                            SubmittedDate = d.DMSDisclosureStatusesHistory.Where(st => st.DisclosureStatus.ToLower() == "submitted").Select(d => d.DisclosureStatusDate).Min().Value.Year
                                        })
                                        .AsEnumerable()
                                        .GroupBy(grp => new { Year = grp.SubmittedDate })                                        
                                        .Select(d => new StackedChartViewModel()
                                        {
                                            Category = d.Key.Year.ToString(),
                                            StackLayer2 = d.Count()
                                        })
                                        .ToList();

                var result = submittedCount;
                
                foreach (var item in approvedCount)
                {
                    var data = result.Where(d => d.Category == item.Category).FirstOrDefault();
                    if (data != null)
                        data.StackLayer2 = item.StackLayer2;
                }

                return result;                             
            }
            catch (Exception e)
            {
                var err = e.Message;

                return null;
            }
        }

        public async Task<ChartDTO> AverageDateSubmissionToFiling(UserWidgetViewModel widget)
        {
            var dmsSettings = await _dmsSettings.GetSetting();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            
            int count = 0;
            
            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                var genInvention = await _recommendationService.QueryableList
                                        .Where(rec => rec.IsGenInvention == true)
                                        .Select(rec => rec.Recommendation).ToListAsync();

                count = (int)(_disclosureService.QueryableList                                        
                                        .Where(dms =>                                            
                                            dms.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted")
                                            && dms.Reviews.Any(rev => rev.DMSId == dms.DMSId && rev.Rating.RatingValue > 0) 
                                            && dms.Recommendation != null
                                            && genInvention.Contains(dms.Recommendation)
                                            && dms.SubmittedDate != null && dms.RecommendationDate != null
                                            && (!clientFilter.Any() || clientFilter.Contains(dms.ClientID ?? 0))
                                        )
                                        .Select(d => new
                                        {
                                            SubmittedDate = d.DMSDisclosureStatusesHistory.Where(st => st.DisclosureStatus.ToLower() == "submitted").Select(d => d.DisclosureStatusDate).Min().Value,
                                            RecommendationDate = d.RecommendationDate
                                        })
                                        .AsEnumerable()
                                        .Average(d => ((DateTime)d.SubmittedDate - (DateTime)d.RecommendationDate).TotalDays));
                
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Average number of days", Value = Math.Abs(count), Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<IEnumerable<ChartDTO>> PortfolioByClient(UserWidgetViewModel widget)
        {
            var dmsSettings = await _dmsSettings.GetSetting();
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            string submiitedDateFromStr = settings.Property("SubmittedDateFrom") != null ? settings["SubmittedDateFrom"].Value<string>() : "";
            DateTime? startDate = !string.IsNullOrEmpty(submiitedDateFromStr) ? DateTime.ParseExact(submiitedDateFromStr, "MM/dd/yyyy", CultureInfo.InvariantCulture) : null;
            string submiitedDateToStr = settings.Property("SubmittedDateTo") != null ? settings["SubmittedDateTo"].Value<string>() : "";
            DateTime? endDate = !string.IsNullOrEmpty(submiitedDateToStr) ? DateTime.ParseExact(submiitedDateToStr, "MM/dd/yyyy", CultureInfo.InvariantCulture) : null;

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                var data = await _disclosureService.QueryableList
                                        .Where(dms =>                                            
                                            dms.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted"
                                                && (startDate == null  || h.DisclosureStatusDate >= startDate)
                                                && (endDate == null || h.DisclosureStatusDate <= endDate))
                                            && dms.ClientID != null
                                            && (!clientFilter.Any() || clientFilter.Contains(dms.ClientID ?? 0))
                                        )
                                        .GroupBy(grp => grp.Client.ClientCode)
                                        .Select(d => new ChartDTO()
                                        {
                                            Category = d.Key,
                                            Value = d.Count()
                                        })
                                        .ToListAsync();

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            } 
        }

        public async Task<IEnumerable<object>> YearToDatePortfolioByStatus(UserWidgetViewModel widget)
        {
            var dmsSettings = await _dmsSettings.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var inventors = widget.CPiUserWidget.GetSetting<JArray>("Inventors");

            var inventorFilter = inventors == null ? new List<int>() : inventors.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            DateTime today = DateTime.Now.Date;
            DateTime startDate = DateTime.Now.FirstDayOfYear();
            DateTime endDate = DateTime.Now.LastDayOfYear();

            if (!string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(dmsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(dmsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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

            var disclosures = _disclosureService.QueryableList.Where(d => d.DateCreated.Value.Date >= startDate.Date 
                                                && d.DateCreated.Value.Date <= endDate.Date 
                                                &&  (!clientFilter.Any() || clientFilter.Contains(d.ClientID ?? 0))
                                                && (!inventorFilter.Any() || d.Inventors.Any(i => inventorFilter.Contains(i.InventorID))));


            if (!widget.IsExport)
            {
                try
                {
                    

                    var data = await disclosures.GroupBy(ca => ca.DisclosureStatus)
                                            .Select(g => new ChartDTO()
                                            {
                                                Category = g.Key,
                                                Value = Decimal.Round(Convert.ToDecimal(g.Count() * 100.00) / Convert.ToDecimal(disclosures.Count()), 2)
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
                    var data = await disclosures
                            .Select(t => new DmsPortfolioByStatusExportViewModel()
                            {
                                DisclosureNumber = t.DisclosureNumber,                                
                                DisclosureTitle = t.DisclosureTitle,
                                DisclosureStatus = t.DisclosureStatus,
                                DisclosureStatusDate = t.DisclosureStatusDate,
                                ClientCode = t.Client.ClientCode,
                                ClientName = t.Client.ClientName,
                                Inventors = String.Join("; ", t.Inventors.Select(i => i.PatInventor.Inventor))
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

        public async Task<ChartDTO> AverageDateFilingDecisionToFiling(UserWidgetViewModel widget)
        {
            var dmsSettings = await _dmsSettings.GetSetting();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            int count = 0;

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                var genInvention = await _recommendationService.QueryableList
                                        .Where(rec => rec.IsGenInvention == true)
                                        .Select(rec => rec.Recommendation).ToListAsync();

                var disclosures = await _disclosureService.QueryableList
                                        .Where(dms =>                                            
                                            dms.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted")
                                            && dms.Reviews.Any(rev => rev.DMSId == dms.DMSId && rev.Rating.RatingValue > 0)
                                            && dms.Recommendation != null
                                            && genInvention.Contains(dms.Recommendation)
                                            //&& dms.SubmittedDate != null 
                                            && dms.RecommendationDate != null
                                            && (!clientFilter.Any() || clientFilter.Contains(dms.ClientID ?? 0))                                           
                                        )
                                        .Select(d => new
                                        {
                                            DMSId = d.DMSId,
                                            RecommendationDate = d.RecommendationDate,                                            
                                        })
                                        .ToListAsync();

                count = (int)_cpiDbContext.GetRepository<CountryApplication>().QueryableList
                                          .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true && ca.FilDate != null && ca.Invention.DMSId != null)
                                          .Select(d => new
                                          {
                                              d.Invention.DMSId,
                                              d.FilDate
                                          })
                                          .AsEnumerable()
                                          .Where(ca => disclosures.Any(d => d.DMSId == ca.DMSId))
                                          .Select(d => new
                                          {
                                              FilDate = d.FilDate,
                                              RecommendationDate = disclosures.Where(disc => disc.DMSId == d.DMSId).Select(disc => disc.RecommendationDate).FirstOrDefault()
                                          })
                                          .Average(d => ((DateTime)d.RecommendationDate - (DateTime)d.FilDate).TotalDays);
                
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Average number of days", Value = Math.Abs(count), Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<IEnumerable<ChartDTO>> DisclosuresPerMonth(UserWidgetViewModel widget)
        {
            var dmsSettings = await _dmsSettings.GetSetting();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            DateTime today = DateTime.Now.Date;
            DateTime startDate = DateTime.Now.FirstDayOfYear();
            DateTime endDate = DateTime.Now.LastDayOfYear();
            DateTime lastYearStartDate = DateTime.Now.FirstDayOfYear();
            DateTime lastYearEndDate = DateTime.Now.LastDayOfYear();

            if (!string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(dmsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(dmsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(dmsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);                

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1);
                }

                lastYearStartDate = startDate.AddYears(-1);
                lastYearEndDate = endDate.AddYears(-1);
            }

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                var data = _disclosureService.QueryableList
                                        .Where(dms =>
                                            dms.DMSDisclosureStatusesHistory.Any(h => h.DisclosureStatus.ToLower() == "submitted" 
                                                                            && h.DisclosureStatusDate.Value.Date >= lastYearStartDate.Date && h.DisclosureStatusDate.Value.Date <= endDate.Date)
                                            && (!clientFilter.Any() || clientFilter.Contains(dms.ClientID ?? 0))
                                        )
                                        .Select(d => new { 
                                            d.DMSId, 
                                            SubmittedDate = d.DMSDisclosureStatusesHistory.Where(st => st.DisclosureStatus.ToLower() == "submitted").Select(d => d.DisclosureStatusDate).Min().Value
                                        })
                                        .AsEnumerable()
                                        .GroupBy(grp => new { Month = grp.SubmittedDate.ToString("MMM"), Year = grp.SubmittedDate.Year })
                                        .Select(d => new ChartDTO()
                                        {
                                            Category = d.Key.Month,
                                            Group = d.Key.Year.ToString(),
                                            Value = d.Count()
                                        })
                                        .ToList();

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<CaseListViewModel>> DisclosuresNeedSignature(UserWidgetViewModel widget)
        {
            var settings = await _dmsSettings.GetSetting();

            var userEntityType = _user.GetEntityFilterType();            
            var inventorId = await _disclosureService.GetUserInventorId();
            var reviewerId = await _disclosureService.GetUserReviewerId(userEntityType);
            var modifyUser = (await _authorizationService.AuthorizeAsync(_user, DMSAuthorizationPolicy.FullModify)).Succeeded;
            
            var inventors = widget.CPiUserWidget.GetSetting<JArray>("Inventors");

            try
            {
                var inventorEmail = await _patInventorService.QueryableList.Where(d => d.InventorID == inventorId).Select(d => d.EMail).FirstOrDefaultAsync();
                var inventorFilter = inventors == null ? new List<int>() : inventors.Select(a => (int)a).ToList();
                var draftStatus = await _disclosureService.GetDraftStatus();

                var ds = _disclosureService.QueryableList;

                if (settings.IsESignatureOn)
                {
                    ds = ds.Where(d => (d.DisclosureStatus.ToLower() == draftStatus.ToLower() || d.DisclosureStatus.ToLower() == settings.SignatureStatus.ToLower()));
                    if (settings.IsSharePointIntegrationOn)
                    {                        
                        //inventor
                        if (inventorId > 0 && reviewerId == 0)
                        {
                            ds = ds.Where(d => _documentService.SharePointFileSignatures.Any(s => s.SignatureFileId == d.SignatureFileId
                                                && s.EnvelopeStatus.ToLower() != DocuSignEnvelopeStatus.completed.ToString().ToLower()
                                                && _documentService.DocFileSignatureRecipients.Any(r => r.EnvelopeId == s.EnvelopeId
                                                    && r.RecipientType.ToLower() == "signer" && r.Status.ToLower() != DocuSignRecipientStatus.completed.ToString().ToLower()
                                                    && r.Email.ToLower() == inventorEmail.ToLower()
                                                )
                                            )
                                        );
                        }
                        //inventor-reviewer OR modify 
                        else if ((inventorId > 0 && reviewerId > 0) || modifyUser)
                        {
                            var inventorEmailFilter = await _patInventorService.QueryableList
                                                                .Where(d => inventorFilter.Any() && inventorFilter.Contains(d.InventorID))
                                                                .Select(d => d.EMail).ToListAsync();

                            ds = ds.Where(d => _documentService.SharePointFileSignatures.Any(s => s.SignatureFileId == d.SignatureFileId
                                                && s.EnvelopeStatus.ToLower() != DocuSignEnvelopeStatus.completed.ToString().ToLower()
                                                && _documentService.DocFileSignatureRecipients.Any(r => r.EnvelopeId == s.EnvelopeId
                                                    && r.RecipientType.ToLower() == "signer" && r.Status.ToLower() != DocuSignRecipientStatus.completed.ToString().ToLower()
                                                    && (!inventorFilter.Any() || inventorEmailFilter.Contains(r.Email))
                                                )
                                            )
                                        );
                        }
                    }
                    else
                    {
                        //inventor
                        if (inventorId > 0 && reviewerId == 0)
                        {
                            ds = ds.Where(d => _documentService.DocFileSignatures.Any(s => s.SignatureFileId == d.SignatureFileId
                                                && s.EnvelopeStatus.ToLower() != DocuSignEnvelopeStatus.completed.ToString().ToLower()
                                                && _documentService.DocFileSignatureRecipients.Any(r => r.EnvelopeId == s.EnvelopeId
                                                    && r.RecipientType.ToLower() == "signer" && r.Status.ToLower() != DocuSignRecipientStatus.completed.ToString().ToLower()
                                                    && r.Email.ToLower() == inventorEmail.ToLower()
                                                )
                                            )
                                        );                            
                        }
                        //inventor-reviewer OR modify 
                        else if ((inventorId > 0 && reviewerId > 0) || modifyUser)
                        {
                            var inventorEmailFilter = await _patInventorService.QueryableList
                                                                .Where(d => inventorFilter.Any() && inventorFilter.Contains(d.InventorID))
                                                                .Select(d => d.EMail).ToListAsync();

                            ds = ds.Where(d => _documentService.DocFileSignatures.Any(s => s.SignatureFileId == d.SignatureFileId
                                                && s.EnvelopeStatus.ToLower() != DocuSignEnvelopeStatus.completed.ToString().ToLower()
                                                && _documentService.DocFileSignatureRecipients.Any(r => r.EnvelopeId == s.EnvelopeId
                                                    && r.RecipientType.ToLower() == "signer" && r.Status.ToLower() != DocuSignRecipientStatus.completed.ToString().ToLower()
                                                    && (!inventorFilter.Any() || inventorEmailFilter.Contains(r.Email))
                                                )
                                            )
                                        );
                        }
                    }                    
                }
                else
                {
                    ds = ds.Where(d => d.DisclosureStatus.ToLower() == draftStatus.ToLower());
                    //inventor
                    if (inventorId > 0 && reviewerId == 0)
                    {
                        ds = ds.Where(dms => dms.Inventors.Any(i => i.InventorID == inventorId && (string.IsNullOrEmpty(i.Initial) || i.InitialDate == null)));
                    }
                    //inventor-reviewer OR modify 
                    else if ((inventorId > 0 && reviewerId > 0) || modifyUser)
                    {
                        ds = ds.Where(dms => dms.Inventors.Any(i => (string.IsNullOrEmpty(i.Initial) || i.InitialDate == null) && (!inventorFilter.Any() || inventorFilter.Contains(i.InventorID))));
                    }
                }                

                var data = await ds.Select(g => new CaseListViewModel()
                                    {
                                        Id = g.DMSId,
                                        IdType = "Disclosure",
                                        System = "DMS",
                                        CaseNumber = g.DisclosureNumber,
                                        Title = g.DisclosureTitle,
                                        DueDate = g.DisclosureDate,
                                        Remarks = String.Join("; ", g.Inventors.Select(i => i.PatInventor.Inventor))
                                    })                                    
                                    .OrderBy(ty => ty.DueDate)
                                    .ToListAsync();
                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return new List<CaseListViewModel>();
            }
        }
    }    
}
