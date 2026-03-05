using DocumentFormat.OpenXml.Wordprocessing;
using iText.Kernel.Pdf.Filters;
using Kendo.Mvc.Extensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Core.Interfaces.Patent;
using R10.Core.Interfaces.Shared;
using R10.Core.Services;
using R10.Core.Services.Shared;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.DashboardViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Linq.Expressions;
using System.Net;
using System.Net.Http;
using System.Reflection.PortableExecutable;
using System.Runtime.Serialization.Formatters.Binary;
using System.Security.Claims;
using System.Text;
using System.Threading.Tasks;
using System.Web;

namespace R10.Web.Services
{
    public class PatentWidgetDataService : WidgetDataService, IPatentWidgetDataService
    {
        private readonly IAuthorizationService _authService;
        private readonly ClaimsPrincipal _user;
        private readonly IDisclosureService _disclosureService;
        private readonly IInventionService _inventionService;
        private readonly ICountryApplicationService _countryApplicationService;
        private readonly IActionDueService<PatActionDue, PatDueDate> _actionDueService;
        private readonly IDueDateService<PatActionDue, PatDueDate> _dueDateService;
        private readonly IActionDueService<PatActionDueInv, PatDueDateInv> _patInvActionDueService;
        private readonly IDueDateService<PatActionDueInv, PatDueDateInv> _patInvDueDateService;
        private readonly IRTSService _rtsService;
        private readonly IMultipleEntityService<PatInventorApp> _patInventorAppService;
        private readonly IMultipleEntityService<Invention, PatInventorInv> _patInventorInvService;
        private readonly IChildEntityService<Invention, PatKeyword> _keywordService;
        private readonly IChildEntityService<Disclosure, DMSKeyword> _dmsKeywordService;
        private readonly ICostTrackingService<PatCostTrack> _costTrackingService;
        private readonly ICostTrackingService<PatCostTrackInv> _invCostTrackingService;
        private readonly IEntityService<PatCountryLawUpdate> _countryLawUpdateService;
        private readonly IPatCountryLawService _countryLawService;
        private readonly IEntityService<PatInventorAppAward> _patInventorAwardService;
        private readonly IEntityService<PatInventorDMSAward> _dmsInventorAwardService;

        private readonly IWebLinksService _weblinkService;

        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly ExportHelper _exportHelper;
        private readonly IAttorneyService _attorneyService;
        private readonly UserManager<CPiUser> _userManager;
        private readonly ICPiUserGroupManager _groupManager;
        private readonly INumberFormatService _numberFormatService;
        private readonly IMemoryCache _memoryCache;
        private readonly IStringLocalizer<PatentResource> _localizer;

        private readonly string culture = Thread.CurrentThread.CurrentCulture.Name;

        public PatentWidgetDataService(ICPiDbContext dbContext,
            IAuthorizationService authService,
            ClaimsPrincipal user,
            IMemoryCache memoryCache,
            IDisclosureService disclosureService,
            IInventionService inventionService, 
            ICountryApplicationService countryApplicationService,
            IActionDueService<PatActionDue, PatDueDate> actionDueService,
            IDueDateService<PatActionDue, PatDueDate> dueDateService,
            IActionDueService<PatActionDueInv, PatDueDateInv> patInvActionDueService,
            IDueDateService<PatActionDueInv, PatDueDateInv> patInvDueDateService,
            IMultipleEntityService<PatInventorApp> patInventorAppService,
            IMultipleEntityService<Invention, PatInventorInv> patInventorInvService,
            IChildEntityService<Invention, PatKeyword> keywordService,
            IChildEntityService<Disclosure, DMSKeyword> dmsKeywordService,
            ICostTrackingService<PatCostTrack> costTrackingService,
            ICostTrackingService<PatCostTrackInv> invCostTrackingService,
            IEntityService<PatCountryLawUpdate> countryLawUpdateService,
            IEntityService<PatInventorAppAward> patInventorAwardService,
            IEntityService<PatInventorDMSAward> dmsInventorAwardService,
            IWebLinksService weblinkService,
            ISystemSettings<PatSetting> patSettings,
            ExportHelper exportHelper,
            IRTSService rtsService,
            INumberFormatService numberFormatService,
            IAttorneyService attorneyService,
            UserManager<CPiUser> userManager,
            ICPiUserGroupManager groupManager,
            IPatCountryLawService countryLawService,
            IStringLocalizer<PatentResource> localizer
            ) : base(dbContext)
        {
            _memoryCache = memoryCache;
            _authService = authService;
            _user = user;

            _disclosureService = disclosureService;
            _inventionService = inventionService;
            _countryApplicationService = countryApplicationService;
            _actionDueService = actionDueService;
            _dueDateService = dueDateService;
            _patInvActionDueService = patInvActionDueService;
            _patInvDueDateService = patInvDueDateService;
            _rtsService = rtsService;
            _patInventorAppService = patInventorAppService;
            _patInventorInvService = patInventorInvService;
            _keywordService = keywordService;
            _dmsKeywordService = dmsKeywordService;
            _costTrackingService = costTrackingService;
            _invCostTrackingService = invCostTrackingService;
            _countryLawUpdateService = countryLawUpdateService;
            _countryLawService = countryLawService;
            _attorneyService = attorneyService;
            _patInventorAwardService = patInventorAwardService;
            _dmsInventorAwardService = dmsInventorAwardService;

            _weblinkService = weblinkService;
            _patSettings = patSettings;
            _exportHelper = exportHelper;
            _numberFormatService = numberFormatService;
            _userManager = userManager;
            _groupManager = groupManager;
            _localizer = localizer;
        }

