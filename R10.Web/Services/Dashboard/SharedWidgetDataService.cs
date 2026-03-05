using ActiveQueryBuilder.Core;
using DocumentFormat.OpenXml.Wordprocessing;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Azure;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json.Linq;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Entities.DMS;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Shared;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Core.Interfaces.DMS;
using R10.Core.Interfaces.Patent;
using R10.Core.Interfaces.Shared;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.DashboardViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Linq.Expressions;
using System.Security.Claims;
using System.Text;
using System.Threading.Tasks;

namespace R10.Web.Services
{
    public class SharedWidgetDataService : WidgetDataService, ISharedWidgetDataService
    {
        private readonly IAuthorizationService _authorizationService;
        protected readonly ClaimsPrincipal _user;

        private readonly IInventionService _inventionService;
        private readonly ICountryApplicationService _countryApplicationService;
        private readonly IActionDueService<PatActionDue, PatDueDate> _patActionDueService;
        private readonly IDueDateService<PatActionDue, PatDueDate> _patDueDateService;
        private readonly IParentEntityService<PatCountry, PatAreaCountry> _patCountryService;
        
        private readonly IActionDueService<PatActionDueInv, PatDueDateInv> _patInvActionDueService;
        private readonly IDueDateService<PatActionDueInv, PatDueDateInv> _patInvDueDateService;


        private readonly ITmkTrademarkService _trademarkService;
        private readonly IActionDueService<TmkActionDue, TmkDueDate> _tmkActionDueService;
        private readonly IDueDateService<TmkActionDue, TmkDueDate> _tmkDueDateService;
        private readonly IParentEntityService<TmkCountry, TmkAreaCountry> _tmkCountryService;

        private readonly IGMMatterService _matterService;
        private readonly IActionDueService<GMActionDue, GMDueDate> _gmActionDueService;
        private readonly IDueDateService<GMActionDue, GMDueDate> _gmDueDateService;
        private readonly IParentEntityService<GMCountry, GMAreaCountry> _gmCountryService;
        private readonly IGMMatterCountryService _matterCountryService;

        private readonly IDisclosureService _disclosureService;
        private readonly IActionDueService<DMSActionDue, DMSDueDate> _dmsActionDueService;
        private readonly IDueDateService<DMSActionDue, DMSDueDate> _dmsDueDateService;

        private readonly IAMSDueService _amsDueService;

        private readonly IProductSaleService _productSaleService;
        private readonly IProductService _productService;

        private readonly IMyFavoriteService _myFavoriteService;

        private readonly ILoggerService<ActivityLog> _activityLogger;
        protected readonly IUrlHelper _url;

        private readonly IStringLocalizer<SharedResource> _localizer;

        private readonly ICPiUserGroupManager _groupManager;
        private readonly UserManager<CPiUser> _userManager;

        private readonly ISystemSettings<DefaultSetting> _settings;
        private readonly ISystemSettings<PatSetting> _patSettings;

        public SharedWidgetDataService(
            ICPiDbContext dbContext, 
            IAuthorizationService authorizationService, 
            ClaimsPrincipal user,
            IInventionService inventionService, 
            ICountryApplicationService countryApplicationService, 
            IActionDueService<PatActionDue, PatDueDate> patActionDueService, 
            IDueDateService<PatActionDue, PatDueDate> patDueDateService,
            IParentEntityService<PatCountry, PatAreaCountry> patCountryService,
            IActionDueService<PatActionDueInv, PatDueDateInv> patInvActionDueService,
            IDueDateService<PatActionDueInv, PatDueDateInv> patInvDueDateService,
            ITmkTrademarkService trademarkService, 
            IActionDueService<TmkActionDue, TmkDueDate> tmkActionDueService, 
            IDueDateService<TmkActionDue, TmkDueDate> tmkDueDateService,
            IParentEntityService<TmkCountry, TmkAreaCountry> tmkCountryService,
            IGMMatterService matterService, 
            IActionDueService<GMActionDue, GMDueDate> gmActionDueService, 
            IDueDateService<GMActionDue, GMDueDate> gmDueDateService,
            IParentEntityService<GMCountry, GMAreaCountry> gmCountryService,
            IGMMatterCountryService matterCountryService,
            IDisclosureService disclosureService, 
            IActionDueService<DMSActionDue, DMSDueDate> dmsActionDueService, 
            IDueDateService<DMSActionDue, DMSDueDate> dmsDueDateService,
            IAMSDueService amsDueService,
            IProductSaleService productSaleService,
            IProductService productService,
            IMyFavoriteService myFavoriteService,
            ILoggerService<ActivityLog> activityLogger,
            IUrlHelper url,
            IStringLocalizer<SharedResource> localizer,
            ICPiUserGroupManager groupManager,
            UserManager<CPiUser> userManager,
            ISystemSettings<DefaultSetting> settings,
            ISystemSettings<PatSetting> patSettings
            ) : base(dbContext)
        {
            _authorizationService = authorizationService;
            _user = user;

            _inventionService = inventionService;
            _countryApplicationService = countryApplicationService;
            _patActionDueService = patActionDueService;
            _patDueDateService = patDueDateService;
            _patCountryService = patCountryService;
            _patInvActionDueService = patInvActionDueService;
            _patInvDueDateService = patInvDueDateService;

            _trademarkService = trademarkService;
            _tmkActionDueService = tmkActionDueService;
            _tmkDueDateService = tmkDueDateService;
            _tmkCountryService = tmkCountryService;

            _matterService = matterService;
            _gmActionDueService = gmActionDueService;
            _gmDueDateService = gmDueDateService;
            _gmCountryService = gmCountryService;
            _matterCountryService = matterCountryService;

            _disclosureService = disclosureService;
            _dmsActionDueService = dmsActionDueService;
            _dmsDueDateService = dmsDueDateService;

            _amsDueService = amsDueService;

            _productSaleService = productSaleService;
            _productService = productService;

            _myFavoriteService = myFavoriteService;

            _activityLogger = activityLogger;
            _url = url;

            _localizer = localizer;

            _groupManager = groupManager;
            _userManager = userManager;

            _settings = settings;
            _patSettings = patSettings;
        }

        private Expression<Func<AMSDue, bool>> GetClientFilterExpression(List<int> clientFilter)
        {
            if (_user.IsAMSIntegrated())
                return d => (clientFilter.Count == 0 || clientFilter.Contains(d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientID : d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.ClientID ?? 0 : 0));
            else
                return d => (clientFilter.Count == 0 || clientFilter.Contains(d.AMSMain.Client.ClientID));
        }

        public async Task<IEnumerable<object>> CasesUpdateToday(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            bool showPatent = settings.Property("ShowPatent") != null ? (settings["ShowPatent"] ?? true).Value<bool>() : true;
            bool showTrademark = settings.Property("ShowTrademark") != null ? (settings["ShowTrademark"] ?? true).Value<bool>() : true;
            bool showGenMatter = settings.Property("ShowGenMatter") != null ? (settings["ShowGenMatter"] ?? true).Value<bool>() : true;

            var policies = widget.CPiUserWidget.CPiWidget.Policy.Split(',').ToList().Select(p => p.Trim());
            var patPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Patent.ToUpper()));
            if (!string.IsNullOrEmpty(patPolicy) && showPatent)
                showPatent = (await _authorizationService.AuthorizeAsync(_user, patPolicy)).Succeeded;

