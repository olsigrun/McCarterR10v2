using DocumentFormat.OpenXml.Spreadsheet;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json.Linq;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.DashboardViewModels;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Services
{
    public class TrademarkWidgetDataService : WidgetDataService, ITrademarkWidgetDataService
    {
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IDueDateService<TmkActionDue, TmkDueDate> _dueDateService;
        private readonly ICostTrackingService<TmkCostTrack> _costTrackingService;
        private readonly IEntityService<TmkCountryLawUpdate> _countryLawUpdateService;
        private readonly IEntityService<TmkMarkType> _markTypeService;
        private readonly ISystemSettings<TmkSetting> _tmkSettings;
        private readonly IAttorneyService _attorneyService;
        private readonly ITLActionSearchService _tlSearchActionService;
        private readonly UserManager<CPiUser> _userManager;
        private readonly ICPiUserGroupManager _groupManager;
        private readonly IParentEntityService<TmkCountry, TmkAreaCountry> _tmkCountryService;

        public TrademarkWidgetDataService(ICPiDbContext dbContext,
            IStringLocalizer<SharedResource> localizer,
            ITmkTrademarkService trademarkService,
            IDueDateService<TmkActionDue, TmkDueDate> dueDateService,
            ICostTrackingService<TmkCostTrack> costTrackingService,
            IEntityService<TmkCountryLawUpdate> countryLawUpdateService,
            IEntityService<TmkMarkType> markTypeService,
            ISystemSettings<TmkSetting> tmkSettings,
            IAttorneyService attorneyService,
            ITLActionSearchService tlSearchActionService,
            UserManager<CPiUser> userManager,
            ICPiUserGroupManager groupManager,
            IParentEntityService<TmkCountry, TmkAreaCountry> tmkCountryService
            ) : base(dbContext)
        {
            _localizer = localizer;
            _trademarkService = trademarkService;
            _dueDateService = dueDateService;
            _costTrackingService = costTrackingService;
            _countryLawUpdateService = countryLawUpdateService;
            _markTypeService = markTypeService;
            _attorneyService = attorneyService;
            _tlSearchActionService = tlSearchActionService;
            _tmkCountryService = tmkCountryService;

            _tmkSettings = tmkSettings;
            _userManager = userManager;
            _groupManager = groupManager;
        }        

        public async Task<IEnumerable<AttorneyCaseStatusViewModel>> AttorneyCaseStatus(UserWidgetViewModel widget)
        {
            var attyPositions = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var attyCodes = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            
            try
            {
                var attyPositionFilter = attyPositions == null ? new List<int>() { 3 } : attyPositions.Select(a => (int)a).ToList();
                var attyFilter = attyCodes == null ? new List<int>() : attyCodes.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                var data = _trademarkService.TmkTrademarks
                                    .Where(tmk => (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID)) &&
                                        ((!attyPositionFilter.Any() &&
                                                (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney1ID ?? 0)
                                                                    || attyFilter.Contains(tmk.Attorney2ID ?? 0)
                                                                    || attyFilter.Contains(tmk.Attorney3ID ?? 0)
                                                                    || attyFilter.Contains(tmk.Attorney4ID ?? 0)
                                                                    || attyFilter.Contains(tmk.Attorney5ID ?? 0))
                                                                       ) ||
                                        (attyPositionFilter.Contains(1) && tmk.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney1ID ?? 0))) ||
                                        (attyPositionFilter.Contains(2) && tmk.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney2ID ?? 0))) ||
                                        (attyPositionFilter.Contains(3) && tmk.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney3ID ?? 0))) ||
                                        (attyPositionFilter.Contains(4) && tmk.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney4ID ?? 0))) ||
                                        (attyPositionFilter.Contains(5) && tmk.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney5ID ?? 0))))
                                    )
                                    .Select(tmk => new
                                    {
                                        tmk.TmkId,
                                        tmk.Attorney1ID,
                                        Attorney1Code = tmk.Attorney1.AttorneyCode,
                                        Attorney1Name = tmk.Attorney1.AttorneyName,
                                        tmk.Attorney2ID,
                                        Attorney2Code = tmk.Attorney2.AttorneyCode,
                                        Attorney2Name = tmk.Attorney2.AttorneyName,
                                        tmk.Attorney3ID,
                                        Attorney3Code = tmk.Attorney3.AttorneyCode,
                                        Attorney3Name = tmk.Attorney3.AttorneyName,
                                        tmk.Attorney4ID,
                                        Attorney4Code = tmk.Attorney4.AttorneyCode,
                                        Attorney4Name = tmk.Attorney4.AttorneyName,
                                        tmk.Attorney5ID,
                                        Attorney5Code = tmk.Attorney5.AttorneyCode,
                                        Attorney5Name = tmk.Attorney5.AttorneyName,
                                        tmk.TrademarkStatus,
                                        tmk.FilDate,
                                        tmk.AppNumber,
                                        tmk.RegDate,
                                        tmk.RegNumber,
                                        tmk.TmkTrademarkStatus.ActiveSwitch
                                    })
                                    .AsEnumerable()
                                    .SelectMany(tmk => new List<AttorneyCaseStatusViewModel>()
                                    {
                                        new AttorneyCaseStatusViewModel()
                                        {
                                            Category = tmk.Attorney1Name,
                                            Group = tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                    (
                                                        (
                                                            (tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.ActiveSwitch
                                                        ) ? "Pending" :
                                                        (
                                                            (
                                                                (tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.ActiveSwitch
                                                            ) ? "Registered" :
                                                                (!tmk.ActiveSwitch ? "Inactive" : null)
                                                        )
                                                    ),
                                            Value = tmk.Attorney1ID != null ? 1 : 0,
                                            Id = tmk.Attorney1ID ?? 0,
                                            Color = tmk.Attorney1Code,
                                            LegendOrder = tmk.TmkId
                                        },
                                        new AttorneyCaseStatusViewModel()
                                        {
                                            Category = tmk.Attorney2Name,
                                            Group = tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                    (
                                                        (
                                                            (tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.ActiveSwitch
                                                        ) ? "Pending" :
                                                        (
                                                            (
                                                                (tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.ActiveSwitch
                                                            ) ? "Registered" :
                                                                (!tmk.ActiveSwitch ? "Inactive" : null)
                                                        )
                                                    ),
                                            Value = tmk.Attorney2ID != null ? 2 : 0,
                                            Id = tmk.Attorney2ID ?? 0,
                                            Color = tmk.Attorney2Code,
                                            LegendOrder = tmk.TmkId
                                        },
                                        new AttorneyCaseStatusViewModel()
                                        {
                                            Category = tmk.Attorney3Name,
                                           Group = tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                    (
                                                        (
                                                            (tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.ActiveSwitch
                                                        ) ? "Pending" :
                                                        (
                                                            (
                                                                (tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.ActiveSwitch
                                                            ) ? "Registered" :
                                                                (!tmk.ActiveSwitch ? "Inactive" : null)
                                                        )
                                                    ),
                                            Value = tmk.Attorney3ID != null ? 3 : 0,
                                            Id = tmk.Attorney3ID ?? 0,
                                            Color = tmk.Attorney3Code,
                                            LegendOrder = tmk.TmkId
                                        },
                                        new AttorneyCaseStatusViewModel()
                                        {
                                            Category = tmk.Attorney4Name,
                                           Group = tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                    (
                                                        (
                                                            (tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.ActiveSwitch
                                                        ) ? "Pending" :
                                                        (
                                                            (
                                                                (tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.ActiveSwitch
                                                            ) ? "Registered" :
                                                                (!tmk.ActiveSwitch ? "Inactive" : null)
                                                        )
                                                    ),
                                            Value = tmk.Attorney4ID != null ? 4 : 0,
                                            Id = tmk.Attorney4ID ?? 0,
                                            Color = tmk.Attorney4Code,
                                            LegendOrder = tmk.TmkId
                                        },
                                        new AttorneyCaseStatusViewModel()
                                        {
                                            Category = tmk.Attorney5Name,
                                           Group = tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                    (
                                                        (
                                                            (tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.ActiveSwitch
                                                        ) ? "Pending" :
                                                        (
                                                            (
                                                                (tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.ActiveSwitch
                                                            ) ? "Registered" :
                                                                (!tmk.ActiveSwitch ? "Inactive" : null)
                                                        )
                                                    ),
                                            Value = tmk.Attorney5ID != null ? 5 : 0,
                                            Id = tmk.Attorney5ID ?? 0,
                                            Color = tmk.Attorney5Code,
                                            LegendOrder = tmk.TmkId
                                        }
                                    })
                                    .Where(tmk => !string.IsNullOrEmpty(tmk.Category) && tmk.Group != null
                                            && (!attyPositionFilter.Any() || attyPositionFilter.Contains((int)tmk.Value))
                                            && (!attyFilter.Any() || attyFilter.Contains((int)tmk.Id))
                                           )
                                    .Select(tmk => new {
                                        Category = tmk.Category,
                                        Group = tmk.Group,
                                        Color = tmk.Color,
                                        LegendOrder = tmk.LegendOrder
                                    })
                                    .GroupBy(tmk => new { tmk.Category, tmk.Group, tmk.Color, tmk.LegendOrder })
                                    .GroupBy(tmk => new { tmk.Key.Category, tmk.Key.Group, tmk.Key.Color })
                                    .Select(g => new AttorneyCaseStatusViewModel()
                                    {
                                        Category = g.Key.Category,
                                        Group = g.Key.Group,
                                        Color = g.Key.Color,
                                        Value = g.Count(),
                                        LegendOrder = g.Key.Group == "Registered" ? 1 : (g.Key.Group == "Pending" ? 2 : (g.Key.Group == "Not Filed" ? 3 : (g.Key.Group == "Inactive" ? 4 : 0)))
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
            bool showOfficeAtions = settings.Property("ShowOfficeActions") != null ? settings["ShowOfficeActions"].Value<bool>() : false;

            if (!widget.IsExport)
            {
                try
                {
                    var data = _dueDateService.QueryableList
                                        .Where(d => d.DateTaken == null
                                                    && d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.ActiveSwitch
                                                    && (
                                                        (!attyPosFilter.Any() &&
                                                                (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney1ID ?? 0)
                                                                                   || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney2ID ?? 0)
                                                                                   || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney3ID ?? 0)
                                                                                   || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney4ID ?? 0)
                                                                                   || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney5ID ?? 0))
                                                             ) ||
                                                            (attyPosFilter.Contains(1) && d.TmkActionDue.TmkTrademark.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney1ID ?? 0))) ||
                                                            (attyPosFilter.Contains(2) && d.TmkActionDue.TmkTrademark.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney2ID ?? 0))) ||
                                                            (attyPosFilter.Contains(3) && d.TmkActionDue.TmkTrademark.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney3ID ?? 0))) ||
                                                            (attyPosFilter.Contains(4) && d.TmkActionDue.TmkTrademark.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney4ID ?? 0))) ||
                                                            (attyPosFilter.Contains(5) && d.TmkActionDue.TmkTrademark.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney5ID ?? 0)))
                                                       )
                                                    && (!statusFilter.Any() || statusFilter.Contains(d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.TrademarkStatusId))
                                                    && (!clientFilter.Any() || clientFilter.Contains(d.TmkActionDue.TmkTrademark.Client.ClientID))
                                                    && (!showOfficeAtions || d.TmkActionDue.IsOfficeAction)
                                                )
                                        .Select(d => new
                                        {
                                            d.DDId,                                            
                                            Country = d.TmkActionDue.TmkTrademark.Country,                     
                                            Attorney1ID = d.TmkActionDue.TmkTrademark.Attorney1ID,
                                            Attorney1Code = d.TmkActionDue.TmkTrademark.Attorney1.AttorneyCode,
                                            Attorney1Name = d.TmkActionDue.TmkTrademark.Attorney1.AttorneyName,
                                            Attorney2ID = d.TmkActionDue.TmkTrademark.Attorney2ID,
                                            Attorney2Code = d.TmkActionDue.TmkTrademark.Attorney2.AttorneyCode,
                                            Attorney2Name = d.TmkActionDue.TmkTrademark.Attorney2.AttorneyName,
                                            Attorney3ID = d.TmkActionDue.TmkTrademark.Attorney3ID,
                                            Attorney3Code = d.TmkActionDue.TmkTrademark.Attorney3.AttorneyCode,
                                            Attorney3Name = d.TmkActionDue.TmkTrademark.Attorney3.AttorneyName,
                                            Attorney4ID = d.TmkActionDue.TmkTrademark.Attorney4ID,
                                            Attorney4Code = d.TmkActionDue.TmkTrademark.Attorney4.AttorneyCode,
                                            Attorney4Name = d.TmkActionDue.TmkTrademark.Attorney4.AttorneyName,
                                            Attorney5ID = d.TmkActionDue.TmkTrademark.Attorney5ID,
                                            Attorney5Code = d.TmkActionDue.TmkTrademark.Attorney5.AttorneyCode,
                                            Attorney5Name = d.TmkActionDue.TmkTrademark.Attorney5.AttorneyName,
                                        })
                                        .AsEnumerable()
                                        .SelectMany(d => new List<AttorneyCaseStatusViewModel>()
                                        {
                                            new AttorneyCaseStatusViewModel()
                                            {
                                                Category = d.Attorney1Name,
                                                Group = d.Country == "US" ? "US" : "FOREIGN",
                                                Value = d.Attorney1ID ?? 0,
                                                Id = d.DDId,
                                                LegendOrder = 1,
                                                Color = d.Attorney1Code
                                            },
                                            new AttorneyCaseStatusViewModel()
                                            {
                                                Category = d.Attorney2Name,
                                                Group = d.Country == "US" ? "US" : "FOREIGN",
                                                Value = d.Attorney2ID ?? 0,
                                                Id = d.DDId,
                                                LegendOrder = 2,
                                                Color = d.Attorney2Code
                                            },
                                            new AttorneyCaseStatusViewModel()
                                            {
                                                Category = d.Attorney3Name,
                                                Group = d.Country == "US" ? "US" : "FOREIGN",
                                                Value = d.Attorney3ID ?? 0,
                                                Id = d.DDId,
                                                LegendOrder = 3,
                                                Color = d.Attorney3Code
                                            },
                                            new AttorneyCaseStatusViewModel()
                                            {
                                                Category = d.Attorney4Name,
                                                Group = d.Country == "US" ? "US" : "FOREIGN",
                                                Value = d.Attorney4ID ?? 0,
                                                Id = d.DDId,
                                                LegendOrder = 4,
                                                Color = d.Attorney4Code
                                            },
                                            new AttorneyCaseStatusViewModel()
                                            {
                                                Category = d.Attorney5Name,
                                                Group = d.Country == "US" ? "US" : "FOREIGN",
                                                Value = d.Attorney5ID ?? 0,
                                                Id = d.DDId,
                                                LegendOrder = 5,
                                                Color = d.Attorney5Code
                                            }
                                        })
                                        .Where(d => !string.IsNullOrEmpty(d.Category) && (!attyFilter.Any() || attyFilter.Contains((int)d.Value)) && (!attyPosFilter.Any() || attyPosFilter.Contains((int)d.LegendOrder)))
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
                    return null;
                }
            }
            else
            {
                try
                {
                    var data = await _dueDateService.QueryableList
                                        .Where(d => d.DateTaken == null
                                                    && d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.ActiveSwitch
                                                    && (
                                                        (!attyPosFilter.Any() &&
                                                                (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney1ID ?? 0)
                                                                                   || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney2ID ?? 0)
                                                                                   || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney3ID ?? 0)
                                                                                   || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney4ID ?? 0)
                                                                                   || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney5ID ?? 0))
                                                             ) ||
                                                            (attyPosFilter.Contains(1) && d.TmkActionDue.TmkTrademark.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney1ID ?? 0))) ||
                                                            (attyPosFilter.Contains(2) && d.TmkActionDue.TmkTrademark.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney2ID ?? 0))) ||
                                                            (attyPosFilter.Contains(3) && d.TmkActionDue.TmkTrademark.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney3ID ?? 0))) ||
                                                            (attyPosFilter.Contains(4) && d.TmkActionDue.TmkTrademark.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney4ID ?? 0))) ||
                                                            (attyPosFilter.Contains(5) && d.TmkActionDue.TmkTrademark.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney5ID ?? 0)))
                                                       )
                                                    && (!statusFilter.Any() || statusFilter.Contains(d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.TrademarkStatusId))
                                                    && (!clientFilter.Any() || clientFilter.Contains(d.TmkActionDue.TmkTrademark.Client.ClientID))
                                                    && (!showOfficeAtions || d.TmkActionDue.IsOfficeAction)
                                                )                                        
                                        .Select(t => new TmkAttyCaseLoadExportViewModel()
                                        {
                                            CaseNumber = t.TmkActionDue.TmkTrademark.CaseNumber,
                                            Country = t.TmkActionDue.TmkTrademark.Country,
                                            SubCase = t.TmkActionDue.TmkTrademark.SubCase,
                                            CaseType = t.TmkActionDue.TmkTrademark.CaseType,
                                            MarkType = t.TmkActionDue.TmkTrademark.MarkType,
                                            TrademarkName = t.TmkActionDue.TmkTrademark.TrademarkName,
                                            Status = t.TmkActionDue.TmkTrademark.TrademarkStatus,
                                            AppNumber = t.TmkActionDue.TmkTrademark.AppNumber,
                                            FilDate = t.TmkActionDue.TmkTrademark.FilDate,
                                            PubNumber = t.TmkActionDue.TmkTrademark.PubNumber,
                                            PubDate = t.TmkActionDue.TmkTrademark.PubDate,
                                            RegNumber = t.TmkActionDue.TmkTrademark.RegNumber,
                                            RegDate = t.TmkActionDue.TmkTrademark.RegDate,
                                            ActionType = t.TmkActionDue.ActionType,
                                            BaseDate = t.TmkActionDue.BaseDate,
                                            ActionDue = t.ActionDue,
                                            DueDate = t.DueDate,
                                            Indicator = t.Indicator,
                                            Attorney1Code = t.TmkActionDue.TmkTrademark.Attorney1.AttorneyCode,
                                            Attorney1Name = t.TmkActionDue.TmkTrademark.Attorney1.AttorneyName,
                                            Attorney2Code = t.TmkActionDue.TmkTrademark.Attorney2.AttorneyCode,
                                            Attorney2Name = t.TmkActionDue.TmkTrademark.Attorney2.AttorneyName,
                                            Attorney3Code = t.TmkActionDue.TmkTrademark.Attorney3.AttorneyCode,
                                            Attorney3Name = t.TmkActionDue.TmkTrademark.Attorney3.AttorneyName,
                                            Attorney4Code = t.TmkActionDue.TmkTrademark.Attorney4.AttorneyCode,
                                            Attorney4Name = t.TmkActionDue.TmkTrademark.Attorney4.AttorneyName,
                                            Attorney5Code = t.TmkActionDue.TmkTrademark.Attorney5.AttorneyCode,
                                            Attorney5Name = t.TmkActionDue.TmkTrademark.Attorney5.AttorneyName,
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

        public async Task<IEnumerable<object>> RenewalTrademarks(UserWidgetViewModel widget)
        {
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var attyPosFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var monthStart = new DateTime(DateTime.Now.Year, DateTime.Now.Month, 1);
            var monthEnd = monthStart.AddMonths(1).AddDays(-1);

            if (!widget.IsExport)
            {
                try
                {
                    var data = await _trademarkService.TmkTrademarks
                                       .Where(tmk =>
                                           (tmk.TmkTrademarkStatus.ActiveSwitch == true && ((DateTime)tmk.NextRenewalDate).Date >= monthStart && ((DateTime)tmk.NextRenewalDate).Date <= monthEnd) &&
                                           (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0)) &&
                                           ((!attyPosFilter.Any() &&
                                                   (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney1ID ?? 0)
                                                                       || attyFilter.Contains(tmk.Attorney2ID ?? 0)
                                                                       || attyFilter.Contains(tmk.Attorney3ID ?? 0)
                                                                       || attyFilter.Contains(tmk.Attorney4ID ?? 0)
                                                                       || attyFilter.Contains(tmk.Attorney5ID ?? 0)
                                                                          )) ||
                                           (attyPosFilter.Contains(1) && tmk.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney1ID ?? 0))) ||
                                           (attyPosFilter.Contains(2) && tmk.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney2ID ?? 0))) ||
                                           (attyPosFilter.Contains(3) && tmk.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney3ID ?? 0))) ||
                                           (attyPosFilter.Contains(4) && tmk.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney4ID ?? 0))) ||
                                           (attyPosFilter.Contains(5) && tmk.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney5ID ?? 0))))
                                       )
                                       .Select(t => new CaseListViewModel()
                                       {
                                           Id = t.TmkId,
                                           IdType = "TmkTrademark",
                                           System = "Trademark",
                                           CaseNumber = t.CaseNumber,
                                           Country = t.Country,
                                           SubCase = t.SubCase,
                                           Title = t.TrademarkName,
                                           DueDate = t.NextRenewalDate
                                       })
                                       .OrderBy(t => t.DueDate)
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
                    var data = await _trademarkService.TmkTrademarks
                                       .Where(tmk =>
                                           (tmk.TmkTrademarkStatus.ActiveSwitch == true && ((DateTime)tmk.NextRenewalDate).Date >= monthStart && ((DateTime)tmk.NextRenewalDate).Date <= monthEnd) &&
                                           (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0)) &&
                                           ((!attyPosFilter.Any() &&
                                                   (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney1ID ?? 0)
                                                                       || attyFilter.Contains(tmk.Attorney2ID ?? 0)
                                                                       || attyFilter.Contains(tmk.Attorney3ID ?? 0)
                                                                       || attyFilter.Contains(tmk.Attorney4ID ?? 0)
                                                                       || attyFilter.Contains(tmk.Attorney5ID ?? 0)
                                                                          )) ||
                                           (attyPosFilter.Contains(1) && tmk.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney1ID ?? 0))) ||
                                           (attyPosFilter.Contains(2) && tmk.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney2ID ?? 0))) ||
                                           (attyPosFilter.Contains(3) && tmk.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney3ID ?? 0))) ||
                                           (attyPosFilter.Contains(4) && tmk.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney4ID ?? 0))) ||
                                           (attyPosFilter.Contains(5) && tmk.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(tmk.Attorney5ID ?? 0))))
                                       )
                                       .Select(t => new TmkPortfolioByStatusExportViewModel()
                                       {
                                           CaseNumber = t.CaseNumber,
                                           Country = t.Country,
                                           SubCase = t.SubCase,
                                           CaseType = t.CaseType,
                                           MarkType = t.MarkType,
                                           TrademarkName = t.TrademarkName,
                                           Status = t.TrademarkStatus,
                                           AppNumber = t.AppNumber,
                                           FilDate = t.FilDate,
                                           PubNumber = t.PubNumber,
                                           PubDate = t.PubDate,
                                           RegNumber = t.RegNumber,
                                           RegDate = t.RegDate,
                                           NextRenewalDate = t.NextRenewalDate,
                                           LastRenewalDate = t.LastRenewalDate
                                       })
                                       .OrderBy(t => t.NextRenewalDate)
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

        public async Task<IEnumerable<object>> PortfolioByStatus(UserWidgetViewModel widget)
        {
            var explode = widget.CPiUserWidget.GetSetting<string>("Explode") ?? "";
            var activeSwitch = widget.CPiUserWidget.GetSetting<int?>("ActiveSwitch");
            var includeInactive = activeSwitch == null ? false : (activeSwitch == -1);            
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var trademarks = _trademarkService.TmkTrademarks.Where(t => (includeInactive || t.TmkTrademarkStatus.ActiveSwitch == true) 
                                                                    && (!clientFilter.Any() || clientFilter.Contains(t.Client.ClientID))
                                                                );

            if (!widget.IsExport)
            {
                try
                {
                    var data = await trademarks.GroupBy(ca => ca.TrademarkStatus)
                                            .Select(g => new ChartDTO()
                                            {
                                                Category = g.Key,
                                                Value = Decimal.Round(Convert.ToDecimal(g.Count() * 100.00) / Convert.ToDecimal(trademarks.Count()), 2),
                                                //Explode = g.Key == explode
                                                //DOES NOT WORK ^^^
                                                //EF TRANSLATES IT TO:
                                                //  CASE
                                                //      WHEN[ca].[ApplicationStatus] AS[Key] = @__explode_0
                                                //      THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT)
                                                //  END AS[Explode]
                                                Explode = g.First().TrademarkStatus == explode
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
                    var data = await trademarks.Select(t => new TmkPortfolioByStatusExportViewModel()
                    {
                        CaseNumber = t.CaseNumber,
                        Country = t.Country,
                        SubCase = t.SubCase,
                        CaseType = t.CaseType,
                        MarkType = t.MarkType,
                        TrademarkName = t.TrademarkName,
                        Status = t.TrademarkStatus,
                        AppNumber = t.AppNumber,
                        FilDate = t.FilDate,
                        PubNumber = t.PubNumber,
                        PubDate = t.PubDate,
                        RegNumber = t.RegNumber,
                        RegDate = t.RegDate,
                        NextRenewalDate = t.NextRenewalDate,
                        LastRenewalDate = t.LastRenewalDate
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

        public async Task<IEnumerable<object>> PortfolioByCountry(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            if (!widget.IsExport)
            {
                try
                {
                    return await _trademarkService.TmkTrademarks
                                            .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true
                                                    && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                    )
                                            .GroupBy(grp => grp.Country)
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
                    return await _trademarkService.TmkTrademarks
                                            .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true
                                                    && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                    )
                                            .Select(t => new TmkPortfolioByStatusExportViewModel()
                                            {
                                                CaseNumber = t.CaseNumber,
                                                Country = t.Country,
                                                SubCase = t.SubCase,
                                                CaseType = t.CaseType,
                                                MarkType = t.MarkType,
                                                TrademarkName = t.TrademarkName,
                                                Status = t.TrademarkStatus,
                                                AppNumber = t.AppNumber,
                                                FilDate = t.FilDate,
                                                PubNumber = t.PubNumber,
                                                PubDate = t.PubDate,
                                                RegNumber = t.RegNumber,
                                                RegDate = t.RegDate,
                                                NextRenewalDate = t.NextRenewalDate,
                                                LastRenewalDate = t.LastRenewalDate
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

        public async Task<IEnumerable<object>> PortfolioByClient(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            if (!widget.IsExport)
            {
                try
                {
                    //Must have client filter since there are too many clients in db                
                    var data = await _trademarkService.TmkTrademarks
                                                .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true
                                                        && (clientFilter.Any() && clientFilter.Contains(tmk.Client.ClientID))
                                                        )
                                                .GroupBy(grp => grp.Client.ClientCode)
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
                    //Must have client filter since there are too many clients in db                
                    var data = await _trademarkService.TmkTrademarks
                                                .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true
                                                        && (clientFilter.Any() && clientFilter.Contains(tmk.Client.ClientID))
                                                        )
                                                .Select(t => new TmkPortfolioByStatusExportViewModel()
                                                {
                                                    CaseNumber = t.CaseNumber,
                                                    Country = t.Country,
                                                    SubCase = t.SubCase,
                                                    CaseType = t.CaseType,
                                                    MarkType = t.MarkType,
                                                    TrademarkName = t.TrademarkName,
                                                    Status = t.TrademarkStatus,
                                                    AppNumber = t.AppNumber,
                                                    FilDate = t.FilDate,
                                                    PubNumber = t.PubNumber,
                                                    PubDate = t.PubDate,
                                                    RegNumber = t.RegNumber,
                                                    RegDate = t.RegDate,
                                                    NextRenewalDate = t.NextRenewalDate,
                                                    LastRenewalDate = t.LastRenewalDate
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

        public async Task<IEnumerable<ChartDTO>> PortfolioByClass(UserWidgetViewModel widget)
        {            
            var classes = widget.CPiUserWidget.GetSetting<JArray>("Classes");
            var classFilter = classes == null ? new List<int>() : classes.Select(a => (int)a).ToList();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            try
            {
                var data = await _trademarkService.QueryableChildList<TmkTrademarkClass>()
                                        .Where(cl => cl.TmkTrademark.TmkTrademarkStatus.ActiveSwitch == true
                                            && (!classFilter.Any() || classFilter.Contains(cl.ClassId))
                                            && (!clientFilter.Any() || clientFilter.Contains(cl.TmkTrademark.Client.ClientID))
                                        )
                                        .GroupBy(tmk => tmk.TmkStandardGood.Class)
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key,
                                            Value = g.Count(),
                                            Group = "",
                                            Color = "",
                                            Explode = false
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

        public async Task<IEnumerable<object>> PortfolioByMarkType(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            if (!widget.IsExport)
            {
                try
                {
                    var markTypes = await _markTypeService.QueryableList.Select(m => new { m.MarkType, m.Description }).ToListAsync();
                    var data = await _trademarkService.TmkTrademarks
                                            .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true
                                                    && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                    && !string.IsNullOrEmpty(tmk.MarkType))
                                            .GroupBy(grp => grp.MarkType)
                                            .Select(g => new ChartDTO()
                                            {
                                                Category = g.Key,                                                
                                                Value = g.Count()
                                            })                                            
                                            .ToListAsync();
                    data.ForEach(d => d.Group = markTypes.Where(m => m.MarkType.ToLower() == d.Category.ToLower()).Select(m => m.Description).FirstOrDefault());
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
                    return await _trademarkService.TmkTrademarks
                                            .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true
                                                    && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                    && !string.IsNullOrEmpty(tmk.MarkType)
                                                    )
                                            .Select(t => new TmkPortfolioByStatusExportViewModel()
                                            {
                                                CaseNumber = t.CaseNumber,
                                                Country = t.Country,
                                                SubCase = t.SubCase,
                                                CaseType = t.CaseType,
                                                MarkType = t.MarkType,
                                                TrademarkName = t.TrademarkName,
                                                Status = t.TrademarkStatus,
                                                AppNumber = t.AppNumber,
                                                FilDate = t.FilDate,
                                                PubNumber = t.PubNumber,
                                                PubDate = t.PubDate,
                                                RegNumber = t.RegNumber,
                                                RegDate = t.RegDate,
                                                NextRenewalDate = t.NextRenewalDate,
                                                LastRenewalDate = t.LastRenewalDate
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

        public async Task<IEnumerable<WorldwideCoverageViewModel>> TmkCoverage(UserWidgetViewModel widget)
        {            
            var settings = widget.CPiUserWidget.GetSetting();
            var trademarkNames = widget.CPiUserWidget.GetSetting<JArray>("TrademarkNames");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            
            var data = new List<WorldwideCoverageViewModel>();

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                var trademarkNameFilter = trademarkNames == null ? new List<int>() : trademarkNames.Select(a => (int)a).ToList();
                var trademarkNameList = new List<string>();
                trademarkNameList = await _trademarkService.TmkTrademarks
                    .Where(t => trademarkNameFilter.Contains(t.TmkId))
                    .Select(t => t.TrademarkName)
                    .ToListAsync();

                data = await _trademarkService.TmkTrademarks
                    .Where(a => a.TmkTrademarkStatus.ActiveSwitch == true 
                            && (a.RegDate != null || (a.RegNumber != "" && a.RegNumber != null))
                            && (!trademarkNameFilter.Any() || trademarkNameList.Contains(a.TrademarkName))
                            && (!clientFilter.Any() || clientFilter.Contains(a.Client.ClientID))
                            )
                    .GroupBy(c => new { Longitude = (double?)c.TmkCountry.Longitude, Latitude = (double?)c.TmkCountry.Latitude, c.Country, c.TmkCountry.CountryName })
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

        public async Task<IEnumerable<AttorneyCaseStatusViewModel>> AgentCaseStatus(UserWidgetViewModel widget)
        {
            var agentCodes = widget.CPiUserWidget.GetSetting<JArray>("Agents");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            try
            {
                var agentFilter = agentCodes == null ? new List<int>() : agentCodes.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var data = _trademarkService.TmkTrademarks
                                    //USER HAS TO FILTER AGENT CODES
                                    //.Where(tmk => !agentFilter.Any() || agentFilter.Contains(tmk.AgentID ?? 0))
                                    .Where(tmk => agentFilter.Contains(tmk.AgentID ?? 0)
                                            && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                        )
                                    .Select(tmk => new
                                    {
                                        tmk.Agent.AgentCode,
                                        tmk.Agent.AgentName,
                                        tmk.TrademarkStatus,
                                        tmk.FilDate,
                                        tmk.AppNumber,
                                        tmk.RegDate,
                                        tmk.RegNumber,
                                        tmk.TmkTrademarkStatus.ActiveSwitch
                                    })
                                    .AsEnumerable()
                                    .SelectMany(tmk => new List<AttorneyCaseStatusViewModel>()
                                    {
                                        new AttorneyCaseStatusViewModel()
                                        {
                                            Category = tmk.AgentName,
                                            Group = tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                    (
                                                        (
                                                            (tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.ActiveSwitch
                                                        ) ? "Pending" :
                                                        (
                                                            (
                                                                (tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.ActiveSwitch
                                                            ) ? "Registered" :
                                                                (!tmk.ActiveSwitch ? "Inactive" : null)
                                                        )
                                                    ),
                                            Color = tmk.AgentCode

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
                                        LegendOrder = g.Key.Group == "Registered" ? 1 : (g.Key.Group == "Pending" ? 2 : (g.Key.Group == "Not Filed" ? 3 : (g.Key.Group == "Inactive" ? 4 : 0)))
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

        public async Task<IEnumerable<ChartDTO>> CostYearToDate(UserWidgetViewModel widget)
        {
            var tmkSettings = await _tmkSettings.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var costtypes = widget.CPiUserWidget.GetSetting<JArray>("CostTypes");

            var today = DateTime.Today;
            var firstDay = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();
            if (!string.IsNullOrEmpty(tmkSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(tmkSettings.FiscalCalendarYearEnd))
            {
                firstDay = DateTime.ParseExact(tmkSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(tmkSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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


                var costTrackings = _costTrackingService.QueryableList
                                    .Where(c => c.InvoiceAmount > 0 && c.InvoiceDate >= firstDay && c.InvoiceDate <= today
                                        && (!clientFilter.Any() || clientFilter.Contains(c.TmkTrademark.ClientID ?? 0))
                                        && (!countryFilter.Any() || countryFilter.Contains(c.TmkTrademark.TmkCountry.CountryID))
                                        && (!costtypeFilter.Any() || costtypeFilter.Contains(c.TmkCostType.CostTypeId))
                                    );
                var totalCost = costTrackings.Sum(c => c.InvoiceAmount);
                var data = await costTrackings
                                    .GroupBy(grp => new { CostType = grp.CostType })
                                    .Select(t => new ChartDTO()
                                    {
                                        Category = t.Key.CostType,
                                        Value = Decimal.Round(Convert.ToDecimal((Double)t.Sum(c => c.InvoiceAmount) * 100.00) / totalCost, 2),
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

        public async Task<ChartDTO> CountryLawInfo(UserWidgetViewModel widget)
        {
            var tmkSettings = await _tmkSettings.GetSetting();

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
                var fileNameFormat = tmkSettings.CountryLawDocTemplate ?? "year_quarter_TmkR9.pdf";
                fileNameFormat = fileNameFormat.Replace("year", data.Group);
                fileNameFormat = fileNameFormat.Replace("quarter", data.Category);
                var docURL = tmkSettings.CountryLawUpdateURL + fileNameFormat;

                return new ChartDTO() { Group = countryLawInfo, Category = docURL, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };

            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }

        }

        public async Task<ChartDTO> AverageDaysFilingToPublication(UserWidgetViewModel widget)
        {
            var settings = await _tmkSettings.GetSetting();
            var country = widget.CPiUserWidget.GetSetting<string>("Country") ?? settings.HomeCountry;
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

                var trademarks = _trademarkService.TmkTrademarks.Where(tmk => tmk.FilDate != null && tmk.PubDate != null && tmk.Country == country
                                                && (!agentFilter.Any() || agentFilter.Contains(tmk.AgentID ?? 0))                                                
                                                && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                            );
                
                count = (int)trademarks.Select(d => new
                                    {
                                        d.FilDate,
                                        d.PubDate,
                                        Atty1Name = d.Attorney1 != null ? d.Attorney1.AttorneyName : "",
                                        Atty1Code = d.Attorney1 != null ? d.Attorney1.AttorneyCode : "",
                                        Atty1ID = d.Attorney1ID,
                                        Atty2Name = d.Attorney2 != null ? d.Attorney2.AttorneyName : "",
                                        Atty2Code = d.Attorney2 != null ? d.Attorney2.AttorneyCode : "",
                                        Atty2ID = d.Attorney2ID,
                                        Atty3Name = d.Attorney3 != null ? d.Attorney3.AttorneyName : "",
                                        Atty3Code = d.Attorney3 != null ? d.Attorney3.AttorneyCode : "",
                                        Atty3ID = d.Attorney3ID,
                                        Atty4Name = d.Attorney4 != null ? d.Attorney4.AttorneyName : "",
                                        Atty4Code = d.Attorney4 != null ? d.Attorney4.AttorneyCode : "",
                                        Atty4ID = d.Attorney4ID,
                                        Atty5Name = d.Attorney5 != null ? d.Attorney5.AttorneyName : "",
                                        Atty5Code = d.Attorney5 != null ? d.Attorney5.AttorneyCode : "",
                                        Atty5ID = d.Attorney5ID
                                    })
                                    .AsEnumerable()
                                    .Where(d => (!attyPositionFilter.Any() &&
                                                            (!attyFilter.Any() || attyFilter.Contains(d.Atty1ID ?? 0)
                                                                                || attyFilter.Contains(d.Atty2ID ?? 0)
                                                                                || attyFilter.Contains(d.Atty3ID ?? 0)
                                                                                || attyFilter.Contains(d.Atty4ID ?? 0)
                                                                                || attyFilter.Contains(d.Atty5ID ?? 0))
                                                    ) ||
                                                    (attyPositionFilter.Contains(1) && d.Atty1ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Atty1ID ?? 0))) ||
                                                    (attyPositionFilter.Contains(2) && d.Atty2ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Atty2ID ?? 0))) ||
                                                    (attyPositionFilter.Contains(3) && d.Atty3ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Atty3ID ?? 0))) ||
                                                    (attyPositionFilter.Contains(4) && d.Atty4ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Atty4ID ?? 0))) ||
                                                    (attyPositionFilter.Contains(5) && d.Atty5ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Atty5ID ?? 0)))
                                    )
                                    .Select(t => ((DateTime)t.FilDate - (DateTime)t.PubDate).TotalDays)
                                    .Average();

            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Average number of days in the " + country, Value = Math.Abs(count), Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<ChartDTO> AverageDaysFilingToIssue(UserWidgetViewModel widget)
        {
            var settings = await _tmkSettings.GetSetting();
            var country = widget.CPiUserWidget.GetSetting<string>("Country") ?? settings.HomeCountry;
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

                var trademarks = _trademarkService.TmkTrademarks.Where(tmk => tmk.FilDate != null && tmk.RegDate != null && tmk.Country == country
                                                && (!agentFilter.Any() || agentFilter.Contains(tmk.AgentID ?? 0))
                                                && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                            );

                count = (int)trademarks.Select(d => new
                                        {
                                            d.FilDate,
                                            d.RegDate,
                                            Atty1Name = d.Attorney1 != null ? d.Attorney1.AttorneyName : "",
                                            Atty1Code = d.Attorney1 != null ? d.Attorney1.AttorneyCode : "",
                                            Atty1ID = d.Attorney1ID,
                                            Atty2Name = d.Attorney2 != null ? d.Attorney2.AttorneyName : "",
                                            Atty2Code = d.Attorney2 != null ? d.Attorney2.AttorneyCode : "",
                                            Atty2ID = d.Attorney2ID,
                                            Atty3Name = d.Attorney3 != null ? d.Attorney3.AttorneyName : "",
                                            Atty3Code = d.Attorney3 != null ? d.Attorney3.AttorneyCode : "",
                                            Atty3ID = d.Attorney3ID,
                                            Atty4Name = d.Attorney4 != null ? d.Attorney4.AttorneyName : "",
                                            Atty4Code = d.Attorney4 != null ? d.Attorney4.AttorneyCode : "",
                                            Atty4ID = d.Attorney4ID,
                                            Atty5Name = d.Attorney5 != null ? d.Attorney5.AttorneyName : "",
                                            Atty5Code = d.Attorney5 != null ? d.Attorney5.AttorneyCode : "",
                                            Atty5ID = d.Attorney5ID
                                        })
                                        .AsEnumerable()
                                        .Where(d => (!attyPositionFilter.Any() &&
                                                                (!attyFilter.Any() || attyFilter.Contains(d.Atty1ID ?? 0)
                                                                                    || attyFilter.Contains(d.Atty2ID ?? 0)
                                                                                    || attyFilter.Contains(d.Atty3ID ?? 0)
                                                                                    || attyFilter.Contains(d.Atty4ID ?? 0)
                                                                                    || attyFilter.Contains(d.Atty5ID ?? 0))
                                                        ) ||
                                                        (attyPositionFilter.Contains(1) && d.Atty1ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Atty1ID ?? 0))) ||
                                                        (attyPositionFilter.Contains(2) && d.Atty2ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Atty2ID ?? 0))) ||
                                                        (attyPositionFilter.Contains(3) && d.Atty3ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Atty3ID ?? 0))) ||
                                                        (attyPositionFilter.Contains(4) && d.Atty4ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Atty4ID ?? 0))) ||
                                                        (attyPositionFilter.Contains(5) && d.Atty5ID != null && (!attyFilter.Any() || attyFilter.Contains(d.Atty5ID ?? 0)))
                                        )
                                        .Average(t => ((DateTime)t.FilDate - (DateTime)t.RegDate).TotalDays);

            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Average number of days in the " + country, Value = Math.Abs(count), Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<IEnumerable<StackedChartViewModel>> OutstandingActionByAttorney(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            bool showOfficeAtions = settings.Property("ShowOfficeActions") != null ? settings["ShowOfficeActions"].Value<bool>() : false;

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

                //GET PAST DUE ACTIONS WITH NO REMINDER INDICATORS  
                var data = await _dueDateService.QueryableList
                                    .Where(d => d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.ActiveSwitch
                                                && d.Indicator.ToLower() != "reminder"
                                                && d.DateTaken == null && d.DueDate < today
                                                && (clientFilter.Count == 0 || clientFilter.Contains(d.TmkActionDue.TmkTrademark.Client.ClientID))
                                                && (!showOfficeAtions || d.TmkActionDue.IsOfficeAction)
                                            )
                                    .Select(t => new {
                                        DDId = t.DDId,
                                        Attorney1ID = t.TmkActionDue.TmkTrademark.Attorney1ID,
                                        Attorney2ID = t.TmkActionDue.TmkTrademark.Attorney2ID,
                                        Attorney3ID = t.TmkActionDue.TmkTrademark.Attorney3ID,
                                        Attorney4ID = t.TmkActionDue.TmkTrademark.Attorney4ID,
                                        Attorney5ID = t.TmkActionDue.TmkTrademark.Attorney5ID,
                                        ResponsibleID = t.TmkActionDue.ResponsibleID,
                                        DueColor = pastDue
                                    })
                                    .ToListAsync();

                //GET ACTIONS DUE THIS WEEK (TODAY TO END OF WEEK)
                data.AddRange(await _dueDateService.QueryableList
                                    .Where(d => d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.ActiveSwitch
                                                && d.DateTaken == null && d.DueDate >= today && d.DueDate <= endDate
                                                && (clientFilter.Count == 0 || clientFilter.Contains(d.TmkActionDue.TmkTrademark.Client.ClientID))
                                                && (!showOfficeAtions || d.TmkActionDue.IsOfficeAction)
                                            )
                                    .Select(t => new {
                                        DDId = t.DDId,
                                        Attorney1ID = t.TmkActionDue.TmkTrademark.Attorney1ID,
                                        Attorney2ID = t.TmkActionDue.TmkTrademark.Attorney2ID,
                                        Attorney3ID = t.TmkActionDue.TmkTrademark.Attorney3ID,
                                        Attorney4ID = t.TmkActionDue.TmkTrademark.Attorney4ID,
                                        Attorney5ID = t.TmkActionDue.TmkTrademark.Attorney5ID,
                                        ResponsibleID = t.TmkActionDue.ResponsibleID,
                                        DueColor = thisWkDue
                                    })
                                    .ToListAsync()
                             );

                //GET ACTIONS DUE NEXT WEEEK
                data.AddRange(await _dueDateService.QueryableList
                                    .Where(d => d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.ActiveSwitch
                                                && d.DateTaken == null && d.DueDate >= nextStartDate
                                                && (clientFilter.Count == 0 || clientFilter.Contains(d.TmkActionDue.TmkTrademark.Client.ClientID))
                                                && (!showOfficeAtions || d.TmkActionDue.IsOfficeAction)
                                            )
                                    .Select(t => new {
                                        DDId = t.DDId,
                                        Attorney1ID = t.TmkActionDue.TmkTrademark.Attorney1ID,
                                        Attorney2ID = t.TmkActionDue.TmkTrademark.Attorney2ID,
                                        Attorney3ID = t.TmkActionDue.TmkTrademark.Attorney3ID,
                                        Attorney4ID = t.TmkActionDue.TmkTrademark.Attorney4ID,
                                        Attorney5ID = t.TmkActionDue.TmkTrademark.Attorney5ID,
                                        ResponsibleID = t.TmkActionDue.ResponsibleID,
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

                foreach (var atty in matched)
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

                var attorneyList = await _attorneyService.QueryableList.ToListAsync();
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
                return null;
            } 
        }

        public async Task<IEnumerable<ChartDTO>> KeyTrademarksByProducts(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            try
            {
                var data = await _trademarkService.QueryableChildList<TmkProduct>()
                                        .Where(a => a.Trademark.TmkTrademarkStatus.ActiveSwitch == true)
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

        public async Task<IEnumerable<ChartDTO>> FilingHistoryByYear(UserWidgetViewModel widget)
        {
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            try
            {
                DateTime today = DateTime.Now.Date;

                var data = await _trademarkService.TmkTrademarks
                    .Where(m => m.FilDate != null
                            && ((DateTime)m.FilDate).Year <= today.Year && ((DateTime)m.FilDate).Year >= (today.Year - 9)
                            && (countryFilter.Count != 0 && countryFilter.Contains(m.TmkCountry.CountryID))
                            && (!clientFilter.Any() || clientFilter.Contains(m.Client.ClientID))
                        )
                    .GroupBy(a => new { a.Country, FilDate = ((DateTime)a.FilDate).Year.ToString() })
                    .OrderBy(g => g.Key.FilDate)
                    .Select(g => new ChartDTO()
                    {
                        Category = g.Key.FilDate,
                        Value = g.Count(),
                        Group = g.Key.Country
                    })
                    .ToListAsync();

                data.AddRange(await _trademarkService.TmkTrademarks
                     .Where(m => m.FilDate != null
                             && ((DateTime)m.FilDate).Year <= today.Year && ((DateTime)m.FilDate).Year >= (today.Year - 9)
                             && (!countryFilter.Contains(m.TmkCountry.CountryID))
                             && (!clientFilter.Any() || clientFilter.Contains(m.Client.ClientID))
                        )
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

        public async Task<IEnumerable<object>> LatestPTOActionDownload(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            string dateRange = settings.Property("DateRange") != null ? settings["DateRange"].Value<string>() : "This month";

            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var documents = widget.CPiUserWidget.GetSetting<JArray>("Documents");

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today;
            DateTime endDate = today;

            switch (dateRange.ToUpper())
            {
                case "THIS WEEK":
                    startDate = today.FirstDayOfWeek();
                    break;

                case "THIS MONTH":
                    startDate = today.FirstDayOfMonth();
                    break;

                case "WITHIN 6 MONTHS":
                    startDate = today.AddMonths(-6).FirstDayOfMonth();
                    break;
            }

            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var attyPosFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var docFilter = documents == null ? new List<string>() : documents.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();

            if (!widget.IsExport)
            {
                try
                {                    
                    var tmkList = await _tlSearchActionService.SearchActions
                                        .Where(tl => tl.BaseDate >= startDate && tl.BaseDate <= endDate
                                                    && tl.TLSearch.Trademark.TmkTrademarkStatus.ActiveSwitch == true
                                                    && (!docFilter.Any() || docFilter.Contains(tl.SearchAction))
                                                    && (
                                                            (!attyPosFilter.Any() &&
                                                                    (!attyFilter.Any() || attyFilter.Contains(tl.TLSearch.Trademark.Attorney1ID ?? 0)
                                                                                       || attyFilter.Contains(tl.TLSearch.Trademark.Attorney2ID ?? 0)
                                                                                       || attyFilter.Contains(tl.TLSearch.Trademark.Attorney3ID ?? 0)
                                                                                       || attyFilter.Contains(tl.TLSearch.Trademark.Attorney4ID ?? 0)
                                                                                       || attyFilter.Contains(tl.TLSearch.Trademark.Attorney5ID ?? 0)
                                                                                       || tl.TLSearch.Trademark.ActionDues.Any(t => attyFilter.Contains(t.ResponsibleID ?? 0))
                                                                    )
                                                             ) ||
                                                            (attyPosFilter.Contains(1) && tl.TLSearch.Trademark.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(tl.TLSearch.Trademark.Attorney1ID ?? 0))) ||
                                                            (attyPosFilter.Contains(2) && tl.TLSearch.Trademark.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(tl.TLSearch.Trademark.Attorney2ID ?? 0))) ||
                                                            (attyPosFilter.Contains(3) && tl.TLSearch.Trademark.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(tl.TLSearch.Trademark.Attorney3ID ?? 0))) ||
                                                            (attyPosFilter.Contains(4) && tl.TLSearch.Trademark.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(tl.TLSearch.Trademark.Attorney4ID ?? 0))) ||
                                                            (attyPosFilter.Contains(5) && tl.TLSearch.Trademark.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(tl.TLSearch.Trademark.Attorney5ID ?? 0))) ||
                                                            (attyPosFilter.Contains(6) && tl.TLSearch.Trademark.ActionDues.Any(t => t.ResponsibleID != null) && (!attyFilter.Any() || tl.TLSearch.Trademark.ActionDues.Any(t => attyFilter.Contains(t.ResponsibleID ?? 0))))
                                                        )
                                                     && (!clientFilter.Any() || clientFilter.Contains(tl.TLSearch.Trademark.ClientID ?? 0))
                                             )
                                        .Select(t => new CaseListViewModel()
                                        {
                                            Id = t.TLSearch.Trademark.TmkId,
                                            IdType = "TmkTrademark",
                                            System = "Trademark",
                                            CaseNumber = t.TLSearch.Trademark.CaseNumber,
                                            Country = t.TLSearch.Trademark.Country,
                                            SubCase = t.TLSearch.Trademark.SubCase,
                                            Title = t.TLSearch.Trademark.TrademarkName,
                                            Action = t.SearchAction
                                        })
                                        .ToListAsync();

                    return tmkList;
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
                    var tmkList = await _tlSearchActionService.SearchActions
                                        .Where(tl => tl.BaseDate >= startDate && tl.BaseDate <= endDate
                                                    && tl.TLSearch.Trademark.TmkTrademarkStatus.ActiveSwitch == true
                                                    && (!docFilter.Any() || docFilter.Contains(tl.SearchAction))
                                                    && (
                                                            (!attyPosFilter.Any() &&
                                                                    (!attyFilter.Any() || attyFilter.Contains(tl.TLSearch.Trademark.Attorney1ID ?? 0)
                                                                                       || attyFilter.Contains(tl.TLSearch.Trademark.Attorney2ID ?? 0)
                                                                                       || attyFilter.Contains(tl.TLSearch.Trademark.Attorney3ID ?? 0)
                                                                                       || attyFilter.Contains(tl.TLSearch.Trademark.Attorney4ID ?? 0)
                                                                                       || attyFilter.Contains(tl.TLSearch.Trademark.Attorney5ID ?? 0)
                                                                                       || tl.TLSearch.Trademark.ActionDues.Any(t => attyFilter.Contains(t.ResponsibleID ?? 0))
                                                                    )
                                                             ) ||
                                                            (attyPosFilter.Contains(1) && tl.TLSearch.Trademark.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(tl.TLSearch.Trademark.Attorney1ID ?? 0))) ||
                                                            (attyPosFilter.Contains(2) && tl.TLSearch.Trademark.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(tl.TLSearch.Trademark.Attorney2ID ?? 0))) ||
                                                            (attyPosFilter.Contains(3) && tl.TLSearch.Trademark.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(tl.TLSearch.Trademark.Attorney3ID ?? 0))) ||
                                                            (attyPosFilter.Contains(4) && tl.TLSearch.Trademark.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(tl.TLSearch.Trademark.Attorney4ID ?? 0))) ||
                                                            (attyPosFilter.Contains(5) && tl.TLSearch.Trademark.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(tl.TLSearch.Trademark.Attorney5ID ?? 0))) ||
                                                            (attyPosFilter.Contains(6) && tl.TLSearch.Trademark.ActionDues.Any(t => t.ResponsibleID != null) && (!attyFilter.Any() || tl.TLSearch.Trademark.ActionDues.Any(t => attyFilter.Contains(t.ResponsibleID ?? 0))))
                                                        )
                                                     && (!clientFilter.Any() || clientFilter.Contains(tl.TLSearch.Trademark.ClientID ?? 0))
                                             )
                                        .Select(t => new PTOTransactionExportViewModel()
                                        {
                                            CaseNumber = t.TLSearch.Trademark.CaseNumber,
                                            Country = t.TLSearch.Trademark.Country,
                                            SubCase = t.TLSearch.Trademark.SubCase,
                                            Status = t.TLSearch.Trademark.TrademarkStatus,
                                            Title = t.TLSearch.Trademark.TrademarkName,
                                            Action = t.SearchAction,
                                            BaseDate = t.BaseDate
                                        })
                                        .ToListAsync();

                    return tmkList;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
            
        }

        public async Task<IEnumerable<AttorneyCaseStatusViewModel>> AverageClassPerApp(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var countries = settings.Property("Countries") != null ? widget.CPiUserWidget.GetSetting<JArray>("Countries") : (JObject.Parse(widget.CPiUserWidget.CPiWidget.Settings))["Countries"].Value<JArray>();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");            

            try
            {
                var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                //Segregate International from National (IN)
                var caseTypeFilter = new List<string>() { "MPR", "IR", "SUP" };
                var InTmkIds = await _trademarkService.TmkTrademarks.Where(tmk => caseTypeFilter.Contains(tmk.CaseType)).Select(tmk => tmk.TmkId).ToListAsync();

                var CLIDCounts = (await _trademarkService.QueryableChildList<TmkTrademarkClass>()
                                                .GroupBy(grp => new { grp.TmkId, grp.TmkTrademark.TmkCountry.CountryID, grp.TmkTrademark.Country, grp.TmkTrademark.ClientID })
                                                .Select(t => new {
                                                    TmkId = t.Key.TmkId,
                                                    ClientID = t.Key.ClientID,
                                                    CountryID = t.Key.CountryID,
                                                    CountryCode = t.Key.Country,
                                                    CLIDCount = t.Count()
                                                })
                                                .ToListAsync())
                                    .Union(
                                    await _trademarkService.TmkTrademarks
                                                .Where(tmk => !tmk.TrademarkClasses.Any())
                                                .Select(tmk => new {
                                                    TmkId = tmk.TmkId,
                                                    ClientID = tmk.ClientID,
                                                    CountryID = tmk.TmkCountry.CountryID,
                                                    CountryCode = tmk.Country,
                                                    CLIDCount = 0
                                                })
                                                .ToListAsync()
                                    ).ToList();
                //INTERNATIONAL                
                var internationalList = CLIDCounts.Where(tmk => (!InTmkIds.Any() || InTmkIds.Contains(tmk.TmkId)) 
                                                                && (!countryFilter.Any() || countryFilter.Contains(tmk.CountryID)) 
                                                                && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                                          )
                                    .GroupBy(grp => new { grp.CountryID, grp.CountryCode })
                                    .Select(tmk => new {
                                        CountryID = tmk.Key.CountryID,
                                        CountryCode = tmk.Key.CountryCode,
                                        TypeOfAvg = "International Average",
                                        AvgNoOfClasses = (decimal)Math.Round(tmk.Average(t => t.CLIDCount)),
                                        LegendOrder = 1
                                    }).OrderBy(o => o.CountryID).ToList();
                //NATIONAL                
                var nationalList = CLIDCounts.Where(tmk => (!InTmkIds.Any() || !InTmkIds.Contains(tmk.TmkId)) 
                                                            && (!countryFilter.Any() || countryFilter.Contains(tmk.CountryID))
                                                            && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                                     )
                                    .GroupBy(grp => new { grp.CountryID, grp.CountryCode })
                                    .Select(tmk => new {
                                        CountryID = tmk.Key.CountryID,
                                        CountryCode = tmk.Key.CountryCode,
                                        TypeOfAvg = "National Average",
                                        AvgNoOfClasses = (decimal)Math.Round(tmk.Average(t => t.CLIDCount)),
                                        LegendOrder = 2
                                    }).OrderBy(o => o.CountryID).ToList();
                var data = internationalList.Union(nationalList)
                                        .Select(t => new AttorneyCaseStatusViewModel()
                                        {
                                            Category = t.CountryCode,
                                            Group = t.TypeOfAvg,
                                            Value = t.AvgNoOfClasses,
                                            LegendOrder = t.LegendOrder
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

        public async Task<IEnumerable<ChartDTO>> TopCountriesActiveMarkCount(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var countries = settings.Property("Countries") != null ? widget.CPiUserWidget.GetSetting<JArray>("Countries") : (JObject.Parse(widget.CPiUserWidget.CPiWidget.Settings))["Countries"].Value<JArray>();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            try
            {
                var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                var activeCount = await _trademarkService.TmkTrademarks
                                                .Where(tmk => ((tmk.RegNumber != null && tmk.RegNumber != "") || tmk.RegDate != null) && tmk.TmkTrademarkStatus.ActiveSwitch
                                                    && tmk.NextRenewalDate >= DateTime.Today
                                                    && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                                )
                                                .GroupBy(grp => grp.Country)
                                                .Select(t => new ChartDTO()
                                                {
                                                    Category = t.Key,
                                                    Group = "Country",
                                                    Value = t.Count()
                                                })
                                                .OrderByDescending(o => o.Value)
                                                .Take(5)
                                                .ToListAsync();

                return activeCount;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<ChartDTO> TotalRenewalCount(UserWidgetViewModel widget)
        {
            var tmkSettings = await _tmkSettings.GetSetting();

            int count = 0;
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            var today = DateTime.Today;
            var yearStart = today.FirstDayOfYear();
            var yearEnd = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(tmkSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(tmkSettings.FiscalCalendarYearEnd))
            {
                yearStart = DateTime.ParseExact(tmkSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                yearEnd = DateTime.ParseExact(tmkSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (yearStart > yearEnd && today <= yearEnd)
                {
                    yearStart = yearStart.AddYears(-1);
                }
                else if (yearStart > yearEnd && today > yearEnd)
                {
                    yearEnd = yearEnd.AddYears(1);
                }
            }

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                
                count = await _trademarkService.TmkTrademarks
                                        .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch
                                                && (tmk.NextRenewalDate >= yearStart && tmk.NextRenewalDate <= yearEnd)
                                                && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                            )
                                        .CountAsync();
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Active Cases", Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<IEnumerable<ChartDTO>> ClassesByCountry(UserWidgetViewModel widget)
        {
            var classes = widget.CPiUserWidget.GetSetting<JArray>("Classes");
            var classFilter = classes == null ? new List<int>() : classes.Select(a => (int)a).ToList();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();            
            var country = widget.CPiUserWidget.GetSetting<string>("Country") ?? "";

            var today = DateTime.Today;
            var yearStart = today.FirstDayOfYear();
            var yearEnd = today.LastDayOfYear();

            try
            {
                var data = await _trademarkService.QueryableChildList<TmkTrademarkClass>()
                                        .Where(cl => cl.TmkTrademark.TmkTrademarkStatus.ActiveSwitch == true
                                            && cl.TmkTrademark.FilDate >= yearStart && cl.TmkTrademark.FilDate <= yearEnd
                                            && (!classFilter.Any() || classFilter.Contains(cl.ClassId))
                                            && (!clientFilter.Any() || clientFilter.Contains(cl.TmkTrademark.Client.ClientID))
                                            && (string.IsNullOrEmpty(country) || country == cl.TmkTrademark.Country)
                                        )
                                        .GroupBy(tmk => new { tmk.TmkStandardGood.Class, tmk.TmkTrademark.TmkCountry.CountryName, tmk.TmkStandardGood.ClassType })
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key.CountryName,
                                            Value = g.Count(),
                                            Group = g.Key.Class + " " + g.Key.ClassType,
                                            Color = "",
                                            Explode = false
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

        public async Task<IEnumerable<ChartDTO>> TrademarksYTDCount(UserWidgetViewModel widget)
        {            
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            
            var today = DateTime.Today;
            var thisYearStart = today.FirstDayOfYear();
            var thisYearEnd = today.LastDayOfYear();
            var lastYearStart = thisYearStart.AddDays(-1).FirstDayOfYear();
            var lastYearEnd = lastYearStart.LastDayOfYear();

            try
            {
                var data = new List<ChartDTO>()
                {
                    new ChartDTO()
                    {
                        Category = _localizer["Filed"],
                        Group = thisYearStart.Year.ToString(),
                        Value = await _trademarkService.TmkTrademarks
                                        .Where(tmk => tmk.FilDate >= thisYearStart && tmk.FilDate <= thisYearEnd
                                                && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                            )
                                        .CountAsync(),
                        Color = "",
                        Explode = false
                    },
                    new ChartDTO()
                    {
                        Category = _localizer["Filed"],
                        Group = lastYearStart.Year.ToString(),
                        Value = await _trademarkService.TmkTrademarks
                                        .Where(tmk => tmk.FilDate >= lastYearStart && tmk.FilDate <= lastYearEnd
                                                && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                            )
                                        .CountAsync(),
                        Color = "",
                        Explode = false
                    },
                    new ChartDTO()
                    {
                        Category = _localizer["Registered"],
                        Group = thisYearStart.Year.ToString(),
                        Value = await _trademarkService.TmkTrademarks
                                        .Where(tmk => tmk.RegDate >= thisYearStart && tmk.RegDate <= thisYearEnd
                                                && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                            )
                                        .CountAsync(),
                        Color = "",
                        Explode = false
                    },
                    new ChartDTO()
                    {
                        Category = _localizer["Registered"],
                        Group = lastYearStart.Year.ToString(),
                        Value = await _trademarkService.TmkTrademarks
                                        .Where(tmk => tmk.RegDate >= lastYearStart && tmk.RegDate <= lastYearEnd
                                                && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                            )
                                        .CountAsync(),
                        Color = "",
                        Explode = false
                    }
                };

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<ChartDTO> TotalPortfolioCount(UserWidgetViewModel widget)
        {
            int count = 0;
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var caseTypes = widget.CPiUserWidget.GetSetting<JArray>("TmkCaseTypes");

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                //Exclude case types
                var caseTypesFilter = caseTypes == null ? new List<int>() : caseTypes.Select(a => (int)a).ToList();

                count = await _trademarkService.TmkTrademarks
                                        .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch
                                                && (!caseTypesFilter.Any() || !caseTypesFilter.Contains(tmk.TmkCaseType.CaseTypeId))
                                                && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                            )
                                        .CountAsync();
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Active Cases", Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<IEnumerable<object>> InactiveCasesByClient(UserWidgetViewModel widget)
        {            
            var inactiveStatuses = widget.CPiUserWidget.GetSetting<JArray>("Statuses");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");

            var inactiveStatusFilter = inactiveStatuses == null ? new List<int>() : inactiveStatuses.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            if (!widget.IsExport)
            {
                try
                {
                    var data = await _trademarkService.TmkTrademarks
                                        .Where(tmk => !tmk.TmkTrademarkStatus.ActiveSwitch && tmk.ClientID != null
                                                && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                && (!inactiveStatusFilter.Any() || inactiveStatusFilter.Contains(tmk.TmkTrademarkStatus.TrademarkStatusId))
                                               )
                                        .GroupBy(grp => new { grp.Client.ClientCode, grp.Client.ClientName, grp.TrademarkStatus })
                                        .Select(g => new AttorneyCaseStatusViewModel()
                                        {
                                            Category = g.Key.ClientName,
                                            Color = g.Key.ClientCode,
                                            Group = g.Key.TrademarkStatus,
                                            Value = g.Count()
                                        })
                                        .Where(d => d.Color != null && d.Color != "")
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
                    var data = await _trademarkService.TmkTrademarks
                                        .Where(tmk => !tmk.TmkTrademarkStatus.ActiveSwitch && tmk.ClientID != null
                                                && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                && (!inactiveStatusFilter.Any() || inactiveStatusFilter.Contains(tmk.TmkTrademarkStatus.TrademarkStatusId))
                                               )
                                        .Select(t => new TmkPortfolioByStatusExportViewModel()
                                        {
                                            CaseNumber = t.CaseNumber,
                                            Country = t.Country,
                                            SubCase = t.SubCase,
                                            CaseType = t.CaseType,
                                            MarkType = t.MarkType,
                                            TrademarkName = t.TrademarkName,
                                            Status = t.TrademarkStatus,
                                            AppNumber = t.AppNumber,
                                            FilDate = t.FilDate,
                                            PubNumber = t.PubNumber,
                                            PubDate = t.PubDate,
                                            RegNumber = t.RegNumber,
                                            RegDate = t.RegDate,
                                            NextRenewalDate = t.NextRenewalDate,
                                            LastRenewalDate = t.LastRenewalDate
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
            var settings = await _tmkSettings.GetSetting();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                var data = await _trademarkService.QueryableChildList<TmkLicensee>()
                                                                .Where(lc => lc.TmkTrademark.TmkTrademarkStatus.ActiveSwitch
                                                                    && (lc.LicenseExpire >= DateTime.Today || lc.LicenseExpire == null)
                                                                    && (!clientFilter.Any() || clientFilter.Contains(lc.TmkTrademark.Client.ClientID))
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

        public async Task<IEnumerable<object>> PortfolioRenewalRate(UserWidgetViewModel widget)
        {
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            DateTime today = DateTime.Now.Date;

            if (!widget.IsExport)
            {
                try
                {
                    var data = await _trademarkService.TmkTrademarks
                        .Where(m => m.LastRenewalDate != null && m.TmkTrademarkStatus.ActiveSwitch == true
                                && ((DateTime)m.LastRenewalDate).Year <= today.Year && ((DateTime)m.LastRenewalDate).Year >= (today.Year - 5)
                                && (!countryFilter.Any() || countryFilter.Contains(m.TmkCountry.CountryID))
                                && (!clientFilter.Any() || clientFilter.Contains(m.Client.ClientID))
                            )
                        .GroupBy(a => new { LastRenewalYear = ((DateTime)a.LastRenewalDate).Year })                        
                        .Select(g => new ChartDTO()
                        {
                            Category = g.Key.LastRenewalYear.ToString(),
                            Value = g.Count()
                        })
                        .OrderBy(g => g.Category)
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
                    var data = await _trademarkService.TmkTrademarks
                        .Where(m => m.LastRenewalDate != null && m.TmkTrademarkStatus.ActiveSwitch == true
                                && ((DateTime)m.LastRenewalDate).Year <= today.Year && ((DateTime)m.LastRenewalDate).Year >= (today.Year - 5)
                                && (!countryFilter.Any() || countryFilter.Contains(m.TmkCountry.CountryID))
                                && (!clientFilter.Any() || clientFilter.Contains(m.Client.ClientID))
                            )
                        .Select(t => new TmkPortfolioByStatusExportViewModel()
                        {
                            CaseNumber = t.CaseNumber,
                            Country = t.Country,
                            SubCase = t.SubCase,
                            CaseType = t.CaseType,
                            MarkType = t.MarkType,
                            TrademarkName = t.TrademarkName,
                            Status = t.TrademarkStatus,
                            AppNumber = t.AppNumber,
                            FilDate = t.FilDate,
                            PubNumber = t.PubNumber,
                            PubDate = t.PubDate,
                            RegNumber = t.RegNumber,
                            RegDate = t.RegDate,
                            NextRenewalDate = t.NextRenewalDate,
                            LastRenewalDate = t.LastRenewalDate
                        })
                        .OrderBy(o => o.LastRenewalDate)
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

        public async Task<IEnumerable<StackedChartViewModel>> AttorneyWorkloadPerMonth(UserWidgetViewModel widget)
        {
            var tmkSettings = await _tmkSettings.GetSetting();
            var isDelegationOn = tmkSettings.IsDelegationOn;

            var settings = widget.CPiUserWidget.GetSetting();

            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var statuses = widget.CPiUserWidget.GetSetting<JArray>("Statuses");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var excludeIndicators = widget.CPiUserWidget.GetSetting<JArray>("ExcludeIndicators");
            var excludeIndicatorFilter = excludeIndicators == null ? new List<string>() : excludeIndicators.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var statusFilter = statuses == null ? new List<int>() : statuses.Select(a => (int)a).ToList();
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var attyPosFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();

            bool showDelegatedActions = settings.Property("ShowDelegatedActions") != null ? settings["ShowDelegatedActions"].Value<bool>() : false;
            bool showInactiveCases = settings.Property("ShowInactiveCases") != null ? settings["ShowInactiveCases"].Value<bool>() : false;
            bool showOfficeAtions = settings.Property("ShowOfficeActions") != null ? settings["ShowOfficeActions"].Value<bool>() : false;

            var today = DateTime.Today;
            var firstDay = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(tmkSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(tmkSettings.FiscalCalendarYearEnd))
            {
                firstDay = DateTime.ParseExact(tmkSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(tmkSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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
                                                && (showInactiveCases || d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.ActiveSwitch)
                                                && (clientFilter.Count == 0 || clientFilter.Contains(d.TmkActionDue.TmkTrademark.Client.ClientID))
                                                && (!showOfficeAtions || d.TmkActionDue.IsOfficeAction)
                                                && (!statusFilter.Any() || statusFilter.Contains(d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.TrademarkStatusId))
                                                && (!countryFilter.Any() || countryFilter.Contains(d.TmkActionDue.TmkTrademark.TmkCountry.CountryID))
                                                && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator))
                                            );

                var data = await dueDates.Select(t => new {
                                        DDId = t.DDId,
                                        Attorney1ID = t.TmkActionDue.TmkTrademark.Attorney1ID,
                                        Attorney2ID = t.TmkActionDue.TmkTrademark.Attorney2ID,
                                        Attorney3ID = t.TmkActionDue.TmkTrademark.Attorney3ID,
                                        Attorney4ID = t.TmkActionDue.TmkTrademark.Attorney4ID,
                                        Attorney5ID = t.TmkActionDue.TmkTrademark.Attorney5ID,
                                        ResponsibleID = t.TmkActionDue.ResponsibleID,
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
                                    .Select(t => new { t.Id, t.LegendOrder, t.DueDate }).Distinct()
                                    .GroupBy(g => new { g.LegendOrder, DueDate = g.DueDate.Value.ToString("MMM"), MonthInt = g.DueDate.Value.Month })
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

                    var attyUserGroup = await _groupManager.CPiUserGroups.Where(d => d.CPiUser.UserType == CPiUserType.Attorney
                                                                            && d.CPiUser.EntityFilterType == CPiEntityType.Attorney
                                                                            && d.CPiUser.CPiUserEntityFilters.Any(ef => filteredAtty.Contains(ef.EntityId))
                                                                        )
                                                                    .Select(d => new
                                                                    {
                                                                        UserId = d.UserId,
                                                                        GroupId = d.GroupId,
                                                                        EntityId = d.CPiUser.CPiUserEntityFilters.Select(ef => ef.EntityId).FirstOrDefault()
                                                                    })
                                                                    .Distinct()
                                                                    .ToListAsync();

                    var filteredDDId = unPivot.Where(t =>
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
                                        .Select(d => d.Id).Distinct().ToList();

                    var userList = attyUser.Select(d => d.UserId).Distinct().ToList();
                    var groupList = attyUserGroup.Select(d => d.GroupId).Distinct().ToList();

                    var delegatedActions = await dueDates
                                            .Where(d => (!filteredDDId.Contains(d.DDId))
                                                && (d.Delegations.Any(de => userList.Contains(de.UserId) || groupList.Contains(de.GroupId ?? 0))
                                                    || d.TmkActionDue.Delegations.Any(ade => userList.Contains(ade.UserId) || groupList.Contains(ade.GroupId ?? 0)))
                                            )
                                            .Select(d => new
                                            {
                                                d.DDId,
                                                d.DueDate,
                                                UserId = d.Delegations.Select(de => de.UserId).FirstOrDefault(),
                                                GroupId = d.Delegations.Select(de => de.GroupId).FirstOrDefault()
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

                    if (filteredData.Count > 0)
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

                        foreach (var atty in filteredAttyCount)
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
                return null;
            }
        }

        public async Task<IEnumerable<object>> NewTrademarkThisYear(UserWidgetViewModel widget)
        {
            var tmkSettings = await _tmkSettings.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var caseTypes = widget.CPiUserWidget.GetSetting<JArray>("TmkCaseTypes");
            var caseTypesFilter = caseTypes == null ? new List<int>() : caseTypes.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var today = DateTime.Today;
            var startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();
            if (!string.IsNullOrEmpty(tmkSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(tmkSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(tmkSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(tmkSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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
                    var trademarks = _trademarkService.TmkTrademarks
                                            .Where(tmk => (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                    && (!caseTypesFilter.Any() || caseTypesFilter.Contains(tmk.TmkCaseType.CaseTypeId))
                                            );

                    var data = new List<ChartDTO>();

                    data.AddRange(await trademarks.Where(tmk => tmk.FilDate >= startDate && tmk.FilDate <= endDate)
                                        .GroupBy(o => new { Country = o.Country, CountryName = o.TmkCountry.CountryName })
                                        .Select(d => new ChartDTO()
                                        {
                                            Category = "Filed",
                                            Group = d.Key.Country,
                                            Color = d.Key.CountryName,
                                            Value = d.Count()
                                        })
                                        .ToListAsync());

                    data.AddRange(await trademarks.Where(tmk => tmk.RegDate >= startDate && tmk.RegDate <= endDate)
                                        .GroupBy(o => new { Country = o.Country, CountryName = o.TmkCountry.CountryName })
                                        .Select(d => new ChartDTO()
                                        {
                                            Category = "Registered",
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
                    return await _trademarkService.TmkTrademarks
                                            .Where(tmk => ((tmk.FilDate >= startDate && tmk.FilDate <= endDate) || (tmk.RegDate >= startDate && tmk.RegDate <= endDate))
                                                    && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                    && (!caseTypesFilter.Any() || caseTypesFilter.Contains(tmk.TmkCaseType.CaseTypeId))
                                            )
                                            .Select(t => new TmkPortfolioByStatusExportViewModel()
                                            {
                                                CaseNumber = t.CaseNumber,
                                                Country = t.Country,
                                                SubCase = t.SubCase,
                                                CaseType = t.CaseType,
                                                MarkType = t.MarkType,
                                                TrademarkName = t.TrademarkName,
                                                Status = t.TrademarkStatus,
                                                AppNumber = t.AppNumber,
                                                FilDate = t.FilDate,
                                                PubNumber = t.PubNumber,
                                                PubDate = t.PubDate,
                                                RegNumber = t.RegNumber,
                                                RegDate = t.RegDate,
                                                NextRenewalDate = t.NextRenewalDate,
                                                LastRenewalDate = t.LastRenewalDate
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

        public async Task<ChartDTO> AverageLifeInYears(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var regions = widget.CPiUserWidget.GetSetting<JArray>("Regions");
            var trademarkNames = widget.CPiUserWidget.GetSetting<JArray>("TrademarkNames");
            var today = DateTime.Now;
            int count = 0;
            try
            {                
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
                
                var trademarkNameFilter = trademarkNames == null ? new List<int>() : trademarkNames.Select(a => (int)a).ToList();
                var trademarkNameList = await _trademarkService.TmkTrademarks.Where(t => trademarkNameFilter.Contains(t.TmkId)).Select(t => t.TrademarkName).ToListAsync();

                var regionFilter = regions == null ? new List<string>() : regions.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).Select(d => d.ToLower()).ToList();
                var tempFilter = _tmkCountryService.QueryableList
                                       .Where(c => (c.TmkCountryAreas != null && c.TmkCountryAreas.Any(ca => ca.Area != null && regionFilter.Contains((ca.Area!.Area ?? "").ToLower()))))
                                       .Select(c => new { Country = c.Country, Area = c.TmkCountryAreas != null ? c.TmkCountryAreas.Select(a => a.Area != null ? a.Area.Area : "") : null })
                                       .AsEnumerable()
                                       .SelectMany(c => c.Area!.Select(a => new { Country = c.Country, Area = a }))
                                       .Where(d => regionFilter.Contains((d.Area ?? "").ToLower()))
                                       .ToList();
                var countryRegionFilter = tempFilter.Select(c => c.Country).Distinct().ToList();

                var temp = await _trademarkService.TmkTrademarks
                                    .Where(tmk => tmk.RegDate != null && (tmk.TmkTrademarkStatus != null && tmk.TmkTrademarkStatus.ActiveSwitch)
                                        && (!countryFilter.Any() || (tmk.TmkCountry != null && countryFilter.Contains(tmk.TmkCountry.CountryID)))
                                        && (!regionFilter.Any() || countryRegionFilter.Contains(tmk.Country))
                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                        && (!trademarkNameFilter.Any() || trademarkNameList.Contains(tmk.TrademarkName))
                                    )
                                    .Select(t => Math.Abs(t.RegDate!.Value.Year - today.Year))
                                    .ToListAsync();

                temp.AddRange(await _trademarkService.TmkTrademarks
                                    .Where(tmk => tmk.RegDate != null && tmk.TrademarkStatusDate != null && tmk.TrademarkStatus != null && tmk.TrademarkStatus.ToLower() == "abandoned"
                                        && (!countryFilter.Any() || (tmk.TmkCountry != null && countryFilter.Contains(tmk.TmkCountry.CountryID)))
                                        && (!regionFilter.Any() || countryRegionFilter.Contains(tmk.Country))
                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                        && (!trademarkNameFilter.Any() || trademarkNameList.Contains(tmk.TrademarkName))
                                    )
                                    .Select(t => Math.Abs(t.RegDate!.Value.Year - t.TrademarkStatusDate!.Value.Year))
                                    .ToListAsync());
                
                if (temp.Count > 0)
                    count = (int)temp.Average();
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Average number of years", Value = Math.Abs(count), Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<ChartDTO> AverageLifeInMonths(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var regions = widget.CPiUserWidget.GetSetting<JArray>("Regions");
            var trademarkNames = widget.CPiUserWidget.GetSetting<JArray>("TrademarkNames");
            var today = DateTime.Now;
            int count = 0;
            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

                var trademarkNameFilter = trademarkNames == null ? new List<int>() : trademarkNames.Select(a => (int)a).ToList();
                var trademarkNameList = await _trademarkService.TmkTrademarks.Where(t => trademarkNameFilter.Contains(t.TmkId)).Select(t => t.TrademarkName).ToListAsync();

                var regionFilter = regions == null ? new List<string>() : regions.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).Select(d => d.ToLower()).ToList();
                var tempFilter = _tmkCountryService.QueryableList
                                       .Where(c => (c.TmkCountryAreas != null && c.TmkCountryAreas.Any(ca => ca.Area != null && regionFilter.Contains((ca.Area!.Area ?? "").ToLower()))))
                                       .Select(c => new { Country = c.Country, Area = c.TmkCountryAreas != null ? c.TmkCountryAreas.Select(a => a.Area != null ? a.Area.Area : "") : null })
                                       .AsEnumerable()
                                       .SelectMany(c => c.Area!.Select(a => new { Country = c.Country, Area = a }))
                                       .Where(d => regionFilter.Contains((d.Area ?? "").ToLower()))
                                       .ToList();
                var countryRegionFilter = tempFilter.Select(c => c.Country).Distinct().ToList();

                var temp = await _trademarkService.TmkTrademarks
                                    .Where(tmk => tmk.RegDate != null && (tmk.TmkTrademarkStatus != null && tmk.TmkTrademarkStatus.ActiveSwitch)
                                        && (!countryFilter.Any() || (tmk.TmkCountry != null && countryFilter.Contains(tmk.TmkCountry.CountryID)))
                                        && (!regionFilter.Any() || countryRegionFilter.Contains(tmk.Country))
                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                        && (!trademarkNameFilter.Any() || trademarkNameList.Contains(tmk.TrademarkName))
                                    )                                    
                                    .Select(t => Math.Abs((t.RegDate!.Value.Month - today.Month) + 12 * (t.RegDate!.Value.Year - today.Year)))
                                    //.Select(t => Math.Abs((t.RegDate!.Value.Subtract(today)).Days/(365.25/12)))
                                    .ToListAsync();

                temp.AddRange(await _trademarkService.TmkTrademarks
                                    .Where(tmk => tmk.RegDate != null && tmk.TrademarkStatusDate != null && tmk.TrademarkStatus != null && tmk.TrademarkStatus.ToLower() == "abandoned"
                                        && (!countryFilter.Any() || (tmk.TmkCountry != null && countryFilter.Contains(tmk.TmkCountry.CountryID)))
                                        && (!regionFilter.Any() || countryRegionFilter.Contains(tmk.Country))
                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                        && (!trademarkNameFilter.Any() || trademarkNameList.Contains(tmk.TrademarkName))
                                    )
                                    .Select(t => Math.Abs((t.RegDate!.Value.Month - t.TrademarkStatusDate!.Value.Month) + 12 * (t.RegDate!.Value.Year - t.TrademarkStatusDate!.Value.Year)))
                                    //.Select(t => Math.Abs((t.RegDate!.Value.Subtract(t.TrademarkStatusDate!.Value)).Days/(365.25/12)))
                                    .ToListAsync());

                if (temp.Count > 0)
                    count = (int)temp.Average();
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Average number of months", Value = Math.Abs(count), Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }
    }    
}