        public async Task<IEnumerable<object>> AttorneyCaseLoad(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var statuses = widget.CPiUserWidget.GetSetting<JArray>("Statuses");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var attyPosFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();
            var statusFilter = statuses == null ? new List<int>() : statuses.Select(a => (int)a).ToList();

            bool showOfficeAtions = settings.Property("ShowOfficeActions") != null ? (settings["ShowOfficeActions"] ?? false).Value<bool>() : false;

            var dueDates = _dueDateService.QueryableList
                                        .Where(d => d.DateTaken == null 
                                            && (d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue!.CountryApplication!.PatApplicationStatus.ActiveSwitch : false) 
                                            && (!showOfficeAtions || d.PatActionDue.IsOfficeAction)
                                            && (!clientFilter.Any() || clientFilter.Contains(d.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                            && (!statusFilter.Any() || statusFilter.Contains(d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue!.CountryApplication!.PatApplicationStatus.StatusId : 0))
                                            && ((!attyPosFilter.Any() &&
                                                        (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication!.Invention!.Attorney1ID ?? 0)
                                                                            || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                            || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                            || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                            || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0))
                                                ) ||
                                                (attyPosFilter.Contains(1) && d.PatActionDue.CountryApplication!.Invention!.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney1ID ?? 0))) ||
                                                (attyPosFilter.Contains(2) && d.PatActionDue.CountryApplication!.Invention!.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0))) ||
                                                (attyPosFilter.Contains(3) && d.PatActionDue.CountryApplication!.Invention!.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0))) ||
                                                (attyPosFilter.Contains(4) && d.PatActionDue.CountryApplication!.Invention!.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0))) ||
                                                (attyPosFilter.Contains(5) && d.PatActionDue.CountryApplication!.Invention!.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0))))
                                        );

            if (!widget.IsExport)
            {
                try
                {
                    var raw_data = await dueDates
                                        .Select(d => new
                                        {
                                            DDId = d.DDId,
                                            Country = d.PatActionDue!.CountryApplication!.Country == "US" ? "US" : "FOREIGN",
                                            Attorney1Name = d.PatActionDue!.CountryApplication!.Invention!.Attorney1 != null ? d.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyName : "",
                                            Attorney1ID = d.PatActionDue.CountryApplication.Invention.Attorney1ID ?? 0,
                                            Attorney1Code = d.PatActionDue.CountryApplication.Invention.Attorney1 != null ? d.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyCode : "",

                                            Attorney2Name = d.PatActionDue!.CountryApplication!.Invention!.Attorney2 != null ? d.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyName : "",
                                            Attorney2ID = d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0,
                                            Attorney2Code = d.PatActionDue.CountryApplication.Invention.Attorney2 != null ? d.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyCode : "",

                                            Attorney3Name = d.PatActionDue!.CountryApplication!.Invention!.Attorney3 != null ? d.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyName : "",
                                            Attorney3ID = d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0,
                                            Attorney3Code = d.PatActionDue.CountryApplication.Invention.Attorney3 != null ? d.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyCode : "",

                                            Attorney4Name = d.PatActionDue!.CountryApplication!.Invention!.Attorney4 != null ? d.PatActionDue.CountryApplication.Invention.Attorney4.AttorneyName : "",
                                            Attorney4ID = d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0,
                                            Attorney4Code = d.PatActionDue.CountryApplication.Invention.Attorney4 != null ? d.PatActionDue.CountryApplication.Invention.Attorney4.AttorneyCode : "",

                                            Attorney5Name = d.PatActionDue!.CountryApplication!.Invention!.Attorney5 != null ? d.PatActionDue.CountryApplication.Invention.Attorney5.AttorneyName : "",
                                            Attorney5ID = d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0,
                                            Attorney5Code = d.PatActionDue.CountryApplication.Invention.Attorney5 != null ? d.PatActionDue.CountryApplication.Invention.Attorney5.AttorneyCode : ""
                                        })
                                        .ToListAsync();

                    var data = raw_data.SelectMany(d => new List<AttorneyCaseStatusViewModel>()
                                        {
                                            new AttorneyCaseStatusViewModel()
                                            {
                                                Category = d.Attorney1Name,
                                                Group = d.Country,
                                                Value = d.Attorney1ID,
                                                Id = d.DDId,
                                                LegendOrder = 1,
                                                Color = d.Attorney1Code
                                            },
                                            new AttorneyCaseStatusViewModel()
                                            {
                                                Category = d.Attorney2Name,
                                                Group = d.Country,
                                                Value = d.Attorney2ID,
                                                Id = d.DDId,
                                                LegendOrder = 2,
                                                Color = d.Attorney2Code
                                            },
                                            new AttorneyCaseStatusViewModel()
                                            {
                                                Category = d.Attorney3Name,
                                                Group = d.Country,
                                                Value = d.Attorney3ID,
                                                Id = d.DDId,
                                                LegendOrder = 3,
                                                Color = d.Attorney3Code
                                            },
                                            new AttorneyCaseStatusViewModel()
                                            {
                                                Category = d.Attorney4Name,
                                                Group = d.Country,
                                                Value = d.Attorney4ID,
                                                Id = d.DDId,
                                                LegendOrder = 4,
                                                Color = d.Attorney4Code
                                            },
                                            new AttorneyCaseStatusViewModel()
                                            {
                                                Category = d.Attorney5Name,
                                                Group = d.Country,
                                                Value = d.Attorney5ID,
                                                Id = d.DDId,
                                                LegendOrder = 5,
                                                Color = d.Attorney5Code
                                            }
                                        })
                                        .Where(d => !string.IsNullOrEmpty(d.Category) && (!attyFilter.Any() || attyFilter.Contains((int)d.Value)) && (!attyPosFilter.Any() || attyPosFilter.Contains(d.LegendOrder)))
                                        .GroupBy(d => new { d.Category, d.Group, d.Id, d.Color })
                                        .GroupBy(g => new { g.Key.Category, g.Key.Group, g.Key.Color })
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key.Category,
                                            Group = g.Key.Group,
                                            Color = g.Key.Color,
                                            Value = g.Count()
                                        })
                                        .ToList();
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
                    var data = await dueDates.Select(t => new PatAttyCaseLoadExportViewModel()
                                        {
                                            CaseNumber = t.PatActionDue!.CaseNumber,
                                            Country = t.PatActionDue.CountryApplication!.Country,
                                            SubCase = t.PatActionDue.CountryApplication.SubCase ?? "",
                                            CaseType = t.PatActionDue.CountryApplication.CaseType ?? "",
                                            AppTitle = t.PatActionDue.CountryApplication.AppTitle ?? "",
                                            Status = t.PatActionDue.CountryApplication.ApplicationStatus ?? "",
                                            AppNumber = t.PatActionDue.CountryApplication.AppNumber ?? "",
                                            FilDate = t.PatActionDue.CountryApplication.FilDate,
                                            PubNumber = t.PatActionDue.CountryApplication.PubNumber ?? "",
                                            PubDate = t.PatActionDue.CountryApplication.PubDate,
                                            PatNumber = t.PatActionDue.CountryApplication.PatNumber ?? "",
                                            IssDate = t.PatActionDue.CountryApplication.IssDate,
                                            ActionType = t.PatActionDue.ActionType ?? "",
                                            BaseDate = t.PatActionDue.BaseDate,
                                            ActionDue = t.ActionDue,
                                            DueDate = t.DueDate,
                                            Indicator = t.Indicator ?? "",
                                            Attorney1Code = t.PatActionDue.CountryApplication.Invention!.Attorney1 != null ? t.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyCode : "",
                                            Attorney1Name = t.PatActionDue.CountryApplication.Invention.Attorney1 != null ? t.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyName : "",
                                            Attorney2Code = t.PatActionDue.CountryApplication.Invention.Attorney2 != null ? t.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyCode : "",
                                            Attorney2Name = t.PatActionDue.CountryApplication.Invention.Attorney2 != null ? t.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyName : "",
                                            Attorney3Code = t.PatActionDue.CountryApplication.Invention.Attorney3 != null ? t.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyCode : "",
                                            Attorney3Name = t.PatActionDue.CountryApplication.Invention.Attorney3 != null ? t.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyName : "",
                                            Attorney4Code = t.PatActionDue.CountryApplication.Invention.Attorney4 != null ? t.PatActionDue.CountryApplication.Invention.Attorney4.AttorneyCode : "",
                                            Attorney4Name = t.PatActionDue.CountryApplication.Invention.Attorney4 != null ? t.PatActionDue.CountryApplication.Invention.Attorney4.AttorneyName : "",
                                            Attorney5Code = t.PatActionDue.CountryApplication.Invention.Attorney5 != null ? t.PatActionDue.CountryApplication.Invention.Attorney5.AttorneyCode : "",
                                            Attorney5Name = t.PatActionDue.CountryApplication.Invention.Attorney5 != null ? t.PatActionDue.CountryApplication.Invention.Attorney5.AttorneyName : ""
                                        })
                                        .ToListAsync();
                    return data;                    
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<PatAttyCaseLoadExportViewModel>();
                }
            }            
        }

        public async Task<ChartDTO> OutstandingActions(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();

            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            bool showOfficeAtions = settings.Property("ShowOfficeActions") != null ? (settings["ShowOfficeActions"] ?? false).Value<bool>() : false;

            int openActions = 0;

            try
            {
                openActions = await _dueDateService.QueryableList
                                        .Where(d => d.DateTaken == null 
                                            && (d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue!.CountryApplication!.PatApplicationStatus.ActiveSwitch == true : false) 
                                            && (!clientFilter.Any() || clientFilter.Contains(d.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                            && (!showOfficeAtions || d.PatActionDue.IsOfficeAction)
                                        )
                                        .CountAsync();

                if (patSettings.IsInventionActionOn)
                {
                    var invActions = await _patInvDueDateService.QueryableList
                                        .Where(d => d.DateTaken == null                                            
                                            && (!clientFilter.Any() || clientFilter.Contains(d.PatActionDueInv!.Invention!.ClientID ?? 0))
                                            && (!showOfficeAtions || d.PatActionDueInv!.IsOfficeAction)
                                        )
                                        .CountAsync();
                    openActions += invActions;
                }
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Actions Due", Value = openActions, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "red" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<ChartDTO> PortfolioCount(UserWidgetViewModel widget)
        {
            int count = 0;
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");            
            var caseTypes = widget.CPiUserWidget.GetSetting<JArray>("PatCaseTypes");

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                //Case Type to exclude from count
                var caseTypeFilter = caseTypes == null ? new List<int>() : caseTypes.Select(a => (int)a).ToList();
               
                count = await _countryApplicationService.CountryApplications
                                        .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true && !caseTypeFilter.Contains(ca.PatCaseType.CaseTypeId)
                                                && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                            )
                                        .CountAsync();
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Active Cases", Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<object> PortfolioByStatus(UserWidgetViewModel widget)
        {
            var explode = widget.CPiUserWidget.GetSetting<string>("Explode") ?? "";
            var activeSwitch = widget.CPiUserWidget.GetSetting<int?>("ActiveSwitch");
            var includeInactive = activeSwitch == null ? false : (activeSwitch == -1);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var countryApps = _countryApplicationService.CountryApplications.Where(ca => (includeInactive || ca.PatApplicationStatus.ActiveSwitch == true) && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID)));
               
            if (!widget.IsExport)
            {
                try
                {
                    var data = await countryApps.GroupBy(ca => ca.ApplicationStatus)
                                            .Select(g => new ChartDTO()
                                            {
                                                Category = g.Key,
                                                Value = Decimal.Round(Convert.ToDecimal(g.Count() * 100.00) / Convert.ToDecimal(countryApps.Count()), 2),
                                                //Explode = g.Key == explode
                                                //DOES NOT WORK ^^^
                                                //EF TRANSLATES IT TO:
                                                //  CASE
                                                //      WHEN[ca].[ApplicationStatus] AS[Key] = @__explode_0
                                                //      THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT)
                                                //  END AS[Explode]
                                                Explode = g.First().ApplicationStatus == explode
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
                    var data = await countryApps.Select(t => new PatPortfolioByStatusExportViewModel()
                                                {
                                                    CaseNumber = t.CaseNumber,
                                                    Country = t.Country,
                                                    SubCase = t.SubCase,
                                                    CaseType = t.CaseType,
                                                    AppTitle = t.AppTitle,
                                                    Status = t.ApplicationStatus,
                                                    AppNumber = t.AppNumber,
                                                    FilDate = t.FilDate,
                                                    PubNumber = t.PubNumber,
                                                    PubDate = t.PubDate,
                                                    PatNumber = t.PatNumber,
                                                    IssDate = t.IssDate,
                                                    ExpDate = t.ExpDate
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

        public async Task<IEnumerable<object>> PortfolioByClient(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            if (!widget.IsExport)
            {
                try
                {
                    return await _countryApplicationService.CountryApplications
                                            .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true && ca.Invention.ClientID != null &&
                                                        (clientFilter.Count == 0 || clientFilter.Contains(ca.Invention.Client.ClientID)))
                                            .GroupBy(ca => ca.Invention.Client.ClientCode)
                                            .Select(g => new ChartDTO()
                                            {
                                                Category = g.Key,
                                                Value = g.Count()
                                            })
                                            .ToListAsync();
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
                    return await _countryApplicationService.CountryApplications
                                            .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true && ca.Invention.ClientID != null &&
                                                        (clientFilter.Count == 0 || clientFilter.Contains(ca.Invention.Client.ClientID)))
                                            .Select(t => new PatPortfolioByStatusExportViewModel()
                                            {
                                                CaseNumber = t.CaseNumber,
                                                Country = t.Country,
                                                SubCase = t.SubCase,
                                                CaseType = t.CaseType,
                                                AppTitle = t.AppTitle,
                                                Status = t.ApplicationStatus,
                                                AppNumber = t.AppNumber,
                                                FilDate = t.FilDate,
                                                PubNumber = t.PubNumber,
                                                PubDate = t.PubDate,
                                                PatNumber = t.PatNumber,
                                                IssDate = t.IssDate,
                                                ExpDate = t.ExpDate
                                            })
                                            .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }           
        }

        public async Task<IEnumerable<object>> PortfolioByCountry(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            if (!widget.IsExport)
            {
                try
                {
                    return await _countryApplicationService.CountryApplications
                                            .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true  
                                                && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.CountryID))
                                                )
                                            .GroupBy(ca => ca.Country)
                                            .Select(g => new ChartDTO()
                                            {
                                                Category = g.Key,
                                                Value = g.Count()
                                            })
                                            .ToListAsync();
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
                    return await _countryApplicationService.CountryApplications
                                            .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true 
                                                && (clientFilter.Count == 0 || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.CountryID))
                                                )                                            
                                            .Select(t => new PatPortfolioByStatusExportViewModel()
                                            {
                                                CaseNumber = t.CaseNumber,
                                                Country = t.Country,
                                                SubCase = t.SubCase,
                                                CaseType = t.CaseType,
                                                AppTitle = t.AppTitle,
                                                Status = t.ApplicationStatus,
                                                AppNumber = t.AppNumber,
                                                FilDate = t.FilDate,
                                                PubNumber = t.PubNumber,
                                                PubDate = t.PubDate,
                                                PatNumber = t.PatNumber,
                                                IssDate = t.IssDate,
                                                ExpDate = t.ExpDate
                                            })
                                            .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
        }

        public async Task<IEnumerable<ChartDTO>> YearToDateCount(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var keywords = widget.CPiUserWidget.GetSetting<JArray>("PatKeywords");
            var caseTypes = widget.CPiUserWidget.GetSetting<JArray>("PatCaseTypes");
            
            var data = new List<ChartDTO>();

            try
            {
                DateTime today = DateTime.Now.Date;
                DateTime startDate = today.FirstDayOfYear();
                DateTime lastYearStartDate = today.FirstDayOfYear().AddYears(-1);
                DateTime lastYearEndDate = today.LastYear();

                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var caseTypesFilter = caseTypes == null ? new List<int>() : caseTypes.Select(a => (int)a).ToList();
                var keywordFilter = keywords == null ? new List<int>() : keywords.Select(a => (int)a).ToList();

                var keywordList = await _dbContext.GetRepository<PatKeyword>().QueryableList
                                            .Where(kw => !keywordFilter.Any() || keywordFilter.Contains(kw.KwdId)).Select(kw => kw.Keyword).Distinct().ToListAsync();

                var applications = _countryApplicationService.CountryApplications
                                            .Where(ca => (!clientFilter.Any() || clientFilter.Contains(ca.Invention.ClientID ?? 0))
                                                        && (!caseTypesFilter.Any() || caseTypesFilter.Contains(ca.PatCaseType.CaseTypeId))
                                                        && (!keywordFilter.Any() || ca.Invention.Keywords.Any(kw => keywordList.Contains(kw.Keyword)))
                                            );

                data.Add(new ChartDTO()
                {
                    Category = "Filed",
                    Value = (await applications
                                    .Where(ca => ca.FilDate >= startDate && ca.FilDate <= today)
                                    .CountAsync()),
                    Group = startDate.Year.ToString()
                });

                data.Add(new ChartDTO()
                {
                    Category = "Issued",
                    Value = (await applications
                                    .Where(ca => ca.IssDate >= startDate && ca.IssDate <= today)
                                    .CountAsync()),
                    Group = startDate.Year.ToString()
                });

                data.Add(new ChartDTO()
                {
                    Category = "Filed",
                    Value = (await applications
                                    .Where(ca => ca.FilDate >= lastYearStartDate && ca.FilDate <= lastYearEndDate)
                                    .CountAsync()),
                    Group = lastYearStartDate.Year.ToString()
                });

                data.Add(new ChartDTO()
                {
                    Category = "Issued",
                    Value = (await applications
                                    .Where(ca => ca.IssDate >= lastYearStartDate && ca.IssDate <= lastYearEndDate)
                                    .CountAsync()),
                    Group = lastYearStartDate.Year.ToString()
                });
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return data;
        }

        public async Task<IEnumerable<AttorneyCaseStatusViewModel>> AttorneyCaseStatus(UserWidgetViewModel widget)
        {
            var attyPositions = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var attyCodes = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            
            try
            {                
                var attyPosFilter = attyPositions == null ? new List<int>() { 3 } : attyPositions.Select(a => (int)a).ToList();
                var attyFilter = attyCodes == null ? new List<int>() : attyCodes.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                
                var applications = _countryApplicationService.CountryApplications;

                if (clientFilter.Any())
                {
                    applications = applications.Where(ca => clientFilter.Contains(ca.Invention.ClientID ?? 0));
                }

                var data = applications.Select(ca => new
                                    {              
                                        ca.AppId,
                                        ca.ApplicationStatus,
                                        ca.FilDate,                                        
                                        ca.AppNumber,
                                        ca.IssDate,
                                        ca.PatNumber,
                                        ca.PatApplicationStatus.ActiveSwitch,
                                        Atty1Name = ca.Invention.Attorney1 != null ? ca.Invention.Attorney1.AttorneyName : "",
                                        Atty1Code = ca.Invention.Attorney1 != null ? ca.Invention.Attorney1.AttorneyCode : "",
                                        Attorney1ID = ca.Invention.Attorney1ID,
                                        Atty2Name = ca.Invention.Attorney2 != null ? ca.Invention.Attorney2.AttorneyName : "",
                                        Atty2Code = ca.Invention.Attorney2 != null ? ca.Invention.Attorney2.AttorneyCode : "",
                                        Attorney2ID = ca.Invention.Attorney2ID,
                                        Atty3Name = ca.Invention.Attorney3 != null ? ca.Invention.Attorney3.AttorneyName : "",
                                        Atty3Code = ca.Invention.Attorney3 != null ? ca.Invention.Attorney3.AttorneyCode : "",
                                        Attorney3ID = ca.Invention.Attorney3ID,
                                        Atty4Name = ca.Invention.Attorney4 != null ? ca.Invention.Attorney4.AttorneyName : "",
                                        Atty4Code = ca.Invention.Attorney4 != null ? ca.Invention.Attorney4.AttorneyCode : "",
                                        Attorney4ID = ca.Invention.Attorney4ID,
                                        Atty5Name = ca.Invention.Attorney5 != null ? ca.Invention.Attorney5.AttorneyName : "",
                                        Atty5Code = ca.Invention.Attorney5 != null ? ca.Invention.Attorney5.AttorneyCode : "",
                                        Attorney5ID = ca.Invention.Attorney5ID
                                    })
                                    .AsEnumerable()
                                    .Where(d => (!attyPosFilter.Any() &&
                                                            (!attyFilter.Any() || attyFilter.Contains(d.Attorney1ID ?? 0)
                                                                                || attyFilter.Contains(d.Attorney2ID ?? 0)
                                                                                || attyFilter.Contains(d.Attorney3ID ?? 0)
                                                                                || attyFilter.Contains(d.Attorney4ID ?? 0)
                                                                                || attyFilter.Contains(d.Attorney5ID ?? 0))
                                                    ) ||
                                                    (attyPosFilter.Contains(1) && d.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Attorney1ID ?? 0))) ||
                                                    (attyPosFilter.Contains(2) && d.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Attorney2ID ?? 0))) ||
                                                    (attyPosFilter.Contains(3) && d.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Attorney3ID ?? 0))) ||
                                                    (attyPosFilter.Contains(4) && d.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Attorney4ID ?? 0))) ||
                                                    (attyPosFilter.Contains(5) && d.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Attorney5ID ?? 0)))
                                    )
                                    .SelectMany(ca => new List<AttorneyCaseStatusViewModel>()
                                    {
                                        new AttorneyCaseStatusViewModel()
                                        {
                                            Category = ca.Atty1Name,
                                            Group = ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                    (
                                                        (
                                                            (ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null) && (ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)) && ca.ActiveSwitch
                                                        ) ? "Pending" :
                                                        (
                                                            (
                                                                (ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null) && ca.ActiveSwitch
                                                            ) ? "Granted" :
                                                                (!ca.ActiveSwitch ? "Inactive" : null)
                                                        )
                                                    ),
                                            Value = ca.Attorney1ID != null ? 1 : 0,
                                            Id = ca.Attorney1ID ?? 0,
                                            Color = ca.Atty1Code,
                                            LegendOrder = ca.AppId
                                        },
                                        new AttorneyCaseStatusViewModel()
                                        {
                                            Category = ca.Atty2Name,
                                            Group = ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                    (
                                                        (
                                                            (ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null) && (ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)) && ca.ActiveSwitch
                                                        ) ? "Pending" :
                                                        (
                                                            (
                                                                (ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null) && ca.ActiveSwitch
                                                            ) ? "Granted" :
                                                                (!ca.ActiveSwitch ? "Inactive" : null)
                                                        )
                                                    ),
                                            Value = ca.Attorney2ID != null ? 2 : 0,
                                            Id = ca.Attorney2ID ?? 0,
                                            Color = ca.Atty2Code,
                                            LegendOrder = ca.AppId
                                        },
                                        new AttorneyCaseStatusViewModel()
                                        {
                                            Category = ca.Atty3Name,
                                            Group = ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                    (
                                                        (
                                                            (ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null) && (ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)) && ca.ActiveSwitch
                                                        ) ? "Pending" :
                                                        (
                                                            (
                                                                (ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null) && ca.ActiveSwitch
                                                            ) ? "Granted" :
                                                                (!ca.ActiveSwitch ? "Inactive" : null)
                                                        )
                                                    ),
                                            Value = ca.Attorney3ID != null ? 3 : 0,
                                            Id = ca.Attorney3ID ?? 0,
                                            Color = ca.Atty3Code,
                                            LegendOrder = ca.AppId
                                        },
                                        new AttorneyCaseStatusViewModel()
                                        {
                                            Category = ca.Atty4Name,
                                            Group = ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                    (
                                                        (
                                                            (ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null) && (ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)) && ca.ActiveSwitch
                                                        ) ? "Pending" :
                                                        (
                                                            (
                                                                (ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null) && ca.ActiveSwitch
                                                            ) ? "Granted" :
                                                                (!ca.ActiveSwitch ? "Inactive" : null)
                                                        )
                                                    ),
                                            Value = ca.Attorney4ID != null ? 4 : 0,
                                            Id = ca.Attorney4ID ?? 0,
                                            Color = ca.Atty4Code,
                                            LegendOrder = ca.AppId
                                        },
                                        new AttorneyCaseStatusViewModel()
                                        {
                                            Category = ca.Atty5Name,
                                            Group = ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                    (
                                                        (
                                                            (ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null) && (ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)) && ca.ActiveSwitch
                                                        ) ? "Pending" :
                                                        (
                                                            (
                                                                (ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null) && ca.ActiveSwitch
                                                            ) ? "Granted" :
                                                                (!ca.ActiveSwitch ? "Inactive" : null)
                                                        )
                                                    ),
                                            Value = ca.Attorney5ID != null ? 5 : 0,
                                            Id = ca.Attorney5ID ?? 0,
                                            Color = ca.Atty5Code,
                                            LegendOrder = ca.AppId
                                        }
                                    })
                                    .Where(ca => ca.Category != null && ca.Category != "" && ca.Group != null
                                            && (!attyPosFilter.Any() || attyPosFilter.Contains((int)ca.Value))
                                            && (!attyFilter.Any() || attyFilter.Contains((int)ca.Id))
                                           )
                                    .GroupBy(ca => new { ca.Category, ca.Group, ca.Color, ca.LegendOrder })
                                    .GroupBy(ca => new { ca.Key.Category, ca.Key.Group, ca.Key.Color })
                                    .Select(g => new AttorneyCaseStatusViewModel()
                                    {
                                        Category = g.Key.Category,
                                        Group = g.Key.Group,
                                        Color = g.Key.Color,
                                        Value = g.Count(),
                                        LegendOrder = g.Key.Group == "Granted" ? 1 : (g.Key.Group == "Pending" ? 2 : (g.Key.Group == "Not Filed" ? 3 : (g.Key.Group == "Inactive" ? 4 : 0)))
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

        public async Task<IEnumerable<ChartDTO>> FilingHistoryByYear(UserWidgetViewModel widget)
        {
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var caseTypes = widget.CPiUserWidget.GetSetting<JArray>("CaseTypes");
            var caseTypesFilter = caseTypes == null ? new List<int>() : caseTypes.Select(a => (int)a).ToList();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            try
            {
                DateTime today = DateTime.Now.Date;

                var applications = _countryApplicationService.CountryApplications
                                        .Where(m => m.FilDate != null
                                            && ((DateTime)m.FilDate).Year <= today.Year
                                            && ((DateTime)m.FilDate).Year >= (today.Year - 9));
                if (clientFilter.Any())
                {
                    applications = applications.Where(m => clientFilter.Contains(m.Invention.ClientID ?? 0));
                }
                if (caseTypesFilter.Any())
                {
                    applications = applications.Where(m => caseTypesFilter.Contains(m.PatCaseType.CaseTypeId));
                }

                var data = await applications
                    .Where(m => countryFilter.Contains(m.PatCountry.CountryID))
                    .GroupBy(a => new { a.Country, FilDate = ((DateTime)a.FilDate).Year.ToString() })
                    .OrderBy(g => g.Key.FilDate)
                    .Select(g => new ChartDTO()
                    {
                        Category = g.Key.FilDate,
                        Value = g.Count(),
                        Group = g.Key.Country
                    })
                    .ToListAsync();

                data.AddRange(await applications
                     .Where(m => !countryFilter.Contains(m.PatCountry.CountryID))
                     .GroupBy(a => new { FilDate = ((DateTime)a.FilDate).Year.ToString() })
                     .OrderBy(g => g.Key.FilDate)
                     .Select(g => new ChartDTO()
                     {
                         Category = g.Key.FilDate,
                         Value = g.Count(),
                         Group = "World"
                     })
                     .ToListAsync());

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<WorldwideCoverageViewModel>> WorldwideCoverage(UserWidgetViewModel widget)
        {
            var setting = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = setting == null ? new List<int>() : setting.Select(a => (int)a).ToList();

            var data = new List<WorldwideCoverageViewModel>();
            try
            {
                data = await _countryApplicationService.CountryApplications
                    .Where(a => a.PatApplicationStatus.ActiveSwitch == true && (a.IssDate != null || (a.PatNumber != "" && a.PatNumber != null)) 
                        && (!clientFilter.Any() || clientFilter.Contains(a.Invention.Client.ClientID)))       
                    .GroupBy(c => new { Longitude = (double?)c.PatCountry.Longitude, Latitude = (double?)c.PatCountry.Latitude, c.Country, c.PatCountry.CountryName})
                    .Select(b => new WorldwideCoverageViewModel()
                    {
                        Longitude = (double)(b.Key.Longitude == null ? 0 : b.Key.Longitude),
                        Latitude = (double)(b.Key.Latitude == null ? 0 : b.Key.Latitude),
                        Country = b.Key.Country,
                        CountryName = b.Key.CountryName,
                        Value = b.Count(),
                        Location = new decimal[] { (decimal)(b.Key.Latitude == null ? 0 : b.Key.Latitude), (decimal)(b.Key.Longitude == null ? 0 : b.Key.Longitude) }
                    }).ToListAsync();                

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<object>> InactiveInventionWithActiveApp(UserWidgetViewModel widget)
        {
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var attyPosFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            if (!widget.IsExport)
            {
                try
                {
                    var data = await _countryApplicationService.CountryApplications
                                        .Where(app => app.Invention.DisclosureStatus.ToLower() == "closed"
                                                    && app.PatApplicationStatus.ActiveSwitch == true
                                                    && (
                                                            (!attyPosFilter.Any() &&
                                                                    (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney1ID ?? 0)
                                                                                       || attyFilter.Contains(app.Invention.Attorney2ID ?? 0)
                                                                                       || attyFilter.Contains(app.Invention.Attorney3ID ?? 0)
                                                                                       || attyFilter.Contains(app.Invention.Attorney4ID ?? 0)
                                                                                       || attyFilter.Contains(app.Invention.Attorney5ID ?? 0)
                                                                    )
                                                             ) ||
                                                            (attyPosFilter.Contains(1) && app.Invention.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney1ID ?? 0))) ||
                                                            (attyPosFilter.Contains(2) && app.Invention.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney2ID ?? 0))) ||
                                                            (attyPosFilter.Contains(3) && app.Invention.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney3ID ?? 0))) ||
                                                            (attyPosFilter.Contains(4) && app.Invention.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney4ID ?? 0))) ||
                                                            (attyPosFilter.Contains(5) && app.Invention.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney5ID ?? 0)))
                                                        )
                                                     && (!clientFilter.Any() || clientFilter.Contains(app.Invention.ClientID ?? 0))
                                             )
                                        .Select(g => new CaseListViewModel()
                                        {
                                            Id = g.Invention.InvId,
                                            IdType = "Invention",
                                            System = "Patent",
                                            CaseNumber = g.Invention.CaseNumber,
                                            Title = g.Invention.InvTitle
                                        })
                                        .Distinct()
                                        .ToListAsync();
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
                    var data = await _countryApplicationService.CountryApplications
                                        .Where(app => app.Invention.DisclosureStatus.ToLower() == "closed"
                                                    && app.PatApplicationStatus.ActiveSwitch == true
                                                    && (
                                                            (!attyPosFilter.Any() &&
                                                                    (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney1ID ?? 0)
                                                                                       || attyFilter.Contains(app.Invention.Attorney2ID ?? 0)
                                                                                       || attyFilter.Contains(app.Invention.Attorney3ID ?? 0)
                                                                                       || attyFilter.Contains(app.Invention.Attorney4ID ?? 0)
                                                                                       || attyFilter.Contains(app.Invention.Attorney5ID ?? 0)
                                                                    )
                                                             ) ||
                                                            (attyPosFilter.Contains(1) && app.Invention.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney1ID ?? 0))) ||
                                                            (attyPosFilter.Contains(2) && app.Invention.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney2ID ?? 0))) ||
                                                            (attyPosFilter.Contains(3) && app.Invention.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney3ID ?? 0))) ||
                                                            (attyPosFilter.Contains(4) && app.Invention.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney4ID ?? 0))) ||
                                                            (attyPosFilter.Contains(5) && app.Invention.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney5ID ?? 0)))
                                                        )
                                                     && (!clientFilter.Any() || clientFilter.Contains(app.Invention.ClientID ?? 0))
                                             )
                                        .Select(g => new PatInventionExportViewModel()
                                        {                                            
                                            CaseNumber = g.Invention.CaseNumber,
                                            InvTitle = g.Invention.InvTitle,
                                            FamilyNumber = g.Invention.FamilyNumber,
                                            DisclosureStatus = g.Invention.DisclosureStatus,
                                            ClientCode = g.Invention.Client.ClientCode,
                                            ClientName = g.Invention.Client.ClientName
                                        })
                                        .Distinct()
                                        .ToListAsync();
                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;

                    return null;
                }
            }
            
        }

        public async Task<IEnumerable<object>> LatestPTOTransactionHistory(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();           

            string dateRange = settings.Property("DateRange") != null ? settings["DateRange"].Value<string>() : "This month";

            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");            
            var documents = settings.Property("Documents") != null ? widget.CPiUserWidget.GetSetting<JArray>("Documents") : (JObject.Parse(widget.CPiUserWidget.CPiWidget.Settings))["Documents"].Value<JArray>();

            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var attyPosFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var docFilter = documents == null ? new List<string>() : documents.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today;
            DateTime endDate = today;

            switch (dateRange.ToUpper())
            {
                case "THIS WEEK":
                    startDate = today.FirstDayOfWeek();
                    //endDate = today.LastDayOfWeek();
                    break;

                case "THIS MONTH":                    
                    startDate = today.FirstDayOfMonth();                 
                    //endDate = today.LastDayOfMonth();
                    break;

                case "WITHIN 6 MONTHS":
                    startDate = today.AddMonths(-6).FirstDayOfMonth();
                    break;
            }

            if (!widget.IsExport)
            {
                try
                {
                    var appList = await _rtsService.RTSSearchActions
                                        .Where(rts => rts.BaseDate >= startDate && rts.BaseDate <= endDate
                                                    && rts.RTSSearch.CountryApplication.PatApplicationStatus.ActiveSwitch == true
                                                    && (!docFilter.Any() || docFilter.Contains(rts.SearchAction))
                                                    && (
                                                            (!attyPosFilter.Any() &&
                                                                    (!attyFilter.Any() || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney1ID ?? 0)
                                                                                       || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                                       || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                                       || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                                       || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney5ID ?? 0)
                                                                                       || rts.RTSSearch.CountryApplication.ActionDues.Any(t => attyFilter.Contains(t.ResponsibleID ?? 0))
                                                                    )
                                                             ) ||
                                                            (attyPosFilter.Contains(1) && rts.RTSSearch.CountryApplication.Invention.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney1ID ?? 0))) ||
                                                            (attyPosFilter.Contains(2) && rts.RTSSearch.CountryApplication.Invention.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney2ID ?? 0))) ||
                                                            (attyPosFilter.Contains(3) && rts.RTSSearch.CountryApplication.Invention.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney3ID ?? 0))) ||
                                                            (attyPosFilter.Contains(4) && rts.RTSSearch.CountryApplication.Invention.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney4ID ?? 0))) ||
                                                            (attyPosFilter.Contains(5) && rts.RTSSearch.CountryApplication.Invention.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney5ID ?? 0))) ||
                                                            (attyPosFilter.Contains(6) && rts.RTSSearch.CountryApplication.ActionDues.Any(t => t.ResponsibleID != null) && (!attyFilter.Any() || rts.RTSSearch.CountryApplication.ActionDues.Any(t => attyFilter.Contains(t.ResponsibleID ?? 0))))
                                                        )
                                                     && (!clientFilter.Any() || clientFilter.Contains(rts.RTSSearch.CountryApplication.Invention.ClientID ?? 0))
                                             )
                                        .Select(t => new CaseListViewModel()
                                        {
                                            Id = t.RTSSearch.CountryApplication.AppId,
                                            IdType = "CountryApplication",
                                            System = "Patent",
                                            CaseNumber = t.RTSSearch.CountryApplication.CaseNumber,
                                            Country = t.RTSSearch.CountryApplication.Country,
                                            SubCase = t.RTSSearch.CountryApplication.SubCase,
                                            Title = t.RTSSearch.CountryApplication.AppTitle,
                                            Action = t.SearchAction
                                        })
                                        .ToListAsync();

                    return appList;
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
                    return await _rtsService.RTSSearchActions
                                        .Where(rts => rts.BaseDate >= startDate && rts.BaseDate <= endDate
                                                    && rts.RTSSearch.CountryApplication.PatApplicationStatus.ActiveSwitch == true
                                                    && (!docFilter.Any() || docFilter.Contains(rts.SearchAction))
                                                    && (
                                                            (!attyPosFilter.Any() &&
                                                                    (!attyFilter.Any() || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney1ID ?? 0)
                                                                                       || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                                       || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                                       || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                                       || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney5ID ?? 0)
                                                                                       || rts.RTSSearch.CountryApplication.ActionDues.Any(t => attyFilter.Contains(t.ResponsibleID ?? 0))
                                                                    )
                                                             ) ||
                                                            (attyPosFilter.Contains(1) && rts.RTSSearch.CountryApplication.Invention.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney1ID ?? 0))) ||
                                                            (attyPosFilter.Contains(2) && rts.RTSSearch.CountryApplication.Invention.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney2ID ?? 0))) ||
                                                            (attyPosFilter.Contains(3) && rts.RTSSearch.CountryApplication.Invention.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney3ID ?? 0))) ||
                                                            (attyPosFilter.Contains(4) && rts.RTSSearch.CountryApplication.Invention.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney4ID ?? 0))) ||
                                                            (attyPosFilter.Contains(5) && rts.RTSSearch.CountryApplication.Invention.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(rts.RTSSearch.CountryApplication.Invention.Attorney5ID ?? 0))) ||
                                                            (attyPosFilter.Contains(6) && rts.RTSSearch.CountryApplication.ActionDues.Any(t => t.ResponsibleID != null) && (!attyFilter.Any() || rts.RTSSearch.CountryApplication.ActionDues.Any(t => attyFilter.Contains(t.ResponsibleID ?? 0))))
                                                        )
                                                     && (!clientFilter.Any() || clientFilter.Contains(rts.RTSSearch.CountryApplication.Invention.ClientID ?? 0))
                                             )
                                        .Select(t => new PTOTransactionExportViewModel()
                                        {                                            
                                            CaseNumber = t.RTSSearch.CountryApplication.CaseNumber,
                                            Country = t.RTSSearch.CountryApplication.Country,
                                            SubCase = t.RTSSearch.CountryApplication.SubCase,
                                            Status = t.RTSSearch.CountryApplication.ApplicationStatus,
                                            Title = t.RTSSearch.CountryApplication.AppTitle,
                                            Action = t.SearchAction,
                                            BaseDate = t.BaseDate
                                        })
                                        .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;

                    return null;
                }
            }
            
        }

        public async Task<IEnumerable<object>> PortfolioByFilingType(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            //Exclude these
            var caseTypes = widget.CPiUserWidget.GetSetting<JArray>("CaseTypes");
            var caseTypesFilter = caseTypes == null ? new List<int>() : caseTypes.Select(a => (int)a).ToList();

            //Exclude these
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            bool showInactive = settings.Property("ShowInactive") != null ? settings["ShowInactive"].Value<bool>() : false;

            if (!widget.IsExport)
            {
                try
                {
                    var dataList = await _countryApplicationService.CountryApplications
                                            .Where(ca => (showInactive || ca.PatApplicationStatus.ActiveSwitch == true)
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.ClientID ?? 0))
                                                        && (!caseTypesFilter.Any() || !caseTypesFilter.Contains(ca.PatCaseType.CaseTypeId))
                                                        && (!countryFilter.Any() || !countryFilter.Contains(ca.PatCountry.CountryID))
                                                    )
                                            .GroupBy(ca => new { ca.CaseType, ca.ApplicationStatus })
                                            .Select(g => new ChartDTO()
                                            {
                                                Category = g.Key.ApplicationStatus,
                                                Group = g.Key.CaseType,
                                                Value = g.Count()
                                            })
                                            .ToListAsync();

                    return dataList;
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
                    var data = await _countryApplicationService.CountryApplications
                                            .Where(ca => (showInactive || ca.PatApplicationStatus.ActiveSwitch == true)
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.ClientID ?? 0))
                                                        && (!caseTypesFilter.Any() || !caseTypesFilter.Contains(ca.PatCaseType.CaseTypeId))
                                                        && (!countryFilter.Any() || !countryFilter.Contains(ca.PatCountry.CountryID))
                                                    )
                                            .Select(t => new PatPortfolioByStatusExportViewModel()
                                            {
                                                CaseNumber = t.CaseNumber,
                                                Country = t.Country,
                                                SubCase = t.SubCase,
                                                CaseType = t.CaseType,
                                                AppTitle = t.AppTitle,
                                                Status = t.ApplicationStatus,
                                                AppNumber = t.AppNumber,
                                                FilDate = t.FilDate,
                                                PubNumber = t.PubNumber,
                                                PubDate = t.PubDate,
                                                PatNumber = t.PatNumber,
                                                IssDate = t.IssDate,
                                                ExpDate = t.ExpDate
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

        public async Task<IEnumerable<ChartDTO>> TopInventors(UserWidgetViewModel widget)
        {            
            try
            {
                var dataList = await _patInventorAppService.QueryableListWithEntityFilter
                                        .Where(ivntr => ivntr.CountryApplication.PatApplicationStatus.ActiveSwitch == true && (ivntr.CountryApplication.IssDate != null ||                                   (ivntr.CountryApplication.PatNumber != "" && ivntr.CountryApplication.PatNumber != null))
                                                                                                                                           
                                                )
                                        .GroupBy(t => new { t.InventorAppInventor.Inventor })
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key.Inventor,
                                            Group = "Inventor",
                                            Value = g.Count()
                                        })
                                        .OrderByDescending(g => g.Value).Take(5)
                                        .ToListAsync();

                return dataList;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<object>> ExpiringPatentsInAMonth(UserWidgetViewModel widget)
        {
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");

            var today = DateTime.Today;
            var nextMonth = today.AddMonths(1);

            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var attyPosFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            if (!widget.IsExport)
            {
                try
                {                    
                    var dataList = await _countryApplicationService.CountryApplications
                                            .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true
                                                        && ca.ExpDate >= today && ca.ExpDate <= nextMonth
                                                        && (countryFilter.Count == 0 || countryFilter.Contains(ca.PatCountry.CountryID))
                                                        && (clientFilter.Count == 0 || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                        && ((!attyPosFilter.Any() &&
                                                                    (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0)
                                                                                       || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0)
                                                                                       || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0)
                                                                                       || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0)
                                                                                       || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0))
                                                             ) ||
                                                                (attyPosFilter.Contains(1) && ca.Invention.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0))) ||
                                                                (attyPosFilter.Contains(2) && ca.Invention.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0))) ||
                                                                (attyPosFilter.Contains(3) && ca.Invention.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0))) ||
                                                                (attyPosFilter.Contains(4) && ca.Invention.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0))) ||
                                                                (attyPosFilter.Contains(5) && ca.Invention.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0)))
                                                            )
                                                   )
                                            .Select(g => new PatCaseListViewModel()
                                            {
                                                AppId = g.AppId,
                                                CaseNumber = g.CaseNumber,
                                                Country = g.Country,
                                                SubCase = g.SubCase,
                                                CaseType = g.CaseType,
                                                AppTitle = g.AppTitle,
                                                PatNumber = g.PatNumber,
                                                IssDate = g.IssDate,
                                                ExpDate = g.ExpDate
                                            })
                                            .OrderBy(t => t.ExpDate)
                                            .ToListAsync();

                    return dataList;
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
                    var dataList = await _countryApplicationService.CountryApplications
                                            .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true
                                                        && ca.ExpDate >= today && ca.ExpDate <= nextMonth
                                                        && (countryFilter.Count == 0 || countryFilter.Contains(ca.PatCountry.CountryID))
                                                        && (clientFilter.Count == 0 || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                        && ((!attyPosFilter.Any() &&
                                                                    (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0)
                                                                                       || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0)
                                                                                       || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0)
                                                                                       || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0)
                                                                                       || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0))
                                                             ) ||
                                                                (attyPosFilter.Contains(1) && ca.Invention.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0))) ||
                                                                (attyPosFilter.Contains(2) && ca.Invention.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0))) ||
                                                                (attyPosFilter.Contains(3) && ca.Invention.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0))) ||
                                                                (attyPosFilter.Contains(4) && ca.Invention.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0))) ||
                                                                (attyPosFilter.Contains(5) && ca.Invention.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0)))
                                                            )
                                                   )
                                            .Select(t => new PatPortfolioByStatusExportViewModel()
                                            {
                                                CaseNumber = t.CaseNumber,
                                                Country = t.Country,
                                                SubCase = t.SubCase,
                                                CaseType = t.CaseType,
                                                AppTitle = t.AppTitle,
                                                Status = t.ApplicationStatus,
                                                AppNumber = t.AppNumber,
                                                FilDate = t.FilDate,
                                                PubNumber = t.PubNumber,
                                                PubDate = t.PubDate,
                                                PatNumber = t.PatNumber,
                                                IssDate = t.IssDate,
                                                ExpDate = t.ExpDate
                                            })
                                            .OrderBy(t => t.ExpDate)
                                            .ToListAsync();

                    return dataList;
                }
                catch (Exception e)
                {
                    var err = e.Message;

                    return null;
                }
            }
            
        }

        public async Task<IEnumerable<object>> ExpiredPatentsWithActiveStatus(UserWidgetViewModel widget)
        {            
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var today = DateTime.Today;

            if (!widget.IsExport)
            {
                try
                {                    
                    var dataList = await _countryApplicationService.CountryApplications
                                            .Where(ca => ca.PatApplicationStatus!.ActiveSwitch == true
                                                        && ca.ExpDate < today
                                                        && (countryFilter.Count == 0 || countryFilter.Contains(ca.PatCountry!.CountryID))
                                                        && (clientFilter.Count == 0 || clientFilter.Contains(ca.Invention!.ClientID ?? 0))
                                                   )
                                            .Select(g => new PatCaseListViewModel()
                                            {
                                                AppId = g.AppId,
                                                CaseNumber = g.CaseNumber,
                                                Country = g.Country,
                                                SubCase = g.SubCase,
                                                CaseType = g.CaseType,
                                                AppTitle = g.AppTitle,
                                                PatNumber = g.PatNumber,
                                                IssDate = g.IssDate,
                                                ExpDate = g.ExpDate
                                            })
                                            .OrderBy(t => t.ExpDate)
                                            .ToListAsync();

                    return dataList;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<PatCaseListViewModel>();
                }
            }
            else
            {
                try
                {
                    var dataList = await _countryApplicationService.CountryApplications
                                            .Where(ca => ca.PatApplicationStatus!.ActiveSwitch == true
                                                        && ca.ExpDate < today
                                                        && (countryFilter.Count == 0 || countryFilter.Contains(ca.PatCountry!.CountryID))
                                                        && (clientFilter.Count == 0 || clientFilter.Contains(ca.Invention!.ClientID ?? 0))
                                                   )
                                            .Select(t => new PatPortfolioByStatusExportViewModel()
                                            {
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
                                            })
                                            .OrderBy(t => t.ExpDate)
                                            .ToListAsync();

                    return dataList;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<PatPortfolioByStatusExportViewModel>();
                }
            }            
        }

        public async Task<IEnumerable<AttorneyCaseStatusViewModel>> AgentCaseStatus(UserWidgetViewModel widget)
        {            
            var agentCodes = widget.CPiUserWidget.GetSetting<JArray>("Agents");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            
            try
            {               
                var agentFilter = agentCodes == null ? new List<int>() : agentCodes.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                var applications = _countryApplicationService.CountryApplications
                                    .Where(ca => agentFilter.Contains(ca.AgentID ?? 0));

                if (clientFilter.Any())
                {
                    applications = applications.Where(ca => clientFilter.Contains(ca.Invention.Client.ClientID));
                }

                var data = applications
                                    .Select(ca => new
                                    {
                                        ca.Agent.AgentCode,
                                        ca.Agent.AgentName,
                                        ca.ApplicationStatus,
                                        ca.FilDate,
                                        ca.AppNumber,
                                        ca.IssDate,
                                        ca.PatNumber,
                                        ca.PatApplicationStatus.ActiveSwitch
                                    })
                                    .AsEnumerable()
                                    .SelectMany(ca => new List<AttorneyCaseStatusViewModel>()
                                    {
                                        new AttorneyCaseStatusViewModel()
                                        {
                                            Category = ca.AgentName,
                                            Group = ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                    (
                                                        (
                                                            (ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null) && (ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)) && ca.ActiveSwitch
                                                        ) ? "Pending" :
                                                        (
                                                            (
                                                                (ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null) && ca.ActiveSwitch
                                                            ) ? "Granted" :
                                                                (!ca.ActiveSwitch ? "Inactive" : null)
                                                        )
                                                    ),
                                            Color = ca.AgentCode
                                        }
                                    })
                                    .Where(ca => !string.IsNullOrEmpty(ca.Category) && ca.Group != null)
                                    .GroupBy(ca => new { ca.Category, ca.Group, ca.Color })
                                    .Select(g => new AttorneyCaseStatusViewModel()
                                    {
                                        Category = g.Key.Category,
                                        Group = g.Key.Group,
                                        Color = g.Key.Color,
                                        Value = g.Count(),
                                        LegendOrder = g.Key.Group == "Granted" ? 1 : (g.Key.Group == "Pending" ? 2 : (g.Key.Group == "Not Filed" ? 3 : (g.Key.Group == "Inactive" ? 4 : 0)))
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

        public async Task<IEnumerable<ChartDTO>> ActivePatentsByTechnology(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();
            
            var data = new List<ChartDTO>();
            
            var isInventor = (await _authService.AuthorizeAsync(_user, DMSAuthorizationPolicy.Inventor)).Succeeded;
            var isReviewer = (await _authService.AuthorizeAsync(_user, DMSAuthorizationPolicy.Reviewer)).Succeeded;

            if (isInventor || isReviewer)
            {
                try
                {
                    data = await _dbContext.GetRepository<PatKeyword>().QueryableList                                            
                                            .Where(k => k.Invention.CountryApplications.Any(ca => ca.PatApplicationStatus.ActiveSwitch))                                            
                                            .GroupBy(k => k.Keyword)
                                            .Select(g => new ChartDTO()
                                            {                                                
                                                Value = g.Count(),
                                                Group = g.Key
                                            })
                                            .OrderByDescending(t => t.Value).Take(5)
                                            .ToListAsync();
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
                    data = await _keywordService.QueryableList                                            
                                            .Where(k => k.Invention.CountryApplications.Any(ca => ca.PatApplicationStatus.ActiveSwitch))                                            
                                            .GroupBy(k => k.Keyword)
                                            .Select(g => new ChartDTO()
                                            {
                                                Category = "Technology",
                                                Value = g.Count(),
                                                Group = g.Key
                                            })
                                            .OrderByDescending(t => t.Value).Take(5)
                                            .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }            

            return data;
        }

        public async Task<IEnumerable<ChartDTO>> CostYearToDate(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var costtypes = widget.CPiUserWidget.GetSetting<JArray>("CostTypes");

            var today = DateTime.Today;
            var firstDay = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();
            if (!string.IsNullOrEmpty(patSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(patSettings.FiscalCalendarYearEnd))
            {
                firstDay = DateTime.ParseExact(patSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(patSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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
                //                SELECT costtype, SUM(invoiceamount) As TotalPerCostType, 
                //                CAST(SUM(invoiceamount) * 100.0 / SUM(SUM(invoiceamount)) OVER() AS DECIMAL(18, 2))  As Percentage
                //from tblpatcosttracking where invoicedate
                //BETWEEN DATEADD(yy, DATEDIFF(yy,0,GETDATE()), 0) AND GETDATE() and invoiceamount > 0
                //group by costtype
                var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var costtypeFilter = costtypes == null ? new List<int>() : costtypes.Select(a => (int)a).ToList();

                var costTrackings = await _costTrackingService.QueryableList
                                    .Where(c => c.InvoiceAmount > 0 && c.InvoiceDate >= firstDay && c.InvoiceDate <= today
                                        && (!clientFilter.Any() || clientFilter.Contains(c.CountryApplication!.Invention!.ClientID ?? 0))
                                        && (!countryFilter.Any() || countryFilter.Contains(c.CountryApplication!.PatCountry != null ? c.CountryApplication!.PatCountry.CountryID : 0))
                                        && (!costtypeFilter.Any() || costtypeFilter.Contains(c.PatCostType != null ? c.PatCostType.CostTypeID : 0))
                                    )
                                    .Select(d => new { d.CostType, d.InvoiceAmount })
                                    .ToListAsync();
                
                //if (patSettings.IsInventionActionOn)
                //{
                //    costTrackings.AddRange(await _invCostTrackingService.QueryableList
                //                    .Where(c => c.InvoiceAmount > 0 && c.InvoiceDate >= firstDay && c.InvoiceDate <= today
                //                        && (!clientFilter.Any() || clientFilter.Contains(c.Invention!.ClientID ?? 0))
                //                        //&& (!countryFilter.Any() || countryFilter.Contains(c.CountryApplication!.PatCountry != null ? c.CountryApplication!.PatCountry.CountryID : 0))
                //                        && (!costtypeFilter.Any() || costtypeFilter.Contains(c.PatCostType != null ? c.PatCostType.CostTypeID : 0))
                //                    )
                //                    .Select(d => new { d.CostType, d.InvoiceAmount })
                //                    .ToListAsync());
                //}

                var totalCost = costTrackings.Sum(c => c.InvoiceAmount);
                var data = costTrackings
                                    .GroupBy(grp => new { CostType = grp.CostType })
                                    .Select(t => new ChartDTO()
                                    {
                                        Category = t.Key.CostType,
                                        Value = Decimal.Round(Convert.ToDecimal((Double)t.Sum(c => c.InvoiceAmount) * 100.00) / totalCost, 2),
                                    })
                                    .ToList();                

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return new List<ChartDTO>();
            }
        }

        public async Task<ChartDTO> CountryLawInfo(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();

            try
            {
               var data = await _countryLawUpdateService.QueryableList
                                        .OrderByDescending(cl => cl.Year).ThenByDescending(cl => cl.Quarter)
                                        .Select(cl => new ChartDTO()
                                        {
                                            Group = cl.Year,
                                            Category = cl.Quarter
                                        })
                                        .FirstOrDefaultAsync();

                string quarterOrdinal = "th";
                switch (data.Category)
                {
                    case "1":
                        quarterOrdinal = "1st";
                        break;
                    case "2":
                        quarterOrdinal = "2nd";
                        break;
                    case "3":
                        quarterOrdinal = "3rd";
                        break;
                    case "4":
                        quarterOrdinal = "4th";
                        break;
                    default:
                        break;
                }

                string countryLawInfo = quarterOrdinal + " Quarter " + data.Group;

                //Format URL to CountryLawUpdate document                
                string fileNameFormat = patSettings.CountryLawDocTemplate ?? "PatentR8_year_quarter.pdf";
                fileNameFormat = fileNameFormat.Replace("year", data.Group);
                fileNameFormat = fileNameFormat.Replace("quarter", data.Category);
                var docURL = patSettings.CountryLawUpdateURL + fileNameFormat;

                return new ChartDTO() { Group = countryLawInfo, Category = docURL, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };

            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
            
        }

        public async Task<IEnumerable<ChartDTO>> TopValuedPatents(UserWidgetViewModel widget)
        {
            var settings = await _patSettings.GetSetting();
            string serviceUrl = settings.PatStatURL ?? "";
            string searchUrl = $"{serviceUrl}/PatentCitationCount";

            try
            {                
                if (!widget.isRefresh && _memoryCache.TryGetValue("TopValuePatents", out var widgetData))
                {
                    if (widgetData != null)
                        return (List<ChartDTO>)widgetData;
                }
                else
                {
                    var applications = await _dbContext.GetRepository<CountryApplication>().QueryableList
                                                .Where(ca => ca.PatNumber != null && ca.PatNumber != "")
                                                .Select(ca => new
                                                {
                                                    ca.AppId,
                                                    ca.Country,
                                                    ca.CaseType,
                                                    ca.AppNumber,
                                                    ca.PubNumber,
                                                    ca.PatNumber,
                                                    ca.FilDate,
                                                    ca.PubDate,
                                                    ca.IssDate
                                                })
                                                .ToListAsync();

                    List<PatStatSearchCitationInput> searchInput = new List<PatStatSearchCitationInput>();

                    foreach (var app in applications)
                    {
                        WebLinksNumberInfoDTO parseData = new WebLinksNumberInfoDTO();
                        parseData.SystemType = WebLinksSystemType.Patent;
                        parseData.Country = app.Country;
                        parseData.CaseType = app.CaseType;
                        parseData.AppNumber = app.AppNumber;
                        parseData.PubNumber = app.PubNumber;
                        parseData.PatRegNumber = app.PatNumber;
                        parseData.FilDate = app.FilDate;
                        parseData.PubDate = app.PubDate;
                        parseData.IssRegDate = app.IssDate;
                        parseData.Number = app.PatNumber;
                        parseData.NumberDate = app.IssDate;
                        parseData.NumberType = WebLinksNumberType.PatRegNo;

                        var parsedData = await _numberFormatService.StandardizeNumber(parseData);

                        if (parsedData == null || string.IsNullOrEmpty(parsedData.Number)) continue;

                        PatStatSearchCitationInput data = new PatStatSearchCitationInput();
                        data.AppId = app.AppId;
                        data.PatNumber = parsedData.Number;
                        data.Country = app.Country;

                        searchInput.Add(data);
                    }

                    using (var client = new HttpClient())
                    {
                        client.Timeout = TimeSpan.FromMinutes(10);

                        using (var request = new HttpRequestMessage())
                        {
                            request.RequestUri = new Uri(searchUrl);
                            request.Method = HttpMethod.Post;

                            var jsonData = JsonConvert.SerializeObject(searchInput);
                            var postData = new StringContent(jsonData, Encoding.UTF8, "application/json");
                            request.Content = postData;

                            HttpResponseMessage response = await client.SendAsync(request);
                            var stringResponse = await response.Content.ReadAsStringAsync();
                            var result = JsonConvert.DeserializeObject<List<PatStatSearchCitationOutput>>(stringResponse);

                            if (result != null && result.Count() > 0)
                            {
                                var data = applications
                                    .Join(result,
                                    apps => apps.AppId,
                                    results => results.AppId,
                                    (apps, results) => new ChartDTO()
                                    {
                                        Category = apps.PatNumber,
                                        Group = "Patent",
                                        Value = results.Count
                                    }).OrderByDescending(g => g.Value).Take(5).ToList();

                                _memoryCache.Set("TopValuePatents", data, new MemoryCacheEntryOptions().SetSize(1));
                                return data;
                            }
                        }
                    }
                }                
            }
            catch (Exception e)
            {
                var err = e.Message;                
            }
            return new List<ChartDTO>();
        }

        public async Task<IEnumerable<object>> ForeignFilingDeadlinesDue(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();

            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");            
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");            
            var monthRange = widget.CPiUserWidget.GetSetting<int>("MonthRange") != 0 ? widget.CPiUserWidget.GetSetting<int>("MonthRange") : 1;
            var agentCodes = widget.CPiUserWidget.GetSetting<JArray>("Agents");
            var monthDue = DateTime.Today.AddMonths(monthRange);

            var agentFilter = agentCodes == null ? new List<int>() : agentCodes.Select(a => (int)a).ToList();
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            if (!widget.IsExport)
            {
                try
                {
                    var dataList = await _dueDateService.QueryableList
                                            .Where(dd => (dd.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? dd.PatActionDue!.CountryApplication!.PatApplicationStatus.ActiveSwitch == true : false)
                                                        && dd.ActionDue == "Foreign Filing Due"
                                                        && dd.DateTaken == null
                                                        && dd.DueDate <= monthDue && dd.DueDate >= DateTime.Today                                               
                                                        && (clientFilter.Count == 0 || clientFilter.Contains(dd.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                                        && (!attyFilter.Any() || attyFilter.Contains(dd.PatActionDue!.CountryApplication!.Invention!.Attorney1ID ?? 0)
                                                                                  || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                                  || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                                  || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                                  || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0)
                                                                                  || attyFilter.Contains(dd.PatActionDue.ResponsibleID ?? 0))
                                                        && (!agentFilter.Any() || agentFilter.Contains(dd.PatActionDue.CountryApplication.AgentID ?? 0))
                                                   )
                                            .Select(g => new CaseListViewModel()
                                            {
                                                Id = g.ActId,
                                                IdType = "ActionDue",
                                                CaseNumber = g.PatActionDue!.CaseNumber,
                                                Country = g.PatActionDue.Country,
                                                SubCase = g.PatActionDue.SubCase,
                                                Title = g.PatActionDue.CountryApplication!.AppTitle,
                                                Action = g.ActionDue,
                                                DueDate = g.DueDate,
                                                Remarks = g.Remarks
                                            })
                                            .OrderBy(t => t.DueDate)
                                            .ToListAsync();

                    //if (patSettings.IsInventionActionOn)
                    //{
                    //    dataList.AddRange(await _patInvDueDateService.QueryableList
                    //                        .Where(dd => //dd.PatActionDueInv.Invention.DisclosureStatus
                    //                                    dd.ActionDue == "Foreign Filing Due"
                    //                                    && dd.DateTaken == null
                    //                                    && dd.DueDate <= monthDue && dd.DueDate >= DateTime.Today
                    //                                    && (clientFilter.Count == 0 || clientFilter.Contains(dd.PatActionDueInv!.Invention!.ClientID ?? 0))
                    //                                    && (!attyFilter.Any() || attyFilter.Contains(dd.PatActionDueInv!.Invention!.Attorney1ID ?? 0)
                    //                                                              || attyFilter.Contains(dd.PatActionDueInv.Invention.Attorney2ID ?? 0)
                    //                                                              || attyFilter.Contains(dd.PatActionDueInv.Invention.Attorney3ID ?? 0)
                    //                                                              || attyFilter.Contains(dd.PatActionDueInv.Invention.Attorney4ID ?? 0)
                    //                                                              || attyFilter.Contains(dd.PatActionDueInv.Invention.Attorney5ID ?? 0)
                    //                                                              || attyFilter.Contains(dd.PatActionDueInv.ResponsibleID ?? 0))
                    //                                    //&& (!agentFilter.Any() || agentFilter.Contains(dd.PatActionDueInv.Invention.AgentID ?? 0))
                    //                               )
                    //                        .Select(g => new CaseListViewModel()
                    //                        {
                    //                            Id = g.ActId,
                    //                            IdType = "ActionDueInv",
                    //                            CaseNumber = g.PatActionDueInv!.CaseNumber,
                    //                            Country = "",
                    //                            SubCase = "",
                    //                            Title = g.PatActionDueInv.Invention!.InvTitle,
                    //                            Action = g.ActionDue,
                    //                            DueDate = g.DueDate,
                    //                            Remarks = g.Remarks
                    //                        })
                    //                        .OrderBy(t => t.DueDate)
                    //                        .ToListAsync());
                    //}

                    return dataList.OrderBy(o => o.DueDate).ToList();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<CaseListViewModel>();
                }
            }
            else
            {
                try
                {
                    var dataList = await _dueDateService.QueryableList
                                            .Where(dd => (dd.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? dd.PatActionDue!.CountryApplication!.PatApplicationStatus.ActiveSwitch == true : false)
                                                        && dd.ActionDue == "Foreign Filing Due"
                                                        && dd.DateTaken == null
                                                        && dd.DueDate <= monthDue && dd.DueDate >= DateTime.Today
                                                        && (clientFilter.Count == 0 || clientFilter.Contains(dd.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                                        && (!attyFilter.Any() || attyFilter.Contains(dd.PatActionDue!.CountryApplication!.Invention!.Attorney1ID ?? 0)
                                                                                  || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                                  || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                                  || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                                  || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0)
                                                                                  || attyFilter.Contains(dd.PatActionDue.ResponsibleID ?? 0))
                                                        && (!agentFilter.Any() || agentFilter.Contains(dd.PatActionDue.CountryApplication.AgentID ?? 0))
                                                   )
                                            .Select(d => new QuickDocketExportViewModel()
                                            {
                                                DueDate = d.DueDate,
                                                ActionDue = d.ActionDue,
                                                Indicator = d.Indicator,
                                                CaseNumber = d.PatActionDue!.CaseNumber,
                                                Country = d.PatActionDue.Country,
                                                SubCase = d.PatActionDue.SubCase,
                                                CaseType = d.PatActionDue.CountryApplication!.CaseType,
                                                Status = d.PatActionDue.CountryApplication.ApplicationStatus,
                                                Client = d.PatActionDue.CountryApplication.Invention!.Client != null ? d.PatActionDue.CountryApplication.Invention!.Client.ClientCode : "",
                                                Attorney1 = d.PatActionDue.CountryApplication.Invention.Attorney1 != null ? d.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyCode : "",
                                                Attorney2 = d.PatActionDue.CountryApplication.Invention.Attorney2 != null ? d.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyCode : "",
                                                Attorney3 = d.PatActionDue.CountryApplication.Invention.Attorney3 != null ? d.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyCode : "",
                                                Responsible = d.PatActionDue.Responsible != null ? d.PatActionDue.Responsible.AttorneyCode : "",
                                                AppNumber = d.PatActionDue.CountryApplication.AppNumber,
                                                FilDate = d.PatActionDue.CountryApplication.FilDate,
                                                System = SystemType.Patent,
                                                Owner = d.PatActionDue.CountryApplication.Owners != null ? string.Join(", ", d.PatActionDue.CountryApplication.Owners.Select(o => o.Owner != null ? o.Owner.OwnerCode : "")) : "",
                                                ClientRef = d.PatActionDue.CountryApplication.AppClientRef,
                                                PatRegNumber = d.PatActionDue.CountryApplication.PatNumber,
                                                IssRegDate = d.PatActionDue.CountryApplication.IssDate,
                                                Title = d.PatActionDue.CountryApplication.Invention.InvTitle,
                                                DueDateRemarks = d.Remarks
                                            })
                                            .OrderBy(t => t.DueDate)
                                            .ToListAsync();

                    //if (patSettings.IsInventionActionOn)
                    //{
                    //    dataList.AddRange(await _patInvDueDateService.QueryableList
                    //                        .Where(dd => //dd.PatActionDueInv.Invention.DisclosureStatus
                    //                                    dd.ActionDue == "Foreign Filing Due"
                    //                                    && dd.DateTaken == null
                    //                                    && dd.DueDate <= monthDue && dd.DueDate >= DateTime.Today
                    //                                    && (clientFilter.Count == 0 || clientFilter.Contains(dd.PatActionDueInv!.Invention!.ClientID ?? 0))
                    //                                    && (!attyFilter.Any() || attyFilter.Contains(dd.PatActionDueInv!.Invention!.Attorney1ID ?? 0)
                    //                                                              || attyFilter.Contains(dd.PatActionDueInv.Invention.Attorney2ID ?? 0)
                    //                                                              || attyFilter.Contains(dd.PatActionDueInv.Invention.Attorney3ID ?? 0)
                    //                                                              || attyFilter.Contains(dd.PatActionDueInv.Invention.Attorney4ID ?? 0)
                    //                                                              || attyFilter.Contains(dd.PatActionDueInv.Invention.Attorney5ID ?? 0)
                    //                                                              || attyFilter.Contains(dd.PatActionDueInv.ResponsibleID ?? 0))
                    //                               //&& (!agentFilter.Any() || agentFilter.Contains(dd.PatActionDueInv.Invention.AgentID ?? 0))
                    //                               )
                    //                        .Select(d => new QuickDocketExportViewModel()
                    //                        {
                    //                            DueDate = d.DueDate,
                    //                            ActionDue = d.ActionDue,
                    //                            Indicator = d.Indicator,
                    //                            CaseNumber = d.PatActionDueInv!.CaseNumber,
                    //                            Country = "",
                    //                            SubCase = "",
                    //                            CaseType = "",
                    //                            Status = d.PatActionDueInv.Invention!.DisclosureStatus,
                    //                            Client = d.PatActionDueInv.Invention!.Client != null ? d.PatActionDueInv.Invention!.Client.ClientCode : "",
                    //                            Attorney1 = d.PatActionDueInv.Invention.Attorney1 != null ? d.PatActionDueInv.Invention.Attorney1.AttorneyCode : "",
                    //                            Attorney2 = d.PatActionDueInv.Invention.Attorney2 != null ? d.PatActionDueInv.Invention.Attorney2.AttorneyCode : "",
                    //                            Attorney3 = d.PatActionDueInv.Invention.Attorney3 != null ? d.PatActionDueInv.Invention.Attorney3.AttorneyCode : "",
                    //                            Responsible = d.PatActionDueInv.Responsible != null ? d.PatActionDueInv.Responsible.AttorneyCode : "",
                    //                            AppNumber = "",
                    //                            FilDate = null,
                    //                            System = SystemType.Patent,
                    //                            Owner = d.PatActionDueInv.Invention.Owners != null ? string.Join(", ", d.PatActionDueInv.Invention.Owners.Select(o => o.Owner != null ? o.Owner.OwnerCode : "")) : "",
                    //                            ClientRef = d.PatActionDueInv.Invention.ClientRef,
                    //                            PatRegNumber = "",
                    //                            IssRegDate = null,
                    //                            Title = d.PatActionDueInv.Invention.InvTitle,
                    //                            DueDateRemarks = d.Remarks
                    //                        })
                    //                        .OrderBy(t => t.DueDate)
                    //                        .ToListAsync());
                    //}

                    return dataList.OrderBy(o => o.DueDate).ToList();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<QuickDocketExportViewModel>();
                }
            }
        }

        public async Task<IEnumerable<object>> ActiveWOInactiveCountries(UserWidgetViewModel widget)
        {            
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            //Having Children By ParentAppId
            var parentAppId = await _countryApplicationService.CountryApplications.Select(t => t.ParentAppId).ToListAsync();

            //Having children by Designation             
            var designationChildren = await _dbContext.GetRepository<PatDesignatedCountry>().QueryableList
                                        .Join(_countryApplicationService.CountryApplications,
                                                des => new { CaseNumber = des.GenCaseNumber, Country = des.DesCountry, SubCase = des.GenSubCase, CaseType = des.DesCaseType },
                                                app => new { app.CaseNumber, app.Country, app.SubCase, app.CaseType },
                                                (des, app) => des.AppId)
                                        .ToListAsync();
                                        

            //All cases with Active children - START
            var activeParentAppId = await _countryApplicationService.CountryApplications
                                        .Where(app => app.PatApplicationStatus.ActiveSwitch == true && app.ExpDate >= DateTime.Today)
                                        .Select(app => app.ParentAppId).ToListAsync();
            
            var activeDesignationCountries = await _dbContext.GetRepository<PatDesignatedCountry>().QueryableList
                                        .Join(_countryApplicationService.CountryApplications
                                                    .Where(app => app.PatApplicationStatus.ActiveSwitch == true && app.ExpDate >= DateTime.Today)
                                                    .Select(t => new { CaseNumber = t.CaseNumber, Country = t.Country, SubCase = t.SubCase, CaseType = t.CaseType }),
                                                des => new 
                                                { 
                                                    CaseNumber = des.GenCaseNumber, 
                                                    Country = des.DesCountry, 
                                                    SubCase = des.GenSubCase, 
                                                    CaseType = des.DesCaseType 
                                                },
                                                app => new 
                                                { 
                                                    app.CaseNumber, 
                                                    app.Country, 
                                                    app.SubCase, 
                                                    app.CaseType 
                                                },
                                                (des, app) => des.AppId)
                                        .ToListAsync();

            var activeChildren = _countryApplicationService.CountryApplications
                                    .Where(app => activeDesignationCountries.Contains(app.AppId)
                                        || activeParentAppId.Contains(app.AppId)
                                        )
                                    .Select(app => app.AppId)
                                    .ToList();
            //All cases with Active children - END

            var mainData = _countryApplicationService.CountryApplications
                                            .Where(app => app.PatApplicationStatus.ActiveSwitch == true && app.Country == "WO"
                                                        && ((!parentAppId.Any() || parentAppId.Contains(app.AppId)) 
                                                                || (!designationChildren.Any() 
                                                                || designationChildren.Contains(app.AppId))
                                                            )                                                        
                                                   );

            if (clientFilter.Any())
            {
                mainData = mainData.Where(d => clientFilter.Contains(d.Invention.Client.ClientID));
            }
            if (activeChildren.Any())
            {
                mainData = mainData.Where(d => !activeChildren.Contains(d.AppId));
            }


            if (!widget.IsExport)
            {
                try
                {                    
                    var dataList = mainData.AsEnumerable()
                                            .Select(g => new CaseListViewModel()
                                            {
                                                Id = g.AppId,
                                                CaseNumber = g.CaseNumber,
                                                Country = g.Country,
                                                SubCase = g.SubCase,
                                                Title = g.AppTitle,
                                                Status = g.ApplicationStatus
                                            })
                                            .OrderBy(t => t.CaseNumber).ThenBy(t => t.Country).ThenBy(t => t.SubCase)
                                            .ToList();

                    return dataList;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<CaseListViewModel>();
                }
            }
            else
            {
                try
                {      
                    var dataList = mainData.AsEnumerable()
                                            .Select(t => new PatPortfolioByStatusExportViewModel()
                                            {
                                                CaseNumber = t.CaseNumber,
                                                Country = t.Country,
                                                SubCase = t.SubCase,
                                                CaseType = t.CaseType,
                                                AppTitle = t.AppTitle,
                                                Status = t.ApplicationStatus,
                                                AppNumber = t.AppNumber,
                                                FilDate = t.FilDate,
                                                PubNumber = t.PubNumber,
                                                PubDate = t.PubDate,
                                                PatNumber = t.PatNumber,
                                                IssDate = t.IssDate,
                                                ExpDate = t.ExpDate
                                            })
                                            .OrderBy(t => t.CaseNumber).ThenBy(t => t.Country).ThenBy(t => t.SubCase)
                                            .ToList();

                    return dataList;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<PatPortfolioByStatusExportViewModel>();
                }
            }            
        }

        public async Task<ChartDTO> AverageDaysFilingToPublication(UserWidgetViewModel widget)
        {            
            var settings = await _patSettings.GetSetting();
            var widgetSettings = JObject.Parse(widget.CPiUserWidget.CPiWidget.Settings);
            string defaultCountry = widgetSettings.Property("Country") != null ? widgetSettings["Country"].Value<string>() : "US";
            var country = widget.CPiUserWidget.GetSetting<string>("Country") ?? defaultCountry;
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyPositions = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var agents = widget.CPiUserWidget.GetSetting<JArray>("Agents");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");            

            int count = 0;
            try
            {
                var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
                var attyPositionFilter = attyPositions == null ? new List<int>() : attyPositions.Select(a => (int)a).ToList();
                var agentFilter = agents == null ? new List<int>() : agents.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                count = (int)_countryApplicationService.CountryApplications                                        
                                        .Where(ca => ca.FilDate != null && ca.PubDate != null && ca.Country == country)
                                        .AsEnumerable()
                                        .Where(ca => (!agentFilter.Any() || agentFilter.Contains(ca.AgentID ?? 0))
                                                && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                && (
                                                    (!attyPositionFilter.Any() && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0)
                                                                                                || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0)
                                                                                                || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0)
                                                                                                || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0)
                                                                                                || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0))
                                                    ) ||
                                                    (attyPositionFilter.Contains(1) && ca.Invention.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0))) ||
                                                    (attyPositionFilter.Contains(2) && ca.Invention.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0))) ||
                                                    (attyPositionFilter.Contains(3) && ca.Invention.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0))) ||
                                                    (attyPositionFilter.Contains(4) && ca.Invention.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0))) ||
                                                    (attyPositionFilter.Contains(5) && ca.Invention.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0)))
                                                    )
                                            )
                                        .Average(t => ((DateTime)t.FilDate - (DateTime)t.PubDate).TotalDays);                                      
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Average number of days in the " + country, Value = Math.Abs(count), Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<ChartDTO> AverageDaysFilingToIssue(UserWidgetViewModel widget)
        {
            var settings = await _patSettings.GetSetting();
            var widgetSettings = JObject.Parse(widget.CPiUserWidget.CPiWidget.Settings);
            string defaultCountry = widgetSettings.Property("Country") != null ? widgetSettings["Country"].Value<string>() : "US";
            var country = widget.CPiUserWidget.GetSetting<string>("Country") ?? defaultCountry;
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyPositions = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var agents = widget.CPiUserWidget.GetSetting<JArray>("Agents");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            int count = 0;
            try
            {
                var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
                var attyPositionFilter = attyPositions == null ? new List<int>() : attyPositions.Select(a => (int)a).ToList();
                var agentFilter = agents == null ? new List<int>() : agents.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                count = (int)_countryApplicationService.CountryApplications
                                        .Where(ca => ca.FilDate != null && ca.IssDate != null && ca.Country == country)
                                        .AsEnumerable()
                                        .Where(ca => (!agentFilter.Any() || agentFilter.Contains(ca.AgentID ?? 0))
                                                && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                && (
                                                    (!attyPositionFilter.Any() && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0)
                                                                                                || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0)
                                                                                                || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0)
                                                                                                || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0)
                                                                                                || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0))
                                                    ) ||
                                                    (attyPositionFilter.Contains(1) && ca.Invention.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0))) ||
                                                    (attyPositionFilter.Contains(2) && ca.Invention.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0))) ||
                                                    (attyPositionFilter.Contains(3) && ca.Invention.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0))) ||
                                                    (attyPositionFilter.Contains(4) && ca.Invention.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0))) ||
                                                    (attyPositionFilter.Contains(5) && ca.Invention.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0)))
                                                    )
                                            )
                                        .Average(t => ((DateTime)t.FilDate - (DateTime)t.IssDate).TotalDays);

            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Average number of days in the " + country, Value = Math.Abs(count), Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<IEnumerable<StackedChartViewModel>> OutstandingActionByAttorney(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();

            var settings = widget.CPiUserWidget.GetSetting();

            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            bool showOfficeAtions = settings.Property("ShowOfficeActions") != null ? (settings["ShowOfficeActions"] ?? false).Value<bool>() : false;

            DateTime today = DateTime.Today;
            DateTime startDate = today.FirstDayOfWeek();
            DateTime endDate = today.LastDayOfWeek();

            DateTime nextStartDate = endDate.AddDays(1).FirstDayOfWeek();
            DateTime nextEndDate = endDate.AddDays(1).LastDayOfWeek();

            var futureDue = "#81abab";
            var pastDue = "#bd5268";
            var thisWkDue = "#e8d78e";

            try
            {
                var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
                var attyPosFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();

                var dueDates = _dueDateService.QueryableList
                                    .Where(d => (d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue!.CountryApplication!.PatApplicationStatus.ActiveSwitch : false)
                                                && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                                && (!showOfficeAtions || d.PatActionDue.IsOfficeAction)
                                            );

                //GET PAST DUE ACTIONS WITH NO REMINDER INDICATORS  
                var data = await dueDates.Where(d => d.Indicator!.ToLower() != "reminder"
                                                && d.DateTaken == null && d.DueDate < today                                                
                                            )
                                    .Select(t => new {
                                        DDId = t.DDId,
                                        Attorney1ID = t.PatActionDue!.CountryApplication!.Invention!.Attorney1ID,
                                        Attorney2ID = t.PatActionDue.CountryApplication.Invention.Attorney2ID,
                                        Attorney3ID = t.PatActionDue.CountryApplication.Invention.Attorney3ID,
                                        Attorney4ID = t.PatActionDue.CountryApplication.Invention.Attorney4ID,
                                        Attorney5ID = t.PatActionDue.CountryApplication.Invention.Attorney5ID,
                                        ResponsibleID = t.PatActionDue.ResponsibleID,
                                        DueColor = pastDue
                                    })
                                    .ToListAsync();

                //GET ACTIONS DUE THIS WEEK (TODAY TO END OF WEEK)
                data.AddRange(await dueDates.Where(d => d.DateTaken == null && d.DueDate >= today && d.DueDate <= endDate)
                                    .Select(t => new {
                                        DDId = t.DDId,
                                        Attorney1ID = t.PatActionDue!.CountryApplication!.Invention!.Attorney1ID,
                                        Attorney2ID = t.PatActionDue.CountryApplication.Invention.Attorney2ID,
                                        Attorney3ID = t.PatActionDue.CountryApplication.Invention.Attorney3ID,
                                        Attorney4ID = t.PatActionDue.CountryApplication.Invention.Attorney4ID,
                                        Attorney5ID = t.PatActionDue.CountryApplication.Invention.Attorney5ID,
                                        ResponsibleID = t.PatActionDue.ResponsibleID,
                                        DueColor = thisWkDue
                                    })
                                    .ToListAsync()
                             );

                //GET ACTIONS DUE NEXT WEEEK
                data.AddRange(await dueDates.Where(d => d.DateTaken == null && d.DueDate >= nextStartDate)
                                    .Select(t => new {
                                        DDId = t.DDId,
                                        Attorney1ID = t.PatActionDue!.CountryApplication!.Invention!.Attorney1ID,
                                        Attorney2ID = t.PatActionDue.CountryApplication.Invention.Attorney2ID,
                                        Attorney3ID = t.PatActionDue.CountryApplication.Invention.Attorney3ID,
                                        Attorney4ID = t.PatActionDue.CountryApplication.Invention.Attorney4ID,
                                        Attorney5ID = t.PatActionDue.CountryApplication.Invention.Attorney5ID,
                                        ResponsibleID = t.PatActionDue.ResponsibleID,
                                        DueColor = futureDue
                                    })
                                    .ToListAsync()
                             );

                //Unpivot
                List<AttorneyCaseStatusViewModel> unPivot = new List<AttorneyCaseStatusViewModel>();
                var atty1 = data.Select(t => new AttorneyCaseStatusViewModel()
                {
                    Id = t.DDId,
                    LegendOrder = t.Attorney1ID ?? 0,
                    Category = "Attorney1ID",
                    Color = t.DueColor

                });
                var atty2 = data.Select(t => new AttorneyCaseStatusViewModel()
                {
                    Id = t.DDId,
                    LegendOrder = t.Attorney2ID ?? 0,
                    Category = "Attorney2ID",
                    Color = t.DueColor
                });
                var atty3 = data.Select(t => new AttorneyCaseStatusViewModel()
                {
                    Id = t.DDId,
                    LegendOrder = t.Attorney3ID ?? 0,
                    Category = "Attorney3ID",
                    Color = t.DueColor
                });
                var atty4 = data.Select(t => new AttorneyCaseStatusViewModel()
                {
                    Id = t.DDId,
                    LegendOrder = t.Attorney4ID ?? 0,
                    Category = "Attorney4ID",
                    Color = t.DueColor
                });
                var atty5 = data.Select(t => new AttorneyCaseStatusViewModel()
                {
                    Id = t.DDId,
                    LegendOrder = t.Attorney5ID ?? 0,
                    Category = "Attorney5ID",
                    Color = t.DueColor
                });
                var responsible = data.Select(t => new AttorneyCaseStatusViewModel()
                {
                    Id = t.DDId,
                    LegendOrder = t.ResponsibleID ?? 0,
                    Category = "ResponsibleID",
                    Color = t.DueColor
                });
                unPivot.AddRange(atty1);
                unPivot.AddRange(atty2);
                unPivot.AddRange(atty3);
                unPivot.AddRange(atty4);
                unPivot.AddRange(atty5);
                unPivot.AddRange(responsible);

                var matched = unPivot.Where(t =>
                                                (!attyPosFilter.Any() ||
                                                (attyPosFilter.Contains(1) && t.Category == "Attorney1ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                (attyPosFilter.Contains(2) && t.Category == "Attorney2ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                (attyPosFilter.Contains(3) && t.Category == "Attorney3ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                (attyPosFilter.Contains(4) && t.Category == "Attorney4ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                (attyPosFilter.Contains(5) && t.Category == "Attorney5ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                (attyPosFilter.Contains(6) && t.Category == "ResponsibleID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))))
                                                &&
                                                (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))
                                            )
                                    .Select(t => new { t.Id, t.LegendOrder, t.Color }).Distinct()
                                    .GroupBy(g => new { g.LegendOrder, g.Color })
                                    .Select(t => new StackedChartViewModel()
                                    {
                                        Id = t.Key.LegendOrder,
                                        Value = t.Count(),
                                        Color = t.Key.Color
                                    })
                                    .ToList();

                var matchedList = matched.GroupBy(g => g.Id).Select(t => new StackedChartViewModel() { Id = t.Key }).Distinct().ToList();

                foreach(var atty in matched)
                {
                    var matchedAtty = matchedList.Where(t => t.Id == atty.Id).FirstOrDefault();
                    if (atty.Color == futureDue && matchedAtty != null)
                    {
                        matchedAtty.StackLayer1 = atty.Value;
                    }
                    else if (atty.Color == thisWkDue && matchedAtty != null)
                    {
                        matchedAtty.StackLayer2 = atty.Value;
                    }
                    else if (atty.Color == pastDue && matchedAtty != null)
                    {
                        matchedAtty.StackLayer3 = atty.Value;
                    }
                }

                if (patSettings.IsInventionActionOn)
                {
                    var inv_dueDates = _patInvDueDateService.QueryableList
                                    .Where(d => (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDueInv!.Invention!.ClientID ?? 0))
                                                && (!showOfficeAtions || d.PatActionDueInv!.IsOfficeAction)
                                            );

                    //GET PAST DUE ACTIONS WITH NO REMINDER INDICATORS  
                    var inv_data = await inv_dueDates.Where(d => d.Indicator!.ToLower() != "reminder"
                                                    && d.DateTaken == null && d.DueDate < today
                                                )
                                        .Select(t => new {
                                            DDId = t.DDId,
                                            Attorney1ID = t.PatActionDueInv!.Invention!.Attorney1ID,
                                            Attorney2ID = t.PatActionDueInv.Invention.Attorney2ID,
                                            Attorney3ID = t.PatActionDueInv.Invention.Attorney3ID,
                                            Attorney4ID = t.PatActionDueInv.Invention.Attorney4ID,
                                            Attorney5ID = t.PatActionDueInv.Invention.Attorney5ID,
                                            ResponsibleID = t.PatActionDueInv.ResponsibleID,
                                            DueColor = pastDue
                                        })
                                        .ToListAsync();

                    //GET ACTIONS DUE THIS WEEK (TODAY TO END OF WEEK)
                    inv_data.AddRange(await inv_dueDates.Where(d => d.DateTaken == null && d.DueDate >= today && d.DueDate <= endDate)
                                        .Select(t => new {
                                            DDId = t.DDId,
                                            Attorney1ID = t.PatActionDueInv!.Invention!.Attorney1ID,
                                            Attorney2ID = t.PatActionDueInv.Invention.Attorney2ID,
                                            Attorney3ID = t.PatActionDueInv.Invention.Attorney3ID,
                                            Attorney4ID = t.PatActionDueInv.Invention.Attorney4ID,
                                            Attorney5ID = t.PatActionDueInv.Invention.Attorney5ID,
                                            ResponsibleID = t.PatActionDueInv.ResponsibleID,
                                            DueColor = thisWkDue
                                        })
                                        .ToListAsync()
                                 );

                    //GET ACTIONS DUE NEXT WEEEK
                    inv_data.AddRange(await inv_dueDates.Where(d => d.DateTaken == null && d.DueDate >= nextStartDate)
                                        .Select(t => new {
                                            DDId = t.DDId,
                                            Attorney1ID = t.PatActionDueInv!.Invention!.Attorney1ID,
                                            Attorney2ID = t.PatActionDueInv.Invention.Attorney2ID,
                                            Attorney3ID = t.PatActionDueInv.Invention.Attorney3ID,
                                            Attorney4ID = t.PatActionDueInv.Invention.Attorney4ID,
                                            Attorney5ID = t.PatActionDueInv.Invention.Attorney5ID,
                                            ResponsibleID = t.PatActionDueInv.ResponsibleID,
                                            DueColor = futureDue
                                        })
                                        .ToListAsync()
                                 );

                    //Unpivot
                    List<AttorneyCaseStatusViewModel> inv_unPivot = new List<AttorneyCaseStatusViewModel>();
                    var inv_atty1 = inv_data.Select(t => new AttorneyCaseStatusViewModel()
                    {
                        Id = t.DDId,
                        LegendOrder = t.Attorney1ID ?? 0,
                        Category = "Attorney1ID",
                        Color = t.DueColor

                    });
                    var inv_atty2 = inv_data.Select(t => new AttorneyCaseStatusViewModel()
                    {
                        Id = t.DDId,
                        LegendOrder = t.Attorney2ID ?? 0,
                        Category = "Attorney2ID",
                        Color = t.DueColor
                    });
                    var inv_atty3 = inv_data.Select(t => new AttorneyCaseStatusViewModel()
                    {
                        Id = t.DDId,
                        LegendOrder = t.Attorney3ID ?? 0,
                        Category = "Attorney3ID",
                        Color = t.DueColor
                    });
                    var inv_atty4 = inv_data.Select(t => new AttorneyCaseStatusViewModel()
                    {
                        Id = t.DDId,
                        LegendOrder = t.Attorney4ID ?? 0,
                        Category = "Attorney4ID",
                        Color = t.DueColor
                    });
                    var inv_atty5 = inv_data.Select(t => new AttorneyCaseStatusViewModel()
                    {
                        Id = t.DDId,
                        LegendOrder = t.Attorney5ID ?? 0,
                        Category = "Attorney5ID",
                        Color = t.DueColor
                    });
                    var inv_responsible = inv_data.Select(t => new AttorneyCaseStatusViewModel()
                    {
                        Id = t.DDId,
                        LegendOrder = t.ResponsibleID ?? 0,
                        Category = "ResponsibleID",
                        Color = t.DueColor
                    });
                    inv_unPivot.AddRange(inv_atty1);
                    inv_unPivot.AddRange(inv_atty2);
                    inv_unPivot.AddRange(inv_atty3);
                    inv_unPivot.AddRange(inv_atty4);
                    inv_unPivot.AddRange(inv_atty5);
                    inv_unPivot.AddRange(inv_responsible);

                    var inv_matched = inv_unPivot.Where(t =>
                                                    (!attyPosFilter.Any() ||
                                                    (attyPosFilter.Contains(1) && t.Category == "Attorney1ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(2) && t.Category == "Attorney2ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(3) && t.Category == "Attorney3ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(4) && t.Category == "Attorney4ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(5) && t.Category == "Attorney5ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(6) && t.Category == "ResponsibleID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))))
                                                    &&
                                                    (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))
                                                )
                                        .Select(t => new { t.Id, t.LegendOrder, t.Color }).Distinct()
                                        .GroupBy(g => new { g.LegendOrder, g.Color })
                                        .Select(t => new StackedChartViewModel()
                                        {
                                            Id = t.Key.LegendOrder,
                                            Value = t.Count(),
                                            Color = t.Key.Color
                                        })
                                        .ToList();
                    

                    foreach (var inv_atty in inv_matched)
                    {
                        var inv_matchedAtty = matchedList.Where(t => t.Id == inv_atty.Id).FirstOrDefault();
                        if (inv_matchedAtty != null)
                        {
                            if (inv_atty.Color == futureDue)
                            {
                                inv_matchedAtty.StackLayer1 += inv_atty.Value;
                            }
                            else if (inv_atty.Color == thisWkDue)
                            {
                                inv_matchedAtty.StackLayer2 += inv_atty.Value;
                            }
                            else if (inv_atty.Color == pastDue)
                            {
                                inv_matchedAtty.StackLayer3 += inv_atty.Value;
                            }
                        }
                        else
                        {
                            var tempAtty = new StackedChartViewModel() { Id = inv_atty.Id };
                            if (inv_atty.Color == futureDue)
                            {
                                tempAtty.StackLayer1 = inv_atty.Value;
                            }
                            else if (inv_atty.Color == thisWkDue)
                            {
                                tempAtty.StackLayer2 = inv_atty.Value;
                            }
                            else if (inv_atty.Color == pastDue)
                            {
                                tempAtty.StackLayer3 = inv_atty.Value;
                            }
                            matchedList.Add(tempAtty);
                        }                        
                    }
                }

                var attyIds = matchedList.Select(d => d.Id).Distinct().ToList();
                var attorneyList = await _attorneyService.QueryableList.Where(d => attyIds.Contains(d.AttorneyID)).Select(d => new { d.AttorneyID, d.AttorneyCode }).ToListAsync();
                var result = attorneyList
                            .Join(matchedList,
                                    atty => new { Id = atty.AttorneyID },
                                    mat => new { Id = mat.Id },
                                    (atty, mat) => new StackedChartViewModel()
                                    {
                                        Category = atty.AttorneyCode,
                                        StackLayer1 = mat.StackLayer1,
                                        StackLayer2 = mat.StackLayer2,
                                        StackLayer3 = mat.StackLayer3
                                    })
                            .ToList();
                
                return result;                                
            }
            catch (Exception e)
            {
                var err = e.Message;
                return new List<StackedChartViewModel>();
            }
        }

        public async Task<IEnumerable<ChartDTO>> KeyPatentsByProducts(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();              
           
            try
            {                    
                var data = await _countryApplicationService.QueryableChildList<PatProduct>()
                                        .Where(a => a.Application.PatApplicationStatus.ActiveSwitch == true)
                                        .GroupBy(g => g.Product.ProductName)
                                        .Select(t => new ChartDTO()
                                        {
                                            Category = "Product",
                                            Value = t.Count(),
                                            Group = t.Key
                                        })
                                        .OrderByDescending(t => t.Value).Take(5)
                                        .ToListAsync();
                var seriesColor = widget.CPiUserWidget.CPiWidget.SeriesColors.Split("|");
                int counter = 0;
                foreach (var item in data)
                {
                    item.Color = seriesColor[counter];
                    counter++;
                }

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;

                return null;
            }
        }

        public async Task<IEnumerable<object>> NumberOfPatentsExpiring(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var yearRange = widget.CPiUserWidget.GetSetting<int>("YearRange") != 0 ? widget.CPiUserWidget.GetSetting<int>("YearRange") : 1;

            var yearStart = DateTime.Now.Year;
            var yearEnd = DateTime.Now.Year + yearRange;

            var countryApps = _countryApplicationService.CountryApplications.Where(ca => ca.PatApplicationStatus.ActiveSwitch == true
                                                            && ((DateTime)ca.ExpDate).Year >= yearStart && ((DateTime)ca.ExpDate).Year < yearEnd
                                                            && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                            && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0))
                                                            );

            if (!widget.IsExport)
            {
                try
                {
                    var data = await countryApps.GroupBy(ca => ((DateTime)ca.ExpDate).Year.ToString())
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key,
                                            Value = g.Count()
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
            else
            {
                try
                {
                    var data = await countryApps.Select(t => new PatPortfolioByStatusExportViewModel()
                    {
                        CaseNumber = t.CaseNumber,
                        Country = t.Country,
                        SubCase = t.SubCase,
                        CaseType = t.CaseType,
                        AppTitle = t.AppTitle,
                        Status = t.ApplicationStatus,
                        AppNumber = t.AppNumber,
                        FilDate = t.FilDate,
                        PubNumber = t.PubNumber,
                        PubDate = t.PubDate,
                        PatNumber = t.PatNumber,
                        IssDate = t.IssDate,
                        ExpDate = t.ExpDate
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

        public async Task<IEnumerable<object>> DuplicateAppNumber(UserWidgetViewModel widget)
        {
            var caseTypes = widget.CPiUserWidget.GetSetting<JArray>("PatCaseTypes");
            //Case Type to exclude from count
            var caseTypeFilter = caseTypes == null ? new List<int>() : caseTypes.Select(a => (int)a).ToList();

            var duplicateList = _countryApplicationService.CountryApplications
                                        .Where(ca => ca.AppNumber != null && ca.AppNumber != "")
                                        .GroupBy(grp => new { grp.AppNumber, grp.Country })
                                        .Where(grp => grp.Count() > 1)
                                        .Select(ca => new {
                                            AppNumber = ca.Key.AppNumber,
                                            Country = ca.Key.Country
                                        });
                                
            if (!widget.IsExport)
            {
                try
                {
                    var data = await _countryApplicationService.CountryApplications
                                        .Where(ca => (!caseTypeFilter.Any() || !caseTypeFilter.Contains(ca.PatCaseType.CaseTypeId))
                                            && duplicateList.Any(dp => dp.AppNumber == ca.AppNumber && dp.Country == ca.Country)
                                        )
                                        .Select(ca => new CaseListDTO()
                                        {
                                            IdType = "CountryApplication",
                                            System = "Patent",
                                            Id = ca.AppId,
                                            CaseNumber = ca.CaseNumber,
                                            Country = ca.Country,
                                            SubCase = ca.SubCase,
                                            Status = ca.CaseType,
                                            Title = ca.AppTitle,
                                            Action = ca.AppNumber,
                                            DueDate = ca.FilDate,
                                            IsNew = 0,
                                            IsPastDue = 0
                                        })
                                        .OrderBy(o => o.Action).ThenBy(o => o.CaseNumber).ThenBy(o => o.Country).ThenBy(o => o.SubCase)
                                        .ToListAsync();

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
                    var data = await _countryApplicationService.CountryApplications
                                        .Where(ca => (!caseTypeFilter.Any() || !caseTypeFilter.Contains(ca.PatCaseType.CaseTypeId))
                                            && duplicateList.Any(dp => dp.AppNumber == ca.AppNumber && dp.Country == ca.Country)
                                        )
                                        .Select(t => new PatPortfolioByStatusExportViewModel()
                                        {
                                            CaseNumber = t.CaseNumber,
                                            Country = t.Country,
                                            SubCase = t.SubCase,
                                            CaseType = t.CaseType,
                                            AppTitle = t.AppTitle,
                                            Status = t.ApplicationStatus,
                                            AppNumber = t.AppNumber,
                                            FilDate = t.FilDate,
                                            PubNumber = t.PubNumber,
                                            PubDate = t.PubDate,
                                            PatNumber = t.PatNumber,
                                            IssDate = t.IssDate,
                                            ExpDate = t.ExpDate
                                        })
                                        .OrderBy(o => o.AppNumber).ThenBy(o => o.CaseNumber).ThenBy(o => o.Country).ThenBy(o => o.SubCase)
                                        .ToListAsync();

                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;

                    return null;
                }
            }

        }

        public async Task<IEnumerable<ChartDTO>> TopPriorArtReferences(UserWidgetViewModel widget)
        {
            var settings = await _patSettings.GetSetting();
            string serviceUrl = settings.PatStatURL ?? "";
            string searchUrl = $"{serviceUrl}/PatentCitationCountBackward";

            try
            {                
                if (!widget.isRefresh && _memoryCache.TryGetValue("TopPriorArtReferences", out var widgetData))
                {
                    if (widgetData != null)
                        return (List<ChartDTO>)widgetData;
                }
                else
                {
                    var applications = await _dbContext.GetRepository<CountryApplication>().QueryableList
                                                .Where(ca => ca.PatNumber != null && ca.PatNumber != "")
                                                .Select(ca => new
                                                {
                                                    ca.AppId,
                                                    ca.Country,
                                                    ca.CaseType,
                                                    ca.AppNumber,
                                                    ca.PubNumber,
                                                    ca.PatNumber,
                                                    ca.FilDate,
                                                    ca.PubDate,
                                                    ca.IssDate
                                                })
                                                .ToListAsync();

                    List<PatStatSearchCitationInput> searchInput = new List<PatStatSearchCitationInput>();

                    foreach (var app in applications)
                    {
                        WebLinksNumberInfoDTO parseData = new WebLinksNumberInfoDTO();
                        parseData.SystemType = WebLinksSystemType.Patent;
                        parseData.Country = app.Country;
                        parseData.CaseType = app.CaseType;
                        parseData.AppNumber = app.AppNumber;
                        parseData.PubNumber = app.PubNumber;
                        parseData.PatRegNumber = app.PatNumber;
                        parseData.FilDate = app.FilDate;
                        parseData.PubDate = app.PubDate;
                        parseData.IssRegDate = app.IssDate;
                        parseData.Number = app.PatNumber;
                        parseData.NumberDate = app.IssDate;
                        parseData.NumberType = WebLinksNumberType.PatRegNo;

                        var parsedData = await _numberFormatService.StandardizeNumber(parseData);

                        if (parsedData == null || string.IsNullOrEmpty(parsedData.Number)) continue;

                        PatStatSearchCitationInput data = new PatStatSearchCitationInput();
                        data.AppId = app.AppId;
                        data.PatNumber = parsedData.Number;
                        data.Country = app.Country;

                        searchInput.Add(data);
                    }

                    using (var client = new HttpClient())
                    {
                        client.Timeout = TimeSpan.FromMinutes(10);

                        using (var request = new HttpRequestMessage())
                        {
                            request.RequestUri = new Uri(searchUrl);
                            request.Method = HttpMethod.Post;

                            var jsonData = JsonConvert.SerializeObject(searchInput);
                            var postData = new StringContent(jsonData, Encoding.UTF8, "application/json");
                            request.Content = postData;

                            HttpResponseMessage response = await client.SendAsync(request);
                            var stringResponse = await response.Content.ReadAsStringAsync();
                            var result = JsonConvert.DeserializeObject<List<PatStatSearchCitationOutput>>(stringResponse);

                            if (result != null && result.Count() > 0)
                            {
                                var data = applications
                                    .Join(result,
                                    apps => apps.AppId,
                                    results => results.AppId,
                                    (apps, results) => new ChartDTO()
                                    {
                                        Category = apps.PatNumber,
                                        Group = "Patent",
                                        Value = results.Count
                                    }).OrderByDescending(g => g.Value).Take(5).ToList();

                                _memoryCache.Set("TopPriorArtReferences", data, new MemoryCacheEntryOptions().SetSize(1));
                                return data;
                            }
                        }
                    }
                }                
            }
            catch (Exception e)
            {
                var err = e.Message;                
            }
            return new List<ChartDTO>();
        }

        public async Task<IEnumerable<ChartDTO>> TopValuedPatentsByFamilies(UserWidgetViewModel widget)
        {
            var settings = await _patSettings.GetSetting();
            string serviceUrl = settings.PatStatURL ?? "";
            string searchUrl = $"{serviceUrl}/PatentCitationCount";

            try
            {
                if (!widget.isRefresh && _memoryCache.TryGetValue("TopValuedPatentsByFamilies", out var widgetData))
                {
                    if (widgetData != null)
                        return (List<ChartDTO>)widgetData;
                }
                else
                {
                    var applications = await _dbContext.GetRepository<CountryApplication>().QueryableList
                                                .Where(ca => ca.PatNumber != null && ca.PatNumber != "")
                                                .Select(ca => new
                                                {
                                                    ca.AppId,
                                                    ca.Country,
                                                    ca.CaseType,
                                                    ca.AppNumber,
                                                    ca.PubNumber,
                                                    ca.PatNumber,
                                                    ca.FilDate,
                                                    ca.PubDate,
                                                    ca.IssDate                                                    
                                                })
                                                .ToListAsync();

                    List<PatStatSearchCitationInput> searchInput = new List<PatStatSearchCitationInput>();

                    foreach (var app in applications)
                    {
                        WebLinksNumberInfoDTO parseData = new WebLinksNumberInfoDTO();
                        parseData.SystemType = WebLinksSystemType.Patent;
                        parseData.Country = app.Country;
                        parseData.CaseType = app.CaseType;
                        parseData.AppNumber = app.AppNumber;
                        parseData.PubNumber = app.PubNumber;
                        parseData.PatRegNumber = app.PatNumber;
                        parseData.FilDate = app.FilDate;
                        parseData.PubDate = app.PubDate;
                        parseData.IssRegDate = app.IssDate;
                        parseData.Number = app.PatNumber;
                        parseData.NumberDate = app.IssDate;
                        parseData.NumberType = WebLinksNumberType.PatRegNo;

                        var parsedData = await _numberFormatService.StandardizeNumber(parseData);

                        if (parsedData == null || string.IsNullOrEmpty(parsedData.Number)) continue;

                        PatStatSearchCitationInput data = new PatStatSearchCitationInput();
                        data.AppId = app.AppId;
                        data.PatNumber = parsedData.Number;
                        data.Country = app.Country;

                        searchInput.Add(data);
                    }

                    using (var client = new HttpClient())
                    {
                        client.Timeout = TimeSpan.FromMinutes(10);

                        using (var request = new HttpRequestMessage())
                        {
                            request.RequestUri = new Uri(searchUrl);
                            request.Method = HttpMethod.Post;

                            var jsonData = JsonConvert.SerializeObject(searchInput);
                            var postData = new StringContent(jsonData, Encoding.UTF8, "application/json");
                            request.Content = postData;

                            HttpResponseMessage response = await client.SendAsync(request);
                            var stringResponse = await response.Content.ReadAsStringAsync();
                            var result = JsonConvert.DeserializeObject<List<PatStatSearchCitationOutput>>(stringResponse);

                            if (result != null && result.Count() > 0)
                            {
                                var temp = _dbContext.GetRepository<CountryApplication>().QueryableList
                                                .Select(app => new
                                                {
                                                    app.AppId,
                                                    app.Invention.CaseNumber,
                                                    app.Invention.FamilyNumber,
                                                    app.Invention.InvTitle,
                                                    app.PatNumber
                                                })
                                                .AsEnumerable()
                                                .Where(ca => result.Any(r => r.AppId == ca.AppId))
                                                .Select(apps => new {
                                                    CaseNumber = apps.CaseNumber,
                                                    FamilyNumber = apps.FamilyNumber,
                                                    Title = apps.InvTitle,
                                                    PatNumber = apps.PatNumber,
                                                    CitationCount = result.Where(r => r.AppId == apps.AppId).Select(r => r.Count).FirstOrDefault()
                                                })                                    
                                                .ToList();

                                var data = temp.Where(t => !string.IsNullOrEmpty(t.FamilyNumber)).GroupBy(grp => grp.FamilyNumber)
                                                        .Select(d => new ChartDTO()
                                                        {
                                                            Category = d.Key,
                                                            Color = d.First().Title,
                                                            Group = "Patent",
                                                            Value = d.Sum(t => t.CitationCount)
                                                        }).OrderByDescending(o => o.Value).Take(5).ToList();

                                data.AddRange(temp.GroupBy(grp => grp.CaseNumber)
                                                        .Select(d => new ChartDTO()
                                                        {
                                                            Category = d.Key,
                                                            Color = d.First().Title,
                                                            Group = "Patent",
                                                            Value = d.Sum(t => t.CitationCount)
                                                        }).OrderByDescending(o => o.Value).Take(5).ToList()
                                            );
                                data = data.OrderByDescending(o => o.Value).Take(5).ToList();

                                _memoryCache.Set("TopValuedPatentsByFamilies", data, new MemoryCacheEntryOptions().SetSize(1));
                                return data;                                
                            }
                        }
                    }
                }                
            }
            catch (Exception e)
            {
                var err = e.Message;                
            }
            return new List<ChartDTO>();
        }

        public async Task<IEnumerable<object>> InactiveCasesByClient(UserWidgetViewModel widget)
        {
            var inactiveStatuses = widget.CPiUserWidget.GetSetting<JArray>("ApplicationStatuses");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");

            var inactiveStatusFilter = inactiveStatuses == null ? new List<int>() : inactiveStatuses.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            if (!widget.IsExport)
            {
                try
                {
                    var data = await _countryApplicationService.CountryApplications
                                        .Where(ca => !ca.PatApplicationStatus.ActiveSwitch && ca.Invention.ClientID != null
                                                && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.CountryID))
                                                && (!inactiveStatusFilter.Any() || inactiveStatusFilter.Contains(ca.PatApplicationStatus.StatusId))
                                               )                                                                               
                                        .GroupBy(grp => new { grp.Invention.Client.ClientCode, grp.Invention.Client.ClientName, grp.ApplicationStatus })
                                        .Select(g => new AttorneyCaseStatusViewModel()
                                        {
                                            Category = g.Key.ClientName,
                                            Color = g.Key.ClientCode,
                                            Group = g.Key.ApplicationStatus,                                            
                                            Value = g.Count()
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
            else
            {
                try
                {
                    var data = await _countryApplicationService.CountryApplications
                                        .Where(ca => !ca.PatApplicationStatus.ActiveSwitch && ca.Invention.ClientID != null
                                                && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.CountryID))
                                                && (!inactiveStatusFilter.Any() || inactiveStatusFilter.Contains(ca.PatApplicationStatus.StatusId))
                                               )
                                        .Select(t => new PatPortfolioByStatusExportViewModel()
                                        {
                                            CaseNumber = t.CaseNumber,
                                            Country = t.Country,
                                            SubCase = t.SubCase,
                                            CaseType = t.CaseType,
                                            AppTitle = t.AppTitle,
                                            Status = t.ApplicationStatus,
                                            AppNumber = t.AppNumber,
                                            FilDate = t.FilDate,
                                            PubNumber = t.PubNumber,
                                            PubDate = t.PubDate,
                                            PatNumber = t.PatNumber,
                                            IssDate = t.IssDate,
                                            ExpDate = t.ExpDate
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
        }

        public async Task<IEnumerable<ChartDTO>> TopLicensee(UserWidgetViewModel widget)
        {
            var settings = await _patSettings.GetSetting();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");            

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                var data = await _countryApplicationService.QueryableChildList<PatLicensee>()
                                                                .Where(lc => lc.CountryApplication.PatApplicationStatus.ActiveSwitch
                                                                    && (lc.LicenseExpire >= DateTime.Today || lc.LicenseExpire == null)
                                                                    && (!clientFilter.Any() || clientFilter.Contains(lc.CountryApplication.Invention.Client.ClientID))
                                                                )
                                                                .GroupBy(grp => grp.Licensee)
                                                                .Select(lc => new ChartDTO()
                                                                {
                                                                    Category = lc.Key,
                                                                    Value = lc.Count()
                                                                })
                                                                .OrderByDescending(o => o.Value)
                                                                .Take(5)
                                                                .ToListAsync();

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<ChartDTO>> ProlificInventors(UserWidgetViewModel widget)
        {
            var settings = await _patSettings.GetSetting();

            try
            {
                //Inventor from Invention
                var temp = await _patInventorInvService.QueryableListWithEntityFilter
                                    .Where(d => d.InventorInvInvention.CountryApplications.Any(app => app.FilDate != null || !string.IsNullOrEmpty(app.AppNumber) || app.PubDate != null || !string.IsNullOrEmpty(app.PubNumber) || app.IssDate != null || !string.IsNullOrEmpty(app.PatNumber)))
                                    .Select(d => new {
                                        InventorId = d.InventorID,
                                        Inventor = d.InventorInvInventor.Inventor,
                                        Family = string.IsNullOrEmpty(d.InventorInvInvention.FamilyNumber) ? d.InventorInvInvention.CaseNumber : d.InventorInvInvention.FamilyNumber
                                    }).ToListAsync();
                //Inventor from Ctryapp
                temp.AddRange(await _patInventorAppService.QueryableListWithEntityFilter
                                    .Where(d => d.CountryApplication.FilDate != null || !string.IsNullOrEmpty(d.CountryApplication.AppNumber) || d.CountryApplication.PubDate != null || !string.IsNullOrEmpty(d.CountryApplication.PubNumber) || d.CountryApplication.IssDate != null || !string.IsNullOrEmpty(d.CountryApplication.PatNumber))
                                    .Select(d => new {
                                        InventorId = d.InventorID,
                                        Inventor = d.InventorAppInventor.Inventor,
                                        Family = string.IsNullOrEmpty(d.CountryApplication.Invention.FamilyNumber) ? d.CountryApplication.Invention.CaseNumber : d.CountryApplication.Invention.FamilyNumber
                                    }).ToListAsync());

                var data = temp.Distinct().GroupBy(grp => new { grp.InventorId, grp.Inventor })
                                .Select(d => new ChartDTO()
                                {
                                    Category = d.Key.Inventor,
                                    Value = d.Count()
                                })
                                .OrderByDescending(o => o.Value).Take(5)
                                .ToList();

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<object>> PatentWatchLegalEvents(UserWidgetViewModel widget)
        {            
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<string>() : countries.Select(a => (string)a).ToList();

            var cpiClientCode = await _patSettings.GetValue<string>("CPIClientCode", "1");
            var settings = await _patSettings.GetSetting();
            var linkUrl = settings.PatentSearchLinkUrl;

            if (!widget.IsExport)
            {
                try
                {                    
                    var patentWatchUpdates = await _rtsService.PatentWatchGetUpdates(cpiClientCode);

                    if (countryFilter.Any())
                    {
                        patentWatchUpdates.RemoveAll(d => !countryFilter.Contains(d.Country));
                    }
                   
                    foreach (RTSPFSPatentWatchOutput item in patentWatchUpdates)
                    {
                        if (item.Title.StartsWith("&#"))
                            item.Title = HttpUtility.HtmlDecode(item.Title);

                        var titleSearch = BuildLinkUrl(item);
                        var searchUrl = linkUrl.Replace("<<AppNo>>", item.Country) + WebUtility.UrlEncode(titleSearch);
                        item.LinkUrl = searchUrl;
                    }

                    var data = new List<PatPatentWatchViewModel>();
                    foreach (var item in patentWatchUpdates)
                    {
                        var itemEvents = (await _rtsService.SearchInpadocLSD(item.Header)).OrderByDescending(e => e.EventDate).ToList();
                        if (itemEvents.Count > 0)
                        {
                            data.AddRange(itemEvents.Select(d => new PatPatentWatchViewModel()
                            {
                                Header = item.Header,
                                Country = item.Country,
                                Title = item.Title,
                                CurrentStatus = item.CurrentStatus,
                                AppNo = item.AppNo,
                                PubNo = item.PubNo,
                                PatNo = item.PatNo,
                                FilDate = item.FilDate,
                                PubDate = item.PubDate,
                                IssDate = item.IssDate,
                                LinkUrl = item.LinkUrl,
                                EventCode = d.EventCode,
                                EventDate = d.EventDate,
                                EventDesc = d.EventDesc
                            }));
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
                    var patentWatchUpdates = await _rtsService.PatentWatchGetUpdates(cpiClientCode);

                    if (countryFilter.Any())
                    {
                        patentWatchUpdates.RemoveAll(d => !countryFilter.Contains(d.Country));
                    }

                    foreach (RTSPFSPatentWatchOutput item in patentWatchUpdates)
                    {
                        if (item.Title.StartsWith("&#"))
                            item.Title = HttpUtility.HtmlDecode(item.Title);

                        var titleSearch = BuildLinkUrl(item);
                        var searchUrl = linkUrl.Replace("<<AppNo>>", item.Country) + WebUtility.UrlEncode(titleSearch);
                        item.LinkUrl = searchUrl;
                    }

                    var data = new List<PatPatentWatchExportViewModel>();
                    foreach (var item in patentWatchUpdates)
                    {
                        var itemEvents = (await _rtsService.SearchInpadocLSD(item.Header)).OrderByDescending(e => e.EventDate).ToList();
                        if (itemEvents.Count > 0)
                        {
                            data.AddRange(itemEvents.Select(d => new PatPatentWatchExportViewModel()
                            {
                                Country = item.Country,
                                Title = item.Title,
                                CurrentStatus = item.CurrentStatus,
                                AppNo = item.AppNo,
                                PubNo = item.PubNo,
                                PatNo = item.PatNo,
                                FilDate = item.FilDate,
                                PubDate = item.PubDate,
                                IssDate = item.IssDate,
                                EventCode = d.EventCode,
                                EventDate = d.EventDate,
                                EventDesc = d.EventDesc
                            }));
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

        }
        private string BuildLinkUrl(RTSPFSPatentWatchOutput item)
        {
            var titleSearch = "";
            if (item.PubDate != null)
            {
                DateTime docDate = (DateTime)item.PubDate;
                var pubDate = docDate.Year.ToString() + "-" + docDate.Month.ToString("00") + "-" + docDate.Day.ToString("00");
                titleSearch = $" and ti=\"{item.Title}\" and pd=\"{pubDate}\"";
            }
            else
            {
                titleSearch = $" and ti=\"{item.Title}\"";
            }
            return titleSearch;
        }

        public async Task<IEnumerable<object>> PCTNationalFilingsDue(UserWidgetViewModel widget)
        {
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var monthRange = widget.CPiUserWidget.GetSetting<int>("MonthRange") != 0 ? widget.CPiUserWidget.GetSetting<int>("MonthRange") : 1;
            var agentCodes = widget.CPiUserWidget.GetSetting<JArray>("Agents");
            var monthDue = DateTime.Today.AddMonths(monthRange);

            var agentFilter = agentCodes == null ? new List<int>() : agentCodes.Select(a => (int)a).ToList();
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var actionTypes = await _countryLawService.PatCountryDues.Where(cd => cd.Country == "WO" && (cd.Mo == 30 || cd.Mo == 31))
                                            .Select(d => d.ActionType)
                                            .Distinct()
                                            .ToListAsync();

            if (!widget.IsExport)
            {
                try
                {   
                    var dataList = await _dueDateService.QueryableList
                                            .Where(dd => (dd.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? dd.PatActionDue!.CountryApplication!.PatApplicationStatus.ActiveSwitch : false)
                                                //&& dd.ActionDue == "Foreign Filing Due"
                                                //&& (dd.PatActionDue.CountryApplication.PatCountryLaw.PatCountryDues.Any(cd => cd.Country == "WO" && (cd.Mo == 30 || cd.Mo == 31)))
                                                && dd.PatActionDue.CountryApplication.Country == "WO"
                                                && actionTypes.Contains(dd.PatActionDue.ActionType)
                                                && dd.DateTaken == null
                                                && dd.DueDate <= monthDue && dd.DueDate >= DateTime.Today
                                                && (clientFilter.Count == 0 || clientFilter.Contains(dd.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                                && (!attyFilter.Any() || attyFilter.Contains(dd.PatActionDue!.CountryApplication!.Invention!.Attorney1ID ?? 0)
                                                                            || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                            || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                            || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                            || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0)
                                                                            || attyFilter.Contains(dd.PatActionDue.ResponsibleID ?? 0))
                                                && (!agentFilter.Any() || agentFilter.Contains(dd.PatActionDue!.CountryApplication!.AgentID ?? 0)) 
                                            )
                                            .Select(g => new CaseListViewModel()
                                            {
                                                Id = g.ActId,
                                                CaseNumber = g.PatActionDue!.CaseNumber,
                                                Country = g.PatActionDue.Country,
                                                SubCase = g.PatActionDue.SubCase,
                                                Title = g.PatActionDue.CountryApplication!.AppTitle,
                                                Action = g.ActionDue,
                                                DueDate = g.DueDate,
                                                Remarks = g.Remarks
                                            })
                                            .OrderBy(t => t.DueDate)
                                            .ToListAsync();

                    return dataList;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<CaseListViewModel>();
                }
            }
            else
            {
                try
                {
                    var dataList = await _dueDateService.QueryableList
                                            .Where(dd => (dd.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? dd.PatActionDue!.CountryApplication!.PatApplicationStatus.ActiveSwitch : false)
                                                //&& dd.ActionDue == "Foreign Filing Due"
                                                //&& (dd.PatActionDue.CountryApplication.PatCountryLaw.PatCountryDues.Any(cd => cd.Country == "WO" && (cd.Mo == 30 || cd.Mo == 31)))
                                                && dd.PatActionDue.CountryApplication.Country == "WO"
                                                && actionTypes.Contains(dd.PatActionDue.ActionType)
                                                && dd.DateTaken == null
                                                && dd.DueDate <= monthDue && dd.DueDate >= DateTime.Today
                                                && (clientFilter.Count == 0 || clientFilter.Contains(dd.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                                && (!attyFilter.Any() || attyFilter.Contains(dd.PatActionDue!.CountryApplication!.Invention!.Attorney1ID ?? 0)
                                                                            || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                            || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                            || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                            || attyFilter.Contains(dd.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0)
                                                                            || attyFilter.Contains(dd.PatActionDue.ResponsibleID ?? 0))
                                                && (!agentFilter.Any() || agentFilter.Contains(dd.PatActionDue!.CountryApplication!.AgentID ?? 0))
                                            )
                                            .Select(d => new QuickDocketExportViewModel()
                                            {
                                                DueDate = d.DueDate,
                                                ActionDue = d.ActionDue,
                                                Indicator = d.Indicator,
                                                CaseNumber = d.PatActionDue!.CaseNumber,
                                                Country = d.PatActionDue.Country,
                                                SubCase = d.PatActionDue.SubCase,
                                                CaseType = d.PatActionDue.CountryApplication!.CaseType,
                                                Status = d.PatActionDue.CountryApplication.ApplicationStatus,
                                                Client = d.PatActionDue.CountryApplication.Invention!.Client != null ? d.PatActionDue.CountryApplication.Invention!.Client.ClientCode : "",
                                                Attorney1 = d.PatActionDue.CountryApplication.Invention.Attorney1 != null ? d.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyCode : "",
                                                Attorney2 = d.PatActionDue.CountryApplication.Invention.Attorney2 != null ? d.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyCode : "",
                                                Attorney3 = d.PatActionDue.CountryApplication.Invention.Attorney3 != null ? d.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyCode : "",
                                                Responsible = d.PatActionDue.Responsible != null ? d.PatActionDue.Responsible.AttorneyCode : "",
                                                AppNumber = d.PatActionDue.CountryApplication.AppNumber,
                                                FilDate = d.PatActionDue.CountryApplication.FilDate,
                                                System = SystemType.Patent,
                                                Owner = d.PatActionDue.CountryApplication.Owners != null ? string.Join(", ", d.PatActionDue.CountryApplication.Owners.Select(o => o.Owner != null ? o.Owner.OwnerCode : "")) : "",
                                                ClientRef = d.PatActionDue.CountryApplication.AppClientRef,
                                                PatRegNumber = d.PatActionDue.CountryApplication.PatNumber,
                                                IssRegDate = d.PatActionDue.CountryApplication.IssDate,
                                                Title = d.PatActionDue.CountryApplication.Invention.InvTitle,
                                                DueDateRemarks = d.Remarks
                                            })
                                                .OrderBy(t => t.DueDate)
                                            .ToListAsync();

                    return dataList;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<QuickDocketExportViewModel>();
                }
            }
        }

        public async Task<IEnumerable<StackedChartViewModel>> AttorneyWorkloadPerMonth(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();
            var isDelegationOn = patSettings.IsDelegationOn;

            var settings = widget.CPiUserWidget.GetSetting();

            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var statuses = widget.CPiUserWidget.GetSetting<JArray>("Statuses");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var excludeIndicators = widget.CPiUserWidget.GetSetting<JArray>("ExcludeIndicators");
            var excludeIndicatorFilter = excludeIndicators == null ? new List<string>() : excludeIndicators.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var statusFilter = statuses == null ? new List<int>() : statuses.Select(a => (int)a).ToList();
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var attyPosFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();

            bool showDelegatedActions = settings.Property("ShowDelegatedActions") != null ? (settings["ShowDelegatedActions"] ?? false).Value<bool>() : false;
            bool showInactiveCases = settings.Property("ShowInactiveCases") != null ? (settings["ShowInactiveCases"] ?? false).Value<bool>() : false;
            bool showOfficeAtions = settings.Property("ShowOfficeActions") != null ? (settings["ShowOfficeActions"] ?? false).Value<bool>() : false;

            var today = DateTime.Today;
            var firstDay = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();
            
            if (!string.IsNullOrEmpty(patSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(patSettings.FiscalCalendarYearEnd))
            {
                firstDay = DateTime.ParseExact(patSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(patSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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

            //if (!showPastDue) firstDay = today;

            var firstMonth = 0;
            var lastMonth = 0;
            firstMonth = firstDay.Month;
            lastMonth = endDate.Month;
            try
            {
                var dueDates = _dueDateService.QueryableList
                                    .Where(d => d.DateTaken == null && d.DueDate >= firstDay && d.DueDate <= endDate
                                                && (showInactiveCases || (d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue!.CountryApplication!.PatApplicationStatus.ActiveSwitch : false))
                                                && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                                && (!showOfficeAtions || d.PatActionDue!.IsOfficeAction)
                                                && (!statusFilter.Any() || statusFilter.Contains(d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue.CountryApplication.PatApplicationStatus.StatusId : 0))
                                                && (!countryFilter.Any() || countryFilter.Contains(d.PatActionDue!.CountryApplication!.PatCountry != null ? d.PatActionDue.CountryApplication.PatCountry.CountryID : 0))
                                                && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                            );

                var data = await dueDates.Select(t => new {
                                        DDId = t.DDId,
                                        Attorney1ID = t.PatActionDue!.CountryApplication!.Invention!.Attorney1ID,
                                        Attorney2ID = t.PatActionDue.CountryApplication.Invention.Attorney2ID,
                                        Attorney3ID = t.PatActionDue.CountryApplication.Invention.Attorney3ID,
                                        Attorney4ID = t.PatActionDue.CountryApplication.Invention.Attorney4ID,
                                        Attorney5ID = t.PatActionDue.CountryApplication.Invention.Attorney5ID,
                                        ResponsibleID = t.PatActionDue.ResponsibleID,
                                        DueDate = t.DueDate
                                    })
                                    .ToListAsync();

                //Unpivot
                List<AttorneyCaseStatusViewModel> unPivot = new List<AttorneyCaseStatusViewModel>();
                var atty1 = data.Select(t => new AttorneyCaseStatusViewModel()
                {
                    Id = t.DDId,
                    LegendOrder = t.Attorney1ID ?? 0,
                    Category = "Attorney1ID",
                    DueDate = t.DueDate

                });
                var atty2 = data.Select(t => new AttorneyCaseStatusViewModel()
                {
                    Id = t.DDId,
                    LegendOrder = t.Attorney2ID ?? 0,
                    Category = "Attorney2ID",
                    DueDate = t.DueDate
                });
                var atty3 = data.Select(t => new AttorneyCaseStatusViewModel()
                {
                    Id = t.DDId,
                    LegendOrder = t.Attorney3ID ?? 0,
                    Category = "Attorney3ID",
                    DueDate = t.DueDate
                });
                var atty4 = data.Select(t => new AttorneyCaseStatusViewModel()
                {
                    Id = t.DDId,
                    LegendOrder = t.Attorney4ID ?? 0,
                    Category = "Attorney4ID",
                    DueDate = t.DueDate
                });
                var atty5 = data.Select(t => new AttorneyCaseStatusViewModel()
                {
                    Id = t.DDId,
                    LegendOrder = t.Attorney5ID ?? 0,
                    Category = "Attorney5ID",
                    DueDate = t.DueDate
                });
                var responsible = data.Select(t => new AttorneyCaseStatusViewModel()
                {
                    Id = t.DDId,
                    LegendOrder = t.ResponsibleID ?? 0,
                    Category = "ResponsibleID",
                    DueDate = t.DueDate
                });
                unPivot.AddRange(atty1);
                unPivot.AddRange(atty2);
                unPivot.AddRange(atty3);
                unPivot.AddRange(atty4);
                unPivot.AddRange(atty5);
                unPivot.AddRange(responsible);

                var matched = unPivot.Where(t =>((!attyPosFilter.Any() && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(1) && t.Category == "Attorney1ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(2) && t.Category == "Attorney2ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(3) && t.Category == "Attorney3ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(4) && t.Category == "Attorney4ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(5) && t.Category == "Attorney5ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(6) && t.Category == "ResponsibleID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))))                                                
                                    )
                                    .Select(t => new { t.Id, t.LegendOrder, t.DueDate }).Distinct()
                                    .GroupBy(g => new { g.LegendOrder, DueDate = g.DueDate!.Value.ToString("MMM"), MonthInt = g.DueDate.Value.Month })
                                    .Select(t => new StackedChartViewModel()
                                    {
                                        Id = t.Key.LegendOrder,
                                        Value = t.Count(),
                                        Group = t.Key.DueDate,
                                        StackLayer1 = t.Key.MonthInt
                                    })
                                    .ToList();              

                //Include delegated actions
                if (isDelegationOn && showDelegatedActions)
                {
                    //Filter out atty user from filtered data
                    var filteredAtty = matched.Select(d => d.Id).Distinct().ToList();
                    var attyUser = await _userManager.Users.Where(d => d.UserType == CPiUserType.Attorney && d.EntityFilterType == CPiEntityType.Attorney 
                                                                && d.CPiUserEntityFilters.Any(ef => filteredAtty.Contains(ef.EntityId))
                                                            )
                                                            .Select(d => new
                                                            {
                                                                UserId = d.Id,                                                                
                                                                EntityId = d.CPiUserEntityFilters.Select(ef => ef.EntityId).FirstOrDefault()
                                                            })
                                                            .ToListAsync();      

                    var attyUserGroup = await _groupManager.CPiUserGroups.Where(d => d.CPiUser!.UserType == CPiUserType.Attorney
                                                                            && d.CPiUser.EntityFilterType == CPiEntityType.Attorney
                                                                            && d.CPiUser.CPiUserEntityFilters.Any(ef => filteredAtty.Contains(ef.EntityId))
                                                                        )
                                                                    .Select(d => new
                                                                    {
                                                                        UserId = d.UserId,
                                                                        GroupId = d.GroupId,
                                                                        EntityId = d.CPiUser!.CPiUserEntityFilters.Select(ef => ef.EntityId).FirstOrDefault()
                                                                    })
                                                                    .Distinct()
                                                                    .ToListAsync();

                    var filteredDDId = unPivot.Where(t => ((!attyPosFilter.Any() && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(1) && t.Category == "Attorney1ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(2) && t.Category == "Attorney2ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(3) && t.Category == "Attorney3ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(4) && t.Category == "Attorney4ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(5) && t.Category == "Attorney5ID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))) ||
                                                    (attyPosFilter.Contains(6) && t.Category == "ResponsibleID" && (!attyFilter.Any() || attyFilter.Contains(t.LegendOrder))))
                                                )
                                                .Select(d => d.Id).Distinct().ToList();

                    var userList = attyUser.Select(d => d.UserId).Distinct().ToList();
                    var groupList = attyUserGroup.Select(d => d.GroupId).Distinct().ToList();

                    var delegatedActions = await dueDates
                                            .Where(d => (!filteredDDId.Contains(d.DDId))
                                                && ((d.Delegations != null && d.Delegations.Any(de => userList.Contains(de.UserId ?? "") || groupList.Contains(de.GroupId ?? 0)))
                                                    || (d.PatActionDue!.Delegations != null && d.PatActionDue.Delegations.Any(ade => userList.Contains(ade.UserId ?? "") || groupList.Contains(ade.GroupId ?? 0))))
                                            )
                                            .Select(d => new
                                            {
                                                d.DDId,
                                                d.DueDate,
                                                UserId = d.Delegations != null ? d.Delegations.Select(de => de.UserId).FirstOrDefault() : (d.PatActionDue!.Delegations != null ? d.PatActionDue.Delegations.Select(de => de.UserId).FirstOrDefault() : ""),
                                                GroupId = d.Delegations != null ? d.Delegations.Select(de => de.GroupId).FirstOrDefault() : (d.PatActionDue!.Delegations != null ? d.PatActionDue.Delegations.Select(de => de.GroupId).FirstOrDefault() : 0)
                                            })
                                            .Distinct()
                                            .ToListAsync();
                    
                    var filteredData = delegatedActions.Where(d => !string.IsNullOrEmpty(d.UserId))
                            .Join(attyUser,
                                    del => del.UserId,
                                    atty => atty.UserId,
                                    (del, atty) => new
                                    {
                                        DDId = del.DDId,
                                        DueDate = del.DueDate,
                                        EntityId = atty.EntityId
                                    })
                            .Distinct().ToList();

                    filteredData.AddRange(delegatedActions.Where(d => d.GroupId != null)
                            .Join(attyUserGroup,
                                    del => del.GroupId,
                                    atty => atty.GroupId,
                                    (del, atty) => new
                                    {
                                        DDId = del.DDId,
                                        DueDate = del.DueDate,
                                        EntityId = atty.EntityId
                                    })
                            .Distinct().ToList());

                    if(filteredData.Count > 0)
                    {
                        var filteredAttyCount = filteredData
                                                .GroupBy(g => new { Id = g.EntityId, DueDate = g.DueDate.ToString("MMM"), MonthInt = g.DueDate.Month })
                                                .Select(t => new StackedChartViewModel()
                                                {
                                                    Id = t.Key.Id,
                                                    Value = t.Count(),
                                                    Group = t.Key.DueDate,
                                                    StackLayer1 = t.Key.MonthInt
                                                }).ToList();

                        foreach(var atty in filteredAttyCount)
                        {
                            var entity = matched.Where(d => d.Id == atty.Id && d.Group == atty.Group && d.StackLayer1 == atty.StackLayer1).FirstOrDefault();
                            if (entity != null)
                            {
                                entity.Value += atty.Value;
                            }
                            else
                            {
                                matched.Add(atty);
                            }
                        }
                    }
                }                              

                var attorneyList = await _attorneyService.QueryableList.ToListAsync();
                var result = attorneyList
                            .Join(matched,
                                    atty => new { Id = atty.AttorneyID },
                                    mat => new { Id = mat.Id },
                                    (atty, mat) => new StackedChartViewModel()
                                    {
                                        Category = mat.Group,
                                        Group = atty.AttorneyName,
                                        StackLayer1 = mat.Value,
                                        Color = "AttorneyWorkloadPerMonth",
                                        Id = (int)mat.StackLayer1
                                    })
                            .ToList();

                //Order month list - fiscal year
                var monthList = new List<(int monthInt, int SortOrder)>();
                var sortedMonth = new List<(int monthInt, int SortOrder)>();
                monthList.Add((1, 0));
                monthList.Add((2, 0));
                monthList.Add((3, 0));
                monthList.Add((4, 0));
                monthList.Add((5, 0));
                monthList.Add((6, 0));
                monthList.Add((7, 0));
                monthList.Add((8, 0));
                monthList.Add((9, 0));
                monthList.Add((10, 0));
                monthList.Add((11, 0));
                monthList.Add((12, 0));

                var indx = firstMonth;
                for (int x = 1; x <= 12; x++)
                {
                    if (indx <= 12)
                    {
                        var tempMonth = monthList[indx - 1];
                        tempMonth.SortOrder = x;
                        sortedMonth.Add(tempMonth);
                        indx++;
                    }

                    if (indx == 13) indx = 1;
                }

                result = result
                        .Join(sortedMonth,
                                r => new { Id = r.Id },
                                s => new { Id = s.monthInt },
                                (r, s) => new StackedChartViewModel()
                                {
                                    Category = r.Category,
                                    Group = r.Group,
                                    StackLayer1 = r.StackLayer1,
                                    Color = r.Color,
                                    Id = s.SortOrder
                                })
                        .OrderBy(o => o.Id)
                        .ToList();

                return result;           
            }
            catch (Exception e)
            {
                var err = e.Message;
                return new List<StackedChartViewModel>();
            }
        }

        public async Task<IEnumerable<object>> NewPatentThisYear(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var caseTypes = widget.CPiUserWidget.GetSetting<JArray>("PatCaseTypes");
            var caseTypesFilter = caseTypes == null ? new List<int>() : caseTypes.Select(a => (int)a).ToList();

            var today = DateTime.Today;
            var startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(patSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(patSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(patSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(patSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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
            
            if (!widget.IsExport)
            {
                try
                {
                    var applications = _countryApplicationService.CountryApplications
                                            .Where(ca => (!clientFilter.Any() || clientFilter.Contains(ca.Invention.ClientID ?? 0))
                                                && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.CountryID))
                                                && (!caseTypesFilter.Any() || caseTypesFilter.Contains(ca.PatCaseType.CaseTypeId))
                                            );

                    var data = new List<ChartDTO>();

                    data.AddRange(await applications.Where(ca => ca.FilDate >= startDate && ca.FilDate <= endDate)
                                        .GroupBy(o => new { Country = o.Country, CountryName = o.PatCountry.CountryName })
                                        .Select(d => new ChartDTO()
                                        {
                                            Category = "Filed",
                                            Group = d.Key.Country,
                                            Color = d.Key.CountryName,
                                            Value = d.Count()
                                        })
                                        .ToListAsync());

                    data.AddRange(await applications.Where(ca => ca.IssDate >= startDate && ca.IssDate <= endDate)
                                        .GroupBy(o => new { Country = o.Country, CountryName = o.PatCountry.CountryName })
                                        .Select(d => new ChartDTO()
                                        {
                                            Category = "Issued",
                                            Group = d.Key.Country,
                                            Color = d.Key.CountryName,
                                            Value = d.Count()
                                        })
                                        .ToListAsync());

                    return data.OrderBy(o => o.Group).ToList();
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
                    return await _countryApplicationService.CountryApplications
                                            .Where(ca => ((ca.FilDate >= startDate && ca.FilDate <= endDate) || (ca.IssDate >= startDate && ca.IssDate <= endDate))
                                                && (clientFilter.Count == 0 || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.CountryID))
                                                && (!caseTypesFilter.Any() || caseTypesFilter.Contains(ca.PatCaseType.CaseTypeId))
                                            )
                                            .Select(t => new PatPortfolioByStatusExportViewModel()
                                            {
                                                CaseNumber = t.CaseNumber,
                                                Country = t.Country,
                                                SubCase = t.SubCase,
                                                CaseType = t.CaseType,
                                                AppTitle = t.AppTitle,
                                                Status = t.ApplicationStatus,
                                                AppNumber = t.AppNumber,
                                                FilDate = t.FilDate,
                                                PubNumber = t.PubNumber,
                                                PubDate = t.PubDate,
                                                PatNumber = t.PatNumber,
                                                IssDate = t.IssDate,
                                                ExpDate = t.ExpDate
                                            })
                                            .OrderBy(o => o.Country)
                                            .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
        }

        public async Task<IEnumerable<object>> InventorAwardsNotYetPaid(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var inventors = widget.CPiUserWidget.GetSetting<JArray>("Inventors");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var awardTypes = widget.CPiUserWidget.GetSetting<JArray>("AwardTypes");

            var awardTypeFilter = awardTypes == null ? new List<string>() : awardTypes.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();
            var inventorFilter = inventors == null ? new List<int>() : inventors.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            string awardDateFromStr = settings.Property("AwardDateFrom") != null ? settings["AwardDateFrom"].Value<string>() : "";
            DateTime? startDate = !string.IsNullOrEmpty(awardDateFromStr) ? DateTime.ParseExact(awardDateFromStr, "MM/dd/yyyy", CultureInfo.InvariantCulture) : null;
            string awardDateToStr = settings.Property("AwardDateTo") != null ? settings["AwardDateTo"].Value<string>() : "";
            DateTime? endDate = !string.IsNullOrEmpty(awardDateToStr) ? DateTime.ParseExact(awardDateToStr, "MM/dd/yyyy", CultureInfo.InvariantCulture) : null;
                        

            try
            {
                var data = await _patInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate == null 
                                        && (d.AwardDate != null && (startDate == null || d.AwardDate >= startDate)
                                                                && (endDate == null || d.AwardDate <= endDate))
                                        && (!clientFilter.Any() || clientFilter.Contains(d.PatCountryApplication.Invention.ClientID ?? 0))
                                        && (!inventorFilter.Any() || inventorFilter.Contains(d.InventorID))
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )
                                    .Select(g => new CaseListViewModel()
                                    {
                                        Id = g.InventorID,
                                        IdType = "Inventor",
                                        System = "Patent",
                                        CaseNumber = g.PatCountryApplication.CaseNumber,
                                        Country = g.PatCountryApplication.Country,
                                        SubCase = g.PatCountryApplication.SubCase,                                        
                                        DueDate = g.AwardDate,
                                        Action = g.AwardType,
                                        Title = g.PatInventor.Inventor
                                    })
                                    .Distinct()
                                    .ToListAsync();

                data.AddRange(await _dmsInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate == null
                                        && (d.AwardDate != null && (startDate == null || d.AwardDate >= startDate)
                                                                && (endDate == null || d.AwardDate <= endDate))
                                        && (!clientFilter.Any() || clientFilter.Contains(d.Disclosure.ClientID ?? 0))
                                        && (!inventorFilter.Any() || inventorFilter.Contains(d.InventorID))
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )
                                    .Select(g => new CaseListViewModel()
                                    {
                                        Id = g.InventorID,
                                        IdType = "Inventor",
                                        System = "Patent",
                                        CaseNumber = g.Disclosure.DisclosureNumber,
                                        Country = "",
                                        SubCase = "",
                                        DueDate = g.AwardDate,
                                        Action = g.AwardType,
                                        Title = g.PatInventor.Inventor
                                    })
                                    .Distinct()
                                    .ToListAsync());

                return data.OrderBy(o => o.DueDate).ToList();
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<ChartDTO> InventorAwardsYearToDatePaid(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();
            var patSettings = await _patSettings.GetSetting();

            var inventors = widget.CPiUserWidget.GetSetting<JArray>("Inventors");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var awardTypes = widget.CPiUserWidget.GetSetting<JArray>("AwardTypes");

            var awardTypeFilter = awardTypes == null ? new List<string>() : awardTypes.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();
            var inventorFilter = inventors == null ? new List<int>() : inventors.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                                  
            var today = DateTime.Today;
            var startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(patSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(patSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(patSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(patSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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

            int count = 0;

            try
            {
                var patData = await _patInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate >= startDate && d.AwardDate <= today
                                        && (!clientFilter.Any() || clientFilter.Contains(d.PatCountryApplication.Invention.ClientID ?? 0))
                                        && (!inventorFilter.Any() || inventorFilter.Contains(d.InventorID))
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )                                    
                                    .CountAsync();

                var dmsData = await _dmsInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate >= startDate && d.AwardDate <= today
                                        && (!clientFilter.Any() || clientFilter.Contains(d.Disclosure.ClientID ?? 0))
                                        && (!inventorFilter.Any() || inventorFilter.Contains(d.InventorID))
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )
                                    .CountAsync();

                count += patData + dmsData;
            }
            catch (Exception e)
            {
                var err = e.Message;               
            }    

            return new ChartDTO() { Category = _localizer["Number of Inventors awarded and paid"].Value.ToString(), Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<object> InventorAwardsYearToDateCost(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();
            var patSettings = await _patSettings.GetSetting();

            var inventors = widget.CPiUserWidget.GetSetting<JArray>("Inventors");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var awardTypes = widget.CPiUserWidget.GetSetting<JArray>("AwardTypes");

            var awardTypeFilter = awardTypes == null ? new List<string>() : awardTypes.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();
            var inventorFilter = inventors == null ? new List<int>() : inventors.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var today = DateTime.Today;
            var startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(patSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(patSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(patSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(patSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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
            
            if (!widget.IsExport)
            {
                decimal count = 0;

                try
                {
                    var patData = await _patInventorAwardService.QueryableList
                                        .Where(d => d.PaymentDate != null && d.AwardDate >= startDate && d.AwardDate <= today
                                            && (!clientFilter.Any() || clientFilter.Contains(d.PatCountryApplication.Invention.ClientID ?? 0))
                                            && (!inventorFilter.Any() || inventorFilter.Contains(d.InventorID))
                                            && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                        )
                                        .SumAsync(d => d.Amount);

                    var dmsData = await _dmsInventorAwardService.QueryableList
                                        .Where(d => d.PaymentDate != null && d.AwardDate >= startDate && d.AwardDate <= today
                                            && (!clientFilter.Any() || clientFilter.Contains(d.Disclosure.ClientID ?? 0))
                                            && (!inventorFilter.Any() || inventorFilter.Contains(d.InventorID))
                                            && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                        )
                                        .SumAsync(d => d.Amount);

                    count += patData + dmsData;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                }

                return new ChartDTO() { Category = _localizer["in US Dollars"].Value.ToString(), Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };

            }
            else
            {
                try
                {
                    var data = await _patInventorAwardService.QueryableList
                                        .Where(d => d.PaymentDate != null && d.AwardDate >= startDate && d.AwardDate <= today
                                            && (!clientFilter.Any() || clientFilter.Contains(d.PatCountryApplication.Invention.ClientID ?? 0))
                                            && (!inventorFilter.Any() || inventorFilter.Contains(d.InventorID))
                                            && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                        )
                                        .Select(t => new PatInventorAwardExportViewModel()
                                        {
                                            Inventor = t.PatInventor.Inventor,
                                            AwardType = t.AwardType,
                                            Amount = t.Amount,
                                            AwardDate = t.AwardDate,
                                            CaseNumber = t.PatCountryApplication.CaseNumber,
                                            Country = t.PatCountryApplication.Country,
                                            SubCase = t.PatCountryApplication.SubCase,
                                            System = _localizer["Patent"].Value.ToString()
                                        }) 
                                        .ToListAsync();

                    data.AddRange(await _dmsInventorAwardService.QueryableList
                                        .Where(d => d.PaymentDate != null && d.AwardDate >= startDate && d.AwardDate <= today
                                            && (!clientFilter.Any() || clientFilter.Contains(d.Disclosure.ClientID ?? 0))
                                            && (!inventorFilter.Any() || inventorFilter.Contains(d.InventorID))
                                            && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                        )
                                        .Select(t => new PatInventorAwardExportViewModel()
                                        {
                                            Inventor = t.PatInventor.Inventor,
                                            AwardType = t.AwardType,
                                            Amount = t.Amount,
                                            AwardDate = t.AwardDate,
                                            CaseNumber = t.Disclosure.DisclosureNumber,
                                            Country = "",
                                            SubCase = "",
                                            System = _localizer["Invention Disclosure"].Value.ToString()
                                        })
                                        .ToListAsync());

                    return data.OrderBy(o => o.AwardDate).ToList();
       
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
        }

        public async Task<object> InventorAwardsBreakdownByType(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();
            var patSettings = await _patSettings.GetSetting();

            var inventors = widget.CPiUserWidget.GetSetting<JArray>("Inventors");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");           

            
            var inventorFilter = inventors == null ? new List<int>() : inventors.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var breakdownYear = widget.CPiUserWidget.GetSetting<int>("BreakdownYear") != 0 ? widget.CPiUserWidget.GetSetting<int>("BreakdownYear") : 1;


            var today = DateTime.Today;
            var startDate = today.FirstDayOfYear();
            DateTime endDate = startDate.AddYears(breakdownYear).AddDays(-1);

            if (!string.IsNullOrEmpty(patSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(patSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(patSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(patSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                    endDate = endDate.AddYears(breakdownYear - 1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1).AddYears(breakdownYear - 1);
                }
                else
                {
                    endDate = endDate.AddYears(breakdownYear - 1);
                }
            }

            try
            {
                var tempData = await _patInventorAwardService.QueryableList
                                        .Where(d => d.PaymentDate != null && d.AwardDate >= startDate && d.AwardDate <= endDate
                                            && (!clientFilter.Any() || clientFilter.Contains(d.PatCountryApplication.Invention.ClientID ?? 0))
                                            && (!inventorFilter.Any() || inventorFilter.Contains(d.InventorID))                                            
                                        )
                                        .Select(d => new { AwardType = d.AwardType })
                                        .ToListAsync();

                tempData.AddRange(await _dmsInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate >= startDate && d.AwardDate <= endDate
                                        && (!clientFilter.Any() || clientFilter.Contains(d.Disclosure.ClientID ?? 0))
                                        && (!inventorFilter.Any() || inventorFilter.Contains(d.InventorID))
                                    )
                                    .Select(d => new { AwardType = d.AwardType })
                                    .ToListAsync());

                var data = tempData.GroupBy(d => d.AwardType)
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key,
                                            Value = Decimal.Round(Convert.ToDecimal(g.Count() * 100.00) / Convert.ToDecimal(tempData.Count()), 2)                                            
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

        public async Task<IEnumerable<ChartDTO>> InventorAwardsKeyTechnologies(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();
                       
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var awardTypes = widget.CPiUserWidget.GetSetting<JArray>("AwardTypes");

            var awardTypeFilter = awardTypes == null ? new List<string>() : awardTypes.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();            
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            string awardDateFromStr = settings.Property("AwardDateFrom") != null ? settings["AwardDateFrom"].Value<string>() : "";
            DateTime? startDate = !string.IsNullOrEmpty(awardDateFromStr) ? DateTime.ParseExact(awardDateFromStr, "MM/dd/yyyy", CultureInfo.InvariantCulture) : null;
            string awardDateToStr = settings.Property("AwardDateTo") != null ? settings["AwardDateTo"].Value<string>() : "";
            DateTime? endDate = !string.IsNullOrEmpty(awardDateToStr) ? DateTime.ParseExact(awardDateToStr, "MM/dd/yyyy", CultureInfo.InvariantCulture) : null;
                        
            try
            {                
                var tempData = _keywordService.QueryableList
                                    .Where(k => k.Invention.CountryApplications.Any(c => c.Awards.Any(a => a.PaymentDate != null
                                                && ((startDate == null && a.AwardDate != null) || a.AwardDate >= startDate)
                                                && ((endDate == null && a.AwardDate != null) || a.AwardDate <= endDate)
                                                && (!awardTypeFilter.Any() || awardTypeFilter.Contains(a.AwardType))))
                                        && (!clientFilter.Any() || clientFilter.Contains(k.Invention.ClientID ?? 0))
                                    )                                    
                                    .SelectMany(d => d.Invention.CountryApplications.Select(a => new { Keyword = d.Keyword, Awards = a.Awards }))
                                    .AsEnumerable()
                                    .SelectMany(d => d.Awards.Select(a => new { Keyword = d.Keyword, Amount = a.Amount }))
                                    .ToList();

                tempData.AddRange(await _dmsKeywordService.QueryableList
                                    .Where(k => k.Disclosure.Awards.Any(a => a.PaymentDate != null
                                                && ((startDate == null && a.AwardDate != null) || a.AwardDate >= startDate)
                                                && ((endDate == null && a.AwardDate != null) || a.AwardDate <= endDate)
                                                && (!awardTypeFilter.Any() || awardTypeFilter.Contains(a.AwardType)))
                                        && (!clientFilter.Any() || clientFilter.Contains(k.Disclosure.ClientID ?? 0))
                                    )                                    
                                    .SelectMany(d => d.Disclosure.Awards.Select(a => new { Keyword = d.Keyword, Amount = a.Amount }))                                    
                                    .ToListAsync());
                
                var data = tempData.GroupBy(grp => grp.Keyword)
                                .Select(d => new ChartDTO()
                                {
                                    Category = d.Key,
                                    Group = "Keyword",                                   
                                    Value = d.Sum(c => c.Amount),
                                    Color = d.Sum(c => c.Amount).FormatToDisplay(culture) 
                                })
                                .OrderByDescending(d => d.Value).Take(5)
                                .ToList();
                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<object> InventorAwardsPaymentsIn5Years(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var inventors = widget.CPiUserWidget.GetSetting<JArray>("Inventors");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var awardTypes = widget.CPiUserWidget.GetSetting<JArray>("AwardTypes");

            var awardTypeFilter = awardTypes == null ? new List<string>() : awardTypes.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();
            var inventorFilter = inventors == null ? new List<int>() : inventors.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear().AddYears(-4);            
            DateTime endDate = today.FirstDayOfYear().AddDays(-1);

            var data = new List<ChartViewModel>();

            try
            {
                var patDataSource = await _patInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate >= startDate && d.AwardDate <= today
                                        && (!clientFilter.Any() || clientFilter.Contains(d.PatCountryApplication.Invention.ClientID ?? 0))
                                        && (!inventorFilter.Any() || inventorFilter.Contains(d.InventorID))
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )
                                    .Select(d => new
                                    {
                                        d.AwardId,
                                        d.InventorID,
                                        d.AwardDate,
                                        d.Amount,
                                        d.AwardType
                                    })
                                    .ToListAsync();

                var dmsDataSource = await _dmsInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate >= startDate && d.AwardDate <= today
                                        && (!clientFilter.Any() || clientFilter.Contains(d.Disclosure.ClientID ?? 0))
                                        && (!inventorFilter.Any() || inventorFilter.Contains(d.InventorID))
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )
                                    .Select(d => new
                                    {
                                        d.AwardId,
                                        d.InventorID,
                                        d.AwardDate,
                                        d.Amount,
                                        d.AwardType
                                    })
                                    .ToListAsync();

                //Get number of inventors awarded
                var tempAwardedCount = patDataSource
                                    .Select(d => new
                                    {
                                        Inventor = d.InventorID,
                                        AwardYear = d.AwardDate.Value.Year
                                    })
                                    .Distinct()
                                    .GroupBy(grp => grp.AwardYear)
                                    .Select(d => new ChartViewModel()
                                    {
                                        Group = d.Key.ToString(),
                                        Category = "InventorsAwarded",
                                        Value = d.Count()
                                    })
                                    .ToList();
                tempAwardedCount.AddRange(dmsDataSource
                                    .Select(d => new
                                    {
                                        Inventor = d.InventorID,
                                        AwardYear = d.AwardDate.Value.Year
                                    })
                                    .Distinct()
                                    .GroupBy(grp => grp.AwardYear)
                                    .Select(d => new ChartViewModel()
                                    {
                                        Group = d.Key.ToString(),
                                        Category = "InventorsAwarded",
                                        Value = d.Count()
                                    })
                                    .ToList());
                var awardedCount = tempAwardedCount.GroupBy(grp => new { Group = grp.Group, Category = grp.Category })
                                    .Select(d => new ChartViewModel()
                                    {
                                        Group = d.Key.Group,
                                        Category = _localizer["# of Inventors Awarded"].Value.ToString(),
                                        Value = d.Sum(s => s.Value),
                                        Color = d.Sum(s => s.Value).ToString(),
                                        Name = "inventor"
                                    })
                                    .ToList();

                //Get total amount awarded
                var tempTotalAwardedAmount = patDataSource
                                    .Select(d => new
                                    {
                                        Amount = d.Amount,
                                        AwardYear = d.AwardDate.Value.Year
                                    })
                                    .GroupBy(grp => grp.AwardYear)
                                    .Select(d => new ChartViewModel()
                                    {
                                        Group = d.Key.ToString(),
                                        Category = "AmountAwarded",
                                        Value = d.Sum(s => s.Amount)
                                    })
                                    .ToList();
                tempTotalAwardedAmount.AddRange(dmsDataSource
                                    .Select(d => new
                                    {
                                        Amount = d.Amount,
                                        AwardYear = d.AwardDate.Value.Year
                                    })
                                    .GroupBy(grp => grp.AwardYear)
                                    .Select(d => new ChartViewModel()
                                    {
                                        Group = d.Key.ToString(),
                                        Category = "AmountAwarded",
                                        Value = d.Sum(s => s.Amount)
                                    })
                                    .ToList());
                var totalAwardedAmount = tempTotalAwardedAmount.GroupBy(grp => new { Group = grp.Group, Category = grp.Category })
                                    .Select(d => new ChartViewModel()
                                    {
                                        Group = d.Key.Group,
                                        Category = _localizer["Amount Awarded"].Value.ToString(),
                                        Value = d.Sum(s => s.Value),                                        
                                        Color = d.Sum(s => s.Value).FormatToDisplay(culture),
                                        Name = "amount"
                                    })
                                    .ToList();

                //Get number of distinct award type per year
                var tempAwardTypeCount = patDataSource
                                    .Select(d => new
                                    {
                                        AwardType = d.AwardType,
                                        AwardYear = d.AwardDate.Value.Year
                                    })
                                    .GroupBy(grp => new { AwardYear = grp.AwardYear, AwardType = grp.AwardType })
                                    .Select(d => new ChartViewModel()
                                    {
                                        Group = d.Key.AwardYear.ToString(),
                                        Category = d.Key.AwardType,
                                        Value = d.Count()
                                    })
                                    .ToList();
                tempAwardTypeCount.AddRange(dmsDataSource
                                    .Select(d => new
                                    {
                                        AwardType = d.AwardType,
                                        AwardYear = d.AwardDate.Value.Year
                                    })
                                    .GroupBy(grp => new { AwardYear = grp.AwardYear, AwardType = grp.AwardType })
                                    .Select(d => new ChartViewModel()
                                    {
                                        Group = d.Key.AwardYear.ToString(),
                                        Category = d.Key.AwardType,
                                        Value = d.Count()
                                    })
                                    .ToList());
                var awardTypeCount = tempAwardTypeCount.GroupBy(grp => new { Group = grp.Group, Category = grp.Category })
                                    .Select(d => new ChartViewModel()
                                    {
                                        Group = d.Key.Group.ToString(),
                                        Category = d.Key.Category,
                                        Value = d.Sum(s => s.Value),
                                        Color = d.Sum(s => s.Value).ToString(),
                                        Name = "awardtype"
                                    })
                                    .ToList();
                                
                data.AddRange(awardedCount);
                data.AddRange(totalAwardedAmount);
                data.AddRange(awardTypeCount);

            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return data.OrderBy(o => o.Group).ToList();
        }

        public async Task<IEnumerable<ChartDTO>> InventorAwardsTopInventors(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var awardTypes = widget.CPiUserWidget.GetSetting<JArray>("AwardTypes");

            var awardTypeFilter = awardTypes == null ? new List<string>() : awardTypes.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
           
            try
            {
                var tempData = await _patInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate != null
                                        && (!clientFilter.Any() || clientFilter.Contains(d.PatCountryApplication.Invention.ClientID ?? 0))                                       
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )
                                    .Select(d => new
                                    {
                                        Inventor = d.PatInventor.Inventor,
                                        Amount = d.Amount
                                    })                                    
                                    .ToListAsync();
                tempData.AddRange(await _dmsInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate != null
                                        && (!clientFilter.Any() || clientFilter.Contains(d.Disclosure.ClientID ?? 0))
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )
                                    .Select(d => new
                                    {
                                        Inventor = d.PatInventor.Inventor,
                                        Amount = d.Amount
                                    })
                                    .ToListAsync());
                var data = tempData.GroupBy(grp => grp.Inventor)
                                    .Select(d => new ChartDTO()
                                    {
                                        Category = d.Key,
                                        Group = _localizer["Total Inventor Award Amount"].Value.ToString(),
                                        Value = d.Sum(c => c.Amount),
                                        Color = d.Sum(c => c.Amount).FormatToDisplay(culture)
                                    })
                                    .OrderByDescending(o => o.Value).Take(5)
                                    .ToList();

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<ChartDTO>> InventorAwardsTopInventorTotal(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();
                        
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var awardTypes = widget.CPiUserWidget.GetSetting<JArray>("AwardTypes");

            var awardTypeFilter = awardTypes == null ? new List<string>() : awardTypes.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();            
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var data = new List<ChartDTO>();

            try
            {
                var inventorAwards = await _patInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate != null
                                        && (!clientFilter.Any() || clientFilter.Contains(d.PatCountryApplication.Invention.ClientID ?? 0))                                        
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )
                                    .Select(d => new
                                    {
                                        Inventor = d.PatInventor.Inventor,
                                        Amount = d.Amount,
                                        AwardType = d.AwardType
                                    })
                                    .ToListAsync();

                inventorAwards.AddRange(await _dmsInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate != null
                                        && (!clientFilter.Any() || clientFilter.Contains(d.Disclosure.ClientID ?? 0))
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )
                                    .Select(d => new
                                    {
                                        Inventor = d.PatInventor.Inventor,
                                        Amount = d.Amount,
                                        AwardType = d.AwardType
                                    })
                                    .ToListAsync());
                
                var topInventors = inventorAwards.GroupBy(grp => grp.Inventor)
                                    .Select(d => new ChartDTO()
                                    {
                                        Group = d.Key,                                        
                                        Value = d.Sum(s => s.Amount)
                                    })
                                    .OrderByDescending(o => o.Value).Take(5)
                                    .Select(d => d.Group)
                                    .ToList();

                data = inventorAwards.Where(d => topInventors.Contains(d.Inventor))
                                    .GroupBy(grp => new { Inventor = grp.Inventor, AwardType = grp.AwardType })
                                    .Select(d => new ChartDTO()
                                    {
                                        Group = d.Key.Inventor,
                                        Category = d.Key.AwardType,
                                        Value = d.Sum(s => s.Amount),
                                        Color = d.Sum(s => s.Amount).FormatToDisplay(culture)
                                    })
                                    .ToList();
            }
            catch (Exception e)
            {
                var err = e.Message;
            }
            return data;
        }

        public async Task<IEnumerable<ChartViewModel>> InventorAwardsCountry(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var awardTypes = widget.CPiUserWidget.GetSetting<JArray>("AwardTypes");

            var awardTypeFilter = awardTypes == null ? new List<string>() : awardTypes.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            try
            {
                var data = await _patInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate != null
                                        && (!clientFilter.Any() || clientFilter.Contains(d.PatCountryApplication.Invention.ClientID ?? 0))
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )                                    
                                    .Select(d => new
                                    {
                                        InventorID = d.InventorID,
                                        AwardDate = d.AwardDate.Value.Year,
                                        Amount = d.Amount,
                                        Country = d.PatCountryApplication.PatCountry.Country,
                                        CountryName = d.PatCountryApplication.PatCountry.CountryName
                                    })
                                    .GroupBy(grp => new { AwardDate = grp.AwardDate, Country = grp.Country })
                                    .Select(d => new ChartViewModel()
                                    {
                                        Category = d.Key.AwardDate.ToString(),
                                        Group = d.Key.Country,
                                        Value = d.Count(),
                                        //Value1 = d.Sum(s => s.Amount),
                                        Value2 = d.Key.AwardDate,
                                        Name = d.Select(s => s.CountryName).FirstOrDefault(),
                                        //Color = d.Sum(s => s.Amount).FormatToDisplay(culture)
                                    })
                                    .ToListAsync();

                data.AddRange(await _dmsInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate != null
                                        && (!clientFilter.Any() || clientFilter.Contains(d.Disclosure.ClientID ?? 0))
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )
                                    .Select(d => new
                                    {
                                        InventorID = d.InventorID,
                                        AwardDate = d.AwardDate.Value.Year,
                                        Amount = d.Amount,
                                        Country = _localizer["Disclosure"].Value.ToString()
                                    })
                                    .GroupBy(grp => new { AwardDate = grp.AwardDate, Country = grp.Country })
                                    .Select(d => new ChartViewModel()
                                    {
                                        Category = d.Key.AwardDate.ToString(),
                                        Group = d.Key.Country,
                                        Value = d.Count(),
                                        //Value1 = d.Sum(s => s.Amount),
                                        Value2 = d.Key.AwardDate,
                                        Name = d.Key.Country,
                                        //Color = d.Sum(s => s.Amount).FormatToDisplay(culture)
                                    })
                                    .ToListAsync());
                
                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<ChartDTO>> InventorAwardsTopFamilies(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var awardTypes = widget.CPiUserWidget.GetSetting<JArray>("AwardTypes");

            var awardTypeFilter = awardTypes == null ? new List<string>() : awardTypes.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            try
            {
                var tempData = await _patInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate != null
                                        && (!clientFilter.Any() || clientFilter.Contains(d.PatCountryApplication.Invention.ClientID ?? 0))
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )
                                    .Select(d => new
                                    {
                                        Family = !string.IsNullOrEmpty(d.PatCountryApplication.Invention.FamilyNumber) ? d.PatCountryApplication.Invention.FamilyNumber : d.PatCountryApplication.Invention.CaseNumber,
                                        Amount = d.Amount
                                    })
                                    .ToListAsync();
                tempData.AddRange(await _dmsInventorAwardService.QueryableList
                                    .Where(d => d.PaymentDate != null && d.AwardDate != null
                                        && (!clientFilter.Any() || clientFilter.Contains(d.Disclosure.ClientID ?? 0))
                                        && (!awardTypeFilter.Any() || awardTypeFilter.Contains(d.AwardType))
                                    )
                                    .SelectMany(d => d.Disclosure.InventionRelatedDisclosures.Select(i => new
                                    {
                                        Family = !string.IsNullOrEmpty(i.Invention.FamilyNumber) ? i.Invention.FamilyNumber : i.Invention.CaseNumber,
                                        Amount = d.Amount
                                    }))                                    
                                    .ToListAsync());

                var data = tempData.GroupBy(grp => grp.Family)
                                    .Select(d => new ChartDTO()
                                    {
                                        Category = d.Key,
                                        Group = _localizer["Total Inventor Award Amount"].Value.ToString(),
                                        Value = d.Sum(c => c.Amount),
                                        Color = d.Sum(c => c.Amount).FormatToDisplay(culture)
                                    })
                                    .OrderByDescending(o => o.Value).Take(5)
                                    .ToList();

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<object>> PatentCenterEGrant(UserWidgetViewModel widget)
        {            
            var startDate = new DateTime(2023, 4, 18);
            var downloadedSwitch = widget.CPiUserWidget.GetSetting<int?>("DownloadedSwitch");
            var downloadedOnly = downloadedSwitch == null ? false : (downloadedSwitch == -1);

            if (!widget.IsExport)
            {
                return null;                
            }
            else
            {
                try
                {
                    var dataList = await _countryApplicationService.CountryApplications
                                            .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true
                                                        && ca.Country == "US"
                                                        && ca.IssDate.Value.Date >= startDate.Date
                                                        //&& !string.IsNullOrEmpty(ca.AppNumber)
                                                        && ((downloadedOnly == false && !ca.EGrantDownloadeds.Any()) || (downloadedOnly == true && ca.EGrantDownloadeds.Any()))
                                                   )
                                            .Select(d => new
                                            {
                                                AppId = d.AppId,
                                                CaseNumber = d.CaseNumber,
                                                Country = d.Country,
                                                SubCase = d.SubCase,
                                                CaseType = d.CaseType,
                                                AppTitle = d.AppTitle,
                                                Status = d.ApplicationStatus,
                                                AppNumber = d.AppNumber,
                                                FilDate = d.FilDate,
                                                PubNumber = d.PubNumber,
                                                PubDate = d.PubDate,
                                                PatNumber = d.PatNumber,
                                                IssDate = d.IssDate,
                                                ExpDate = d.ExpDate
                                            })
                                            .ToListAsync();

                    var appIds = dataList.Select(d => d.AppId).ToList();
                    dataList.AddRange(await _rtsService.RTSSearchIFWs.Where(d => d.Description.ToLower() == "egrant day-of notification"
                                                            && (!appIds.Any() || !appIds.Contains(d.RTSSearch.CountryApplication.AppId))
                                                            && ((downloadedOnly == false && !d.RTSSearch.CountryApplication.EGrantDownloadeds.Any()) || (downloadedOnly == true && d.RTSSearch.CountryApplication.EGrantDownloadeds.Any()))
                                                        )
                                                        .Select(d => new
                                                        {
                                                            AppId = d.RTSSearch.CountryApplication.AppId,
                                                            CaseNumber = d.RTSSearch.CountryApplication.CaseNumber,
                                                            Country = d.RTSSearch.CountryApplication.Country,
                                                            SubCase = d.RTSSearch.CountryApplication.SubCase,
                                                            CaseType = d.RTSSearch.CountryApplication.CaseType,
                                                            AppTitle = d.RTSSearch.CountryApplication.AppTitle,
                                                            Status = d.RTSSearch.CountryApplication.ApplicationStatus,
                                                            AppNumber = d.RTSSearch.CountryApplication.AppNumber,
                                                            FilDate = d.RTSSearch.CountryApplication.FilDate,
                                                            PubNumber = d.RTSSearch.CountryApplication.PubNumber,
                                                            PubDate = d.RTSSearch.CountryApplication.PubDate,
                                                            PatNumber = d.RTSSearch.CountryApplication.PatNumber,
                                                            IssDate = d.RTSSearch.CountryApplication.IssDate,
                                                            ExpDate = d.RTSSearch.CountryApplication.ExpDate
                                                        })
                                                        .OrderBy(t => t.IssDate)
                                                        .ToListAsync());

                    dataList = dataList.Distinct().ToList();

                    var result = new List<PatPortfolioByStatusExportViewModel>();

                    foreach (var app in dataList)
                    {
                        var links = (await _weblinkService.GetWebLinks(app.AppId, "Patent", "FormLink", ""));
                        if(links.Any(d => d.MainCode.ToLower() == "US-eGrant".ToLower()))
                        {
                            result.Add(new PatPortfolioByStatusExportViewModel()
                            {
                                CaseNumber = app.CaseNumber,
                                Country = app.Country,
                                SubCase = app.SubCase,
                                CaseType = app.CaseType,
                                AppTitle = app.AppTitle,
                                Status = app.Status,
                                AppNumber = app.AppNumber,
                                FilDate = app.FilDate,
                                PubNumber = app.PubNumber,
                                PubDate = app.PubDate,
                                PatNumber = app.PatNumber,
                                IssDate = app.IssDate,
                                ExpDate = app.ExpDate
                            });
                        }
                    }

                    return result;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }

        }

        public async Task<IEnumerable<object>> AutoDocketedActions(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();

            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");           
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");            
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();

            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var attyPosFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();

            var actionTypes = widget.CPiUserWidget.GetSetting<JArray>("ActionTypes");
            var actionTypeFilter = actionTypes == null ? new List<string>() : actionTypes.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).ToList();

            string dateRange = (settings.Property("CreatedDateRange") != null ? (settings["CreatedDateRange"] ?? "Today").Value<string>() : "Today") ?? "Today";

            DateTime today = DateTime.Now.Date;
            DateTime rangeDateFrom = today;
            DateTime rangeDateTo = today;

            switch (dateRange.ToUpper())
            {
                case "THIS WEEK":
                    rangeDateFrom = today.FirstDayOfWeek();                    
                    break;
                case "THIS MONTH":
                    rangeDateFrom = today.FirstDayOfMonth();                    
                    break;                
            }

            string createdDateFromStr = (settings.Property("CreatedDateFrom") != null ? (settings["CreatedDateFrom"] ?? "").Value<string>() : "") ?? "";
            DateTime? createdDateFrom = !string.IsNullOrEmpty(createdDateFromStr) ? DateTime.ParseExact(createdDateFromStr, "MM/dd/yyyy", CultureInfo.InvariantCulture) : null;
            string createdDateToStr = (settings.Property("CreatedDateTo") != null ? (settings["CreatedDateTo"] ?? "").Value<string>() : "") ?? "";
            DateTime? createdDateTo = !string.IsNullOrEmpty(createdDateToStr) ? DateTime.ParseExact(createdDateToStr, "MM/dd/yyyy", CultureInfo.InvariantCulture) : null;
                        
            DateTime? createdDateStart = rangeDateFrom;
            DateTime? createdDateEnd = rangeDateTo;
            if (createdDateFrom != null || createdDateTo != null)
            {
                createdDateStart = createdDateFrom;
                createdDateEnd = createdDateTo;
            }

            string mailDateFromStr = (settings.Property("MailDateFrom") != null ? (settings["MailDateFrom"] ?? "").Value<string>() : "") ?? "";
            DateTime? mailDateFrom = !string.IsNullOrEmpty(mailDateFromStr) ? DateTime.ParseExact(mailDateFromStr, "MM/dd/yyyy", CultureInfo.InvariantCulture) : null;
            string mailDateToStr = (settings.Property("MailDateTo") != null ? (settings["MailDateTo"] ?? "").Value<string>() : "") ?? "";
            DateTime? mailDateTo = !string.IsNullOrEmpty(mailDateToStr) ? DateTime.ParseExact(mailDateToStr, "MM/dd/yyyy", CultureInfo.InvariantCulture) : null;

            if (!widget.IsExport)
            {
                try
                {
                    var data = await _actionDueService.QueryableList
                                        .Where(d => d.CreatedBy != null && d.CreatedBy.ToLower() == "po" && d.UpdatedBy != null && d.UpdatedBy.ToLower() == "po" && d.IsElectronic == true
                                            && ((mailDateFrom == null || d.BaseDate.Date >= mailDateFrom.Value.Date)
                                                                && (mailDateTo == null || d.BaseDate.Date <= mailDateTo.Value.Date))
                                            && (d.DateCreated != null && (createdDateStart == null || d.DateCreated.Value.Date >= createdDateStart.Value.Date)
                                                                && (createdDateEnd == null || d.DateCreated.Value.Date <= createdDateEnd.Value.Date))
                                            && (!actionTypeFilter.Any() || actionTypeFilter.Contains(d.ActionType ?? ""))
                                            && (!clientFilter.Any() || clientFilter.Contains(d.CountryApplication!.Invention!.ClientID ?? 0))
                                            && ((!attyPosFilter.Any() &&
                                                        (!attyFilter.Any() || attyFilter.Contains(d.CountryApplication!.Invention!.Attorney1ID ?? 0)
                                                                            || attyFilter.Contains(d.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                            || attyFilter.Contains(d.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                            || attyFilter.Contains(d.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                            || attyFilter.Contains(d.CountryApplication.Invention.Attorney5ID ?? 0))
                                                ) ||
                                                (attyPosFilter.Contains(1) && d.CountryApplication!.Invention!.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(d.CountryApplication.Invention.Attorney1ID ?? 0))) ||
                                                (attyPosFilter.Contains(2) && d.CountryApplication!.Invention!.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(d.CountryApplication.Invention.Attorney2ID ?? 0))) ||
                                                (attyPosFilter.Contains(3) && d.CountryApplication!.Invention!.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(d.CountryApplication.Invention.Attorney3ID ?? 0))) ||
                                                (attyPosFilter.Contains(4) && d.CountryApplication!.Invention!.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(d.CountryApplication.Invention.Attorney4ID ?? 0))) ||
                                                (attyPosFilter.Contains(5) && d.CountryApplication!.Invention!.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(d.CountryApplication.Invention.Attorney5ID ?? 0))))
                                        )
                                        .OrderBy(o => o.BaseDate)
                                        .Select(d => new CaseListViewModel()
                                        {
                                            Id = d.ActId,
                                            IdType = "actiondue",
                                            System = SystemType.Patent,
                                            Title = d.CountryApplication!.AppTitle,
                                            CaseNumber = d.CaseNumber,
                                            Country = d.Country,
                                            SubCase = d.SubCase,
                                            Status = d.CountryApplication.ApplicationStatus,
                                            Action = d.ActionType,
                                            DueDate = d.BaseDate
                                        })
                                        .ToListAsync();

                    if (patSettings.IsInventionActionOn)
                    {
                        data.AddRange(await _patInvActionDueService.QueryableList
                                        .Where(d => d.CreatedBy != null && d.CreatedBy.ToLower() == "po" && d.UpdatedBy != null && d.UpdatedBy.ToLower() == "po" && d.IsElectronic == true
                                            && ((mailDateFrom == null || d.BaseDate.Date >= mailDateFrom.Value.Date)
                                                                && (mailDateTo == null || d.BaseDate.Date <= mailDateTo.Value.Date))
                                            && (d.DateCreated != null && (createdDateStart == null || d.DateCreated.Value.Date >= createdDateStart.Value.Date)
                                                                && (createdDateEnd == null || d.DateCreated.Value.Date <= createdDateEnd.Value.Date))
                                            && (!actionTypeFilter.Any() || actionTypeFilter.Contains(d.ActionType ?? ""))
                                            && (!clientFilter.Any() || clientFilter.Contains(d.Invention!.ClientID ?? 0))
                                            && ((!attyPosFilter.Any() &&
                                                        (!attyFilter.Any() || attyFilter.Contains(d.Invention!.Attorney1ID ?? 0)
                                                                            || attyFilter.Contains(d.Invention.Attorney2ID ?? 0)
                                                                            || attyFilter.Contains(d.Invention.Attorney3ID ?? 0)
                                                                            || attyFilter.Contains(d.Invention.Attorney4ID ?? 0)
                                                                            || attyFilter.Contains(d.Invention.Attorney5ID ?? 0))
                                                ) ||
                                                (attyPosFilter.Contains(1) && d.Invention!.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Invention.Attorney1ID ?? 0))) ||
                                                (attyPosFilter.Contains(2) && d.Invention!.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Invention.Attorney2ID ?? 0))) ||
                                                (attyPosFilter.Contains(3) && d.Invention!.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Invention.Attorney3ID ?? 0))) ||
                                                (attyPosFilter.Contains(4) && d.Invention!.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Invention.Attorney4ID ?? 0))) ||
                                                (attyPosFilter.Contains(5) && d.Invention!.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Invention.Attorney5ID ?? 0))))
                                        )
                                        .OrderBy(o => o.BaseDate)
                                        .Select(d => new CaseListViewModel()
                                        {
                                            Id = d.ActId,
                                            IdType = "actiondueinv",
                                            System = SystemType.Patent,
                                            Title = d.Invention!.InvTitle,
                                            CaseNumber = d.CaseNumber,
                                            Country = "",
                                            SubCase = "",
                                            Status = d.Invention.DisclosureStatus,
                                            Action = d.ActionType,
                                            DueDate = d.BaseDate
                                        })
                                        .ToListAsync());
                        data = data.OrderBy(o => o.DueDate).ToList();
                    }

                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<CaseListViewModel>();
                }
            }
            else
            {
                try
                {
                    var data = await _actionDueService.QueryableList
                                        .Where(d => d.CreatedBy != null && d.CreatedBy.ToLower() == "po" && d.UpdatedBy != null && d.UpdatedBy.ToLower() == "po" && d.IsElectronic == true
                                            && ((mailDateFrom == null || d.BaseDate.Date >= mailDateFrom.Value.Date)
                                                                && (mailDateTo == null || d.BaseDate.Date <= mailDateTo.Value.Date))
                                            && (d.DateCreated != null && (createdDateStart == null || d.DateCreated.Value.Date >= createdDateStart.Value.Date)
                                                                && (createdDateEnd == null || d.DateCreated.Value.Date <= createdDateEnd.Value.Date))
                                            && (!actionTypeFilter.Any() || actionTypeFilter.Contains(d.ActionType ?? ""))
                                            && (!clientFilter.Any() || clientFilter.Contains(d.CountryApplication!.Invention!.ClientID ?? 0))
                                            && ((!attyPosFilter.Any() &&
                                                        (!attyFilter.Any() || attyFilter.Contains(d.CountryApplication!.Invention!.Attorney1ID ?? 0)
                                                                            || attyFilter.Contains(d.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                            || attyFilter.Contains(d.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                            || attyFilter.Contains(d.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                            || attyFilter.Contains(d.CountryApplication.Invention.Attorney5ID ?? 0))
                                                ) ||
                                                (attyPosFilter.Contains(1) && d.CountryApplication!.Invention!.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(d.CountryApplication.Invention.Attorney1ID ?? 0))) ||
                                                (attyPosFilter.Contains(2) && d.CountryApplication!.Invention!.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(d.CountryApplication.Invention.Attorney2ID ?? 0))) ||
                                                (attyPosFilter.Contains(3) && d.CountryApplication!.Invention!.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(d.CountryApplication.Invention.Attorney3ID ?? 0))) ||
                                                (attyPosFilter.Contains(4) && d.CountryApplication!.Invention!.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(d.CountryApplication.Invention.Attorney4ID ?? 0))) ||
                                                (attyPosFilter.Contains(5) && d.CountryApplication!.Invention!.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(d.CountryApplication.Invention.Attorney5ID ?? 0))))
                                        )
                                        .Select(d => new ActionDueListExportViewModel()
                                        {   
                                            Title = d.CountryApplication!.AppTitle ?? "",
                                            CaseNumber = d.CaseNumber,
                                            Country = d.Country,
                                            SubCase = d.SubCase ?? "",
                                            Status = d.CountryApplication!.ApplicationStatus ?? "",
                                            ActionType = d.ActionType ?? "",
                                            BaseDate = d.BaseDate
                                        })               
                                        .OrderBy(o => o.BaseDate)
                                        .ToListAsync();

                    if (patSettings.IsInventionActionOn)
                    {
                        data.AddRange(await _patInvActionDueService.QueryableList
                                        .Where(d => d.CreatedBy != null && d.CreatedBy.ToLower() == "po" && d.UpdatedBy != null && d.UpdatedBy.ToLower() == "po" && d.IsElectronic == true
                                            && ((mailDateFrom == null || d.BaseDate.Date >= mailDateFrom.Value.Date)
                                                                && (mailDateTo == null || d.BaseDate.Date <= mailDateTo.Value.Date))
                                            && (d.DateCreated != null && (createdDateStart == null || d.DateCreated.Value.Date >= createdDateStart.Value.Date)
                                                                && (createdDateEnd == null || d.DateCreated.Value.Date <= createdDateEnd.Value.Date))
                                            && (!actionTypeFilter.Any() || actionTypeFilter.Contains(d.ActionType ?? ""))
                                            && (!clientFilter.Any() || clientFilter.Contains(d.Invention!.ClientID ?? 0))
                                            && ((!attyPosFilter.Any() &&
                                                        (!attyFilter.Any() || attyFilter.Contains(d.Invention!.Attorney1ID ?? 0)
                                                                            || attyFilter.Contains(d.Invention.Attorney2ID ?? 0)
                                                                            || attyFilter.Contains(d.Invention.Attorney3ID ?? 0)
                                                                            || attyFilter.Contains(d.Invention.Attorney4ID ?? 0)
                                                                            || attyFilter.Contains(d.Invention.Attorney5ID ?? 0))
                                                ) ||
                                                (attyPosFilter.Contains(1) && d.Invention!.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Invention.Attorney1ID ?? 0))) ||
                                                (attyPosFilter.Contains(2) && d.Invention!.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Invention.Attorney2ID ?? 0))) ||
                                                (attyPosFilter.Contains(3) && d.Invention!.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Invention.Attorney3ID ?? 0))) ||
                                                (attyPosFilter.Contains(4) && d.Invention!.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Invention.Attorney4ID ?? 0))) ||
                                                (attyPosFilter.Contains(5) && d.Invention!.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Invention.Attorney5ID ?? 0))))
                                        )
                                        .Select(d => new ActionDueListExportViewModel()
                                        {
                                            Title = d.Invention!.InvTitle ?? "",
                                            CaseNumber = d.CaseNumber,
                                            Country = "",
                                            SubCase = "",
                                            Status = d.Invention.DisclosureStatus ?? "",
                                            ActionType = d.ActionType ?? "",
                                            BaseDate = d.BaseDate
                                        })
                                        .OrderBy(o => o.BaseDate)
                                        .ToListAsync());
                        data = data.OrderBy(o => o.BaseDate).ToList();
                    }

                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<ActionDueListExportViewModel>();
                }
            }

        }

        public async Task<IEnumerable<object>> ActiveCasesWithInactiveTerminalDisclaimer(UserWidgetViewModel widget)
        {
            var checkedSwitch = widget.CPiUserWidget != null ? widget.CPiUserWidget.GetSetting<int?>("CheckedSwitch") : 1;
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var checkedOnly = checkedSwitch == null ? false : (checkedSwitch == -1);
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var attyPosFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            if (!widget.IsExport)
            {
                try
                {                    
                    return null;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<CaseListViewModel>();
                }
            }
            else
            {
                try
                {
                    var data = await _countryApplicationService.CountryApplications
                                        .Where(app => app.Country.ToLower() == "us" && app.PatApplicationStatus != null && app.PatApplicationStatus.ActiveSwitch
                                                && (app.PatTerminalDisclaimers != null && app.PatTerminalDisclaimers.Any(td => td.TerminalDiscCountryApplication != null && td.TerminalDiscCountryApplication.PatApplicationStatus != null && td.TerminalDiscCountryApplication.PatApplicationStatus.ActiveSwitch == false))
                                                && ((checkedOnly == false && (app.TerminalDisclaimerCheckeds != null ? !app.TerminalDisclaimerCheckeds.Any() : true)) || (checkedOnly == true && (app.TerminalDisclaimerCheckeds != null ? app.TerminalDisclaimerCheckeds.Any() : false)))
                                                && (
                                                        (!attyPosFilter.Any() &&
                                                                (!attyFilter.Any() || attyFilter.Contains(app.Invention!.Attorney1ID ?? 0)
                                                                                    || attyFilter.Contains(app.Invention.Attorney2ID ?? 0)
                                                                                    || attyFilter.Contains(app.Invention.Attorney3ID ?? 0)
                                                                                    || attyFilter.Contains(app.Invention.Attorney4ID ?? 0)
                                                                                    || attyFilter.Contains(app.Invention.Attorney5ID ?? 0)
                                                                )
                                                            ) ||
                                                        (attyPosFilter.Contains(1) && app.Invention!.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney1ID ?? 0))) ||
                                                        (attyPosFilter.Contains(2) && app.Invention!.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney2ID ?? 0))) ||
                                                        (attyPosFilter.Contains(3) && app.Invention!.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney3ID ?? 0))) ||
                                                        (attyPosFilter.Contains(4) && app.Invention!.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney4ID ?? 0))) ||
                                                        (attyPosFilter.Contains(5) && app.Invention!.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(app.Invention.Attorney5ID ?? 0)))
                                                    )
                                                && (!clientFilter.Any() || clientFilter.Contains(app.Invention!.ClientID ?? 0))
                                             )
                                        .Select(t => new PatPortfolioByStatusExportViewModel()
                                        {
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
                                        })
                                        .OrderBy(o => o.AppNumber).ThenBy(o => o.CaseNumber).ThenBy(o => o.Country).ThenBy(o => o.SubCase)
                                        .ToListAsync();
                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new List<PatPortfolioByStatusExportViewModel>();
                }
            }

        }

        public async Task<IEnumerable<ChartDTO>> DisclosureYTDCount(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var keywords = widget.CPiUserWidget.GetSetting<JArray>("PatKeywords");
            var inventors = widget.CPiUserWidget.GetSetting<JArray>("Inventors");

            var data = new List<ChartDTO>();

            try
            {
                DateTime today = DateTime.Now.Date;
                DateTime startDate = today.FirstDayOfYear();
                DateTime lastYearStartDate = today.FirstDayOfYear().AddYears(-1);
                DateTime lastYearEndDate = today.LastYear();

                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var inventorFilter = inventors == null ? new List<int>() : inventors.Select(a => (int)a).ToList();
                var keywordFilter = keywords == null ? new List<int>() : keywords.Select(a => (int)a).ToList();

                var keywordList = await _dbContext.GetRepository<PatKeyword>().QueryableList
                                            .Where(kw => !keywordFilter.Any() || keywordFilter.Contains(kw.KwdId)).Select(kw => kw.Keyword).Distinct().ToListAsync();

                var inventions = _inventionService.QueryableList
                                            .Where(i => (!clientFilter.Any() || clientFilter.Contains(i.ClientID ?? 0))
                                                        && (!inventorFilter.Any() || (i.Inventors != null && i.Inventors.Any(iv => inventorFilter.Contains(iv.InventorID))))
                                                        && (!keywordFilter.Any() || (i.Keywords != null && i.Keywords.Any(kw => keywordList.Contains(kw.Keyword))))
                                            );

                data.Add(new ChartDTO()
                {
                    Category = _localizer["Number of Disclosures"],
                    Value = (await inventions.Where(i => i.DisclosureDate >= startDate && i.DisclosureDate <= today).CountAsync()),
                    Group = startDate.Year.ToString()
                });
                                
                data.Add(new ChartDTO()
                {
                    Category = _localizer["Number of Disclosures"],
                    Value = (await inventions.Where(i => i.DisclosureDate >= lastYearStartDate && i.DisclosureDate <= lastYearEndDate).CountAsync()),
                    Group = lastYearStartDate.Year.ToString()
                });                
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return data;
        }

        public async Task<ChartDTO> AverageDaysDisclosureToFiling(UserWidgetViewModel widget)
        {
            var settings = await _patSettings.GetSetting();
            var widgetSettings = JObject.Parse(widget.CPiUserWidget.CPiWidget.Settings);
            
            string defaultCountry = widgetSettings.Property("Country") != null ? ((widgetSettings["Country"] ?? "").Value<string>() ?? "") : "US";
            var country = widget.CPiUserWidget.GetSetting<string>("Country") ?? defaultCountry;
            var inventors = widget.CPiUserWidget.GetSetting<JArray>("Inventors");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var caseTypes = widget.CPiUserWidget.GetSetting<JArray>("PatCaseTypes");

            int count = 0;
            try
            {
                var inventorFilter = inventors == null ? new List<int>() : inventors.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var caseTypesFilter = caseTypes == null ? new List<int>() : caseTypes.Select(a => (int)a).ToList();                

                count = (int)_countryApplicationService.CountryApplications
                                        .Where(ca => ca.FilDate != null && ca.Invention!.DisclosureDate != null && ca.FilDate < ca.Invention!.DisclosureDate
                                            && ca.Country == country
                                            && (!clientFilter.Any() || clientFilter.Contains(ca.Invention!.ClientID ?? 0))
                                            && (!inventorFilter.Any() || (ca.Inventors != null && ca.Inventors.Any(iv => inventorFilter.Contains(iv.InventorID))))
                                            && (!caseTypesFilter.Any() || (ca.PatCaseType != null && caseTypesFilter.Contains(ca.PatCaseType.CaseTypeId)))
                                        )
                                        .Select(d => new { d.Invention!.DisclosureDate, d.FilDate })
                                        .AsEnumerable()
                                        .Average(t => ((DateTime)t.DisclosureDate - (DateTime)t.FilDate).TotalDays);

            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = _localizer["Average number of days in the "] + country, Value = Math.Abs(count), Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }
    }
}