            var tmkPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Trademark.ToUpper()));
            if (!string.IsNullOrEmpty(tmkPolicy) && showTrademark)
                showTrademark = (await _authorizationService.AuthorizeAsync(_user, tmkPolicy)).Succeeded;

            var gmPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.GeneralMatter.ToUpper()));
            if (!string.IsNullOrEmpty(gmPolicy) && showGenMatter)
                showGenMatter = (await _authorizationService.AuthorizeAsync(_user, gmPolicy)).Succeeded;

            var updatedBys = widget.CPiUserWidget.GetSetting<JArray>("UpdatedBy");
            var updatedByFilter = updatedBys == null ? new List<string>() : updatedBys.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).ToList();

            List<CaseListViewModel> data = new List<CaseListViewModel>();
            List<SharedCaseListViewModel> exportData = new List<SharedCaseListViewModel>();

            if (!widget.IsExport)
            {
                try
                {
                    if (showPatent)
                    {
                        var inventions = await _inventionService.QueryableList
                                                    .Where(i => i.LastUpdate != null && ((DateTime)i.LastUpdate).Date == DateTime.Now.Date 
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(i.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(i.ClientID ?? 0))
                                                    )
                                                    .Select(i => new CaseListViewModel()
                                                    {
                                                        Id = i.InvId,
                                                        IdType = "Invention",
                                                        System = "Patent",
                                                        CaseNumber = i.CaseNumber,
                                                        Title = i.InvTitle,
                                                        IsNew = i.DateCreated == i.LastUpdate ? 1 : 0
                                                    }).ToListAsync();

                        var applications = await _countryApplicationService.CountryApplications
                                                    .Where(ca => ca.LastUpdate != null && ((DateTime)ca.LastUpdate).Date == DateTime.Now.Date 
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(ca.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention!.ClientID ?? 0))
                                                    )
                                                    .Select(ca => new CaseListViewModel()
                                                    {
                                                        Id = ca.AppId,
                                                        IdType = "CountryApplication",
                                                        System = "Patent",
                                                        CaseNumber = ca.CaseNumber,
                                                        Title = ca.AppTitle,
                                                        IsNew = ca.DateCreated == ca.LastUpdate ? 1 : 0,
                                                        Country = ca.Country,
                                                        SubCase = ca.SubCase,
                                                        Status = ca.ApplicationStatus
                                                    }).ToListAsync();

                        var patActions = await _patActionDueService.QueryableList
                                                    .Where(a => a.LastUpdate != null && ((DateTime)a.LastUpdate).Date == DateTime.Now.Date 
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(a.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(a.CountryApplication!.Invention!.ClientID ?? 0))
                                                    )
                                                    .Select(a => new CaseListViewModel()
                                                    {
                                                        Id = a.ActId,
                                                        IdType = "ActionDue",
                                                        System = "Patent",
                                                        CaseNumber = a.CaseNumber,
                                                        Title = a.ActionType,
                                                        IsNew = a.DateCreated == a.LastUpdate ? 1 : 0,
                                                        Country = a.Country,
                                                        SubCase = a.SubCase
                                                    }).ToListAsync();

                        data.AddRange(inventions);
                        data.AddRange(applications);
                        data.AddRange(patActions);

                        if (patSettings.IsInventionActionOn)
                        {
                            data.AddRange(await _patInvActionDueService.QueryableList
                                                    .Where(a => a.LastUpdate != null && ((DateTime)a.LastUpdate).Date == DateTime.Now.Date
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(a.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(a.Invention!.ClientID ?? 0))
                                                    )
                                                    .Select(a => new CaseListViewModel()
                                                    {
                                                        Id = a.ActId,
                                                        IdType = "ActionDueInv",
                                                        System = "Patent",
                                                        CaseNumber = a.CaseNumber,
                                                        Title = a.ActionType,
                                                        IsNew = a.DateCreated == a.LastUpdate ? 1 : 0,
                                                        Country = "",
                                                        SubCase = ""
                                                    }).ToListAsync());
                        }

                    }

                    if (showTrademark)
                    {
                        var trademarks = await _trademarkService.TmkTrademarks
                                                    .Where(t => t.LastUpdate != null && ((DateTime)t.LastUpdate).Date == DateTime.Now.Date 
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(t.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(t.ClientID ?? 0))
                                                     )
                                                    .Select(t => new CaseListViewModel()
                                                    {
                                                        Id = t.TmkId,
                                                        IdType = "TmkTrademark",
                                                        System = "Trademark",
                                                        CaseNumber = t.CaseNumber,
                                                        Title = t.TrademarkName,
                                                        IsNew = t.DateCreated == t.LastUpdate ? 1 : 0
                                                    }).ToListAsync();

                        var tmkActions = await _tmkActionDueService.QueryableList
                                                    .Where(a => a.LastUpdate != null && ((DateTime)a.LastUpdate).Date == DateTime.Now.Date 
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(a.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(a.TmkTrademark!.ClientID ?? 0))
                                                    )
                                                    .Select(a => new CaseListViewModel()
                                                    {
                                                        Id = a.ActId,
                                                        IdType = "ActionDue",
                                                        System = "Trademark",
                                                        CaseNumber = a.CaseNumber,
                                                        Title = a.ActionType,
                                                        IsNew = a.DateCreated == a.LastUpdate ? 1 : 0,
                                                        Country = a.Country,
                                                        SubCase = a.SubCase
                                                    }).ToListAsync();

                        data.AddRange(trademarks);
                        data.AddRange(tmkActions);
                    }

                    if (showGenMatter)
                    {
                        var matters = await _matterService.QueryableList
                                                    .Where(m => m.LastUpdate != null && ((DateTime)m.LastUpdate).Date == DateTime.Now.Date 
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(m.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(m.ClientID ?? 0))
                                                     )
                                                    .Select(m => new CaseListViewModel()
                                                    {
                                                        Id = m.MatId,
                                                        IdType = "Matter",
                                                        System = "GeneralMatter",
                                                        CaseNumber = m.CaseNumber,
                                                        Title = m.MatterTitle,
                                                        IsNew = m.DateCreated == m.LastUpdate ? 1 : 0
                                                    }).ToListAsync();

                        var gmActions = await _gmActionDueService.QueryableList
                                                    .Where(a => a.LastUpdate != null && ((DateTime)a.LastUpdate).Date == DateTime.Now.Date 
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(a.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(a.GMMatter!.ClientID ?? 0))
                                                    )
                                                    .Select(a => new CaseListViewModel()
                                                    {
                                                        Id = a.ActId,
                                                        IdType = "ActionDue",
                                                        System = "GeneralMatter",
                                                        CaseNumber = a.CaseNumber,
                                                        Title = a.ActionType,
                                                        IsNew = a.DateCreated == a.LastUpdate ? 1 : 0,
                                                        SubCase = a.SubCase,
                                                    }).ToListAsync();

                        data.AddRange(matters);
                        data.AddRange(gmActions);
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return new List<CaseListViewModel>();
                }
                return data;
            }
            else
            {
                try
                {
                    if (showPatent)
                    {
                        exportData.AddRange(await _inventionService.QueryableList
                                                    .Where(i => i.LastUpdate != null && ((DateTime)i.LastUpdate).Date == DateTime.Now.Date
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(i.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(i.ClientID ?? 0))
                                                    )
                                                    .Select(i => new SharedCaseListViewModel()
                                                    {                                                        
                                                        System = "Patent-Invention",
                                                        CaseNumber = i.CaseNumber,
                                                        Title = i.InvTitle ?? ""                                                        
                                                    }).ToListAsync());

                        exportData.AddRange(await _countryApplicationService.CountryApplications
                                                    .Where(ca => ca.LastUpdate != null && ((DateTime)ca.LastUpdate).Date == DateTime.Now.Date
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(ca.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention!.ClientID ?? 0))
                                                    )
                                                    .Select(ca => new SharedCaseListViewModel()
                                                    {
                                                        System = "Patent-CountryApplication",
                                                        CaseNumber = ca.CaseNumber,
                                                        Title = ca.AppTitle ?? "",
                                                        Country = ca.Country,
                                                        SubCase = ca.SubCase ?? "",
                                                        Status = ca.ApplicationStatus ?? ""
                                                    }).ToListAsync());

                        exportData.AddRange(await _patActionDueService.QueryableList
                                                    .Where(a => a.LastUpdate != null && ((DateTime)a.LastUpdate).Date == DateTime.Now.Date
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(a.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(a.CountryApplication!.Invention!.ClientID ?? 0))
                                                    )
                                                    .Select(a => new SharedCaseListViewModel()
                                                    {
                                                        System = "Patent-ActionDue",
                                                        CaseNumber = a.CaseNumber,
                                                        Title = a.ActionType ?? "",                                                       
                                                        Country = a.Country,
                                                        SubCase = a.SubCase ?? ""
                                                    }).ToListAsync());

                        if (patSettings.IsInventionActionOn)
                        {
                            exportData.AddRange(await _patInvActionDueService.QueryableList
                                                    .Where(a => a.LastUpdate != null && ((DateTime)a.LastUpdate).Date == DateTime.Now.Date
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(a.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(a.Invention!.ClientID ?? 0))
                                                    )
                                                    .Select(a => new SharedCaseListViewModel()
                                                    {
                                                        System = "Patent-Inv-ActionDue",
                                                        CaseNumber = a.CaseNumber,
                                                        Title = a.ActionType ?? "",
                                                        Country = "",
                                                        SubCase = ""
                                                    }).ToListAsync());                            
                        }
                    }

                    if (showTrademark)
                    {
                        exportData.AddRange(await _trademarkService.TmkTrademarks
                                                    .Where(t => t.LastUpdate != null && ((DateTime)t.LastUpdate).Date == DateTime.Now.Date
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(t.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(t.ClientID ?? 0))
                                                     )
                                                    .Select(t => new SharedCaseListViewModel()
                                                    {
                                                        System = "Trademark",
                                                        CaseNumber = t.CaseNumber,
                                                        Title = t.TrademarkName ?? "",
                                                        Country = t.Country,
                                                        SubCase = t.SubCase ?? "",
                                                        Status = t.TrademarkStatus ?? ""
                                                    }).ToListAsync());

                        exportData.AddRange(await _tmkActionDueService.QueryableList
                                                    .Where(a => a.LastUpdate != null && ((DateTime)a.LastUpdate).Date == DateTime.Now.Date
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(a.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(a.TmkTrademark!.ClientID ?? 0))
                                                    )
                                                    .Select(a => new SharedCaseListViewModel()
                                                    {
                                                        System = "Trademark-ActionDue",
                                                        CaseNumber = a.CaseNumber ?? "",
                                                        Title = a.ActionType ?? "",                                                        
                                                        Country = a.Country ?? "",
                                                        SubCase = a.SubCase ?? ""
                                                    }).ToListAsync());
                    }

                    if (showGenMatter)
                    {
                        exportData.AddRange(await _matterService.QueryableList
                                                    .Where(m => m.LastUpdate != null && ((DateTime)m.LastUpdate).Date == DateTime.Now.Date
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(m.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(m.ClientID ?? 0))
                                                     )
                                                    .Select(m => new SharedCaseListViewModel()
                                                    {
                                                        System = "GeneralMatter",
                                                        CaseNumber = m.CaseNumber,
                                                        Title = m.MatterTitle ?? "",
                                                        SubCase = m.SubCase ?? "",
                                                        Status = m.MatterStatus ?? ""
                                                    }).ToListAsync());

                        exportData.AddRange(await _gmActionDueService.QueryableList
                                                    .Where(a => a.LastUpdate != null && ((DateTime)a.LastUpdate).Date == DateTime.Now.Date
                                                        && (!updatedByFilter.Any() || updatedByFilter.Contains(a.UpdatedBy ?? ""))
                                                        && (!clientFilter.Any() || clientFilter.Contains(a.GMMatter!.ClientID ?? 0))
                                                    )
                                                    .Select(a => new SharedCaseListViewModel()
                                                    {
                                                        System = "GeneralMatter-ActionDue",
                                                        CaseNumber = a.CaseNumber ?? "",
                                                        Title = a.ActionType ?? "",
                                                        SubCase = a.SubCase ?? "",
                                                    }).ToListAsync());
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return new List<SharedCaseListViewModel>();
                }
                return exportData;
            }
            
        }

        public async Task<IEnumerable<object>> UpcomingDueDates(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();

            var settings = widget.CPiUserWidget.GetSetting();           

            bool showPatent = settings.Property("ShowPatent") != null ? (settings["ShowPatent"] ?? true).Value<bool>() : true;
            bool showTrademark = settings.Property("ShowTrademark") != null ? (settings["ShowTrademark"] ?? true).Value<bool>() : true;
            bool showGenMatter = settings.Property("ShowGenMatter") != null ? (settings["ShowGenMatter"] ?? true).Value<bool>() : true;
            bool showDMS = settings.Property("ShowDMS") != null ? (settings["ShowDMS"] ?? true).Value<bool>() : true;
            bool showAMS = settings.Property("ShowAMS") != null ? (settings["ShowAMS"] ?? true).Value<bool>() : true;

            var policies = widget.CPiUserWidget.CPiWidget.Policy.Split(',').ToList().Select(p => p.Trim());
            var patPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Patent.ToUpper()));
            if (!string.IsNullOrEmpty(patPolicy) && showPatent)
                showPatent = (await _authorizationService.AuthorizeAsync(_user, patPolicy)).Succeeded;

            var tmkPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Trademark.ToUpper()));
            if (!string.IsNullOrEmpty(tmkPolicy) && showTrademark)
                showTrademark = (await _authorizationService.AuthorizeAsync(_user, tmkPolicy)).Succeeded;

            var gmPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.GeneralMatter.ToUpper()));
            if (!string.IsNullOrEmpty(gmPolicy) && showGenMatter)
                showGenMatter = (await _authorizationService.AuthorizeAsync(_user, gmPolicy)).Succeeded;

            var dmsPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.DMS.ToUpper()));
            if (!string.IsNullOrEmpty(dmsPolicy) && showDMS)
                showDMS = (await _authorizationService.AuthorizeAsync(_user, dmsPolicy)).Succeeded;

            bool showPastDue = settings.Property("ShowPastDue") != null ? (settings["ShowPastDue"] ?? false).Value<bool>() : false;
            string dateRange = (settings.Property("DateRange") != null ? (settings["DateRange"] ?? "Today").Value<string>() : "Today") ?? "Today";

            var userAtty = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyFilter = userAtty == null ? new List<int>() : userAtty.Select(a => (int)a).ToList();

            var userClients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = userClients == null ? new List<int>() : userClients.Select(a => (int)a).ToList();

            var attyPositions = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var attyPositionFilter = attyPositions == null ? new List<int>() : attyPositions.Select(a => (int)a).ToList();

            var excludeIndicators = widget.CPiUserWidget.GetSetting<JArray>("ExcludeIndicators");
            var excludeIndicatorFilter = excludeIndicators == null ? new List<string>() : excludeIndicators.Where(d => d != null).Select(a => a.ToString() ?? "").Where(a => !string.IsNullOrEmpty(a)).ToList();

            bool showInactiveCases = settings.Property("ShowInactiveCases") != null ? (settings["ShowInactiveCases"] ?? false).Value<bool>() : false;
            bool showOfficeAtions = settings.Property("ShowOfficeActions") != null ? (settings["ShowOfficeActions"] ?? false).Value<bool>() : false;

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today;
            DateTime endDate = today;

            switch (dateRange.ToUpper())
            {
                case "THIS WEEK":
                    startDate = showPastDue ? today.FirstDayOfWeek() : today;
                    endDate = today.LastDayOfWeek();
                    break;

                case "THIS MONTH":
                    startDate = showPastDue ? today.FirstDayOfMonth() : today;
                    endDate = today.LastDayOfMonth();
                    break;
                case "NEXT 30 DAYS":
                    startDate = today;
                    endDate = today.AddDays(30);
                    break;
            }

            List<CaseListViewModel> data = new List<CaseListViewModel>();
            List<QuickDocketExportViewModel> exportData = new List<QuickDocketExportViewModel>();

            if (!widget.IsExport)
            {
                try
                {
                    if (showPatent)
                    {
                        data.AddRange(await _patDueDateService.QueryableList
                                                .Where(d => d.DateTaken == null && (showInactiveCases || d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue!.CountryApplication!.PatApplicationStatus!.ActiveSwitch : false)
                                                            && d.DueDate >= startDate && d.DueDate <= endDate
                                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDue.CountryApplication.Invention!.ClientID ?? 0))
                                                            && ((!attyPositionFilter.Any() &&
                                                                        (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention!.Attorney1ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.ResponsibleID ?? 0))
                                                                 ) ||
                                                                    (attyPositionFilter.Contains(1) && d.PatActionDue.CountryApplication.Invention!.Attorney1ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney1ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(2) && d.PatActionDue.CountryApplication.Invention!.Attorney2ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(3) && d.PatActionDue.CountryApplication.Invention!.Attorney3ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(4) && d.PatActionDue.CountryApplication.Invention!.Attorney4ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(5) && d.PatActionDue.CountryApplication.Invention!.Attorney5ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(6) && d.PatActionDue.ResponsibleID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.ResponsibleID ?? 0)))
                                                                )
                                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                                            && (!showOfficeAtions || d.PatActionDue.IsOfficeAction)
                                                       )
                                                .Select(d => new CaseListViewModel()
                                                {
                                                    Id = d.ActId,
                                                    IdType = "actiondue",
                                                    System = SystemType.Patent,
                                                    Title = d.PatActionDue!.CountryApplication!.Invention!.InvTitle,
                                                    CaseNumber = d.PatActionDue.CaseNumber,
                                                    Country = d.PatActionDue.Country,
                                                    SubCase = d.PatActionDue.SubCase,
                                                    Status = d.PatActionDue.CountryApplication.ApplicationStatus,
                                                    Action = d.ActionDue,
                                                    DueDate = d.DueDate,
                                                    Remarks = d.Remarks,
                                                    IsPastDue = d.DueDate < today ? 1 : 0
                                                })
                                                .ToListAsync());

                        if (patSettings.IsInventionActionOn)
                        {
                            data.AddRange(await _patInvDueDateService.QueryableList
                                                .Where(d => d.DateTaken == null 
                                                            //&& (showInactiveCases || d.PatActionDueInv.Invention.DisclosureStatus != "Abandoned")
                                                            && d.DueDate >= startDate && d.DueDate <= endDate
                                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDueInv!.Invention!.ClientID ?? 0))
                                                            && ((!attyPositionFilter.Any() &&
                                                                        (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv!.Invention!.Attorney1ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney2ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney3ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney4ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney5ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.ResponsibleID ?? 0))
                                                                 ) ||
                                                                    (attyPositionFilter.Contains(1) && d.PatActionDueInv!.Invention!.Attorney1ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney1ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(2) && d.PatActionDueInv!.Invention!.Attorney2ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney2ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(3) && d.PatActionDueInv!.Invention!.Attorney3ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney3ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(4) && d.PatActionDueInv!.Invention!.Attorney4ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney4ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(5) && d.PatActionDueInv!.Invention!.Attorney5ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney5ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(6) && d.PatActionDueInv!.ResponsibleID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.ResponsibleID ?? 0)))
                                                                )
                                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                                            && (!showOfficeAtions || d.PatActionDueInv!.IsOfficeAction)
                                                       )
                                                .Select(d => new CaseListViewModel()
                                                {
                                                    Id = d.ActId,
                                                    IdType = "actiondueinv",
                                                    System = SystemType.Patent,
                                                    Title = d.PatActionDueInv!.Invention!.InvTitle,
                                                    CaseNumber = d.PatActionDueInv.CaseNumber,
                                                    Country = "",
                                                    SubCase = "",
                                                    Status = d.PatActionDueInv.Invention.DisclosureStatus,
                                                    Action = d.ActionDue,
                                                    DueDate = d.DueDate,
                                                    Remarks = d.Remarks,
                                                    IsPastDue = d.DueDate < today ? 1 : 0
                                                })
                                                .ToListAsync());
                        }
                    }

                    if (showTrademark)
                    {
                        data.AddRange(await _tmkDueDateService.QueryableList
                                                .Where(d => d.DateTaken == null && (showInactiveCases || d.TmkActionDue!.TmkTrademark!.TmkTrademarkStatus != null ? d.TmkActionDue!.TmkTrademark!.TmkTrademarkStatus!.ActiveSwitch : false) &&
                                                            d.DueDate >= startDate && d.DueDate <= endDate
                                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.TmkActionDue!.TmkTrademark!.ClientID ?? 0))
                                                           && ((!attyPositionFilter.Any() &&
                                                                       (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney1ID ?? 0)
                                                                              || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney2ID ?? 0)
                                                                              || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney3ID ?? 0)
                                                                              || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney4ID ?? 0)
                                                                              || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney5ID ?? 0)
                                                                              || attyFilter.Contains(d.TmkActionDue.ResponsibleID ?? 0))
                                                                ) ||
                                                                   (attyPositionFilter.Contains(1) && d.TmkActionDue.TmkTrademark.Attorney1ID != null
                                                                           && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney1ID ?? 0))) ||
                                                                   (attyPositionFilter.Contains(2) && d.TmkActionDue.TmkTrademark.Attorney2ID != null
                                                                           && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney2ID ?? 0))) ||
                                                                   (attyPositionFilter.Contains(3) && d.TmkActionDue.TmkTrademark.Attorney3ID != null
                                                                           && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney3ID ?? 0))) ||
                                                                   (attyPositionFilter.Contains(4) && d.TmkActionDue.TmkTrademark.Attorney4ID != null
                                                                           && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney4ID ?? 0))) ||
                                                                   (attyPositionFilter.Contains(5) && d.TmkActionDue.TmkTrademark.Attorney5ID != null
                                                                           && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney5ID ?? 0))) ||
                                                                   (attyPositionFilter.Contains(6) && d.TmkActionDue.ResponsibleID != null
                                                                           && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.ResponsibleID ?? 0)))
                                                               )
                                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                                            && (!showOfficeAtions || d.TmkActionDue.IsOfficeAction)
                                                       )
                                                .Select(d => new CaseListViewModel()
                                                {
                                                    Id = d.ActId,
                                                    IdType = "actiondue",
                                                    System = SystemType.Trademark,
                                                    Title = d.TmkActionDue!.TmkTrademark!.TrademarkName,
                                                    CaseNumber = d.TmkActionDue.CaseNumber,
                                                    Country = d.TmkActionDue.Country,
                                                    SubCase = d.TmkActionDue.SubCase,
                                                    Status = d.TmkActionDue.TmkTrademark.TrademarkStatus,
                                                    Action = d.ActionDue,
                                                    DueDate = d.DueDate,
                                                    Remarks = d.Remarks,
                                                    IsPastDue = d.DueDate < today ? 1 : 0
                                                })
                                                .ToListAsync());
                    }

                    if (showGenMatter && !showOfficeAtions)
                    {
                        data.AddRange(await _gmDueDateService.QueryableList
                                                .Where(d => d.DateTaken == null && (showInactiveCases || d.GMActionDue!.GMMatter!.GMMatterStatus != null ? d.GMActionDue!.GMMatter!.GMMatterStatus!.ActiveSwitch : false) &&
                                                            d.DueDate >= startDate && d.DueDate <= endDate
                                                            && (!attyFilter.Any() 
                                                                || attyFilter.Contains(d.GMActionDue.ResponsibleID ?? 0) 
                                                                || (d.GMActionDue.GMMatter.Attorneys != null ? d.GMActionDue.GMMatter.Attorneys!.Any(t => attyFilter.Contains(t.AttorneyID)) : false)
                                                                )
                                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.GMActionDue.GMMatter.ClientID ?? 0))
                                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                                        )
                                                .Select(d => new CaseListViewModel()
                                                {
                                                    Id = d.ActId,
                                                    IdType = "actiondue",
                                                    System = SystemType.GeneralMatter,
                                                    Title = d.GMActionDue!.GMMatter!.MatterTitle,
                                                    CaseNumber = d.GMActionDue.CaseNumber,
                                                    Country = "",
                                                    SubCase = d.GMActionDue.SubCase,
                                                    Status = d.GMActionDue.GMMatter.MatterStatus,
                                                    Action = d.ActionDue,
                                                    DueDate = d.DueDate,
                                                    Remarks = d.Remarks,
                                                    IsPastDue = d.DueDate < today ? 1 : 0
                                                })
                                                .ToListAsync());
                    }

                    if (showDMS && !showOfficeAtions)
                    {
                        data.AddRange(await _dmsDueDateService.QueryableList
                                                .Where(d => d.DateTaken == null &&
                                                            d.DueDate >= startDate && d.DueDate <= endDate
                                                            && (!attyFilter.Any() || (attyFilter.Contains(d.DMSActionDue!.ResponsibleID ?? 0) || attyFilter.Contains(d.DMSActionDue.Disclosure!.AttorneyID ?? 0)))
                                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.DMSActionDue!.Disclosure!.ClientID ?? 0))
                                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                                        )
                                                .Select(d => new CaseListViewModel()
                                                {
                                                    Id = d.ActId,
                                                    IdType = "actiondue",
                                                    System = SystemType.DMS,
                                                    Title = d.DMSActionDue!.Disclosure!.DisclosureTitle,
                                                    CaseNumber = d.DMSActionDue.DisclosureNumber,
                                                    Country = "",
                                                    SubCase = "",
                                                    Status = d.DMSActionDue.Disclosure.DisclosureStatus,
                                                    Action = d.ActionDue,
                                                    DueDate = d.DueDate,
                                                    Remarks = d.Remarks,
                                                    IsPastDue = d.DueDate < today ? 1 : 0
                                                })
                                                .ToListAsync());
                    }

                    if (showAMS && !showOfficeAtions)
                    {
                        data.AddRange(await (await _amsDueService.GetAnnuities(!showPastDue)).Where(GetClientFilterExpression(clientFilter))
                                                    .Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                            && (showInactiveCases || (d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.PatApplicationStatus != null ? d.AMSMain.CountryApplication.PatApplicationStatus.ActiveSwitch : false : d.AMSMain.PatApplicationStatus.ActiveSwitch))                                              
                                                            && ((!attyPositionFilter.Any() &&
                                                                        (!attyFilter.Any() || attyFilter.Contains(d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney1ID ?? 0 : 0 : 0)
                                                                                || attyFilter.Contains(d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney2ID ?? 0 : 0 : 0)
                                                                                || attyFilter.Contains(d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney3ID ?? 0 : 0 : 0)
                                                                                || attyFilter.Contains(d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney4ID ?? 0 : 0 : 0)
                                                                                || attyFilter.Contains(d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney5ID ?? 0 : 0 : 0)  
                                                                        )
                                                                ) ||
                                                                    (attyPositionFilter.Contains(1) && d.AMSMain.CountryApplication != null && d.AMSMain.CountryApplication.Invention != null && d.AMSMain.CountryApplication.Invention.Attorney1ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.AMSMain.CountryApplication.Invention.Attorney1ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(2) && d.AMSMain.CountryApplication != null && d.AMSMain.CountryApplication.Invention != null && d.AMSMain.CountryApplication.Invention.Attorney2ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.AMSMain.CountryApplication.Invention.Attorney2ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(3) && d.AMSMain.CountryApplication != null && d.AMSMain.CountryApplication.Invention != null && d.AMSMain.CountryApplication.Invention.Attorney3ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.AMSMain.CountryApplication.Invention.Attorney3ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(4) && d.AMSMain.CountryApplication != null && d.AMSMain.CountryApplication.Invention != null && d.AMSMain.CountryApplication.Invention.Attorney4ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.AMSMain.CountryApplication.Invention.Attorney4ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(5) && d.AMSMain.CountryApplication != null && d.AMSMain.CountryApplication.Invention != null && d.AMSMain.CountryApplication.Invention.Attorney5ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.AMSMain.CountryApplication.Invention.Attorney5ID ?? 0))) 
                                                                )
                                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains("Due Date"))
                                                          )
                                                   .Select(d => new CaseListViewModel()
                                                   {
                                                       Id = d.DueID,
                                                       IdType = "annuitiesdue",
                                                       System = SystemType.AMS,
                                                       Title = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.AppTitle : d.AMSMain.CPITitle,
                                                       CaseNumber = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.CaseNumber : d.AMSMain.CaseNumber,
                                                       Country = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Country : d.AMSMain.Country,
                                                       SubCase = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.SubCase : d.AMSMain.SubCase,
                                                       Status = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.ApplicationStatus : d.AMSMain.CPIStatus,
                                                       Action = "Maintenance Fee Due",
                                                       DueDate = d.AnnuityDueDate,
                                                       Remarks = "",
                                                       IsPastDue = d.AnnuityDueDate < today ? 1 : 0
                                                   })
                                                   .ToListAsync());
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return new List<CaseListViewModel>();
                }

                return data.OrderBy(d => d.DueDate).ThenBy(d => d.CaseNumber).ThenBy(d => d.Country).ThenBy(d => d.SubCase).ThenBy(d => d.Action);
            }
            else
            {
                try
                {
                    if (showPatent)
                    {
                        exportData.AddRange(await _patDueDateService.QueryableList
                                                .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                                            && (showInactiveCases || d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue!.CountryApplication!.PatApplicationStatus!.ActiveSwitch : false) 
                                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDue.CountryApplication.Invention!.ClientID ?? 0))
                                                            && ((!attyPositionFilter.Any() &&
                                                                        (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention!.Attorney1ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.ResponsibleID ?? 0))
                                                                 ) ||
                                                                    (attyPositionFilter.Contains(1) && d.PatActionDue.CountryApplication.Invention!.Attorney1ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney1ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(2) && d.PatActionDue.CountryApplication.Invention!.Attorney2ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(3) && d.PatActionDue.CountryApplication.Invention!.Attorney3ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(4) && d.PatActionDue.CountryApplication.Invention!.Attorney4ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(5) && d.PatActionDue.CountryApplication.Invention!.Attorney5ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(6) && d.PatActionDue.ResponsibleID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.ResponsibleID ?? 0)))
                                                                )
                                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                                            && (!showOfficeAtions || d.PatActionDue.IsOfficeAction)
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
                                                    Client = d.PatActionDue.CountryApplication.Invention!.Client != null ? d.PatActionDue.CountryApplication.Invention!.Client!.ClientCode : "",
                                                    Attorney1 = d.PatActionDue.CountryApplication.Invention.Attorney1 != null ? d.PatActionDue.CountryApplication.Invention.Attorney1!.AttorneyCode : "",
                                                    Attorney2 = d.PatActionDue.CountryApplication.Invention.Attorney2 != null ? d.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyCode : "",
                                                    Attorney3 = d.PatActionDue.CountryApplication.Invention.Attorney3 != null ? d.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyCode : "",
                                                    Responsible = d.PatActionDue.Responsible != null ? d.PatActionDue.Responsible.AttorneyCode : "",
                                                    AppNumber = d.PatActionDue.CountryApplication.AppNumber,
                                                    FilDate = d.PatActionDue.CountryApplication.FilDate,                                                   
                                                    System = SystemType.Patent,
                                                    Owner = d.PatActionDue.CountryApplication.Owners != null ? string.Join(", ", d.PatActionDue.CountryApplication.Owners.Where(o => o.Owner != null).Select(o => o.Owner!.OwnerCode)) : "",
                                                    ClientRef = d.PatActionDue.CountryApplication.AppClientRef,
                                                    PatRegNumber = d.PatActionDue.CountryApplication.PatNumber,
                                                    IssRegDate = d.PatActionDue.CountryApplication.IssDate,
                                                    Title = d.PatActionDue.CountryApplication.Invention.InvTitle,
                                                    DueDateRemarks = d.Remarks
                                                })
                                                .OrderBy(t => t.DueDate)
                                                .ToListAsync());

                        if (patSettings.IsInventionActionOn)
                        {
                            exportData.AddRange(await _patInvDueDateService.QueryableList
                                                .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate 
                                                            //&& (showInactiveCases || d.PatActionDue.CountryApplication.PatApplicationStatus.ActiveSwitch) 
                                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDueInv!.Invention!.ClientID ?? 0))
                                                            && ((!attyPositionFilter.Any() &&
                                                                        (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv!.Invention!.Attorney1ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney2ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney3ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney4ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney5ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.ResponsibleID ?? 0))
                                                                 ) ||
                                                                    (attyPositionFilter.Contains(1) && d.PatActionDueInv!.Invention!.Attorney1ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney1ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(2) && d.PatActionDueInv!.Invention!.Attorney2ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney2ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(3) && d.PatActionDueInv!.Invention!.Attorney3ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney3ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(4) && d.PatActionDueInv!.Invention!.Attorney4ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney4ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(5) && d.PatActionDueInv!.Invention!.Attorney5ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney5ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(6) && d.PatActionDueInv!.ResponsibleID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.ResponsibleID ?? 0)))
                                                                )
                                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                                            && (!showOfficeAtions || d.PatActionDueInv!.IsOfficeAction)
                                                       )
                                                .Select(d => new QuickDocketExportViewModel()
                                                {
                                                    DueDate = d.DueDate,
                                                    ActionDue = d.ActionDue,
                                                    Indicator = d.Indicator,
                                                    CaseNumber = d.PatActionDueInv!.CaseNumber,
                                                    Country = "",
                                                    SubCase = "",
                                                    CaseType = "",
                                                    Status = d.PatActionDueInv.Invention!.DisclosureStatus,
                                                    Client = d.PatActionDueInv.Invention.Client != null ? d.PatActionDueInv.Invention.Client!.ClientCode : "",
                                                    Attorney1 = d.PatActionDueInv.Invention.Attorney1 != null ? d.PatActionDueInv.Invention.Attorney1!.AttorneyCode : "",
                                                    Attorney2 = d.PatActionDueInv.Invention.Attorney2 != null ? d.PatActionDueInv.Invention.Attorney2!.AttorneyCode : "",
                                                    Attorney3 = d.PatActionDueInv.Invention.Attorney3 != null ? d.PatActionDueInv.Invention.Attorney3!.AttorneyCode : "",
                                                    Responsible = d.PatActionDueInv.Responsible != null ? d.PatActionDueInv.Responsible.AttorneyCode : "",
                                                    AppNumber = "",
                                                    FilDate = null,
                                                    System = SystemType.Patent,
                                                    Owner = d.PatActionDueInv.Invention.Owners != null ? string.Join(", ", d.PatActionDueInv.Invention.Owners.Where(o => o.Owner != null).Select(o => o.Owner!.OwnerCode)) : "",
                                                    ClientRef = d.PatActionDueInv.Invention.ClientRef,
                                                    PatRegNumber = "",
                                                    IssRegDate = null,
                                                    Title = d.PatActionDueInv.Invention.InvTitle,
                                                    DueDateRemarks = d.Remarks
                                                })
                                                .OrderBy(t => t.DueDate)
                                                .ToListAsync());
                        }
                    }

                    if (showTrademark)
                    {
                        exportData.AddRange(await _tmkDueDateService.QueryableList                                                
                                                .Where(d => d.DateTaken == null && (showInactiveCases || d.TmkActionDue!.TmkTrademark!.TmkTrademarkStatus != null ? d.TmkActionDue!.TmkTrademark!.TmkTrademarkStatus!.ActiveSwitch : false) &&
                                                            d.DueDate >= startDate && d.DueDate <= endDate
                                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.TmkActionDue!.TmkTrademark!.ClientID ?? 0))
                                                           && ((!attyPositionFilter.Any() &&
                                                                       (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney1ID ?? 0)
                                                                              || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney2ID ?? 0)
                                                                              || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney3ID ?? 0)
                                                                              || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney4ID ?? 0)
                                                                              || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney5ID ?? 0)
                                                                              || attyFilter.Contains(d.TmkActionDue.ResponsibleID ?? 0))
                                                                ) ||
                                                                   (attyPositionFilter.Contains(1) && d.TmkActionDue.TmkTrademark.Attorney1ID != null
                                                                           && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney1ID ?? 0))) ||
                                                                   (attyPositionFilter.Contains(2) && d.TmkActionDue.TmkTrademark.Attorney2ID != null
                                                                           && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney2ID ?? 0))) ||
                                                                   (attyPositionFilter.Contains(3) && d.TmkActionDue.TmkTrademark.Attorney3ID != null
                                                                           && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney3ID ?? 0))) ||
                                                                   (attyPositionFilter.Contains(4) && d.TmkActionDue.TmkTrademark.Attorney4ID != null
                                                                           && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney4ID ?? 0))) ||
                                                                   (attyPositionFilter.Contains(5) && d.TmkActionDue.TmkTrademark.Attorney5ID != null
                                                                           && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney5ID ?? 0))) ||
                                                                   (attyPositionFilter.Contains(6) && d.TmkActionDue.ResponsibleID != null
                                                                           && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.ResponsibleID ?? 0)))
                                                               )
                                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                                            && (!showOfficeAtions || d.TmkActionDue.IsOfficeAction)
                                                       )
                                                .Select(d => new QuickDocketExportViewModel()
                                                {
                                                    DueDate = d.DueDate,
                                                    ActionDue = d.ActionDue,
                                                    Indicator = d.Indicator,
                                                    CaseNumber = d.TmkActionDue!.CaseNumber,
                                                    Country = d.TmkActionDue.Country,
                                                    SubCase = d.TmkActionDue.SubCase,
                                                    CaseType = d.TmkActionDue.TmkTrademark.CaseType,
                                                    Status = d.TmkActionDue.TmkTrademark.TrademarkStatus,
                                                    Client = d.TmkActionDue.TmkTrademark.Client != null ? d.TmkActionDue.TmkTrademark.Client.ClientCode : "",
                                                    Attorney1 = d.TmkActionDue.TmkTrademark.Attorney1 != null ? d.TmkActionDue.TmkTrademark.Attorney1.AttorneyCode : "",
                                                    Attorney2 = d.TmkActionDue.TmkTrademark.Attorney2 != null ? d.TmkActionDue.TmkTrademark.Attorney2.AttorneyCode : "",
                                                    Attorney3 = d.TmkActionDue.TmkTrademark.Attorney3 != null ? d.TmkActionDue.TmkTrademark.Attorney3.AttorneyCode : "",
                                                    Responsible = d.TmkActionDue.Responsible != null ? d.TmkActionDue.Responsible.AttorneyCode : "",
                                                    AppNumber = d.TmkActionDue.TmkTrademark.AppNumber,
                                                    FilDate = d.TmkActionDue.TmkTrademark.FilDate,
                                                    System = SystemType.Trademark,
                                                    Owner = d.TmkActionDue.TmkTrademark.Owners != null ? string.Join(", ", d.TmkActionDue.TmkTrademark.Owners.Where(o => o.Owner != null).Select(o => o.Owner!.OwnerCode)) : "",
                                                    ClientRef = d.TmkActionDue.TmkTrademark.ClientRef,
                                                    PatRegNumber = d.TmkActionDue.TmkTrademark.RegNumber,
                                                    IssRegDate = d.TmkActionDue.TmkTrademark.RegDate,
                                                    Title = d.TmkActionDue.TmkTrademark.TrademarkName,
                                                    DueDateRemarks = d.Remarks
                                                })
                                                .OrderBy(t => t.DueDate)
                                                .ToListAsync());
                    }

                    if (showGenMatter && !showOfficeAtions)
                    {
                        exportData.AddRange(await _gmDueDateService.QueryableList                                                
                                                .Where(d => d.DateTaken == null && (showInactiveCases || d.GMActionDue!.GMMatter!.GMMatterStatus != null ? d.GMActionDue!.GMMatter!.GMMatterStatus!.ActiveSwitch : false) &&
                                                            d.DueDate >= startDate && d.DueDate <= endDate
                                                            && (!attyFilter.Any()
                                                                || attyFilter.Contains(d.GMActionDue.ResponsibleID ?? 0)
                                                                || (d.GMActionDue.GMMatter.Attorneys != null ? d.GMActionDue.GMMatter.Attorneys!.Any(t => attyFilter.Contains(t.AttorneyID)) : false)
                                                                )
                                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.GMActionDue.GMMatter.ClientID ?? 0))
                                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                                        )
                                                .Select(d => new QuickDocketExportViewModel()
                                                {
                                                    DueDate = d.DueDate,
                                                    ActionDue = d.ActionDue,
                                                    Indicator = d.Indicator,
                                                    CaseNumber = d.GMActionDue!.CaseNumber,
                                                    Country = "",
                                                    SubCase = d.GMActionDue.SubCase,
                                                    CaseType = d.GMActionDue.GMMatter!.MatterType,
                                                    Status = d.GMActionDue.GMMatter.MatterStatus,
                                                    Client = d.GMActionDue.GMMatter.Client != null ? d.GMActionDue.GMMatter.Client.ClientCode : "",
                                                    Attorney1 = d.GMActionDue.GMMatter.Attorneys != null ? d.GMActionDue.GMMatter.Attorneys.OrderBy(t => t.OrderOfEntry).Select(t => t.Attorney != null ? t.Attorney.AttorneyCode : "").FirstOrDefault() : "",
                                                    Attorney2 = d.GMActionDue.GMMatter.Attorneys != null ? d.GMActionDue.GMMatter.Attorneys.OrderBy(t => t.OrderOfEntry).Select(t => t.Attorney != null ? t.Attorney.AttorneyCode : "").Skip(1).FirstOrDefault() : "",
                                                    Attorney3 = d.GMActionDue.GMMatter.Attorneys != null ? d.GMActionDue.GMMatter.Attorneys.OrderBy(t => t.OrderOfEntry).Select(t => t.Attorney != null ? t.Attorney.AttorneyCode : "").Skip(2).FirstOrDefault() : "",
                                                    Responsible = d.GMActionDue.Responsible != null ? d.GMActionDue.Responsible.AttorneyCode : "",
                                                    AppNumber = "",
                                                    FilDate = d.GMActionDue.GMMatter.EffectiveOpenDate,
                                                    System = SystemType.GeneralMatter,
                                                    Owner = "",
                                                    ClientRef = d.GMActionDue.GMMatter.ClientRef,
                                                    PatRegNumber = "",
                                                    IssRegDate = d.GMActionDue.GMMatter.TerminationEndDate,
                                                    Title = d.GMActionDue.GMMatter.MatterTitle,
                                                    DueDateRemarks = d.Remarks
                                                })
                                                .OrderBy(t => t.DueDate)
                                                .ToListAsync());
                    }

                    if (showDMS && !showOfficeAtions)
                    {
                        exportData.AddRange(await _dmsDueDateService.QueryableList                                                
                                                .Where(d => d.DateTaken == null &&
                                                            d.DueDate >= startDate && d.DueDate <= endDate
                                                            && (!attyFilter.Any() || (attyFilter.Contains(d.DMSActionDue!.ResponsibleID ?? 0) || attyFilter.Contains(d.DMSActionDue.Disclosure!.AttorneyID ?? 0)))
                                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.DMSActionDue!.Disclosure!.ClientID ?? 0))
                                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                                        )
                                                .Select(d => new QuickDocketExportViewModel()
                                                {
                                                    DueDate = d.DueDate,
                                                    ActionDue = d.ActionDue,
                                                    Indicator = d.Indicator,
                                                    CaseNumber = d.DMSActionDue!.Disclosure!.DisclosureNumber,
                                                    Country = "",
                                                    SubCase = "",
                                                    CaseType = "",
                                                    Status = d.DMSActionDue.Disclosure.DisclosureStatus,
                                                    Client = d.DMSActionDue.Disclosure.Client != null ? d.DMSActionDue.Disclosure.Client.ClientCode : "",
                                                    Attorney1 = d.DMSActionDue.Disclosure.Attorney != null ? d.DMSActionDue.Disclosure.Attorney.AttorneyCode : "",
                                                    Attorney2 = "",
                                                    Attorney3 = "",
                                                    Responsible = d.DMSActionDue.Responsible != null ? d.DMSActionDue.Responsible.AttorneyCode : "",
                                                    AppNumber = "",
                                                    FilDate = null,
                                                    System = SystemType.DMS,
                                                    Owner = d.DMSActionDue.Disclosure.Owner != null ? d.DMSActionDue.Disclosure.Owner.OwnerCode : "",
                                                    ClientRef = "",
                                                    PatRegNumber = "",
                                                    IssRegDate = null,
                                                    Title = d.DMSActionDue.Disclosure.DisclosureTitle,
                                                    DueDateRemarks = d.Remarks
                                                })
                                                .OrderBy(t => t.DueDate)
                                                .ToListAsync());
                    }

                    if (showAMS && !showOfficeAtions)
                    {
                        exportData.AddRange(await (await _amsDueService.GetAnnuities(!showPastDue)).Where(GetClientFilterExpression(clientFilter))
                                                    .Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                            && (showInactiveCases || (d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.PatApplicationStatus != null ? d.AMSMain.CountryApplication.PatApplicationStatus.ActiveSwitch : false : d.AMSMain.PatApplicationStatus.ActiveSwitch))
                                                            && ((!attyPositionFilter.Any() &&
                                                                        (!attyFilter.Any() || attyFilter.Contains(d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney1ID ?? 0 : 0 : 0)
                                                                                || attyFilter.Contains(d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney2ID ?? 0 : 0 : 0)
                                                                                || attyFilter.Contains(d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney3ID ?? 0 : 0 : 0)
                                                                                || attyFilter.Contains(d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney4ID ?? 0 : 0 : 0)
                                                                                || attyFilter.Contains(d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney5ID ?? 0 : 0 : 0)
                                                                        )
                                                                ) ||
                                                                    (attyPositionFilter.Contains(1) && d.AMSMain.CountryApplication != null && d.AMSMain.CountryApplication.Invention != null && d.AMSMain.CountryApplication.Invention.Attorney1ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.AMSMain.CountryApplication.Invention.Attorney1ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(2) && d.AMSMain.CountryApplication != null && d.AMSMain.CountryApplication.Invention != null && d.AMSMain.CountryApplication.Invention.Attorney2ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.AMSMain.CountryApplication.Invention.Attorney2ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(3) && d.AMSMain.CountryApplication != null && d.AMSMain.CountryApplication.Invention != null && d.AMSMain.CountryApplication.Invention.Attorney3ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.AMSMain.CountryApplication.Invention.Attorney3ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(4) && d.AMSMain.CountryApplication != null && d.AMSMain.CountryApplication.Invention != null && d.AMSMain.CountryApplication.Invention.Attorney4ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.AMSMain.CountryApplication.Invention.Attorney4ID ?? 0))) ||
                                                                    (attyPositionFilter.Contains(5) && d.AMSMain.CountryApplication != null && d.AMSMain.CountryApplication.Invention != null && d.AMSMain.CountryApplication.Invention.Attorney5ID != null
                                                                            && (!attyFilter.Any() || attyFilter.Contains(d.AMSMain.CountryApplication.Invention.Attorney5ID ?? 0)))
                                                                )
                                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains("Due Date"))
                                                          )
                                                .Select(d => new QuickDocketExportViewModel()
                                                {
                                                    DueDate = d.AnnuityDueDate,
                                                    ActionDue = _localizer["Maintenance Fee Due"].Value.ToString(),
                                                    Indicator = _localizer["Due Date"].Value.ToString(),
                                                    CaseNumber = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.CaseNumber : d.AMSMain.CaseNumber,
                                                    Country = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Country : d.AMSMain.Country,
                                                    SubCase = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.SubCase : d.AMSMain.SubCase,
                                                    CaseType = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.CaseType : d.AMSMain.CPICaseType,
                                                    Status = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.ApplicationStatus : d.AMSMain.CPIStatus,
                                                    Client = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Client != null ? d.AMSMain.CountryApplication.Invention.Client.ClientCode ?? "" : d.AMSMain.CPIClientCode : d.AMSMain.CPIClientCode : d.AMSMain.CPIClientCode,
                                                    Attorney1 = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney1 != null ? d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode : "" : "" : "",
                                                    Attorney2 = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney2 != null ? d.AMSMain.CountryApplication.Invention.Attorney2.AttorneyCode : "" : "" : "",
                                                    Attorney3 = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.Attorney3 != null ? d.AMSMain.CountryApplication.Invention.Attorney3.AttorneyCode : "" : "" : "",
                                                    Responsible = "",
                                                    AppNumber = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.AppNumber : d.AMSMain.CPIAppNo,
                                                    FilDate = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.FilDate : d.AMSMain.CPIFilDate,
                                                    System = SystemType.AMS,
                                                    Owner = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Owners != null ? (string.Join(", ", d.AMSMain.CountryApplication.Owners.Select(d => d.Owner != null ? d.Owner.OwnerCode : "").ToList())) : d.AMSMain.CPIOwner : d.AMSMain.CPIOwner,
                                                    ClientRef = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.Invention != null ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CPIInvClientRef : d.AMSMain.CPIInvClientRef,
                                                    PatRegNumber = "",
                                                    IssRegDate = null,
                                                    Title = d.AMSMain.CountryApplication != null ? d.AMSMain.CountryApplication.AppTitle : d.AMSMain.CPITitle,
                                                    DueDateRemarks = ""
                                                })
                                                .OrderBy(t => t.DueDate)
                                                .ToListAsync());
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return new List<QuickDocketExportViewModel>();
                }

                return exportData.OrderBy(d => d.DueDate).ThenBy(d => d.CaseNumber).ThenBy(d => d.Country).ThenBy(d => d.SubCase).ThenBy(d => d.ActionDue);
            }        
        }

        public async Task<IEnumerable<object>> InactiveCasesWithOpenActions(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();
            bool showPatent = settings.Property("ShowPatent") != null ? (settings["ShowPatent"] ?? true).Value<bool>() : true;
            bool showTrademark = settings.Property("ShowTrademark") != null ? (settings["ShowTrademark"] ?? true).Value<bool>() : true;
            bool showGenMatter = settings.Property("ShowGenMatter") != null ? (settings["ShowGenMatter"] ?? true).Value<bool>() : true;

            var policies = widget.CPiUserWidget.CPiWidget.Policy.Split(',').ToList().Select(p => p.Trim());
            var patPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Patent.ToUpper()));
            if (!string.IsNullOrEmpty(patPolicy) && showPatent)
                showPatent = (await _authorizationService.AuthorizeAsync(_user, patPolicy)).Succeeded;

            var tmkPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Trademark.ToUpper()));
            if (!string.IsNullOrEmpty(tmkPolicy) && showTrademark)
                showTrademark = (await _authorizationService.AuthorizeAsync(_user, tmkPolicy)).Succeeded;

            var gmPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.GeneralMatter.ToUpper()));
            if (!string.IsNullOrEmpty(gmPolicy) && showGenMatter)
                showGenMatter = (await _authorizationService.AuthorizeAsync(_user, gmPolicy)).Succeeded;

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<string>() : countries.Select(a => a != null ? a.ToString() : "").Where(d => !string.IsNullOrEmpty(d)).ToList();

            List<CaseListViewModel> data = new List<CaseListViewModel>();           
            List<SharedCaseListViewModel> exportData = new List<SharedCaseListViewModel>();
            if (!widget.IsExport)
            {
                try
                {
                    if (showPatent)
                    {
                        var applications = await _countryApplicationService.CountryApplications
                                                    .Where(ca => ((ca.PatApplicationStatus != null && ca.PatApplicationStatus.ActiveSwitch != true) 
                                                            || (ca.ExpDate != null && ((DateTime)ca.ExpDate).Date < DateTime.Now.Date))
                                                        && ca.ActionDues != null && ca.ActionDues.Any(ad => ad.DueDates != null && ad.DueDates.Any(dd => dd.DateTaken == null))
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention!.ClientID ?? 0))
                                                        && (!countryFilter.Any() || countryFilter.Contains(ca.Country))
                                                    )
                                                    .Select(ca => new CaseListViewModel()
                                                    {
                                                        Id = ca.AppId,
                                                        IdType = "CountryApplication",
                                                        System = "Patent",
                                                        CaseNumber = ca.CaseNumber,
                                                        Title = ca.AppTitle,
                                                        IsNew = ca.DateCreated == ca.LastUpdate ? 1 : 0,
                                                        Country = ca.Country,
                                                        SubCase = ca.SubCase,
                                                        Status = ca.ApplicationStatus
                                                    }).ToListAsync();

                        data.AddRange(applications);
                    }

                    if (showTrademark)
                    {
                        var trademarks = await _trademarkService.TmkTrademarks
                                                    .Where(tmk => tmk.TmkTrademarkStatus != null && tmk.TmkTrademarkStatus.ActiveSwitch != true 
                                                        && tmk.ActionDues != null && tmk.ActionDues.Any(ad => ad.DueDates != null && ad.DueDates.Any(dd => dd.DateTaken == null))
                                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                                        && (!countryFilter.Any() || countryFilter.Contains(tmk.Country))
                                                    )
                                                    .Select(t => new CaseListViewModel()
                                                    {
                                                        Id = t.TmkId,
                                                        IdType = "TmkTrademark",
                                                        System = "Trademark",
                                                        CaseNumber = t.CaseNumber,
                                                        Title = t.TrademarkName,
                                                        IsNew = t.DateCreated == t.LastUpdate ? 1 : 0,
                                                        Country = t.Country,
                                                        SubCase = t.SubCase,
                                                        Status = t.TrademarkStatus
                                                    }).ToListAsync();
                        data.AddRange(trademarks);
                    }

                    if (showGenMatter)
                    {
                        var matters = await _matterService.QueryableList
                                                    .Where(m => ((m.GMMatterStatus != null && m.GMMatterStatus.ActiveSwitch != true) 
                                                            || (m.TerminationEndDate != null && ((DateTime)m.TerminationEndDate).Date < DateTime.Now.Date))
                                                        && m.ActionsDue != null && m.ActionsDue.Any(ad => ad.DueDates != null && ad.DueDates.Any(dd => dd.DateTaken == null))
                                                        && (!clientFilter.Any() || clientFilter.Contains(m.ClientID ?? 0))
                                                        && (!countryFilter.Any() || (m.Countries != null && m.Countries.Any(c => c.GMCountry != null && countryFilter.Contains(c.GMCountry.Country ?? ""))))
                                                    )
                                                    .Select(m => new CaseListViewModel()
                                                    {
                                                        Id = m.MatId,
                                                        IdType = "Matter",
                                                        System = "GeneralMatter",
                                                        CaseNumber = m.CaseNumber,
                                                        Title = m.MatterTitle,
                                                        IsNew = m.DateCreated == m.LastUpdate ? 1 : 0,
                                                        Country = "",
                                                        SubCase = m.SubCase,
                                                        Status = m.MatterStatus
                                                    }).ToListAsync();
                        data.AddRange(matters);
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return new List<CaseListViewModel>();
                }

                return data.OrderBy(d => d.CaseNumber).ThenBy(d => d.Country).ThenBy(d => d.SubCase);
            }
            else
            {
                try
                {
                    if (showPatent)
                    {
                       exportData.AddRange(await _countryApplicationService.CountryApplications
                                                    .Where(ca => ((ca.PatApplicationStatus != null && ca.PatApplicationStatus.ActiveSwitch != true)
                                                            || (ca.ExpDate != null && ((DateTime)ca.ExpDate).Date < DateTime.Now.Date))
                                                        && ca.ActionDues != null && ca.ActionDues.Any(ad => ad.DueDates != null && ad.DueDates.Any(dd => dd.DateTaken == null))
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention!.ClientID ?? 0))
                                                        && (!countryFilter.Any() || countryFilter.Contains(ca.Country))
                                                    )
                                                    .Select(ca => new SharedCaseListViewModel()
                                                    {                                                        
                                                        System = "Patent",
                                                        Title = ca.AppTitle ?? "",
                                                        CaseNumber = ca.CaseNumber,  
                                                        Country = ca.Country,
                                                        SubCase = ca.SubCase ?? "",
                                                        Status = ca.ApplicationStatus ?? ""
                                                    }).ToListAsync());                        
                    }

                    if (showTrademark)
                    {
                        exportData.AddRange(await _trademarkService.TmkTrademarks
                                                    .Where(tmk => tmk.TmkTrademarkStatus != null && tmk.TmkTrademarkStatus.ActiveSwitch != true
                                                        && tmk.ActionDues != null && tmk.ActionDues.Any(ad => ad.DueDates != null && ad.DueDates.Any(dd => dd.DateTaken == null))
                                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                                        && (!countryFilter.Any() || countryFilter.Contains(tmk.Country))
                                                    )
                                                    .Select(t => new SharedCaseListViewModel()
                                                    {                                                        
                                                        System = "Trademark",
                                                        Title = t.TrademarkName ?? "",
                                                        CaseNumber = t.CaseNumber,
                                                        Country = t.Country,
                                                        SubCase = t.SubCase ?? "",
                                                        Status = t.TrademarkStatus ?? ""
                                                    }).ToListAsync());                        
                    }

                    if (showGenMatter)
                    {
                        exportData.AddRange(await _matterService.QueryableList
                                                    .Where(m => ((m.GMMatterStatus != null && m.GMMatterStatus.ActiveSwitch != true)
                                                            || (m.TerminationEndDate != null && ((DateTime)m.TerminationEndDate).Date < DateTime.Now.Date))
                                                        && m.ActionsDue != null && m.ActionsDue.Any(ad => ad.DueDates != null && ad.DueDates.Any(dd => dd.DateTaken == null))
                                                        && (!clientFilter.Any() || clientFilter.Contains(m.ClientID ?? 0))
                                                        && (!countryFilter.Any() || (m.Countries != null && m.Countries.Any(c => c.GMCountry != null && countryFilter.Contains(c.GMCountry.Country ?? ""))))
                                                    )
                                                    .Select(m => new SharedCaseListViewModel()
                                                    {
                                                        System = "GeneralMatter",
                                                        Title = m.MatterTitle ?? "",
                                                        CaseNumber = m.CaseNumber,
                                                        Country = "",
                                                        SubCase = m.SubCase ?? "",
                                                        Status = m.MatterStatus ?? ""
                                                    }).ToListAsync());
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return new List<SharedCaseListViewModel>();
                }

                return exportData.OrderBy(d => d.System).ThenBy(d => d.CaseNumber).ThenBy(d => d.Country).ThenBy(d => d.SubCase).ThenBy(d => d.Title);
            }
            
        }

        public async Task<IEnumerable<ChartDTO>> TopProductsBySales(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var products = widget.CPiUserWidget.GetSetting<JArray>("Products");
            var years = widget.CPiUserWidget.GetSetting<JArray>("Years");
            
            string status = (settings.Property("SelectedStatus") != null ? (settings["SelectedStatus"] ?? "All").Value<string>() : "All") ?? "All";
            string system = (settings.Property("SelectedSystem") != null ? (settings["SelectedSystem"] ?? "Patent").Value<string>() : "Patent") ?? "Patent";

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var productFilter = products == null ? new List<int>() : products.Select(a => (int)a).ToList();
                var yearFilter = years == null ? new List<string>() { DateTime.Now.Year.ToString() } : years.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).ToList();
                var statusFilter = status == "Active" ? true : status == "Inactive" ? false : true;

                List<ChartDTO> data = new List<ChartDTO>();

                if (system.ToLower() == "patent")
                {
                    data.AddRange(await _productSaleService.QueryableList
                                        .Where(ps => ps.Product != null && ps.Product.Active
                                            && ps.Product.CountryApplicationProducts != null
                                            && ps.Product.CountryApplicationProducts.Any(app => (status == "All" || (app.Application!.PatApplicationStatus != null && app.Application.PatApplicationStatus.ActiveSwitch == statusFilter))
                                                                                        && (!clientFilter.Any() || clientFilter.Contains(app.Application!.Invention!.ClientID ?? 0))
                                                                                    )
                                            && (!productFilter.Any() || productFilter.Contains(ps.ProductId))
                                            && (!yearFilter.Any() || yearFilter.Contains(ps.Yr.ToString())))
                                        .GroupBy(grp => new { grp.Product!.ProductCode, grp.CurrencyType })
                                        .Select(sale => new ChartDTO()
                                        {
                                            Category = string.Format("{0}-{1}", sale.Key.ProductCode, sale.Key.CurrencyType),
                                            Group = "Product",
                                            Value = sale.Sum(s => s.Net)
                                        })
                                        .ToListAsync());
                }
                else if (system.ToLower() == "trademark")
                {
                    data.AddRange(await _productSaleService.QueryableList
                                        .Where(ps => ps.Product != null && ps.Product.Active
                                            && ps.Product.TrademarkProducts != null
                                            && ps.Product.TrademarkProducts.Any(tmk => (status == "All" || (tmk.Trademark!.TmkTrademarkStatus != null && tmk.Trademark.TmkTrademarkStatus.ActiveSwitch == statusFilter))
                                                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Trademark!.ClientID ?? 0)))
                                            && (!productFilter.Any() || productFilter.Contains(ps.ProductId))
                                            && (!yearFilter.Any() || yearFilter.Contains(ps.Yr.ToString())))
                                        .GroupBy(grp => new { grp.Product!.ProductCode, grp.CurrencyType })
                                        .Select(sale => new ChartDTO()
                                        {
                                            Category = string.Format("{0}-{1}", sale.Key.ProductCode, sale.Key.CurrencyType),
                                            Group = "Product",
                                            Value = sale.Sum(s => s.Net)
                                        })
                                        .ToListAsync());
                }
                else if (system.ToLower() == "general matter")
                {
                    data.AddRange(await _productSaleService.QueryableList
                                        .Where(ps => ps.Product != null && ps.Product.Active
                                            && ps.Product.GeneralMatterProducts != null
                                            && ps.Product.GeneralMatterProducts.Any(gm => (status == "All" || (gm.Matter!.GMMatterStatus != null && gm.Matter.GMMatterStatus.ActiveSwitch == statusFilter))
                                                                                    && (!clientFilter.Any() || clientFilter.Contains(gm.Matter!.ClientID ?? 0)))
                                            && (!productFilter.Any() || productFilter.Contains(ps.ProductId))
                                            && (!yearFilter.Any() || yearFilter.Contains(ps.Yr.ToString())))
                                        .GroupBy(grp => new { grp.Product!.ProductCode, grp.CurrencyType })
                                        .Select(sale => new ChartDTO()
                                        {
                                            Category = string.Format("{0}-{1}", sale.Key.ProductCode, sale.Key.CurrencyType),
                                            Group = "Product",
                                            Value = sale.Sum(s => s.Net)
                                        })
                                        .ToListAsync());
                }
                
                return data.OrderByDescending(o => o.Value).Take(5);
            }
            catch (Exception e)
            {
                var err = e.Message;
                return new List<ChartDTO>();
            }
        }

        public async Task<IEnumerable<ChartDTO>> ProductSalesByRegion(UserWidgetViewModel widget)
        {       
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var products = widget.CPiUserWidget.GetSetting<JArray>("Products");
            var years = widget.CPiUserWidget.GetSetting<JArray>("Years");
            var regions = widget.CPiUserWidget.GetSetting<JArray>("Regions");

            string status = settings.Property("SelectedStatus") != null ? settings["SelectedStatus"].Value<string>() : "All";
            string system = settings.Property("SelectedSystem") != null ? settings["SelectedSystem"].Value<string>() : "Patent";

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var productFilter = products == null ? new List<int>() : products.Select(a => (int)a).ToList();
                var yearFilter = years == null ? new List<string>() { DateTime.Now.Year.ToString() } : years.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();
                var regionFilter = regions == null ? new List<string>() : regions.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).Select(d => d.ToLower()).ToList();
                var statusFilter = status == "Active" ? true : status == "Inactive" ? false : true;

                var data = new List<ChartDTO>();

                if (system.ToLower() == "patent")
                {                    
                    var tempFilter = await _patCountryService.QueryableList
                                       .Where(c => !regionFilter.Any() || c.PatCountryAreas.Any(ca => regionFilter.Contains(ca.Area.Area.ToLower())))
                                       .Select(c => new { Country = c.Country, Area = c.PatCountryAreas.Select(a => a.Area.Area) })
                                       .SelectMany(ca => ca.Area.Select(a => new { Country = ca.Country, Area = a }))
                                       .Where(d => !regionFilter.Any() || regionFilter.Contains(d.Area.ToLower()))
                                       .ToListAsync();
                    var countriesFilter = tempFilter.Select(c => c.Country).Distinct().ToList();

                    var saleList = await _productSaleService.QueryableList
                                        .Where(ps => ps.Product.Active
                                            && ps.Product.CountryApplicationProducts.Any(app => (status == "All" || app.Application.PatApplicationStatus.ActiveSwitch == statusFilter)
                                                                                    && (!clientFilter.Any() || clientFilter.Contains(app.Application.Invention.Client.ClientID)))
                                            && (!productFilter.Any() || productFilter.Contains(ps.ProductId))
                                            && (!yearFilter.Any() || yearFilter.Contains(ps.Yr.ToString()))                                           
                                            && (!regionFilter.Any() || countriesFilter.Contains(ps.Country)))
                                        .GroupBy(grp => new { grp.Product.ProductCode, grp.Country, grp.Yr, grp.CurrencyType })
                                        .Select(sale => new ChartDTO()
                                        {
                                            Category = string.Format("{0}-{1}", sale.Key.ProductCode, sale.Key.CurrencyType),
                                            Group = sale.Key.Country,
                                            Color = sale.Key.Yr.ToString(),
                                            Value = sale.Sum(s => s.Net),
                                        })
                                        .ToListAsync();

                    data = saleList.Join(tempFilter,
                                     sale => sale.Group,
                                     filter => filter.Country,
                                     (sale, filter) => new ChartDTO() { Category = sale.Category, Group = filter.Area, Value = sale.Value })
                                    .GroupBy(grp => new { grp.Category, grp.Group })
                                    .Select(d => new ChartDTO()
                                    {
                                        Category = d.Key.Category,
                                        Group = d.Key.Group,
                                        Value = d.Sum(s => s.Value)
                                    })
                                    .ToList();
                }
                else if (system.ToLower() == "trademark")
                {
                    var tempFilter = await _tmkCountryService.QueryableList
                                       .Where(c => !regionFilter.Any() || c.TmkCountryAreas.Any(ca => regionFilter.Contains(ca.Area.Area.ToLower())))
                                       .Select(c => new { Country = c.Country, Area = c.TmkCountryAreas.Select(a => a.Area.Area) })
                                       .SelectMany(ca => ca.Area.Select(a => new { Country = ca.Country, Area = a }))
                                       .Where(d => !regionFilter.Any() || regionFilter.Contains(d.Area.ToLower()))
                                       .ToListAsync();
                    var countriesFilter = tempFilter.Select(c => c.Country).Distinct().ToList();

                    var saleList = await _productSaleService.QueryableList
                                        .Where(ps => ps.Product.Active
                                            && ps.Product.TrademarkProducts.Any(tmk => (status == "All" || tmk.Trademark.TmkTrademarkStatus.ActiveSwitch == statusFilter)
                                                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Trademark.Client.ClientID)))
                                            && (!productFilter.Any() || productFilter.Contains(ps.ProductId))
                                            && (!yearFilter.Any() || yearFilter.Contains(ps.Yr.ToString()))
                                            && (!regionFilter.Any() || countriesFilter.Contains(ps.Country)))
                                        .GroupBy(grp => new { grp.Product.ProductCode, grp.Country, grp.Yr, grp.CurrencyType })
                                        .Select(sale => new ChartDTO()
                                        {
                                            Category = string.Format("{0}-{1}", sale.Key.ProductCode, sale.Key.CurrencyType),
                                            Group = sale.Key.Country,
                                            Color = sale.Key.Yr.ToString(),
                                            Value = sale.Sum(s => s.Net),
                                        })
                                        .ToListAsync();

                    data = saleList.Join(tempFilter,
                                     sale => sale.Group,
                                     filter => filter.Country,
                                     (sale, filter) => new ChartDTO() { Category = sale.Category, Group = filter.Area, Value = sale.Value })
                                    .GroupBy(grp => new { grp.Category, grp.Group })
                                    .Select(d => new ChartDTO()
                                    {
                                        Category = d.Key.Category,
                                        Group = d.Key.Group,
                                        Value = d.Sum(s => s.Value)
                                    })
                                    .ToList();
                }
                else if (system.ToLower() == "general matter")
                {
                    var tempFilter = await _gmCountryService.QueryableList
                                       .Where(c => !regionFilter.Any() || c.GMAreaCountries.Any(ca => regionFilter.Contains(ca.GMArea.Area.ToLower())))
                                       .Select(c => new { Country = c.Country, Area = c.GMAreaCountries.Select(a => a.GMArea.Area) })
                                       .SelectMany(ca => ca.Area.Select(a => new { Country = ca.Country, Area = a }))
                                       .Where(d => !regionFilter.Any() || regionFilter.Contains(d.Area.ToLower()))
                                       .ToListAsync();
                    var countriesFilter = tempFilter.Select(c => c.Country).Distinct().ToList();

                    var saleList = await _productSaleService.QueryableList
                                        .Where(ps => ps.Product.Active
                                            && ps.Product.GeneralMatterProducts.Any(gm => (status == "All" || gm.Matter.GMMatterStatus.ActiveSwitch == statusFilter)
                                                                                    && (!clientFilter.Any() || clientFilter.Contains(gm.Matter.Client.ClientID)))
                                            && (!productFilter.Any() || productFilter.Contains(ps.ProductId))
                                            && (!yearFilter.Any() || yearFilter.Contains(ps.Yr.ToString()))
                                            && (!regionFilter.Any() || countriesFilter.Contains(ps.Country)))
                                        .GroupBy(grp => new { grp.Product.ProductCode, grp.Country, grp.Yr, grp.CurrencyType })
                                        .Select(sale => new ChartDTO()
                                        {
                                            Category = string.Format("{0}-{1}", sale.Key.ProductCode, sale.Key.CurrencyType),
                                            Group = sale.Key.Country,
                                            Color = sale.Key.Yr.ToString(),
                                            Value = sale.Sum(s => s.Net),
                                        })
                                        .ToListAsync();

                    data = saleList.Join(tempFilter,
                                     sale => sale.Group,
                                     filter => filter.Country,
                                     (sale, filter) => new ChartDTO() { Category = sale.Category, Group = filter.Area, Value = sale.Value })
                                    .GroupBy(grp => new { grp.Category, grp.Group })
                                    .Select(d => new ChartDTO()
                                    {
                                        Category = d.Key.Category,
                                        Group = d.Key.Group,
                                        Value = d.Sum(s => s.Value)
                                    })
                                    .ToList();
                }

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
            }
            return null;
        }

        public async Task<IEnumerable<ChartDTO>> ProductSalesByQuarter(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var products = widget.CPiUserWidget.GetSetting<JArray>("Products");

            string status = settings.Property("SelectedStatus") != null ? settings["SelectedStatus"].Value<string>() : "All";
            string system = settings.Property("SelectedSystem") != null ? settings["SelectedSystem"].Value<string>() : "Patent";
            string year = settings.Property("SelectedYear") != null ? settings["SelectedYear"].Value<string>() : DateTime.Now.Year.ToString();

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var productFilter = products == null ? new List<int>() : products.Select(a => (int)a).ToList();
                var statusFilter = status == "Active" ? true : status == "Inactive" ? false : true;

                var data = new List<ChartDTO>();

                if (system.ToLower() == "patent")
                {                   
                    data = _productSaleService.QueryableList
                                        .Where(ps => ps.Product.Active && ps.Yr.ToString() == year
                                            && ps.Product.CountryApplicationProducts.Any(app => (status == "All" || app.Application.PatApplicationStatus.ActiveSwitch == statusFilter)
                                                                                    && (!clientFilter.Any() || clientFilter.Contains(app.Application.Invention.Client.ClientID)))
                                            && (!productFilter.Any() || productFilter.Contains(ps.ProductId)))
                                        .Select(ps => new
                                        {
                                            ps.Product.ProductCode,
                                            ps.Yr,
                                            ps.CurrencyType,
                                            ps.Q1, 
                                            ps.Q2, 
                                            ps.Q3, 
                                            ps.Q4                                            
                                        })
                                        .AsEnumerable()
                                        .GroupBy(grp => new { grp.ProductCode, grp.Yr, grp.CurrencyType })
                                        .SelectMany(s => new List<ChartDTO>()
                                                        {
                                                                new ChartDTO()
                                                                {
                                                                    Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                                                    Value = s.Sum(d => d.Q1),
                                                                    Group = _localizer["Q1"]
                                                                },
                                                                new ChartDTO()
                                                                {
                                                                    Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                                                    Value = s.Sum(d => d.Q2),
                                                                    Group = _localizer["Q2"]
                                                                },
                                                                new ChartDTO()
                                                                {
                                                                    Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                                                    Value = s.Sum(d => d.Q3),
                                                                    Group = _localizer["Q3"]
                                                                },
                                                                new ChartDTO()
                                                                {
                                                                    Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                                                    Value = s.Sum(d => d.Q4),
                                                                    Group = _localizer["Q4"]
                                                                }
                                                        })
                                        .ToList();
                }
                else if (system.ToLower() == "trademark")
                {
                    data = _productSaleService.QueryableList
                                        .Where(ps => ps.Product.Active && ps.Yr.ToString() == year
                                            && ps.Product.TrademarkProducts.Any(tmk => (status == "All" || tmk.Trademark.TmkTrademarkStatus.ActiveSwitch == statusFilter)
                                                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Trademark.Client.ClientID)))
                                            && (!productFilter.Any() || productFilter.Contains(ps.ProductId)))
                                        .Select(ps => new
                                        {
                                            ps.Product.ProductCode,
                                            ps.Yr,
                                            ps.CurrencyType,
                                            ps.Q1,
                                            ps.Q2,
                                            ps.Q3,
                                            ps.Q4
                                        })
                                        .AsEnumerable()
                                        .GroupBy(grp => new { grp.ProductCode, grp.Yr, grp.CurrencyType })
                                        .SelectMany(s => new List<ChartDTO>()
                                                        {
                                                                new ChartDTO()
                                                                {
                                                                    Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                                                    Value = s.Sum(d => d.Q1),
                                                                    Group = _localizer["Q1"]
                                                                },
                                                                new ChartDTO()
                                                                {
                                                                    Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                                                    Value = s.Sum(d => d.Q2),
                                                                    Group = _localizer["Q2"]
                                                                },
                                                                new ChartDTO()
                                                                {
                                                                    Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                                                    Value = s.Sum(d => d.Q3),
                                                                    Group = _localizer["Q3"]
                                                                },
                                                                new ChartDTO()
                                                                {
                                                                    Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                                                    Value = s.Sum(d => d.Q4),
                                                                    Group = _localizer["Q4"]
                                                                }
                                                        })
                                        .ToList();
                }
                else if (system.ToLower() == "general matter")
                {
                    data = _productSaleService.QueryableList
                                        .Where(ps => ps.Product.Active && ps.Yr.ToString() == year
                                            && ps.Product.GeneralMatterProducts.Any(gm => (status == "All" || gm.Matter.GMMatterStatus.ActiveSwitch == statusFilter)
                                                                                    && (!clientFilter.Any() || clientFilter.Contains(gm.Matter.Client.ClientID)))
                                            && (!productFilter.Any() || productFilter.Contains(ps.ProductId)))
                                        .Select(ps => new
                                        {
                                            ps.Product.ProductCode,
                                            ps.Yr,
                                            ps.CurrencyType,
                                            ps.Q1,
                                            ps.Q2,
                                            ps.Q3,
                                            ps.Q4
                                        })
                                        .AsEnumerable()
                                        .GroupBy(grp => new { grp.ProductCode, grp.Yr, grp.CurrencyType })
                                        .SelectMany(s => new List<ChartDTO>()
                                                        {
                                                                new ChartDTO()
                                                                {
                                                                    Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                                                    Value = s.Sum(d => d.Q1),
                                                                    Group = _localizer["Q1"]
                                                                },
                                                                new ChartDTO()
                                                                {
                                                                    Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                                                    Value = s.Sum(d => d.Q2),
                                                                    Group = _localizer["Q2"]
                                                                },
                                                                new ChartDTO()
                                                                {
                                                                    Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                                                    Value = s.Sum(d => d.Q3),
                                                                    Group = _localizer["Q3"]
                                                                },
                                                                new ChartDTO()
                                                                {
                                                                    Category = string.Format("{0}-{1}", s.Key.ProductCode, s.Key.CurrencyType),
                                                                    Value = s.Sum(d => d.Q4),
                                                                    Group = _localizer["Q4"]
                                                                }
                                                        })
                                        .ToList();
                }

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
            }
            return null;
        }

        public async Task<IEnumerable<ChartDTO>> ProductSalesGrowth(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var products = widget.CPiUserWidget.GetSetting<JArray>("Products");
            var years = widget.CPiUserWidget.GetSetting<JArray>("Years");

            string status = settings.Property("SelectedStatus") != null ? settings["SelectedStatus"].Value<string>() : "All";
            string system = settings.Property("SelectedSystem") != null ? settings["SelectedSystem"].Value<string>() : "Patent";

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var productFilter = products == null ? new List<int>() : products.Select(a => (int)a).ToList();
                var yearFilter = years == null ? new List<string>() { DateTime.Now.Year.ToString() } : years.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();
                var statusFilter = status == "Active" ? true : status == "Inactive" ? false : true;

                var data = new List<ChartDTO>();

                if (system.ToLower() == "patent")
                {
                   data = _productSaleService.QueryableList
                                        .Where(ps => ps.Product.Active
                                            && ps.Product.CountryApplicationProducts.Any(app => (status == "All" || app.Application.PatApplicationStatus.ActiveSwitch == statusFilter)
                                                                                    && (!clientFilter.Any() || clientFilter.Contains(app.Application.Invention.Client.ClientID)))
                                            && (!productFilter.Any() || productFilter.Contains(ps.ProductId))
                                            && (!yearFilter.Any() || yearFilter.Contains(ps.Yr.ToString())))
                                        .Select(ps => new
                                        {
                                            ps.Product.ProductCode,
                                            ps.Yr,
                                            ps.CurrencyType,
                                            ps.Q1,
                                            ps.Q2,
                                            ps.Q3,
                                            ps.Q4
                                        })
                                        .AsEnumerable()
                                        .SelectMany(s => new List<ChartDTO>()
                                        {
                                                new ChartDTO()
                                                {
                                                    Category = _localizer["Q1"],
                                                    Value = s.Q1,
                                                    Group = string.Format("{0}-{1}-{2}", s.ProductCode, s.Yr.ToString(), s.CurrencyType)
                                                },
                                                new ChartDTO()
                                                {
                                                    Category = _localizer["Q2"],
                                                    Value = s.Q2,
                                                    Group = string.Format("{0}-{1}-{2}", s.ProductCode, s.Yr.ToString(), s.CurrencyType)
                                                },
                                                new ChartDTO()
                                                {
                                                    Category = _localizer["Q3"],
                                                    Value = s.Q3,
                                                    Group = string.Format("{0}-{1}-{2}", s.ProductCode, s.Yr.ToString(), s.CurrencyType)
                                                },
                                                new ChartDTO()
                                                {
                                                    Category = _localizer["Q4"],
                                                    Value = s.Q4,
                                                    Group = string.Format("{0}-{1}-{2}", s.ProductCode, s.Yr.ToString(), s.CurrencyType)
                                                }
                                        })
                                        .GroupBy(grp => new { Year = grp.Group, Quarter = grp.Category })
                                        .Select(s => new ChartDTO()
                                        {
                                            Category = s.Key.Quarter,
                                            Value = s.Sum(sale => sale.Value),
                                            Group = s.Key.Year
                                        })
                                        .ToList();
                }
                else if (system.ToLower() == "trademark")
                {
                    data = _productSaleService.QueryableList
                                        .Where(ps => ps.Product.Active
                                            && ps.Product.TrademarkProducts.Any(tmk => (status == "All" || tmk.Trademark.TmkTrademarkStatus.ActiveSwitch == statusFilter)
                                                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Trademark.Client.ClientID)))
                                            && (!productFilter.Any() || productFilter.Contains(ps.ProductId))
                                            && (!yearFilter.Any() || yearFilter.Contains(ps.Yr.ToString())))
                                        .Select(ps => new
                                        {
                                            ps.Product.ProductCode,
                                            ps.Yr,
                                            ps.CurrencyType,
                                            ps.Q1,
                                            ps.Q2,
                                            ps.Q3,
                                            ps.Q4
                                        })
                                        .AsEnumerable()
                                        .SelectMany(s => new List<ChartDTO>()
                                        {
                                                new ChartDTO()
                                                {
                                                    Category = _localizer["Q1"],
                                                    Value = s.Q1,
                                                    Group = string.Format("{0}-{1}-{2}", s.ProductCode, s.Yr.ToString(), s.CurrencyType)
                                                },
                                                new ChartDTO()
                                                {
                                                    Category = _localizer["Q2"],
                                                    Value = s.Q2,
                                                    Group = string.Format("{0}-{1}-{2}", s.ProductCode, s.Yr.ToString(), s.CurrencyType)
                                                },
                                                new ChartDTO()
                                                {
                                                    Category = _localizer["Q3"],
                                                    Value = s.Q3,
                                                    Group = string.Format("{0}-{1}-{2}", s.ProductCode, s.Yr.ToString(), s.CurrencyType)
                                                },
                                                new ChartDTO()
                                                {
                                                    Category = _localizer["Q4"],
                                                    Value = s.Q4,
                                                    Group = string.Format("{0}-{1}-{2}", s.ProductCode, s.Yr.ToString(), s.CurrencyType)
                                                }
                                        })
                                        .GroupBy(grp => new { Year = grp.Group, Quarter = grp.Category })
                                        .Select(s => new ChartDTO()
                                        {
                                            Category = s.Key.Quarter,
                                            Value = s.Sum(sale => sale.Value),
                                            Group = s.Key.Year
                                        })
                                        .ToList();
                }
                else if (system.ToLower() == "general matter")
                {
                    data = _productSaleService.QueryableList
                                        .Where(ps => ps.Product.Active
                                            && ps.Product.GeneralMatterProducts.Any(gm => (status == "All" || gm.Matter.GMMatterStatus.ActiveSwitch == statusFilter)
                                                                                    && (!clientFilter.Any() || clientFilter.Contains(gm.Matter.Client.ClientID)))
                                            && (!productFilter.Any() || productFilter.Contains(ps.ProductId))
                                            && (!yearFilter.Any() || yearFilter.Contains(ps.Yr.ToString())))
                                        .Select(ps => new
                                        {
                                            ps.Product.ProductCode,
                                            ps.Yr,
                                            ps.CurrencyType,
                                            ps.Q1,
                                            ps.Q2,
                                            ps.Q3,
                                            ps.Q4
                                        })
                                        .AsEnumerable()
                                        .SelectMany(s => new List<ChartDTO>()
                                        {
                                                new ChartDTO()
                                                {
                                                    Category = _localizer["Q1"],
                                                    Value = s.Q1,
                                                    Group = string.Format("{0}-{1}-{2}", s.ProductCode, s.Yr.ToString(), s.CurrencyType)
                                                },
                                                new ChartDTO()
                                                {
                                                    Category = _localizer["Q2"],
                                                    Value = s.Q2,
                                                    Group = string.Format("{0}-{1}-{2}", s.ProductCode, s.Yr.ToString(), s.CurrencyType)
                                                },
                                                new ChartDTO()
                                                {
                                                    Category = _localizer["Q3"],
                                                    Value = s.Q3,
                                                    Group = string.Format("{0}-{1}-{2}", s.ProductCode, s.Yr.ToString(), s.CurrencyType)
                                                },
                                                new ChartDTO()
                                                {
                                                    Category = _localizer["Q4"],
                                                    Value = s.Q4,
                                                    Group = string.Format("{0}-{1}-{2}", s.ProductCode, s.Yr.ToString(), s.CurrencyType)
                                                }
                                        })
                                        .GroupBy(grp => new { Year = grp.Group, Quarter = grp.Category })
                                        .Select(s => new ChartDTO()
                                        {
                                            Category = s.Key.Quarter,
                                            Value = s.Sum(sale => sale.Value),
                                            Group = s.Key.Year
                                        })
                                        .ToList();
                }

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<WorldwideCoverageViewModel>> ProductCoverage(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var products = widget.CPiUserWidget.GetSetting<JArray>("Products");

            string status = settings.Property("SelectedStatus") != null ? settings["SelectedStatus"].Value<string>() : "All";
            string system = settings.Property("SelectedSystem") != null ? settings["SelectedSystem"].Value<string>() : "Patent";

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var productFilter = products == null ? new List<int>() : products.Select(a => (int)a).ToList();
                var statusFilter = status == "Active" ? true : status == "Inactive" ? false : true;

                var data = new List<WorldwideCoverageViewModel>();

                if (system.ToLower() == "patent")
                {
                    data = await _countryApplicationService.CountryApplications
                                        .Where(app => (status == "All" || app.PatApplicationStatus.ActiveSwitch == statusFilter)
                                            && (!clientFilter.Any() || clientFilter.Contains(app.Invention.Client.ClientID))
                                            && (!productFilter.Any() || app.Products.Any(p => productFilter.Contains(p.ProductId)))
                                            && (app.Products.Any(pr => pr.Product.Active)))
                                        .GroupBy(grp => new {
                                            Longitude = (double?)grp.PatCountry.Longitude,
                                            Latitude = (double?)grp.PatCountry.Latitude,
                                            grp.Country,
                                            grp.PatCountry.CountryName
                                        })
                                        .Select(c => new WorldwideCoverageViewModel()
                                        {
                                            Longitude = (double)(c.Key.Longitude == null ? 0 : c.Key.Longitude),
                                            Latitude = (double)(c.Key.Latitude == null ? 0 : c.Key.Latitude),
                                            Country = c.Key.Country,
                                            CountryName = c.Key.CountryName,
                                            Value = c.Count(),
                                            Location = new decimal[] { (decimal)(c.Key.Latitude == null ? 0 : c.Key.Latitude), (decimal)(c.Key.Longitude == null ? 0 : c.Key.Longitude) }
                                        }).ToListAsync();
                }
                else if (system.ToLower() == "trademark")
                {
                    data = await _trademarkService.TmkTrademarks
                                        .Where(tmk => (status == "All" || tmk.TmkTrademarkStatus.ActiveSwitch == statusFilter)
                                            && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                            && (!productFilter.Any() || tmk.TmkProducts.Any(p => productFilter.Contains(p.ProductId)))
                                            && (tmk.TmkProducts.Any(pr => pr.Product.Active)))
                                        .GroupBy(grp => new {
                                            Longitude = (double?)grp.TmkCountry.Longitude,
                                            Latitude = (double?)grp.TmkCountry.Latitude,
                                            grp.Country,
                                            grp.TmkCountry.CountryName
                                        })
                                        .Select(c => new WorldwideCoverageViewModel()
                                        {
                                            Longitude = (double)(c.Key.Longitude == null ? 0 : c.Key.Longitude),
                                            Latitude = (double)(c.Key.Latitude == null ? 0 : c.Key.Latitude),
                                            Country = c.Key.Country,
                                            CountryName = c.Key.CountryName,
                                            Value = c.Count(),
                                            Location = new decimal[] { (decimal)(c.Key.Latitude == null ? 0 : c.Key.Latitude), (decimal)(c.Key.Longitude == null ? 0 : c.Key.Longitude) }
                                        }).ToListAsync();
                }
                else if (system.ToLower() == "general matter")
                {
                    var matIds = await _matterService.QueryableList
                                        .Where(gm => (status == "All" || gm.GMMatterStatus.ActiveSwitch == statusFilter)
                                                && (!clientFilter.Any() || clientFilter.Contains(gm.Client.ClientID))
                                                && (!productFilter.Any() || gm.GMProducts.Any(p => productFilter.Contains(p.ProductId)))
                                                && (gm.GMProducts.Any(pr => pr.Product.Active)))
                                        .Select(gm => gm.MatId)
                                        .ToListAsync();

                    data = await _matterCountryService.QueryableList
                                        .Where(gm => matIds.Contains(gm.MatId))
                                        .GroupBy(grp => new {
                                            Longitude = (double?)grp.GMCountry.Longitude,
                                            Latitude = (double?)grp.GMCountry.Latitude,
                                            grp.Country,
                                            grp.GMCountry.CountryName
                                        })
                                        .Select(c => new WorldwideCoverageViewModel()
                                        {
                                            Longitude = (double)(c.Key.Longitude == null ? 0 : c.Key.Longitude),
                                            Latitude = (double)(c.Key.Latitude == null ? 0 : c.Key.Latitude),
                                            Country = c.Key.Country,
                                            CountryName = c.Key.CountryName,
                                            Value = c.Count(),
                                            Location = new decimal[] { (decimal)(c.Key.Latitude == null ? 0 : c.Key.Latitude), (decimal)(c.Key.Longitude == null ? 0 : c.Key.Longitude) }
                                        }).ToListAsync();
                }

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;

                return null;
            }
        }

        public async Task<ChartDTO> ActiveByProduct(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var products = widget.CPiUserWidget.GetSetting<JArray>("Products");

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var productFilter = products == null ? new List<int>() : products.Select(a => (int)a).ToList();

                var widgetSettings = JObject.Parse(widget.CPiUserWidget.CPiWidget.Settings);
                string system = widgetSettings.Property("SelectedSystem") != null ? widgetSettings["SelectedSystem"].Value<string>() : "Patent";

                var data = new ChartDTO();
                int count = 0;

                if (system.ToLower() == "patent")
                {
                    count = await _countryApplicationService.CountryApplications
                                    .Where(app => app.PatApplicationStatus.ActiveSwitch
                                        && (!clientFilter.Any() || clientFilter.Contains(app.Invention.Client.ClientID))
                                        && (!productFilter.Any() || app.Products.Any(p => productFilter.Contains(p.ProductId)))
                                        && app.Products.Any(p => p.Product.Active))
                                        .CountAsync();
                    data.Category = _localizer["Active Patents"];
                    data.Color = widget.CPiUserWidget.CPiWidget.SeriesColors;
                }
                else if (system.ToLower() == "trademark")
                {
                    count = await _trademarkService.TmkTrademarks
                                    .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch
                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                        && (!productFilter.Any() || tmk.TmkProducts.Any(p => productFilter.Contains(p.ProductId)))
                                        && tmk.TmkProducts.Any(p => p.Product.Active))
                                        .CountAsync();
                    data.Category = _localizer["Trademarks"];
                    data.Color = widget.CPiUserWidget.CPiWidget.SeriesColors;
                }
                else if (system.ToLower() == "general matter")
                {
                    count = await _matterService.QueryableList
                                    .Where(gm => gm.GMMatterStatus.ActiveSwitch
                                        && (!clientFilter.Any() || clientFilter.Contains(gm.Client.ClientID))
                                        && (!productFilter.Any() || gm.GMProducts.Any(p => productFilter.Contains(p.ProductId)))
                                        && gm.GMProducts.Any(p => p.Product.Active))
                                        .CountAsync();
                    data.Category = _localizer["General Matter"];
                    data.Color = widget.CPiUserWidget.CPiWidget.SeriesColors;
                }

                data.Value = count;

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<CaseListViewModel>> PreviouslyViewdRecords(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            bool showPatent = settings.Property("ShowPatent") != null ? settings["ShowPatent"].Value<bool>() : true;
            bool showTrademark = settings.Property("ShowTrademark") != null ? settings["ShowTrademark"].Value<bool>() : true;
            bool showGenMatter = settings.Property("ShowGenMatter") != null ? settings["ShowGenMatter"].Value<bool>() : true;

            var policies = widget.CPiUserWidget.CPiWidget.Policy.Split(',').ToList().Select(p => p.Trim());
            var patPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Patent.ToUpper()));
            if (!string.IsNullOrEmpty(patPolicy) && showPatent)
                showPatent = (await _authorizationService.AuthorizeAsync(_user, patPolicy)).Succeeded;

            var tmkPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Trademark.ToUpper()));
            if (!string.IsNullOrEmpty(tmkPolicy) && showTrademark)
                showTrademark = (await _authorizationService.AuthorizeAsync(_user, tmkPolicy)).Succeeded;

            var gmPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.GeneralMatter.ToUpper()));
            if (!string.IsNullOrEmpty(gmPolicy) && showGenMatter)
                showGenMatter = (await _authorizationService.AuthorizeAsync(_user, gmPolicy)).Succeeded;

            var viewedBys = widget.CPiUserWidget.GetSetting<JArray>("ViewedBy");
            var viewedByFilter = viewedBys == null ? new List<string>() : viewedBys.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).ToList();

            string dateRange = settings.Property("DateRange") != null ? settings["DateRange"].Value<string>() : "Today";
            
            DateTime today = DateTime.Now.Date;
            DateTime startDate = today;
            DateTime endDate = today;

            switch (dateRange.ToUpper())
            {
                case "THIS WEEK":
                    startDate = today.FirstDayOfWeek();
                    endDate = today.LastDayOfWeek();
                    break;

                case "THIS MONTH":
                    startDate = today.FirstDayOfMonth();
                    endDate = today.LastDayOfMonth();
                    break;
            }

            List<CaseListViewModel> data = new List<CaseListViewModel>();
            
            try
            {
                var activityLog = _activityLogger.QueryableList.AsNoTracking().Where(d => d.ActivityDate.Date >= startDate.Date && d.ActivityDate.Date <= endDate.Date
                                                                                    && (!viewedByFilter.Any() || viewedByFilter.Contains(d.UserId)));
                if (showPatent)
                {
                    var tempUrl = _url.ActionLink("Detail", "CountryApplication", new { area = "Patent" }) + "/";
                    var filteredAppList = activityLog.Where(d => EF.Functions.Like(d.RequestUrl, $"%{tempUrl}%"))
                                                    .Select(d => new
                                                    {
                                                        ViewedId = Int32.Parse(d.RequestUrl.Substring(tempUrl.Length, (d.RequestUrl.IndexOf("?") < 0 ? d.RequestUrl.Length : d.RequestUrl.IndexOf("?")) - d.RequestUrl.IndexOf(tempUrl) - tempUrl.Length)),
                                                        ActivityDate = d.ActivityDate.Date
                                                    })
                                                    .Distinct()
                                                    .ToList();

                    data.AddRange(_countryApplicationService.CountryApplications
                                                    .Select(d => new
                                                    {
                                                        d.AppId,
                                                        d.CaseNumber,
                                                        d.AppTitle,
                                                        d.Country,
                                                        d.SubCase,
                                                        d.ApplicationStatus,
                                                        d.Invention.ClientID
                                                    })
                                                    .AsEnumerable()
                                                    .Where(d => (!clientFilter.Any() || clientFilter.Contains(d.ClientID ?? 0)))
                                                    .Join(filteredAppList, app => app.AppId, filtered => filtered.ViewedId, (app, filtered) => new CaseListViewModel()
                                                    {
                                                        Id = app.AppId,
                                                        IdType = "CountryApplication",
                                                        System = "Patent",
                                                        CaseNumber = app.CaseNumber,
                                                        Title = app.AppTitle,
                                                        Country = app.Country,
                                                        SubCase = app.SubCase,
                                                        Status = app.ApplicationStatus,
                                                        DueDate = filtered.ActivityDate
                                                    })                                                        
                                                    .ToList());
                }      
                if (showTrademark)
                {
                    var tempUrl = _url.ActionLink("Detail", "TmkTrademark", new { area = "Trademark" }) + "/";                    
                    var filteredTmkList = activityLog.Where(d => EF.Functions.Like(d.RequestUrl, $"%{tempUrl}%"))
                                                    .Select(d => new
                                                    {
                                                        ViewedId = Int32.Parse(d.RequestUrl.Substring(tempUrl.Length, (d.RequestUrl.IndexOf("?") < 0 ? d.RequestUrl.Length : d.RequestUrl.IndexOf("?")) - d.RequestUrl.IndexOf(tempUrl) - tempUrl.Length)),
                                                        ActivityDate = d.ActivityDate.Date
                                                    })
                                                    .Distinct()
                                                    .ToList();

                    data.AddRange(_trademarkService.TmkTrademarks
                                                    .Select(d => new
                                                    {
                                                        d.TmkId,
                                                        d.CaseNumber,
                                                        d.TrademarkName,
                                                        d.Country,
                                                        d.SubCase,
                                                        d.TrademarkStatus,
                                                        d.ClientID
                                                    })
                                                    .AsEnumerable()                                                    
                                                    .Where(d => (!clientFilter.Any() || clientFilter.Contains(d.ClientID ?? 0)))
                                                    .Join(filteredTmkList, tmk => tmk.TmkId, filtered => filtered.ViewedId, (tmk, filtered) => new CaseListViewModel()
                                                    {
                                                        Id = tmk.TmkId,
                                                        IdType = "TmkTrademark",
                                                        System = "Trademark",
                                                        CaseNumber = tmk.CaseNumber,
                                                        Title = tmk.TrademarkName,
                                                        Country = tmk.Country,
                                                        SubCase = tmk.SubCase,
                                                        Status = tmk.TrademarkStatus,
                                                        DueDate = filtered.ActivityDate
                                                    })
                                                    .ToList());
                }
                if (showGenMatter)
                {
                    var tempUrl = _url.ActionLink("Detail", "Matter", new { area = "GeneralMatter" }) + "/";
                    var filteredMatList = activityLog.Where(d => EF.Functions.Like(d.RequestUrl, $"%{tempUrl}%"))
                                                    .Select(d => new
                                                    {
                                                        ViewedId = Int32.Parse(d.RequestUrl.Substring(tempUrl.Length, (d.RequestUrl.IndexOf("?") < 0 ? d.RequestUrl.Length : d.RequestUrl.IndexOf("?")) - d.RequestUrl.IndexOf(tempUrl) - tempUrl.Length)),
                                                        ActivityDate = d.ActivityDate.Date
                                                    })
                                                    .Distinct()
                                                    .ToList();

                    data.AddRange(_matterService.QueryableList
                                                    .Select(d => new
                                                    {
                                                        d.MatId,
                                                        d.CaseNumber,
                                                        d.MatterTitle,                                                        
                                                        d.SubCase,
                                                        d.MatterStatus,
                                                        d.ClientID
                                                    })
                                                    .AsEnumerable()
                                                    .Where(d => (!clientFilter.Any() || clientFilter.Contains(d.ClientID ?? 0)))
                                                    .Join(filteredMatList, mat => mat.MatId, filtered => filtered.ViewedId, (mat, filtered) => new CaseListViewModel()
                                                    {
                                                        Id = mat.MatId,
                                                        IdType = "Matter",
                                                        System = "GeneralMatter",
                                                        CaseNumber = mat.CaseNumber,
                                                        Title = mat.MatterTitle,
                                                        SubCase = mat.SubCase,
                                                        Status = mat.MatterStatus,
                                                        DueDate = filtered.ActivityDate
                                                    })
                                                    .ToList());
                }
            }
            catch (Exception e)
            {
                var error = e.Message;
                return null;
            }
            return data.OrderBy(o => o.DueDate).ToList();
        }

        public async Task<IEnumerable<CaseListViewModel>> LatestDeDocketInstructions(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();

            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();

            bool showPatent = settings.Property("ShowPatent") != null ? (settings["ShowPatent"] ?? true).Value<bool>() : true;
            bool showTrademark = settings.Property("ShowTrademark") != null ? (settings["ShowTrademark"] ?? true).Value<bool>() : true;
            bool showGenMatter = settings.Property("ShowGenMatter") != null ? (settings["ShowGenMatter"] ?? true).Value<bool>() : true;

            var policies = widget.CPiUserWidget.CPiWidget.Policy.Split(',').ToList().Select(p => p.Trim());
            var patPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Patent.ToUpper()));
            if (!string.IsNullOrEmpty(patPolicy) && showPatent)
                showPatent = (await _authorizationService.AuthorizeAsync(_user, patPolicy)).Succeeded;

            var tmkPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Trademark.ToUpper()));
            if (!string.IsNullOrEmpty(tmkPolicy) && showTrademark)
                showTrademark = (await _authorizationService.AuthorizeAsync(_user, tmkPolicy)).Succeeded;

            var gmPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.GeneralMatter.ToUpper()));
            if (!string.IsNullOrEmpty(gmPolicy) && showGenMatter)
                showGenMatter = (await _authorizationService.AuthorizeAsync(_user, gmPolicy)).Succeeded;

            var instructedBys = widget.CPiUserWidget.GetSetting<JArray>("InstructedBy");
            var instructedByFilter = instructedBys == null ? new List<string>() : instructedBys.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).ToList();

            var instructions = widget.CPiUserWidget.GetSetting<JArray>("Instructions");
            var instructionFilter = instructions == null ? new List<string>() : instructions.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).ToList();

            string dateRange = (settings.Property("DateRange") != null ? (settings["DateRange"] ?? "Today").Value<string>() : "Today") ?? "Today";

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today;
            DateTime endDate = today;

            switch (dateRange.ToUpper())
            {
                case "THIS WEEK":
                    startDate = today.FirstDayOfWeek();
                    endDate = today.LastDayOfWeek();
                    break;

                case "THIS MONTH":
                    startDate = today.FirstDayOfMonth();
                    endDate = today.LastDayOfMonth();
                    break;
            }

            List<CaseListViewModel> data = new List<CaseListViewModel>();

            try
            {
                if (showPatent)
                {
                    data.AddRange(await _patDueDateService.QueryableList
                                                .Where(d => d.DeDocketOutstanding != null
                                                    && (d.DeDocketOutstanding.InstructionDate != null && ((DateTime)d.DeDocketOutstanding.InstructionDate).Date >= startDate.Date && ((DateTime)d.DeDocketOutstanding.InstructionDate).Date <= endDate.Date)
                                                    && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue!.CountryApplication!.Invention!.Attorney1ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDue.ResponsibleID ?? 0))                                                    
                                                    && (!instructedByFilter.Any() || instructedByFilter.Contains(d.DeDocketOutstanding.InstructedBy ?? ""))
                                                    && (!instructionFilter.Any() || instructionFilter.Contains(d.DeDocketOutstanding!.Instruction ?? ""))
                                                )
                                                .Select(d => new CaseListViewModel()
                                                {
                                                    Id = d.ActId,
                                                    IdType = "actiondue",
                                                    System = SystemType.Patent,
                                                    Title = d.PatActionDue!.CountryApplication!.Invention!.InvTitle,
                                                    CaseNumber = d.PatActionDue.CaseNumber,
                                                    Country = d.PatActionDue.Country,
                                                    SubCase = d.PatActionDue.SubCase,
                                                    Status = d.PatActionDue.CountryApplication.ApplicationStatus,
                                                    Action = d.ActionDue,
                                                    DueDate = d.DueDate,
                                                    Remarks = d.Remarks,
                                                    IsPastDue = d.DueDate < today ? 1 : 0
                                                })
                                                .ToListAsync());

                    if (patSettings.IsInventionActionOn)
                    {
                        data.AddRange(await _patInvDueDateService.QueryableList
                                                .Where(d => d.DeDocketOutstanding != null
                                                    && (d.DeDocketOutstanding.InstructionDate != null && ((DateTime)d.DeDocketOutstanding.InstructionDate).Date >= startDate.Date && ((DateTime)d.DeDocketOutstanding.InstructionDate).Date <= endDate.Date)
                                                    && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDueInv!.Invention!.ClientID ?? 0))
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv!.Invention!.Attorney1ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney2ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney3ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney4ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney5ID ?? 0)
                                                                               || attyFilter.Contains(d.PatActionDueInv.ResponsibleID ?? 0))                                                    
                                                    && (!instructedByFilter.Any() || instructedByFilter.Contains(d.DeDocketOutstanding.InstructedBy ?? ""))
                                                    && (!instructionFilter.Any() || instructionFilter.Contains(d.DeDocketOutstanding!.Instruction ?? ""))
                                                )
                                                .Select(d => new CaseListViewModel()
                                                {
                                                    Id = d.ActId,
                                                    IdType = "actiondueinv",
                                                    System = SystemType.Patent,
                                                    Title = d.PatActionDueInv!.Invention!.InvTitle,
                                                    CaseNumber = d.PatActionDueInv.CaseNumber,
                                                    Country = "",
                                                    SubCase = "",
                                                    Status = d.PatActionDueInv.Invention.DisclosureStatus,
                                                    Action = d.ActionDue,
                                                    DueDate = d.DueDate,
                                                    Remarks = d.Remarks,
                                                    IsPastDue = d.DueDate < today ? 1 : 0
                                                })
                                                .ToListAsync());
                    }
                }

                if (showTrademark)
                {
                    data.AddRange(await _tmkDueDateService.QueryableList                                            
                                            .Where(d => d.DeDocketOutstanding != null
                                                    && (d.DeDocketOutstanding.InstructionDate != null && ((DateTime)d.DeDocketOutstanding.InstructionDate).Date >= startDate.Date && ((DateTime)d.DeDocketOutstanding.InstructionDate).Date <= endDate.Date)
                                                    && (clientFilter.Count == 0 || clientFilter.Contains(d.TmkActionDue!.TmkTrademark!.ClientID ?? 0))
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue!.TmkTrademark!.Attorney1ID ?? 0)
                                                                               || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney2ID ?? 0)
                                                                               || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney3ID ?? 0)
                                                                               || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney4ID ?? 0)
                                                                               || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney5ID ?? 0)
                                                                               || attyFilter.Contains(d.TmkActionDue.ResponsibleID ?? 0))
                                                    && (!instructedByFilter.Any() || instructedByFilter.Contains(d.DeDocketOutstanding.InstructedBy ?? ""))
                                                    && (!instructionFilter.Any() || instructionFilter.Contains(d.DeDocketOutstanding.Instruction ?? ""))                                                    
                                                )
                                            .Select(d => new CaseListViewModel()
                                            {
                                                Id = d.ActId,
                                                IdType = "actiondue",
                                                System = SystemType.Trademark,
                                                Title = d.TmkActionDue!.TmkTrademark.TrademarkName,
                                                CaseNumber = d.TmkActionDue.CaseNumber,
                                                Country = d.TmkActionDue.Country,
                                                SubCase = d.TmkActionDue.SubCase,
                                                Status = d.TmkActionDue.TmkTrademark.TrademarkStatus,
                                                Action = d.ActionDue,
                                                DueDate = d.DueDate,
                                                Remarks = d.Remarks,
                                                IsPastDue = d.DueDate < today ? 1 : 0
                                            })
                                            .ToListAsync());
                }

                if (showGenMatter)
                {
                    data.AddRange(await _gmDueDateService.QueryableList                                            
                                            .Where(d => d.DeDocketOutstanding != null
                                                    && (d.DeDocketOutstanding.InstructionDate != null && ((DateTime)d.DeDocketOutstanding.InstructionDate).Date >= startDate.Date && ((DateTime)d.DeDocketOutstanding.InstructionDate).Date <= endDate.Date)
                                                    && (clientFilter.Count == 0 || clientFilter.Contains(d.GMActionDue!.GMMatter!.ClientID ?? 0))
                                                    && (!attyFilter.Any() 
                                                        || attyFilter.Contains(d.GMActionDue!.ResponsibleID ?? 0) 
                                                        || (d.GMActionDue!.GMMatter!.Attorneys != null && d.GMActionDue.GMMatter.Attorneys.Any(t => attyFilter.Contains(t.AttorneyID)))
                                                    )
                                                    && (!instructedByFilter.Any() || instructedByFilter.Contains(d.DeDocketOutstanding.InstructedBy ?? ""))
                                                    && (!instructionFilter.Any() || instructionFilter.Contains(d.DeDocketOutstanding.Instruction ?? ""))
                                                )
                                            .Select(d => new CaseListViewModel()
                                            {
                                                Id = d.ActId,
                                                IdType = "actiondue",
                                                System = SystemType.GeneralMatter,
                                                Title = d.GMActionDue!.GMMatter!.MatterTitle,
                                                CaseNumber = d.GMActionDue.CaseNumber,
                                                Country = "",
                                                SubCase = d.GMActionDue.SubCase,
                                                Status = d.GMActionDue.GMMatter.MatterStatus,
                                                Action = d.ActionDue,
                                                DueDate = d.DueDate,
                                                Remarks = d.Remarks,
                                                IsPastDue = d.DueDate < today ? 1 : 0
                                            })
                                            .ToListAsync());
                }
            }
            catch (Exception e)
            {
                var error = e.Message;
                return new List<CaseListViewModel>();
            }
            return data.OrderBy(o => o.DueDate).ToList();
        }

        public async Task<IEnumerable<object>> DelegatedActionsToYou(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();

            var settings = widget.CPiUserWidget.GetSetting();
            bool showPatent = settings.Property("ShowPatent") != null ? (settings["ShowPatent"] ?? true).Value<bool>() : true;
            bool showTrademark = settings.Property("ShowTrademark") != null ? (settings["ShowTrademark"] ?? true).Value<bool>() : true;
            bool showGenMatter = settings.Property("ShowGenMatter") != null ? (settings["ShowGenMatter"] ?? true).Value<bool>() : true;
            bool showDMS = settings.Property("ShowDMS") != null ? (settings["ShowDMS"] ?? true).Value<bool>() : true;

            var policies = widget.CPiUserWidget.CPiWidget.Policy.Split(',').ToList().Select(p => p.Trim());
            var patPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Patent.ToUpper()));
            if (!string.IsNullOrEmpty(patPolicy) && showPatent)
                showPatent = (await _authorizationService.AuthorizeAsync(_user, patPolicy)).Succeeded;

            var tmkPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Trademark.ToUpper()));
            if (!string.IsNullOrEmpty(tmkPolicy) && showTrademark)
                showTrademark = (await _authorizationService.AuthorizeAsync(_user, tmkPolicy)).Succeeded;

            var gmPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.GeneralMatter.ToUpper()));
            if (!string.IsNullOrEmpty(gmPolicy) && showGenMatter)
                showGenMatter = (await _authorizationService.AuthorizeAsync(_user, gmPolicy)).Succeeded;

            var dmsPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.DMS.ToUpper()));
            if (!string.IsNullOrEmpty(dmsPolicy) && showDMS)
                showDMS = (await _authorizationService.AuthorizeAsync(_user, dmsPolicy)).Succeeded;

            bool showPastDue = settings.Property("ShowPastDue") != null ? (settings["ShowPastDue"] ??false).Value<bool>() : false;
            string dateRange = (settings.Property("DateRange") != null ? (settings["DateRange"] ?? "").Value<string>() : "Today") ?? "Today";
            
            var userClients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = userClients == null ? new List<int>() : userClients.Select(a => (int)a).ToList();            

            var excludeIndicators = widget.CPiUserWidget.GetSetting<JArray>("ExcludeIndicators");
            var excludeIndicatorFilter = excludeIndicators == null ? new List<string>() : excludeIndicators.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).ToList();

            bool showInactiveCases = settings.Property("ShowInactiveCases") != null ? (settings["ShowInactiveCases"] ?? false).Value<bool>() : false;
            bool showOfficeAtions = settings.Property("ShowOfficeActions") != null ? (settings["ShowOfficeActions"] ?? false).Value<bool>() : false;

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today;
            DateTime endDate = today;

            switch (dateRange.ToUpper())
            {
                case "THIS WEEK":
                    startDate = showPastDue ? today.FirstDayOfWeek() : today;
                    endDate = today.LastDayOfWeek();
                    break;

                case "THIS MONTH":
                    startDate = showPastDue ? today.FirstDayOfMonth() : today;
                    endDate = today.LastDayOfMonth();
                    break;
                case "NEXT 30 DAYS":
                    startDate = today;
                    endDate = today.AddDays(30);
                    break;
            }

            List<CaseListViewModel> data = new List<CaseListViewModel>();
            List<QuickDocketExportViewModel> exportData = new List<QuickDocketExportViewModel>();

            var userId = _user.GetUserIdentifier();
            var groupIds = await _groupManager.CPiUserGroups.Where(d => d.UserId == userId).Select(d => d.GroupId).Distinct().ToListAsync();

            if (!widget.IsExport)
            {
                try
                {
                    if (showPatent)
                    {
                        data.AddRange(await _patDueDateService.QueryableList
                                        .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                            && (showInactiveCases || (d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue.CountryApplication.PatApplicationStatus.ActiveSwitch : false))   
                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0)) 
                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                            && (!showOfficeAtions || d.PatActionDue!.IsOfficeAction)
                                            && (d.Delegations != null && d.Delegations.Any(de => de.UserId == userId || groupIds.Contains(de.GroupId ?? 0)))
                                        )
                                        .Select(d => new CaseListViewModel()
                                        {
                                            Id = d.ActId,
                                            IdType = "actiondue",
                                            System = SystemType.Patent,
                                            Title = d.PatActionDue!.CountryApplication!.Invention!.InvTitle,
                                            CaseNumber = d.PatActionDue.CaseNumber,
                                            Country = d.PatActionDue.Country,
                                            SubCase = d.PatActionDue.SubCase,
                                            Status = d.PatActionDue.CountryApplication.ApplicationStatus,
                                            Action = d.ActionDue,
                                            DueDate = d.DueDate,
                                            Remarks = d.Remarks,
                                            IsPastDue = d.DueDate < today ? 1 : 0
                                        })
                                        .ToListAsync());

                        if (patSettings.IsInventionActionOn)
                        {
                            data.AddRange(await _patInvDueDateService.QueryableList
                                        .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                            //&& (showInactiveCases || d.PatActionDueInv!.Invention.DisclosureStatus)
                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDueInv!.Invention!.ClientID ?? 0))
                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                            && (!showOfficeAtions || d.PatActionDueInv!.IsOfficeAction)
                                            && (d.Delegations != null && d.Delegations.Any(de => de.UserId == userId || groupIds.Contains(de.GroupId ?? 0)))
                                        )
                                        .Select(d => new CaseListViewModel()
                                        {
                                            Id = d.ActId,
                                            IdType = "actiondueinv",
                                            System = SystemType.Patent,
                                            Title = d.PatActionDueInv!.Invention!.InvTitle,
                                            CaseNumber = d.PatActionDueInv.CaseNumber,
                                            Country = "",
                                            SubCase = "",
                                            Status = d.PatActionDueInv.Invention.DisclosureStatus,
                                            Action = d.ActionDue,
                                            DueDate = d.DueDate,
                                            Remarks = d.Remarks,
                                            IsPastDue = d.DueDate < today ? 1 : 0
                                        })
                                        .ToListAsync());
                        }
                    }

                    if (showTrademark)
                    {
                        data.AddRange(await _tmkDueDateService.QueryableList
                                        .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                            && (showInactiveCases || (d.TmkActionDue!.TmkTrademark!.TmkTrademarkStatus != null ? d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.ActiveSwitch : false)) 
                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.TmkActionDue!.TmkTrademark.ClientID ?? 0))  
                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                            && (!showOfficeAtions || d.TmkActionDue!.IsOfficeAction)
                                            && (d.Delegations != null && d.Delegations.Any(de => de.UserId == userId || groupIds.Contains(de.GroupId ?? 0)))
                                        )
                                        .Select(d => new CaseListViewModel()
                                        {
                                            Id = d.ActId,
                                            IdType = "actiondue",
                                            System = SystemType.Trademark,
                                            Title = d.TmkActionDue!.TmkTrademark.TrademarkName,
                                            CaseNumber = d.TmkActionDue.CaseNumber,
                                            Country = d.TmkActionDue.Country,
                                            SubCase = d.TmkActionDue.SubCase,
                                            Status = d.TmkActionDue.TmkTrademark.TrademarkStatus,
                                            Action = d.ActionDue,
                                            DueDate = d.DueDate,
                                            Remarks = d.Remarks,
                                            IsPastDue = d.DueDate < today ? 1 : 0
                                        })
                                        .ToListAsync());
                    }

                    if (showGenMatter && !showOfficeAtions)
                    {
                        data.AddRange(await _gmDueDateService.QueryableList
                                    .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                        && (showInactiveCases || (d.GMActionDue!.GMMatter!.GMMatterStatus != null ? d.GMActionDue.GMMatter.GMMatterStatus.ActiveSwitch : false))                                            
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.GMActionDue!.GMMatter!.ClientID ?? 0))
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                        && (d.Delegations != null && d.Delegations.Any(de => de.UserId == userId || groupIds.Contains(de.GroupId ?? 0)))
                                    )
                                    .Select(d => new CaseListViewModel()
                                    {
                                        Id = d.ActId,
                                        IdType = "actiondue",
                                        System = SystemType.GeneralMatter,
                                        Title = d.GMActionDue!.GMMatter!.MatterTitle,
                                        CaseNumber = d.GMActionDue.CaseNumber,
                                        Country = "",
                                        SubCase = d.GMActionDue.SubCase,
                                        Status = d.GMActionDue.GMMatter.MatterStatus,
                                        Action = d.ActionDue,
                                        DueDate = d.DueDate,
                                        Remarks = d.Remarks,
                                        IsPastDue = d.DueDate < today ? 1 : 0
                                    })
                                    .ToListAsync());
                    }

                    if (showDMS && !showOfficeAtions)
                    {
                        data.AddRange(await _dmsDueDateService.QueryableList
                                    .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate  
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.DMSActionDue!.Disclosure!.ClientID ?? 0))
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                        && (d.Delegations != null && d.Delegations.Any(de => de.UserId == userId || groupIds.Contains(de.GroupId ?? 0)))
                                    )
                                    .Select(d => new CaseListViewModel()
                                    {
                                        Id = d.ActId,
                                        IdType = "actiondue",
                                        System = SystemType.DMS,
                                        Title = d.DMSActionDue!.Disclosure!.DisclosureTitle,
                                        CaseNumber = d.DMSActionDue.DisclosureNumber,
                                        Country = "",
                                        SubCase = "",
                                        Status = d.DMSActionDue.Disclosure.DisclosureStatus,
                                        Action = d.ActionDue,
                                        DueDate = d.DueDate,
                                        Remarks = d.Remarks,
                                        IsPastDue = d.DueDate < today ? 1 : 0
                                    })
                                    .ToListAsync());
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return new List<CaseListViewModel>();
                }

                return data.OrderBy(d => d.DueDate).ThenBy(d => d.CaseNumber).ThenBy(d => d.Country).ThenBy(d => d.SubCase).ThenBy(d => d.Action);
            }
            else
            {
                try
                {
                    if (showPatent)
                    {
                        exportData.AddRange(await _patDueDateService.QueryableList                                    
                                    .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                            && (showInactiveCases || (d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue.CountryApplication.PatApplicationStatus.ActiveSwitch : false))
                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                            && (!showOfficeAtions || d.PatActionDue!.IsOfficeAction)
                                            && (d.Delegations != null && d.Delegations.Any(de => de.UserId == userId || groupIds.Contains(de.GroupId ?? 0)))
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
                                    .ToListAsync());

                        if (patSettings.IsInventionActionOn)
                        {
                            exportData.AddRange(await _patInvDueDateService.QueryableList
                                        .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                            //&& (showInactiveCases || d.PatActionDueInv!.Invention.DisclosureStatus)
                                            && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDueInv!.Invention!.ClientID ?? 0))
                                            && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                            && (!showOfficeAtions || d.PatActionDueInv!.IsOfficeAction)
                                            && (d.Delegations != null && d.Delegations.Any(de => de.UserId == userId || groupIds.Contains(de.GroupId ?? 0)))
                                        )
                                    .Select(d => new QuickDocketExportViewModel()
                                    {
                                        DueDate = d.DueDate,
                                        ActionDue = d.ActionDue,
                                        Indicator = d.Indicator,
                                        CaseNumber = d.PatActionDueInv!.CaseNumber,
                                        Country = "",
                                        SubCase = "",
                                        CaseType = "",
                                        Status = d.PatActionDueInv.Invention!.DisclosureStatus,
                                        Client = d.PatActionDueInv.Invention!.Client != null ? d.PatActionDueInv.Invention!.Client.ClientCode : "",
                                        Attorney1 = d.PatActionDueInv.Invention.Attorney1 != null ? d.PatActionDueInv.Invention.Attorney1.AttorneyCode : "",
                                        Attorney2 = d.PatActionDueInv.Invention.Attorney2 != null ? d.PatActionDueInv.Invention.Attorney2.AttorneyCode : "",
                                        Attorney3 = d.PatActionDueInv.Invention.Attorney3 != null ? d.PatActionDueInv.Invention.Attorney3.AttorneyCode : "",
                                        Responsible = d.PatActionDueInv.Responsible != null ? d.PatActionDueInv.Responsible.AttorneyCode : "",
                                        AppNumber = "",
                                        FilDate = null,
                                        System = SystemType.Patent,
                                        Owner = d.PatActionDueInv.Invention.Owners != null ? string.Join(", ", d.PatActionDueInv.Invention.Owners.Select(o => o.Owner != null ? o.Owner.OwnerCode : "")) : "",
                                        ClientRef = d.PatActionDueInv.Invention.ClientRef,
                                        PatRegNumber = "",
                                        IssRegDate = null,
                                        Title = d.PatActionDueInv.Invention.InvTitle,
                                        DueDateRemarks = d.Remarks
                                    })
                                    .OrderBy(t => t.DueDate)
                                    .ToListAsync());
                        }
                    }

                    if (showTrademark)
                    {
                        exportData.AddRange(await _tmkDueDateService.QueryableList
                                .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                    && (showInactiveCases || (d.TmkActionDue!.TmkTrademark!.TmkTrademarkStatus != null ? d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.ActiveSwitch : false))
                                    && (clientFilter.Count == 0 || clientFilter.Contains(d.TmkActionDue!.TmkTrademark.ClientID ?? 0))
                                    && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                    && (!showOfficeAtions || d.TmkActionDue!.IsOfficeAction)
                                    && (d.Delegations != null && d.Delegations.Any(de => de.UserId == userId || groupIds.Contains(de.GroupId ?? 0)))
                                )
                                .Select(d => new QuickDocketExportViewModel()
                                {
                                    DueDate = d.DueDate,
                                    ActionDue = d.ActionDue,
                                    Indicator = d.Indicator,
                                    CaseNumber = d.TmkActionDue!.CaseNumber,
                                    Country = d.TmkActionDue.Country,
                                    SubCase = d.TmkActionDue.SubCase,
                                    CaseType = d.TmkActionDue.TmkTrademark.CaseType,
                                    Status = d.TmkActionDue.TmkTrademark.TrademarkStatus,
                                    Client = d.TmkActionDue.TmkTrademark!.Client != null ? d.TmkActionDue.TmkTrademark!.Client.ClientCode : "",
                                    Attorney1 = d.TmkActionDue.TmkTrademark.Attorney1 != null ? d.TmkActionDue.TmkTrademark.Attorney1.AttorneyCode : "",
                                    Attorney2 = d.TmkActionDue.TmkTrademark.Attorney2 != null ? d.TmkActionDue.TmkTrademark.Attorney2.AttorneyCode : "",
                                    Attorney3 = d.TmkActionDue.TmkTrademark.Attorney3 != null ? d.TmkActionDue.TmkTrademark.Attorney3.AttorneyCode : "",
                                    Responsible = d.TmkActionDue.Responsible != null ? d.TmkActionDue.Responsible.AttorneyCode : "",
                                    AppNumber = d.TmkActionDue.TmkTrademark.AppNumber,
                                    FilDate = d.TmkActionDue.TmkTrademark.FilDate,
                                    System = SystemType.Trademark,
                                    Owner = d.TmkActionDue.TmkTrademark.Owners != null ? string.Join(", ", d.TmkActionDue.TmkTrademark.Owners.Select(o => o.Owner != null ? o.Owner.OwnerCode : "")) : "",
                                    ClientRef = d.TmkActionDue.TmkTrademark.ClientRef,
                                    PatRegNumber = d.TmkActionDue.TmkTrademark.RegNumber,
                                    IssRegDate = d.TmkActionDue.TmkTrademark.RegDate,
                                    Title = d.TmkActionDue.TmkTrademark.TrademarkName,
                                    DueDateRemarks = d.Remarks
                                })
                                .OrderBy(t => t.DueDate)
                                .ToListAsync());
                    }

                    if (showGenMatter && !showOfficeAtions)
                    {
                        exportData.AddRange(await _gmDueDateService.QueryableList
                                .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                    && (showInactiveCases || (d.GMActionDue!.GMMatter!.GMMatterStatus != null ? d.GMActionDue.GMMatter.GMMatterStatus.ActiveSwitch : false))
                                    && (clientFilter.Count == 0 || clientFilter.Contains(d.GMActionDue!.GMMatter!.ClientID ?? 0))
                                    && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                    && (d.Delegations != null && d.Delegations.Any(de => de.UserId == userId || groupIds.Contains(de.GroupId ?? 0)))
                                )
                                .Select(d => new QuickDocketExportViewModel()
                                {
                                    DueDate = d.DueDate,
                                    ActionDue = d.ActionDue,
                                    Indicator = d.Indicator,
                                    CaseNumber = d.GMActionDue!.CaseNumber,
                                    Country = "",
                                    SubCase = d.GMActionDue.SubCase,
                                    CaseType = d.GMActionDue.GMMatter!.MatterType,
                                    Status = d.GMActionDue.GMMatter.MatterStatus,
                                    Client = d.GMActionDue.GMMatter.Client != null ? d.GMActionDue.GMMatter.Client.ClientCode : "",
                                    Attorney1 = d.GMActionDue.GMMatter.Attorneys != null ? d.GMActionDue.GMMatter.Attorneys.OrderBy(t => t.OrderOfEntry).Select(t => t.Attorney != null ? t.Attorney.AttorneyCode : "").FirstOrDefault() : "",
                                    Attorney2 = d.GMActionDue.GMMatter.Attorneys != null ? d.GMActionDue.GMMatter.Attorneys.OrderBy(t => t.OrderOfEntry).Select(t => t.Attorney != null ? t.Attorney.AttorneyCode : "").Skip(1).FirstOrDefault() : "",
                                    Attorney3 = d.GMActionDue.GMMatter.Attorneys != null ? d.GMActionDue.GMMatter.Attorneys.OrderBy(t => t.OrderOfEntry).Select(t => t.Attorney != null ? t.Attorney.AttorneyCode : "").Skip(2).FirstOrDefault() : "",
                                    Responsible = d.GMActionDue.Responsible != null ? d.GMActionDue.Responsible.AttorneyCode : "",
                                    AppNumber = "",
                                    FilDate = d.GMActionDue.GMMatter.EffectiveOpenDate,
                                    System = SystemType.GeneralMatter,
                                    Owner = "",
                                    ClientRef = d.GMActionDue.GMMatter.ClientRef,
                                    PatRegNumber = "",
                                    IssRegDate = d.GMActionDue.GMMatter.TerminationEndDate,
                                    Title = d.GMActionDue.GMMatter.MatterTitle,
                                    DueDateRemarks = d.Remarks
                                })
                                .OrderBy(t => t.DueDate)
                                .ToListAsync());
                    }

                    if (showDMS && !showOfficeAtions)
                    {
                        exportData.AddRange(await _dmsDueDateService.QueryableList
                                .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                    && (clientFilter.Count == 0 || clientFilter.Contains(d.DMSActionDue!.Disclosure!.ClientID ?? 0))
                                    && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                    && (d.Delegations != null && d.Delegations.Any(de => de.UserId == userId || groupIds.Contains(de.GroupId ?? 0)))
                                )
                                .Select(d => new QuickDocketExportViewModel()
                                {
                                    DueDate = d.DueDate,
                                    ActionDue = d.ActionDue,
                                    Indicator = d.Indicator,
                                    CaseNumber = d.DMSActionDue!.Disclosure!.DisclosureNumber,
                                    Country = "",
                                    SubCase = "",
                                    CaseType = "",
                                    Status = d.DMSActionDue.Disclosure.DisclosureStatus,
                                    Client = d.DMSActionDue.Disclosure.Client != null ? d.DMSActionDue.Disclosure.Client.ClientCode : "",
                                    Attorney1 = d.DMSActionDue.Disclosure.Attorney != null ? d.DMSActionDue.Disclosure.Attorney.AttorneyCode : "",
                                    Attorney2 = "",
                                    Attorney3 = "",
                                    Responsible = d.DMSActionDue.Responsible != null ? d.DMSActionDue.Responsible.AttorneyCode : "",
                                    AppNumber = "",
                                    FilDate = null,
                                    System = SystemType.DMS,
                                    Owner = d.DMSActionDue.Disclosure.Owner != null ? d.DMSActionDue.Disclosure.Owner.OwnerCode : "",
                                    ClientRef = "",
                                    PatRegNumber = "",
                                    IssRegDate = null,
                                    Title = d.DMSActionDue.Disclosure.DisclosureTitle,
                                    DueDateRemarks = d.Remarks
                                })
                                .OrderBy(t => t.DueDate)
                                .ToListAsync());
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return new List<QuickDocketExportViewModel>();
                }

                return exportData.OrderBy(d => d.DueDate).ThenBy(d => d.CaseNumber).ThenBy(d => d.Country).ThenBy(d => d.SubCase).ThenBy(d => d.ActionDue);
            }
        }

        public async Task<IEnumerable<object>> DelegatedActionsToOthers(UserWidgetViewModel widget)
        {
            var patSettings = await _patSettings.GetSetting();

            var settings = widget.CPiUserWidget.GetSetting();
            bool showPatent = settings.Property("ShowPatent") != null ? (settings["ShowPatent"] ?? true).Value<bool>() : true;
            bool showTrademark = settings.Property("ShowTrademark") != null ? (settings["ShowTrademark"] ?? true).Value<bool>() : true;
            bool showGenMatter = settings.Property("ShowGenMatter") != null ? (settings["ShowGenMatter"] ?? true).Value<bool>() : true;
            bool showDMS = settings.Property("ShowDMS") != null ? (settings["ShowDMS"] ?? false).Value<bool>() : true;

            var policies = widget.CPiUserWidget.CPiWidget.Policy.Split(',').ToList().Select(p => p.Trim());
            var patPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Patent.ToUpper()));
            if (!string.IsNullOrEmpty(patPolicy) && showPatent)
                showPatent = (await _authorizationService.AuthorizeAsync(_user, patPolicy)).Succeeded;

            var tmkPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Trademark.ToUpper()));
            if (!string.IsNullOrEmpty(tmkPolicy) && showTrademark)
                showTrademark = (await _authorizationService.AuthorizeAsync(_user, tmkPolicy)).Succeeded;

            var gmPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.GeneralMatter.ToUpper()));
            if (!string.IsNullOrEmpty(gmPolicy) && showGenMatter)
                showGenMatter = (await _authorizationService.AuthorizeAsync(_user, gmPolicy)).Succeeded;

            var dmsPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.DMS.ToUpper()));
            if (!string.IsNullOrEmpty(dmsPolicy) && showDMS)
                showDMS = (await _authorizationService.AuthorizeAsync(_user, dmsPolicy)).Succeeded;

            bool showPastDue = settings.Property("ShowPastDue") != null ? (settings["ShowPastDue"] ?? false).Value<bool>() : false;
            string dateRange = (settings.Property("DateRange") != null ? (settings["DateRange"] ?? "").Value<string>() : "Today") ?? "Today";

            var userClients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = userClients == null ? new List<int>() : userClients.Select(a => (int)a).ToList();

            var userGroups = widget.CPiUserWidget.GetSetting<JArray>("UserGroups");
            var userGroupFilter = userGroups == null ? new List<int>() : userGroups.Select(a => (int)a).ToList();

            var users = widget.CPiUserWidget.GetSetting<JArray>("Users");
            var userFilter = users == null ? new List<string>() : users.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).ToList();

            var excludeIndicators = widget.CPiUserWidget.GetSetting<JArray>("ExcludeIndicators");
            var excludeIndicatorFilter = excludeIndicators == null ? new List<string>() : excludeIndicators.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).ToList();

            bool showInactiveCases = settings.Property("ShowInactiveCases") != null ? (settings["ShowInactiveCases"] ?? false).Value<bool>() : false;
            bool showOfficeAtions = settings.Property("ShowOfficeActions") != null ? (settings["ShowOfficeActions"] ?? false).Value<bool>() : false;

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today;
            DateTime endDate = today;

            switch (dateRange.ToUpper())
            {
                case "THIS WEEK":
                    startDate = showPastDue ? today.FirstDayOfWeek() : today;
                    endDate = today.LastDayOfWeek();
                    break;

                case "THIS MONTH":
                    startDate = showPastDue ? today.FirstDayOfMonth() : today;
                    endDate = today.LastDayOfMonth();
                    break;
                case "NEXT 30 DAYS":
                    startDate = today;
                    endDate = today.AddDays(30);
                    break;
            }

            List<CaseListViewModel> data = new List<CaseListViewModel>();
            List<QuickDocketExportViewModel> exportData = new List<QuickDocketExportViewModel>();

            var currentUserId = _user.GetUserIdentifier();

            var userGroupList = await _groupManager.CPiUserGroups.Select(d => new { d.UserId, d.GroupId }).ToListAsync();

            var filteredUserIds = new List<string>();
            var filteredGroupIds = new List<int>();

            //Filter by users only
            if (userFilter.Any() && !userGroupFilter.Any())
            {
                filteredUserIds = userFilter;
                filteredGroupIds = userGroupList.Where(d => userFilter.Contains(d.UserId)).Select(d => d.GroupId).Distinct().ToList(); ;
            }
            //Filter by groups only - get all users from groups
            else if (!userFilter.Any() && userGroupFilter.Any())
            {
                filteredUserIds = userGroupList.Where(d => userGroupFilter.Contains(d.GroupId)).Select(d => d.UserId).Distinct().ToList();
                filteredGroupIds = userGroupFilter;
            }
            //Filter by users and groups combined - filter by groups then users
            else if (userFilter.Any() && userGroupFilter.Any())
            {
                filteredUserIds = userGroupList.Where(d => userGroupFilter.Contains(d.GroupId))
                                                .Select(d => d.UserId)
                                                .Where(d => userFilter.Contains(d))
                                                .Distinct().ToList();

                filteredGroupIds = userGroupList.Where(d => userFilter.Contains(d.UserId))
                                                .Select(d => d.GroupId)
                                                .Where(d => userGroupFilter.Contains(d))
                                                .Distinct().ToList();
            }

            if (!widget.IsExport)
            {
                try
                {   
                    if (showPatent)
                    {
                        data.AddRange(await _patDueDateService.QueryableList
                                    .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                        && (showInactiveCases || (d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue!.CountryApplication!.PatApplicationStatus!.ActiveSwitch : false))                                        
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                        && (!showOfficeAtions || d.PatActionDue!.IsOfficeAction)
                                        && (d.Delegations != null && d.Delegations.Any(de => de.UserId != currentUserId &&
                                            ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                && (!userFilter.Any() || !userGroupFilter.Any()))
                                            || (!userFilter.Any() && !userGroupFilter.Any()))
                                        )
                                    )
                                    .Select(d => new CaseListViewModel()
                                    {
                                        Id = d.ActId,
                                        IdType = "actiondue",
                                        System = SystemType.Patent,
                                        Title = d.PatActionDue!.CountryApplication!.Invention!.InvTitle,
                                        CaseNumber = d.PatActionDue.CaseNumber,
                                        Country = d.PatActionDue.Country,
                                        SubCase = d.PatActionDue.SubCase,
                                        Status = d.PatActionDue.CountryApplication.ApplicationStatus,
                                        Action = d.ActionDue,
                                        DueDate = d.DueDate,
                                        Remarks = d.Remarks,
                                        IsPastDue = d.DueDate < today ? 1 : 0
                                    })
                                    .ToListAsync());

                        if (patSettings.IsInventionActionOn)
                        {
                            data.AddRange(await _patInvDueDateService.QueryableList
                                                                .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                                                    //&& (showInactiveCases || d.PatActionDueInv.Invention.DisclosureStatus.ActiveSwitch)
                                                                    && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDueInv!.Invention!.ClientID ?? 0))
                                                                    && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                                                    && (!showOfficeAtions || d.PatActionDueInv!.IsOfficeAction)
                                                                    && (d.Delegations != null && d.Delegations.Any(de => de.UserId != currentUserId &&
                                                                        ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                                            && (!userFilter.Any() || !userGroupFilter.Any()))
                                                                        || (!userFilter.Any() && !userGroupFilter.Any()))
                                                                    )
                                                                )
                                                                .Select(d => new CaseListViewModel()
                                                                {
                                                                    Id = d.ActId,
                                                                    IdType = "actiondueinv",
                                                                    System = SystemType.Patent,
                                                                    Title = d.PatActionDueInv!.Invention!.InvTitle,
                                                                    CaseNumber = d.PatActionDueInv.CaseNumber,
                                                                    Country = "",
                                                                    SubCase = "",
                                                                    Status = d.PatActionDueInv.Invention.DisclosureStatus,
                                                                    Action = d.ActionDue,
                                                                    DueDate = d.DueDate,
                                                                    Remarks = d.Remarks,
                                                                    IsPastDue = d.DueDate < today ? 1 : 0
                                                                })
                                                                .ToListAsync());
                        }

                    }

                    if (showTrademark)
                    {
                        data.AddRange(await _tmkDueDateService.QueryableList
                                    .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                        && (showInactiveCases || (d.TmkActionDue!.TmkTrademark!.TmkTrademarkStatus != null ? d.TmkActionDue!.TmkTrademark!.TmkTrademarkStatus.ActiveSwitch : false))
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.TmkActionDue!.TmkTrademark!.ClientID ?? 0))
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                        && (!showOfficeAtions || d.TmkActionDue!.IsOfficeAction)
                                        && (d.Delegations != null && d.Delegations.Any(de => de.UserId != currentUserId &&
                                            ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                && (!userFilter.Any() || !userGroupFilter.Any()))
                                            || (!userFilter.Any() && !userGroupFilter.Any()))
                                        )
                                    )
                                    .Select(d => new CaseListViewModel()
                                    {
                                        Id = d.ActId,
                                        IdType = "actiondue",
                                        System = SystemType.Trademark,
                                        Title = d.TmkActionDue!.TmkTrademark.TrademarkName,
                                        CaseNumber = d.TmkActionDue.CaseNumber,
                                        Country = d.TmkActionDue.Country,
                                        SubCase = d.TmkActionDue.SubCase,
                                        Status = d.TmkActionDue.TmkTrademark.TrademarkStatus,
                                        Action = d.ActionDue,
                                        DueDate = d.DueDate,
                                        Remarks = d.Remarks,
                                        IsPastDue = d.DueDate < today ? 1 : 0
                                    })
                                    .ToListAsync());
                    }

                    if (showGenMatter && !showOfficeAtions)
                    {
                        data.AddRange(await _gmDueDateService.QueryableList
                                    .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                        && (showInactiveCases || (d.GMActionDue!.GMMatter!.GMMatterStatus != null ? d.GMActionDue!.GMMatter!.GMMatterStatus!.ActiveSwitch : false))
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.GMActionDue!.GMMatter!.ClientID ?? 0))
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                        && (d.Delegations != null && d.Delegations.Any(de => de.UserId != currentUserId &&
                                            ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                && (!userFilter.Any() || !userGroupFilter.Any()))
                                            || (!userFilter.Any() && !userGroupFilter.Any()))
                                        )
                                    )
                                    .Select(d => new CaseListViewModel()
                                    {
                                        Id = d.ActId,
                                        IdType = "actiondue",
                                        System = SystemType.GeneralMatter,
                                        Title = d.GMActionDue!.GMMatter!.MatterTitle,
                                        CaseNumber = d.GMActionDue.CaseNumber,
                                        Country = "",
                                        SubCase = d.GMActionDue.SubCase,
                                        Status = d.GMActionDue.GMMatter.MatterStatus,
                                        Action = d.ActionDue,
                                        DueDate = d.DueDate,
                                        Remarks = d.Remarks,
                                        IsPastDue = d.DueDate < today ? 1 : 0
                                    })
                                    .ToListAsync());
                    }

                    if (showDMS && !showOfficeAtions)
                    {
                        data.AddRange(await _dmsDueDateService.QueryableList
                                    .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.DMSActionDue!.Disclosure!.ClientID ?? 0))
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                        && (d.Delegations != null && d.Delegations.Any(de => de.UserId != currentUserId &&
                                            ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                && (!userFilter.Any() || !userGroupFilter.Any()))
                                            || (!userFilter.Any() && !userGroupFilter.Any()))
                                        )
                                    )
                                    .Select(d => new CaseListViewModel()
                                    {
                                        Id = d.ActId,
                                        IdType = "actiondue",
                                        System = SystemType.DMS,
                                        Title = d.DMSActionDue!.Disclosure!.DisclosureTitle,
                                        CaseNumber = d.DMSActionDue.DisclosureNumber,
                                        Country = "",
                                        SubCase = "",
                                        Status = d.DMSActionDue.Disclosure.DisclosureStatus,
                                        Action = d.ActionDue,
                                        DueDate = d.DueDate,
                                        Remarks = d.Remarks,
                                        IsPastDue = d.DueDate < today ? 1 : 0
                                    })
                                    .ToListAsync());
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return new List<CaseListViewModel>();
                }

                return data.OrderBy(d => d.DueDate).ThenBy(d => d.CaseNumber).ThenBy(d => d.Country).ThenBy(d => d.SubCase).ThenBy(d => d.Action);
            }
            else
            {
                try
                {
                    if (showPatent)
                    {
                        exportData.AddRange(await _patDueDateService.QueryableList                           
                            .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                        && (showInactiveCases || (d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue!.CountryApplication!.PatApplicationStatus!.ActiveSwitch : false))
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                        && (!showOfficeAtions || d.PatActionDue!.IsOfficeAction)
                                        && (d.Delegations != null && d.Delegations.Any(de => de.UserId != currentUserId &&
                                            ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                && (!userFilter.Any() || !userGroupFilter.Any()))
                                            || (!userFilter.Any() && !userGroupFilter.Any()))
                                        )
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
                                Owner = d.PatActionDue.CountryApplication.Owners != null ? string.Join(", ", d.PatActionDue!.CountryApplication!.Owners!.Select(o => o.Owner != null ? o.Owner.OwnerCode : "")) : "",
                                ClientRef = d.PatActionDue.CountryApplication.AppClientRef,
                                PatRegNumber = d.PatActionDue.CountryApplication.PatNumber,
                                IssRegDate = d.PatActionDue.CountryApplication.IssDate,
                                Title = d.PatActionDue.CountryApplication.Invention.InvTitle,
                                DueDateRemarks = d.Remarks
                            })
                            .OrderBy(t => t.DueDate)
                            .ToListAsync());

                        if (patSettings.IsInventionActionOn)
                        {
                            exportData.AddRange(await _patInvDueDateService.QueryableList
                                                                .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                                                    //&& (showInactiveCases || d.PatActionDueInv.Invention.DisclosureStatus.ActiveSwitch)
                                                                    && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDueInv!.Invention!.ClientID ?? 0))
                                                                    && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                                                    && (!showOfficeAtions || d.PatActionDueInv!.IsOfficeAction)
                                                                    && (d.Delegations != null && d.Delegations.Any(de => de.UserId != currentUserId &&
                                                                        ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                                            && (!userFilter.Any() || !userGroupFilter.Any()))
                                                                        || (!userFilter.Any() && !userGroupFilter.Any()))
                                                                    )
                                                                )
                                        .Select(d => new QuickDocketExportViewModel()
                                        {
                                            DueDate = d.DueDate,
                                            ActionDue = d.ActionDue,
                                            Indicator = d.Indicator,
                                            CaseNumber = d.PatActionDueInv!.CaseNumber,
                                            Country = "",
                                            SubCase = "",
                                            CaseType = "",
                                            Status = d.PatActionDueInv.Invention!.DisclosureStatus,
                                            Client = d.PatActionDueInv.Invention!.Client != null ? d.PatActionDueInv.Invention!.Client.ClientCode : "",
                                            Attorney1 = d.PatActionDueInv.Invention.Attorney1 != null ? d.PatActionDueInv.Invention.Attorney1.AttorneyCode : "",
                                            Attorney2 = d.PatActionDueInv.Invention.Attorney2 != null ? d.PatActionDueInv.Invention.Attorney2.AttorneyCode : "",
                                            Attorney3 = d.PatActionDueInv.Invention.Attorney3 != null ? d.PatActionDueInv.Invention.Attorney3.AttorneyCode : "",
                                            Responsible = d.PatActionDueInv.Responsible != null ? d.PatActionDueInv.Responsible.AttorneyCode : "",
                                            AppNumber = "",
                                            FilDate = null,
                                            System = SystemType.Patent,
                                            Owner = d.PatActionDueInv.Invention.Owners != null ? string.Join(", ", d.PatActionDueInv!.Invention!.Owners!.Select(o => o.Owner != null ? o.Owner.OwnerCode : "")) : "",
                                            ClientRef = d.PatActionDueInv.Invention.ClientRef,
                                            PatRegNumber = "",
                                            IssRegDate = null,
                                            Title = d.PatActionDueInv.Invention.InvTitle,
                                            DueDateRemarks = d.Remarks
                                        })
                                        .OrderBy(t => t.DueDate)
                                        .ToListAsync());                            
                        }
                    }

                    if (showTrademark)
                    {
                        exportData.AddRange(await _tmkDueDateService.QueryableList                           
                            .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                        && (showInactiveCases || (d.TmkActionDue!.TmkTrademark!.TmkTrademarkStatus != null ? d.TmkActionDue!.TmkTrademark!.TmkTrademarkStatus.ActiveSwitch : false))
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.TmkActionDue!.TmkTrademark!.ClientID ?? 0))
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                        && (!showOfficeAtions || d.TmkActionDue!.IsOfficeAction)
                                        && (d.Delegations != null && d.Delegations.Any(de => de.UserId != currentUserId &&
                                            ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                && (!userFilter.Any() || !userGroupFilter.Any()))
                                            || (!userFilter.Any() && !userGroupFilter.Any()))
                                        )
                                    )
                            .Select(d => new QuickDocketExportViewModel()
                            {
                                DueDate = d.DueDate,
                                ActionDue = d.ActionDue,
                                Indicator = d.Indicator,
                                CaseNumber = d.TmkActionDue!.CaseNumber,
                                Country = d.TmkActionDue.Country,
                                SubCase = d.TmkActionDue.SubCase,
                                CaseType = d.TmkActionDue.TmkTrademark.CaseType,
                                Status = d.TmkActionDue.TmkTrademark.TrademarkStatus,
                                Client = d.TmkActionDue.TmkTrademark!.Client != null ? d.TmkActionDue.TmkTrademark!.Client.ClientCode : "",
                                Attorney1 = d.TmkActionDue.TmkTrademark.Attorney1 != null ? d.TmkActionDue.TmkTrademark.Attorney1.AttorneyCode : "",
                                Attorney2 = d.TmkActionDue.TmkTrademark.Attorney2 != null ? d.TmkActionDue.TmkTrademark.Attorney2.AttorneyCode : "",
                                Attorney3 = d.TmkActionDue.TmkTrademark.Attorney3 != null ? d.TmkActionDue.TmkTrademark.Attorney3.AttorneyCode : "",
                                Responsible = d.TmkActionDue.Responsible != null ? d.TmkActionDue.Responsible.AttorneyCode : "",
                                AppNumber = d.TmkActionDue.TmkTrademark.AppNumber,
                                FilDate = d.TmkActionDue.TmkTrademark.FilDate,
                                System = SystemType.Trademark,
                                Owner = d.TmkActionDue.TmkTrademark.Owners != null ? string.Join(", ", d.TmkActionDue.TmkTrademark.Owners!.Select(o => o.Owner != null ? o.Owner.OwnerCode : "")) : "",
                                ClientRef = d.TmkActionDue.TmkTrademark.ClientRef,
                                PatRegNumber = d.TmkActionDue.TmkTrademark.RegNumber,
                                IssRegDate = d.TmkActionDue.TmkTrademark.RegDate,
                                Title = d.TmkActionDue.TmkTrademark.TrademarkName,
                                DueDateRemarks = d.Remarks
                            })
                            .OrderBy(t => t.DueDate)
                            .ToListAsync());
                    }

                    if (showGenMatter && !showOfficeAtions)
                    {
                        exportData.AddRange(await _gmDueDateService.QueryableList
                            .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                && (showInactiveCases || (d.GMActionDue!.GMMatter!.GMMatterStatus != null ? d.GMActionDue!.GMMatter!.GMMatterStatus!.ActiveSwitch : false))
                                && (clientFilter.Count == 0 || clientFilter.Contains(d.GMActionDue!.GMMatter!.ClientID ?? 0))
                                && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                && (d.Delegations != null && d.Delegations.Any(de => de.UserId != currentUserId &&
                                    ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                        && (!userFilter.Any() || !userGroupFilter.Any()))
                                    || (!userFilter.Any() && !userGroupFilter.Any()))
                                )
                            )
                            .Select(d => new QuickDocketExportViewModel()
                            {
                                DueDate = d.DueDate,
                                ActionDue = d.ActionDue,
                                Indicator = d.Indicator,
                                CaseNumber = d.GMActionDue!.CaseNumber,
                                Country = "",
                                SubCase = d.GMActionDue.SubCase,
                                CaseType = d.GMActionDue.GMMatter!.MatterType,
                                Status = d.GMActionDue.GMMatter.MatterStatus,
                                Client = d.GMActionDue.GMMatter.Client != null ? d.GMActionDue.GMMatter.Client.ClientCode : "",
                                Attorney1 = d.GMActionDue.GMMatter.Attorneys != null ? d.GMActionDue.GMMatter.Attorneys.OrderBy(t => t.OrderOfEntry).Select(t => t.Attorney != null ? t.Attorney.AttorneyCode : "").FirstOrDefault() : "",
                                Attorney2 = d.GMActionDue.GMMatter.Attorneys != null ? d.GMActionDue.GMMatter.Attorneys.OrderBy(t => t.OrderOfEntry).Select(t => t.Attorney != null ? t.Attorney.AttorneyCode : "").Skip(1).FirstOrDefault() : "",
                                Attorney3 = d.GMActionDue.GMMatter.Attorneys != null ? d.GMActionDue.GMMatter.Attorneys.OrderBy(t => t.OrderOfEntry).Select(t => t.Attorney != null ? t.Attorney.AttorneyCode : "").Skip(2).FirstOrDefault() : "",
                                Responsible = d.GMActionDue.Responsible != null ? d.GMActionDue.Responsible.AttorneyCode : "",
                                AppNumber = "",
                                FilDate = d.GMActionDue.GMMatter.EffectiveOpenDate,
                                System = SystemType.GeneralMatter,
                                Owner = "",
                                ClientRef = d.GMActionDue.GMMatter.ClientRef,
                                PatRegNumber = "",
                                IssRegDate = d.GMActionDue.GMMatter.TerminationEndDate,
                                Title = d.GMActionDue.GMMatter.MatterTitle,
                                DueDateRemarks = d.Remarks
                            })
                            .OrderBy(t => t.DueDate)
                            .ToListAsync());
                    }

                    if (showDMS && !showOfficeAtions)
                    {
                        exportData.AddRange(await _dmsDueDateService.QueryableList
                            .Where(d => d.DateTaken == null && d.DueDate >= startDate && d.DueDate <= endDate
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.DMSActionDue!.Disclosure!.ClientID ?? 0))
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                        && (d.Delegations != null && d.Delegations.Any(de => de.UserId != currentUserId &&
                                            ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                && (!userFilter.Any() || !userGroupFilter.Any()))
                                            || (!userFilter.Any() && !userGroupFilter.Any()))
                                        )
                                    )
                            .Select(d => new QuickDocketExportViewModel()
                            {
                                DueDate = d.DueDate,
                                ActionDue = d.ActionDue,
                                Indicator = d.Indicator,
                                CaseNumber = d.DMSActionDue!.Disclosure!.DisclosureNumber,
                                Country = "",
                                SubCase = "",
                                CaseType = "",
                                Status = d.DMSActionDue.Disclosure.DisclosureStatus,
                                Client = d.DMSActionDue.Disclosure.Client != null ? d.DMSActionDue.Disclosure.Client.ClientCode : "",
                                Attorney1 = d.DMSActionDue.Disclosure.Attorney != null ? d.DMSActionDue.Disclosure.Attorney.AttorneyCode : "",
                                Attorney2 = "",
                                Attorney3 = "",
                                Responsible = d.DMSActionDue.Responsible != null ? d.DMSActionDue.Responsible.AttorneyCode : "",
                                AppNumber = "",
                                FilDate = null,
                                System = SystemType.DMS,
                                Owner = d.DMSActionDue.Disclosure.Owner != null ? d.DMSActionDue.Disclosure.Owner.OwnerCode : "",
                                ClientRef = "",
                                PatRegNumber = "",
                                IssRegDate = null,
                                Title = d.DMSActionDue.Disclosure.DisclosureTitle,
                                DueDateRemarks = d.Remarks
                            })
                            .OrderBy(t => t.DueDate)
                            .ToListAsync());
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return new List<QuickDocketExportViewModel>();
                }

                return exportData.OrderBy(d => d.DueDate).ThenBy(d => d.CaseNumber).ThenBy(d => d.Country).ThenBy(d => d.SubCase).ThenBy(d => d.ActionDue);
            }
        }

        public async Task<ChartDTO> AverageDaysCompletingDelegatedActions(UserWidgetViewModel widget)
        {
            var patSetting = await _patSettings.GetSetting();

            var settings = widget.CPiUserWidget.GetSetting();           
            var userGroups = widget.CPiUserWidget.GetSetting<JArray>("UserGroups");
            var userGroupFilter = userGroups == null ? new List<int>() : userGroups.Select(a => (int)a).ToList();

            var users = widget.CPiUserWidget.GetSetting<JArray>("Users");
            var userFilter = users == null ? new List<string>() : users.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).ToList();

            var userNameFilter = _userManager.Users.Where(d => userFilter.Contains(d.Id))
                                                    .Select(d => d.Email)
                                                    .AsEnumerable()
                                                    .Select(d => d.Split("@")[0].Left(20))
                                                    .ToList();

            userNameFilter.AddRange(_userManager.Users.Where(d => d.CPiUserGroups.Any(g => userGroupFilter.Contains(g.GroupId)))
                                                    .Select(d => d.Email)
                                                    .AsEnumerable()
                                                    .Select(d => d.Split("@")[0].Left(20))
                                                    .ToList());

            int averageDays = 0;
            try
            {
                var dateList = await _patDueDateService.QueryableList
                                            .Where(d => d.DateTaken != null                                                       
                                                        && (d.Delegations != null && d.Delegations.Any())
                                                        && (d.DateTakenLogs != null && d.DateTakenLogs.Any(l => !userNameFilter.Any() || userNameFilter.Contains(l.EnteredBy ?? "")))
                                                    )
                                            .Select(d => new { DueDate = d.DueDate, DateTaken = d.DateTaken })
                                            .ToListAsync();

                if (patSetting.IsInventionActionOn)
                {
                    dateList.AddRange(await _patInvDueDateService.QueryableList
                                            .Where(d => d.DateTaken != null
                                                        && (d.Delegations != null && d.Delegations.Any())
                                                        && (d.DateTakenLogs != null && d.DateTakenLogs.Any(l => !userNameFilter.Any() || userNameFilter.Contains(l.EnteredBy ?? "")))
                                                    )
                                            .Select(d => new { DueDate = d.DueDate, DateTaken = d.DateTaken })
                                            .ToListAsync());
                }

                dateList.AddRange(await _tmkDueDateService.QueryableList
                                            .Where(d => d.DateTaken != null
                                                        && (d.Delegations != null && d.Delegations.Any())
                                                        && (d.DateTakenLogs != null && d.DateTakenLogs.Any(l => !userNameFilter.Any() || userNameFilter.Contains(l.EnteredBy ?? "")))
                                                    )
                                            .Select(d => new { DueDate = d.DueDate, DateTaken = d.DateTaken })
                                            .ToListAsync());

                dateList.AddRange(await _gmDueDateService.QueryableList
                                            .Where(d => d.DateTaken != null
                                                        && (d.Delegations != null && d.Delegations.Any())
                                                        && (d.DateTakenLogs != null && d.DateTakenLogs.Any(l => !userNameFilter.Any() || userNameFilter.Contains(l.EnteredBy ?? "")))
                                                    )
                                            .Select(d => new { DueDate = d.DueDate, DateTaken = d.DateTaken })
                                            .ToListAsync());

                dateList.AddRange(await _dmsDueDateService.QueryableList
                                            .Where(d => d.DateTaken != null
                                                        && (d.Delegations != null && d.Delegations.Any())
                                                        && (d.DateTakenLogs != null && d.DateTakenLogs.Any(l => !userNameFilter.Any() || userNameFilter.Contains(l.EnteredBy ?? "")))
                                                    )
                                            .Select(d => new { DueDate = d.DueDate, DateTaken = d.DateTaken })                                            
                                            .ToListAsync());

                if (dateList.Any()) 
                    averageDays = (int)(dateList.Average(d => ((DateTime)d.DueDate - (DateTime)d.DateTaken!).TotalDays));
            }
            catch (Exception e)
            {
                var error = e.Message;                
            }  

            return new ChartDTO() { Category = _localizer["Average number of days to complete delegated actions"].Value, Value = Math.Abs(averageDays), Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<IEnumerable<object>> DocketCheck(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();
            bool showPatent = settings.Property("ShowPatent") != null ? settings["ShowPatent"].Value<bool>() : true;
            bool showTrademark = settings.Property("ShowTrademark") != null ? settings["ShowTrademark"].Value<bool>() : true;            

            var policies = widget.CPiUserWidget.CPiWidget.Policy.Split(',').ToList().Select(p => p.Trim());
            var patPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Patent.ToUpper()));
            if (!string.IsNullOrEmpty(patPolicy) && showPatent)
                showPatent = (await _authorizationService.AuthorizeAsync(_user, patPolicy)).Succeeded;

            var tmkPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Trademark.ToUpper()));
            if (!string.IsNullOrEmpty(tmkPolicy) && showTrademark)
                showTrademark = (await _authorizationService.AuthorizeAsync(_user, tmkPolicy)).Succeeded;            

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<string>() : countries.Select(a => (string)a).ToList();

            List<CaseListViewModel> data = new List<CaseListViewModel>();
            List<SharedCaseListViewModel> exportData = new List<SharedCaseListViewModel>();
            if (!widget.IsExport)
            {
                try
                {
                    if (showPatent)
                    {
                        var applications = await _countryApplicationService.CountryApplications
                                                    .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true && ca.FilDate != null
                                                        && !ca.ActionDues.Any(ad => ad.DueDates.Any(dd => dd.DateTaken == null))
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.ClientID ?? 0))
                                                        && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.Country))
                                                    )
                                                    .Select(ca => new CaseListViewModel()
                                                    {
                                                        Id = ca.AppId,
                                                        IdType = "CountryApplication",
                                                        System = "Patent",
                                                        CaseNumber = ca.CaseNumber,
                                                        Title = ca.AppTitle,
                                                        IsNew = ca.DateCreated == ca.LastUpdate ? 1 : 0,
                                                        Country = ca.Country,
                                                        SubCase = ca.SubCase,
                                                        Status = ca.ApplicationStatus
                                                    }).ToListAsync();

                        data.AddRange(applications);
                    }

                    if (showTrademark)
                    {
                        var trademarks = await _trademarkService.TmkTrademarks
                                                    .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true && tmk.RegDate != null
                                                        && !tmk.ActionDues.Any(ad => ad.DueDates.Any(dd => dd.DateTaken == null))
                                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                                        && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.Country))
                                                    )
                                                    .Select(t => new CaseListViewModel()
                                                    {
                                                        Id = t.TmkId,
                                                        IdType = "TmkTrademark",
                                                        System = "Trademark",
                                                        CaseNumber = t.CaseNumber,
                                                        Title = t.TrademarkName,
                                                        IsNew = t.DateCreated == t.LastUpdate ? 1 : 0,
                                                        Country = t.Country,
                                                        SubCase = t.SubCase,
                                                        Status = t.TrademarkStatus
                                                    }).ToListAsync();
                        data.AddRange(trademarks);
                    }                    
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return null;
                }

                return data.OrderBy(d => d.CaseNumber).ThenBy(d => d.Country).ThenBy(d => d.SubCase);
            }
            else
            {
                try
                {
                    if (showPatent)
                    {
                        exportData.AddRange(await _countryApplicationService.CountryApplications
                                                    .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true && ca.FilDate != null
                                                        && !ca.ActionDues.Any(ad => ad.DueDates.Any(dd => dd.DateTaken == null))
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.ClientID ?? 0))
                                                        && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.Country))
                                                    )
                                                     .Select(ca => new SharedCaseListViewModel()
                                                     {
                                                         System = "Patent",
                                                         Title = ca.AppTitle,
                                                         CaseNumber = ca.CaseNumber,
                                                         Country = ca.Country,
                                                         SubCase = ca.SubCase,
                                                         Status = ca.ApplicationStatus
                                                     }).ToListAsync());
                    }

                    if (showTrademark)
                    {
                        exportData.AddRange(await _trademarkService.TmkTrademarks
                                                    .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true && tmk.RegDate != null
                                                        && !tmk.ActionDues.Any(ad => ad.DueDates.Any(dd => dd.DateTaken == null))
                                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.ClientID ?? 0))
                                                        && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.Country))
                                                    )
                                                    .Select(t => new SharedCaseListViewModel()
                                                    {
                                                        System = "Trademark",
                                                        Title = t.TrademarkName,
                                                        CaseNumber = t.CaseNumber,
                                                        Country = t.Country,
                                                        SubCase = t.SubCase,
                                                        Status = t.TrademarkStatus
                                                    }).ToListAsync());
                    }                    
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return null;
                }

                return exportData.OrderBy(d => d.System).ThenBy(d => d.CaseNumber).ThenBy(d => d.Country).ThenBy(d => d.SubCase).ThenBy(d => d.Title);
            }

        }

        public async Task<IEnumerable<StackedChartViewModel>> DelegatedActionsWorkload(UserWidgetViewModel widget)
        {
            var defaultSettings = await _settings.GetSetting();
            var patSettings = await _patSettings.GetSetting();

            var settings = widget.CPiUserWidget.GetSetting();
            bool showPatent = settings.Property("ShowPatent") != null ? (settings["ShowPatent"] ?? true).Value<bool>() : true;
            bool showTrademark = settings.Property("ShowTrademark") != null ? (settings["ShowTrademark"] ?? true).Value<bool>() : true;
            bool showGenMatter = settings.Property("ShowGenMatter") != null ? (settings["ShowGenMatter"] ?? true).Value<bool>() : true;
            bool showDMS = settings.Property("ShowDMS") != null ? (settings["ShowDMS"] ?? true).Value<bool>() : true;

            var policies = widget.CPiUserWidget.CPiWidget.Policy.Split(',').ToList().Select(p => p.Trim());
            var patPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Patent.ToUpper()));
            if (!string.IsNullOrEmpty(patPolicy) && showPatent)
                showPatent = (await _authorizationService.AuthorizeAsync(_user, patPolicy)).Succeeded;

            var tmkPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Trademark.ToUpper()));
            if (!string.IsNullOrEmpty(tmkPolicy) && showTrademark)
                showTrademark = (await _authorizationService.AuthorizeAsync(_user, tmkPolicy)).Succeeded;

            var gmPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.GeneralMatter.ToUpper()));
            if (!string.IsNullOrEmpty(gmPolicy) && showGenMatter)
                showGenMatter = (await _authorizationService.AuthorizeAsync(_user, gmPolicy)).Succeeded;

            var dmsPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.DMS.ToUpper()));
            if (!string.IsNullOrEmpty(dmsPolicy) && showDMS)
                showDMS = (await _authorizationService.AuthorizeAsync(_user, dmsPolicy)).Succeeded;

            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attorneyPos = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");            
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");           
            var excludeIndicators = widget.CPiUserWidget.GetSetting<JArray>("ExcludeIndicators");

            var excludeIndicatorFilter = excludeIndicators == null ? new List<string>() : excludeIndicators.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).ToList();            
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();            
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var attyPositionFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();

            bool showInactiveCases = settings.Property("ShowInactiveCases") != null ? (settings["ShowInactiveCases"] ?? false).Value<bool>() : false;
            bool showOfficeAtions = settings.Property("ShowOfficeActions") != null ? (settings["ShowOfficeActions"] ?? false).Value<bool>() : false;

            var userGroups = widget.CPiUserWidget.GetSetting<JArray>("UserGroups");
            var userGroupFilter = userGroups == null ? new List<int>() : userGroups.Select(a => (int)a).ToList();

            var users = widget.CPiUserWidget.GetSetting<JArray>("Users");
            var userFilter = users == null ? new List<string>() : users.Select(a => a != null ? a.ToString() : "").Where(a => !string.IsNullOrEmpty(a)).ToList();


            var today = DateTime.Today;
            var firstDay = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(defaultSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(defaultSettings.FiscalCalendarYearEnd))
            {
                firstDay = DateTime.ParseExact(defaultSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(defaultSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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
            var firstMonth = 0;
            var lastMonth = 0;
            firstMonth = firstDay.Month;
            lastMonth = endDate.Month;

            try
            {
                var userList = await _userManager.Users.Select(d => new
                                {
                                    UserId = d.Id,
                                    FullName = (string.IsNullOrEmpty(d.FirstName) ? "" : d.FirstName) + " " + (string.IsNullOrEmpty(d.LastName) ? "" : d.LastName)
                                })
                                .ToListAsync();

                var userGroupList = await _groupManager.CPiUserGroups.Select(d => new { d.UserId, d.GroupId }).ToListAsync();

                var filteredUserIds = new List<string>();
                var filteredGroupIds = new List<int>();

                //Filter by users only
                if (userFilter.Any() && !userGroupFilter.Any())
                {
                    filteredUserIds = userFilter;
                    filteredGroupIds = userGroupList.Where(d => userFilter.Contains(d.UserId)).Select(d => d.GroupId).Distinct().ToList(); ;
                }
                //Filter by groups only - get all users from groups
                else if (!userFilter.Any() && userGroupFilter.Any())
                {
                    filteredUserIds = userGroupList.Where(d => userGroupFilter.Contains(d.GroupId)).Select(d => d.UserId).Distinct().ToList();
                    filteredGroupIds = userGroupFilter;
                }
                //Filter by users and groups combined - filter by groups then users
                else if (userFilter.Any() && userGroupFilter.Any())
                {
                    filteredUserIds = userGroupList.Where(d => userGroupFilter.Contains(d.GroupId))
                                                    .Select(d => d.UserId)
                                                    .Where(d => userFilter.Contains(d))
                                                    .Distinct().ToList();

                    filteredGroupIds = userGroupList.Where(d => userFilter.Contains(d.UserId))
                                                    .Select(d => d.GroupId)
                                                    .Where(d => userGroupFilter.Contains(d))
                                                    .Distinct().ToList();
                }

                var rawData = new List<CaseListViewModel>();

                if (showPatent)
                {
                    var patData = await _patDueDateService.QueryableList
                                .Where(d => d.DateTaken == null && d.DueDate >= firstDay && d.DueDate <= endDate
                                        && (showInactiveCases || (d.PatActionDue!.CountryApplication!.PatApplicationStatus != null ? d.PatActionDue.CountryApplication.PatApplicationStatus.ActiveSwitch : false))
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDue!.CountryApplication!.Invention!.ClientID ?? 0))
                                        && (!showOfficeAtions || d.PatActionDue!.IsOfficeAction)
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))
                                        
                                        && (d.Delegations != null && d.Delegations.Any(de =>                                                     
                                                    ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                        && (!userFilter.Any() || !userGroupFilter.Any()))
                                                    || (!userFilter.Any() && !userGroupFilter.Any())                                               
                                                )                                              
                                            )

                                        && ((!attyPositionFilter.Any() &&
                                                (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue!.CountryApplication!.Invention!.Attorney1ID ?? 0)
                                                        || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0)
                                                        || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0)
                                                        || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0)
                                                        || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0)
                                                        || attyFilter.Contains(d.PatActionDue.ResponsibleID ?? 0))
                                            ) ||
                                            (attyPositionFilter.Contains(1) && d.PatActionDue!.CountryApplication!.Invention!.Attorney1ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney1ID ?? 0))) ||
                                            (attyPositionFilter.Contains(2) && d.PatActionDue!.CountryApplication!.Invention!.Attorney2ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0))) ||
                                            (attyPositionFilter.Contains(3) && d.PatActionDue!.CountryApplication!.Invention!.Attorney3ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0))) ||
                                            (attyPositionFilter.Contains(4) && d.PatActionDue!.CountryApplication!.Invention!.Attorney4ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0))) ||
                                            (attyPositionFilter.Contains(5) && d.PatActionDue!.CountryApplication!.Invention!.Attorney5ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0))) ||
                                            (attyPositionFilter.Contains(6) && d.PatActionDue!.ResponsibleID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.ResponsibleID ?? 0)))
                                        )
                                    )                                
                                .SelectMany(d => d.Delegations!.Select(de => new
                                {
                                    DDId = d.DDId,
                                    DueDate = d.DueDate,
                                    UserId = de.UserId,
                                    GroupId = de.GroupId
                                }))                               
                                .Where(de =>
                                    ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                        && (!userFilter.Any() || !userGroupFilter.Any()))
                                    || (!userFilter.Any() && !userGroupFilter.Any())
                                )
                                .ToListAsync();
                    
                    if (patSettings.IsInventionActionOn)
                    {
                        patData.AddRange(await _patInvDueDateService.QueryableList
                                .Where(d => d.DateTaken == null && d.DueDate >= firstDay && d.DueDate <= endDate
                                        //&& (showInactiveCases || d.PatActionDueInv!.Invention!.DisclosureStatus)
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.PatActionDueInv!.Invention!.ClientID ?? 0))
                                        && (!showOfficeAtions || d.PatActionDueInv!.IsOfficeAction)
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))

                                        && (d.Delegations != null && d.Delegations.Any(de =>
                                                    ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                        && (!userFilter.Any() || !userGroupFilter.Any()))
                                                    || (!userFilter.Any() && !userGroupFilter.Any())
                                                )
                                            )

                                        && ((!attyPositionFilter.Any() &&
                                                (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv!.Invention!.Attorney1ID ?? 0)
                                                        || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney2ID ?? 0)
                                                        || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney3ID ?? 0)
                                                        || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney4ID ?? 0)
                                                        || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney5ID ?? 0)
                                                        || attyFilter.Contains(d.PatActionDueInv.ResponsibleID ?? 0))
                                            ) ||
                                            (attyPositionFilter.Contains(1) && d.PatActionDueInv!.Invention!.Attorney1ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney1ID ?? 0))) ||
                                            (attyPositionFilter.Contains(2) && d.PatActionDueInv!.Invention!.Attorney2ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney2ID ?? 0))) ||
                                            (attyPositionFilter.Contains(3) && d.PatActionDueInv!.Invention!.Attorney3ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney3ID ?? 0))) ||
                                            (attyPositionFilter.Contains(4) && d.PatActionDueInv!.Invention!.Attorney4ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney4ID ?? 0))) ||
                                            (attyPositionFilter.Contains(5) && d.PatActionDueInv!.Invention!.Attorney5ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.Invention.Attorney5ID ?? 0))) ||
                                            (attyPositionFilter.Contains(6) && d.PatActionDueInv!.ResponsibleID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDueInv.ResponsibleID ?? 0)))
                                        )
                                    )
                                .SelectMany(d => d.Delegations!.Select(de => new
                                {
                                    DDId = d.DDId,
                                    DueDate = d.DueDate,
                                    UserId = de.UserId,
                                    GroupId = de.GroupId
                                }))
                                .Where(de =>
                                    ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                        && (!userFilter.Any() || !userGroupFilter.Any()))
                                    || (!userFilter.Any() && !userGroupFilter.Any())
                                )
                                .ToListAsync());
                    }

                    patData = patData.Distinct().ToList();

                    //Action delegated directly to users
                    rawData.AddRange(patData.Where(d => !string.IsNullOrEmpty(d.UserId) && (!filteredUserIds.Any() || filteredUserIds.Contains(d.UserId)))
                                            .Select(d => new CaseListViewModel
                                            {
                                                System = "P",
                                                Id = d.DDId,
                                                DueDate = d.DueDate,
                                                IdType = d.UserId
                                            })
                                            .Distinct().ToList());

                    //Action delegated to groups
                    foreach(var entry in patData.Where(d => d.GroupId != null && (!userGroupFilter.Any() || userGroupFilter.Contains(d.GroupId ?? 0))))
                    {
                        var usrs = userGroupList.Where(d => d.GroupId == entry.GroupId && (!filteredUserIds.Any() || filteredUserIds.Contains(d.UserId))).ToList();
                        foreach(var temp in usrs)
                        {
                            rawData.Add(new CaseListViewModel
                            {
                                System = "P",
                                Id = entry.DDId,
                                DueDate = entry.DueDate,
                                IdType = temp.UserId
                            });
                        }
                    }
                }

                if (showTrademark)
                {
                    var tmkData = await _tmkDueDateService.QueryableList
                                .Where(d => d.DateTaken == null && d.DueDate >= firstDay && d.DueDate <= endDate
                                        && (showInactiveCases || (d.TmkActionDue!.TmkTrademark!.TmkTrademarkStatus != null ? d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.ActiveSwitch : false))
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.TmkActionDue!.TmkTrademark.ClientID ?? 0))
                                        && (!showOfficeAtions || d.TmkActionDue!.IsOfficeAction)
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))

                                        && (d.Delegations != null && d.Delegations.Any(de =>
                                                    ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                        && (!userFilter.Any() || !userGroupFilter.Any()))
                                                    || (!userFilter.Any() && !userGroupFilter.Any())
                                                )
                                            )

                                        && ((!attyPositionFilter.Any() &&
                                                (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue!.TmkTrademark.Attorney1ID ?? 0)
                                                        || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney2ID ?? 0)
                                                        || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney3ID ?? 0)
                                                        || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney4ID ?? 0)
                                                        || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney5ID ?? 0)
                                                        || attyFilter.Contains(d.TmkActionDue.ResponsibleID ?? 0))
                                            ) ||
                                            (attyPositionFilter.Contains(1) && d.TmkActionDue!.TmkTrademark.Attorney1ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney1ID ?? 0))) ||
                                            (attyPositionFilter.Contains(2) && d.TmkActionDue!.TmkTrademark.Attorney2ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney2ID ?? 0))) ||
                                            (attyPositionFilter.Contains(3) && d.TmkActionDue!.TmkTrademark.Attorney3ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney3ID ?? 0))) ||
                                            (attyPositionFilter.Contains(4) && d.TmkActionDue!.TmkTrademark.Attorney4ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney4ID ?? 0))) ||
                                            (attyPositionFilter.Contains(5) && d.TmkActionDue!.TmkTrademark.Attorney5ID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.TmkTrademark.Attorney5ID ?? 0))) ||
                                            (attyPositionFilter.Contains(6) && d.TmkActionDue!.ResponsibleID != null
                                                    && (!attyFilter.Any() || attyFilter.Contains(d.TmkActionDue.ResponsibleID ?? 0)))
                                        )
                                    )
                                .SelectMany(d => d.Delegations!.Select(de => new
                                {
                                    DDId = d.DDId,
                                    DueDate = d.DueDate,
                                    UserId = de.UserId,
                                    GroupId = de.GroupId
                                }))
                                .Where(de =>
                                    ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                        && (!userFilter.Any() || !userGroupFilter.Any()))
                                    || (!userFilter.Any() && !userGroupFilter.Any())
                                )
                                .ToListAsync();

                    //Action delegated directly to users
                    rawData.AddRange(tmkData.Where(d => !string.IsNullOrEmpty(d.UserId) && (!filteredUserIds.Any() || filteredUserIds.Contains(d.UserId)))
                                            .Select(d => new CaseListViewModel
                                            {
                                                System = "T",
                                                Id = d.DDId,
                                                DueDate = d.DueDate,
                                                IdType = d.UserId
                                            })
                                            .Distinct().ToList());

                    //Action delegated to groups
                    foreach (var entry in tmkData.Where(d => d.GroupId != null && (!userGroupFilter.Any() || userGroupFilter.Contains(d.GroupId ?? 0))))
                    {
                        var usrs = userGroupList.Where(d => d.GroupId == entry.GroupId && (!filteredUserIds.Any() || filteredUserIds.Contains(d.UserId))).ToList();
                        foreach (var temp in usrs)
                        {
                            rawData.Add(new CaseListViewModel
                            {
                                System = "T",
                                Id = entry.DDId,
                                DueDate = entry.DueDate,
                                IdType = temp.UserId
                            });
                        }
                    }
                }

                if (showGenMatter && !showOfficeAtions)
                {
                    var gmData = await _gmDueDateService.QueryableList
                                .Where(d => d.DateTaken == null && d.DueDate >= firstDay && d.DueDate <= endDate
                                        && (showInactiveCases || (d.GMActionDue!.GMMatter!.GMMatterStatus != null ? d.GMActionDue.GMMatter.GMMatterStatus.ActiveSwitch : false))
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.GMActionDue!.GMMatter!.ClientID ?? 0))
                                        //&& (!showOfficeAtions || d.GMActionDue.IsOfficeAction)
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))

                                        && (d.Delegations != null && d.Delegations.Any(de =>
                                                    ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                        && (!userFilter.Any() || !userGroupFilter.Any()))
                                                    || (!userFilter.Any() && !userGroupFilter.Any())
                                                )
                                            )

                                        && (!attyFilter.Any() 
                                                || (attyPositionFilter.Contains(6) && d.GMActionDue!.ResponsibleID != null && attyFilter.Contains(d.GMActionDue.ResponsibleID ?? 0))
                                                || (d.GMActionDue!.GMMatter!.Attorneys != null && d.GMActionDue.GMMatter.Attorneys.Any(t => attyFilter.Contains(t.AttorneyID)))
                                            )
                                    )
                                .SelectMany(d => d.Delegations!.Select(de => new
                                {
                                    DDId = d.DDId,
                                    DueDate = d.DueDate,
                                    UserId = de.UserId,
                                    GroupId = de.GroupId
                                }))
                                .Where(de =>
                                    ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                        && (!userFilter.Any() || !userGroupFilter.Any()))
                                    || (!userFilter.Any() && !userGroupFilter.Any())
                                )
                                .ToListAsync();

                    //Action delegated directly to users
                    rawData.AddRange(gmData.Where(d => !string.IsNullOrEmpty(d.UserId) && (!filteredUserIds.Any() || filteredUserIds.Contains(d.UserId)))
                                            .Select(d => new CaseListViewModel
                                            {
                                                System = "G",
                                                Id = d.DDId,
                                                DueDate = d.DueDate,
                                                IdType = d.UserId
                                            })
                                            .Distinct().ToList());

                    //Action delegated to groups
                    foreach (var entry in gmData.Where(d => d.GroupId != null && (!userGroupFilter.Any() || userGroupFilter.Contains(d.GroupId ?? 0))))
                    {
                        var usrs = userGroupList.Where(d => d.GroupId == entry.GroupId && (!filteredUserIds.Any() || filteredUserIds.Contains(d.UserId))).ToList();
                        foreach (var temp in usrs)
                        {
                            rawData.Add(new CaseListViewModel
                            {
                                System = "G",
                                Id = entry.DDId,
                                DueDate = entry.DueDate,
                                IdType = temp.UserId
                            });
                        }
                    }
                }

                if (showDMS && !showOfficeAtions)
                {
                    var dmsData = await _dmsDueDateService.QueryableList
                                .Where(d => d.DateTaken == null && d.DueDate >= firstDay && d.DueDate <= endDate                                        
                                        && (clientFilter.Count == 0 || clientFilter.Contains(d.DMSActionDue!.Disclosure!.ClientID ?? 0))                                        
                                        && (!excludeIndicatorFilter.Any() || !excludeIndicatorFilter.Contains(d.Indicator!))

                                        && (d.Delegations != null && d.Delegations.Any(de =>
                                                    ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                                        && (!userFilter.Any() || !userGroupFilter.Any()))
                                                    || (!userFilter.Any() && !userGroupFilter.Any())
                                                )
                                            )

                                        && (!attyFilter.Any()                                       
                                                || (attyPositionFilter.Contains(6) && d.DMSActionDue!.ResponsibleID != null && attyFilter.Contains(d.DMSActionDue.ResponsibleID ?? 0))
                                                || attyFilter.Contains(d.DMSActionDue!.Disclosure!.AttorneyID ?? 0)
                                            )
                                    )
                                .SelectMany(d => d.Delegations!.Select(de => new
                                {
                                    DDId = d.DDId,
                                    DueDate = d.DueDate,
                                    UserId = de.UserId,
                                    GroupId = de.GroupId
                                }))
                                .Where(de =>
                                    ((filteredUserIds.Contains(de.UserId ?? "") || filteredGroupIds.Contains(de.GroupId ?? 0))
                                        && (!userFilter.Any() || !userGroupFilter.Any()))
                                    || (!userFilter.Any() && !userGroupFilter.Any())
                                )
                                .ToListAsync();

                    //Action delegated directly to users
                    rawData.AddRange(dmsData.Where(d => !string.IsNullOrEmpty(d.UserId) && (!filteredUserIds.Any() || filteredUserIds.Contains(d.UserId)))
                                            .Select(d => new CaseListViewModel
                                            {
                                                System = "D",
                                                Id = d.DDId,
                                                DueDate = d.DueDate,
                                                IdType = d.UserId
                                            })
                                            .Distinct().ToList());

                    //Action delegated to groups
                    foreach (var entry in dmsData.Where(d => d.GroupId != null && (!userGroupFilter.Any() || userGroupFilter.Contains(d.GroupId ?? 0))))
                    {
                        var usrs = userGroupList.Where(d => d.GroupId == entry.GroupId && (!filteredUserIds.Any() || filteredUserIds.Contains(d.UserId))).ToList();
                        foreach (var temp in usrs)
                        {
                            rawData.Add(new CaseListViewModel
                            {
                                System = "D",
                                Id = entry.DDId,
                                DueDate = entry.DueDate,
                                IdType = temp.UserId
                            });
                        }
                    }
                }

                var groupedData = rawData.DistinctBy(d => new { d.System, d.Id, d.IdType })
                                    .GroupBy(grp => new { UserId = grp.IdType, DueDate = grp.DueDate!.Value.ToString("MMM"), MonthInt = grp.DueDate.Value.Month })
                                    .Select(d => new
                                    {
                                        UserId = d.Key.UserId,
                                        Count = d.Count(),
                                        DueDate = d.Key.DueDate,
                                        MonthInt = d.Key.MonthInt
                                    })
                                    .ToList();
                //Get users' names
                var result = groupedData
                            .Join(userList,
                                    group => new { Id = group.UserId ?? ""},
                                    usr => new { Id = usr.UserId },
                                    (group, usr) => new StackedChartViewModel()
                                    {
                                        Category = group.DueDate,
                                        Group = usr.FullName,
                                        StackLayer1 = group.Count,
                                        Color = "DelegatedActionsWorkloadPerMonth",
                                        Id = group.MonthInt
                                    })
                            .ToList();

                return result;
            }
            catch (Exception e)
            {
                var error = e.Message;
                return new List<StackedChartViewModel>();
            }
            
        }

        public async Task<IEnumerable<object>> FavoriteRecords(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<string>() : countries.Select(a => (string)a).ToList();

            bool showPatent = settings.Property("ShowPatent") != null ? settings["ShowPatent"].Value<bool>() : true;
            bool showTrademark = settings.Property("ShowTrademark") != null ? settings["ShowTrademark"].Value<bool>() : true;
            bool showGenMatter = settings.Property("ShowGenMatter") != null ? settings["ShowGenMatter"].Value<bool>() : true;

            var policies = widget.CPiUserWidget.CPiWidget.Policy.Split(',').ToList().Select(p => p.Trim());
            var patPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Patent.ToUpper()));
            if (!string.IsNullOrEmpty(patPolicy) && showPatent)
                showPatent = (await _authorizationService.AuthorizeAsync(_user, patPolicy)).Succeeded;

            var tmkPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.Trademark.ToUpper()));
            if (!string.IsNullOrEmpty(tmkPolicy) && showTrademark)
                showTrademark = (await _authorizationService.AuthorizeAsync(_user, tmkPolicy)).Succeeded;

            var gmPolicy = policies.FirstOrDefault(p => p.ToUpper().Contains(SystemType.GeneralMatter.ToUpper()));
            if (!string.IsNullOrEmpty(gmPolicy) && showGenMatter)
                showGenMatter = (await _authorizationService.AuthorizeAsync(_user, gmPolicy)).Succeeded;
            
            List<CaseListViewModel> data = new List<CaseListViewModel>();
            List<SharedCaseListViewModel> exportData = new List<SharedCaseListViewModel>();

            var userName = _user.GetEmail();

            if (!widget.IsExport)
            {
                try
                {
                    if (showPatent)
                    {
                        var appIds = await _myFavoriteService.QueryableList
                                                    .Where(d => d.SystemType.ToLower() == "p" && d.DataKey.ToLower() == "appid" && d.Author == userName)
                                                    .Select(d => d.DataKeyValue).ToListAsync();

                        data.AddRange(await _countryApplicationService.CountryApplications
                                                .Where(d => appIds.Contains(d.AppId)
                                                    && (!countryFilter.Any() || countryFilter.Contains(d.PatCountry.Country))
                                                    && (!clientFilter.Any() || clientFilter.Contains(d.Invention.ClientID ?? 0)))
                                                .Select(ca => new CaseListViewModel()
                                                {
                                                    Id = ca.AppId,
                                                    IdType = "CountryApplication",
                                                    System = "Patent",
                                                    CaseNumber = ca.CaseNumber,
                                                    Title = ca.AppTitle ?? "",                                                    
                                                    Country = ca.Country,
                                                    SubCase = ca.SubCase ?? "",
                                                    Status = ca.ApplicationStatus ?? ""
                                                })
                                                .ToListAsync());

                        var invIds = await _myFavoriteService.QueryableList
                                                    .Where(d => d.SystemType.ToLower() == "p" && d.DataKey.ToLower() == "invid" && d.Author == userName)
                                                    .Select(d => d.DataKeyValue).ToListAsync();

                        data.AddRange(await _inventionService.QueryableList
                                                .Where(d => invIds.Contains(d.InvId)
                                                    //&& (!countryFilter.Any() || countryFilter.Contains(d.PatCountry.Country))
                                                    && (!clientFilter.Any() || clientFilter.Contains(d.ClientID ?? 0)))
                                                .Select(i => new CaseListViewModel()
                                                {
                                                    Id = i.InvId,
                                                    IdType = "Invention",
                                                    System = "Patent",
                                                    CaseNumber = i.CaseNumber,
                                                    Title = i.InvTitle ?? "",
                                                    Country = "",
                                                    SubCase = "",
                                                    Status = i.DisclosureStatus ?? ""
                                                })
                                                .ToListAsync());
                    }

                    if (showTrademark)
                    {
                        var tmkIds = await _myFavoriteService.QueryableList
                                                    .Where(d => d.SystemType.ToLower() == "t" && d.DataKey.ToLower() == "tmkid" && d.Author == userName)
                                                    .Select(d => d.DataKeyValue).ToListAsync();

                        data.AddRange(await _trademarkService.TmkTrademarks
                                                .Where(d => tmkIds.Contains(d.TmkId)
                                                    && (!countryFilter.Any() || countryFilter.Contains(d.TmkCountry.Country))
                                                    && (!clientFilter.Any() || clientFilter.Contains(d.ClientID ?? 0)))
                                                .Select(t => new CaseListViewModel()
                                                {
                                                    Id = t.TmkId,
                                                    IdType = "TmkTrademark",
                                                    System = "Trademark",
                                                    CaseNumber = t.CaseNumber,
                                                    Title = t.TrademarkName ?? "",
                                                    Country = t.Country,
                                                    SubCase = t.SubCase ?? "",
                                                    Status = t.TrademarkStatus ?? ""
                                                })
                                                .ToListAsync());                       
                    }

                    if (showGenMatter)
                    {
                        var matIds = await _myFavoriteService.QueryableList
                                                    .Where(d => d.SystemType.ToLower() == "g" && d.DataKey.ToLower() == "matid" && d.Author == userName)
                                                    .Select(d => d.DataKeyValue).ToListAsync();

                        data.AddRange(await _matterService.QueryableList
                                                .Where(d => matIds.Contains(d.MatId)                                                    
                                                    && (!clientFilter.Any() || clientFilter.Contains(d.ClientID ?? 0))
                                                    && (!countryFilter.Any() || d.Countries.Any(c => countryFilter.Contains(c.Country)))
                                                )
                                                .Select(m => new CaseListViewModel()
                                                {
                                                    Id = m.MatId,
                                                    IdType = "Matter",
                                                    System = "GeneralMatter",
                                                    CaseNumber = m.CaseNumber,
                                                    Title = m.MatterTitle ?? "",
                                                    Country = "",
                                                    SubCase = m.SubCase ?? "",
                                                    Status = m.MatterStatus ?? ""
                                                })
                                                .ToListAsync());                               
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return null;
                }
                return data;
            }
            else
            {
                try
                {
                    if (showPatent)
                    {
                        var appIds = await _myFavoriteService.QueryableList
                                                    .Where(d => d.SystemType.ToLower() == "p" && d.DataKey.ToLower() == "appid" && d.Author == userName)
                                                    .Select(d => d.DataKeyValue).ToListAsync();
                        
                        exportData.AddRange(await _countryApplicationService.CountryApplications
                                                .Where(d => appIds.Contains(d.AppId)
                                                    && (!countryFilter.Any() || countryFilter.Contains(d.PatCountry.Country))
                                                    && (!clientFilter.Any() || clientFilter.Contains(d.Invention.ClientID ?? 0)))
                                                    .Select(ca => new SharedCaseListViewModel()
                                                    {
                                                        System = "Patent-CountryApplication",
                                                        CaseNumber = ca.CaseNumber,
                                                        Title = ca.AppTitle ?? "",
                                                        Country = ca.Country,
                                                        SubCase = ca.SubCase ?? "",
                                                        Status = ca.ApplicationStatus ?? ""
                                                    }).ToListAsync());                        
                    }

                    if (showTrademark)
                    {
                        var tmkIds = await _myFavoriteService.QueryableList
                                                    .Where(d => d.SystemType.ToLower() == "t" && d.DataKey.ToLower() == "tmkid" && d.Author == userName)
                                                    .Select(d => d.DataKeyValue).ToListAsync();
                        
                        exportData.AddRange(await _trademarkService.TmkTrademarks
                                                .Where(d => tmkIds.Contains(d.TmkId)
                                                    && (!countryFilter.Any() || countryFilter.Contains(d.TmkCountry.Country))
                                                    && (!clientFilter.Any() || clientFilter.Contains(d.ClientID ?? 0)))
                                                    .Select(t => new SharedCaseListViewModel()
                                                    {
                                                        System = "Trademark",
                                                        CaseNumber = t.CaseNumber,
                                                        Title = t.TrademarkName ?? "",
                                                        Country = t.Country,
                                                        SubCase = t.SubCase ?? "",
                                                        Status = t.TrademarkStatus ?? ""
                                                    }).ToListAsync());                        
                    }

                    if (showGenMatter)
                    {
                        var matIds = await _myFavoriteService.QueryableList
                                                    .Where(d => d.SystemType.ToLower() == "g" && d.DataKey.ToLower() == "matid" && d.Author == userName)
                                                    .Select(d => d.DataKeyValue).ToListAsync();
                                               
                        exportData.AddRange(await _matterService.QueryableList
                                                .Where(d => matIds.Contains(d.MatId)
                                                    && (!clientFilter.Any() || clientFilter.Contains(d.ClientID ?? 0))
                                                    && (!countryFilter.Any() || d.Countries.Any(c => countryFilter.Contains(c.Country)))
                                                )
                                                .Select(m => new SharedCaseListViewModel()
                                                    {
                                                        System = "GeneralMatter",
                                                        CaseNumber = m.CaseNumber,
                                                        Title = m.MatterTitle ?? "",
                                                        SubCase = m.SubCase ?? "",
                                                        Status = m.MatterStatus ?? ""
                                                    }).ToListAsync());
                    }
                }
                catch (Exception e)
                {
                    var error = e.Message;
                    return null;
                }
                return exportData;
            }

        }
    }
}
