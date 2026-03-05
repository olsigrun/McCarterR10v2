using System;
using System.Collections;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.ComponentModel;
using System.Data;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.Serialization.Formatters.Binary;
using System.Security.Claims;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Microsoft.Extensions.Logging;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Core.Interfaces.Patent;
using R10.Infrastructure.Data;
using R10.Infrastructure.Identity;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.DashboardViewModels;
using DocumentFormat.OpenXml;
using DocumentFormat.OpenXml.Drawing;
using DocumentFormat.OpenXml.Packaging;
using DocumentFormat.OpenXml.Presentation;
using P = DocumentFormat.OpenXml.Presentation;
using D = DocumentFormat.OpenXml.Drawing;
using Microsoft.AspNetCore.Hosting;
using Microsoft.Extensions.Caching.Memory;
using R10.Core.Interfaces.AMS;
using R10.Core.Entities.AMS;
using System.Linq.Expressions;
using System.Globalization;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;
using Microsoft.AspNetCore.Mvc.Rendering;
using R10.Web.Extensions.ActionResults;
using R10.Web.Areas.Admin.ViewModels;
using Microsoft.Extensions.Options;
using DocumentFormat.OpenXml.Wordprocessing;
using R10.Web.Areas.Patent.ViewModels;
using System.Runtime;
using Microsoft.Extensions.Azure;
using R10.Core.Interfaces.Shared;
using R10.Web.Security;

namespace R10.Web.Controllers
{
    [Authorize(Policy = CPiAuthorizationPolicy.DashboardUser)]
    public class DashboardController : Microsoft.AspNetCore.Mvc.Controller
    {
        protected readonly ILogger _logger;
        protected readonly IDashboardManager _dashboardManager;
        protected readonly IAuthorizationService _authorizationService;
        private readonly ExportHelper _exportHelper;
        private readonly IStringLocalizer<SharedResource> _localizer;

        private readonly IHostingEnvironment _hostingEnvironment;

        private readonly IChildEntityService<Invention, PatKeyword> _keywordService;
        private IQueryable<PatKeyword> PatKeywords => _keywordService.QueryableList;

        private readonly IAMSMainService _amsMainService;
        private readonly IAMSDueService _amsDueService;
        private readonly IParentEntityService<PatCountry, PatAreaCountry> _patCountryService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        private readonly IWebLinksService _weblinkService;
        private readonly IInventionService _inventionService;
        private readonly ICountryApplicationService _countryApplicationService;
        private readonly IActionDueService<PatActionDue, PatDueDate> _patActionDueService;
        private readonly IDueDateService<PatActionDue, PatDueDate> _patDueDateService;
        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly IEntityService<PatEGrantDownloaded> _eGrantDownloadedService;
        private readonly IEntityService<PatTerminalDisclaimerChecked> _patTerminalDisclaimerCheckedService;
        private readonly IRTSService _rtsService;

        private readonly ITmkTrademarkService _trademarkService;        
        private readonly IActionDueService<TmkActionDue, TmkDueDate> _tmkActionDueService;
        private readonly IDueDateService<TmkActionDue, TmkDueDate> _tmkDueDateService;
        private readonly ISystemSettings<TmkSetting> _tmkSettings;

        private readonly IGMMatterService _matterService;
        private readonly IActionDueService<GMActionDue, GMDueDate> _gmActionDueService;
        private readonly IDueDateService<GMActionDue, GMDueDate> _gmDueDateService;
        private readonly ISystemSettings<GMSetting> _gmSettings;

        private readonly IDisclosureService _disclosureService;
        private readonly IActionDueService<DMSActionDue, DMSDueDate> _dmsActionDueService;
        private readonly IDueDateService<DMSActionDue, DMSDueDate> _dmsDueDateService;
        private readonly ISystemSettings<DMSSetting> _dmsSettings;

        private readonly IEntityService<DeDocketInstruction> _dedocketInstructionService;
        private readonly IQuickDocketRepository _quickDocketRepository;

        private readonly IDataQueryService _dataQueryService;

        private readonly ILoggerService<ActivityLog> _activityLogger;
        private readonly IDocumentHelper _documentHelper;

        private readonly IDocumentsViewModelService _docViewModelService;

        private readonly ICPiUserGroupManager _groupManager;
        private readonly UserManager<CPiUser> _userManager;

        private readonly CPiIdentitySettings _cpiSettings;

        private readonly IDMSEntityReviewerService _entityReviewerService;
        private readonly ICPiDbContext _cpiDbContext;

        protected string UserId { get => User.GetUserIdentifier(); }
        private IQueryable<TmkTrademark> TmkTrademarks => _trademarkService.TmkTrademarks;

        public DashboardController(
            ILogger<DashboardController> logger,
            IDashboardManager dashboardManager,
            IAuthorizationService authorizationService,
            ExportHelper exportHelper,
            IStringLocalizer<SharedResource> localizer,
            IHostingEnvironment hostingEnvironment,
            IAMSMainService amsMainService,
            IAMSDueService amsDueService,
            IWebLinksService weblinkService,
            IParentEntityService<PatCountry, PatAreaCountry> patCountryService,
            ISystemSettings<AMSSetting> amsSettings,
            IInventionService inventionService, 
            ICountryApplicationService countryApplicationService, 
            IActionDueService<PatActionDue, PatDueDate> patActionDueService, 
            IDueDateService<PatActionDue, PatDueDate> patDueDateService,
            ISystemSettings<PatSetting> patSettings,
            IEntityService<PatEGrantDownloaded> eGrantDownloadedService,
            IEntityService<PatTerminalDisclaimerChecked> patTerminalDisclaimerCheckedService,
            IRTSService rtsService,
            ITmkTrademarkService trademarkService, 
            IActionDueService<TmkActionDue, TmkDueDate> tmkActionDueService, 
            IDueDateService<TmkActionDue, TmkDueDate> tmkDueDateService,
            ISystemSettings<TmkSetting> tmkSettings,
            IGMMatterService matterService, 
            IActionDueService<GMActionDue, GMDueDate> gmActionDueService, 
            IDueDateService<GMActionDue, GMDueDate> gmDueDateService,
            ISystemSettings<GMSetting> gmSettings,
            IDisclosureService disclosureService, 
            IActionDueService<DMSActionDue, DMSDueDate> dmsActionDueService, 
            IDueDateService<DMSActionDue, DMSDueDate> dmsDueDateService,
            ISystemSettings<DMSSetting> dmsSettings,
            IChildEntityService<Invention, PatKeyword> keywordService,
            IEntityService<DeDocketInstruction> dedocketInstructionService,
            IQuickDocketRepository quickDocketRepository,
            IDataQueryService dataQueryService,
            ILoggerService<ActivityLog> activityLogger,
            IDocumentHelper documentHelper,
            IDocumentsViewModelService docViewModelService,
            ICPiUserGroupManager groupManager,
            UserManager<CPiUser> userManager,
            IOptions<CPiIdentitySettings> cpiSettings,
            IDMSEntityReviewerService entityReviewerService,
            ICPiDbContext cpiDbContext
            )
        {      
            _logger = logger;
            _dashboardManager = dashboardManager;
            _authorizationService = authorizationService;
            _exportHelper = exportHelper;
            _localizer = localizer;

            _hostingEnvironment = hostingEnvironment;

            _keywordService = keywordService;

            _amsMainService = amsMainService;
            _amsDueService = amsDueService;
            _patCountryService = patCountryService;
            _amsSettings = amsSettings;

            _weblinkService = weblinkService;
            _inventionService = inventionService;
            _countryApplicationService = countryApplicationService;
            _patActionDueService = patActionDueService;
            _patDueDateService = patDueDateService;
            _patSettings = patSettings;
            _eGrantDownloadedService = eGrantDownloadedService;
            _patTerminalDisclaimerCheckedService = patTerminalDisclaimerCheckedService;
            _rtsService = rtsService;

            _trademarkService = trademarkService;
            _tmkActionDueService = tmkActionDueService;
            _tmkDueDateService = tmkDueDateService;
            _tmkSettings = tmkSettings;

            _matterService = matterService;
            _gmActionDueService = gmActionDueService;
            _gmDueDateService = gmDueDateService;
            _gmSettings = gmSettings;

            _disclosureService = disclosureService;
            _dmsActionDueService = dmsActionDueService;
            _dmsDueDateService = dmsDueDateService;
            _dmsSettings = dmsSettings;

            _dedocketInstructionService = dedocketInstructionService;
            _quickDocketRepository = quickDocketRepository;

            _dataQueryService = dataQueryService;

            _activityLogger = activityLogger;
            _documentHelper = documentHelper;
            _docViewModelService = docViewModelService;

            _groupManager = groupManager;
            _userManager = userManager;

            _cpiSettings = cpiSettings.Value;

            _entityReviewerService = entityReviewerService;
            _cpiDbContext = cpiDbContext;
        }

        public async Task<IActionResult> Index()
        {
            if (User.TwoFactorRequired())
                return RedirectToAction("TwoFactorAuthentication", "Account");

            //By default get widget (if exists) in category 1 (Recent Activity)
            List<UserWidgetViewModel> userWidgets = await GetUserWidgets(1);

            ViewData["HasWidgets"] = (userWidgets.Count() > 0);
            return View();
        }

        [HttpPost]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> GetWidget(int id, bool queueNext, int widgetCategory, bool isRefresh = false)
        {
            List<UserWidgetViewModel> widgets = await GetUserWidgets(widgetCategory);

            UserWidgetViewModel widget;
            WidgetViewModel widgetViewModel;

            if (widgets.Count() < 1)
            {
                return PartialView("_Widget", new WidgetViewModel());
            }

            if (id == 0)
            {
                widget = widgets[0];
                queueNext = true;
            }
            else
            {
                //widget = widgets.FirstOrDefault(w => w.CPiUserWidget.WidgetId == id);
                widget = widgets.FirstOrDefault(w => w.CPiUserWidget.Id == id);
            }

            if (widget == null)
            {
                return PartialView("_Widget", new WidgetViewModel());
            }

            widgetViewModel = new WidgetViewModel()
            {
                //Id = widget.CPiUserWidget.WidgetId,
                Id = widget.CPiUserWidget.Id,
                WidgetId = widget.CPiUserWidget.WidgetId,
                Name = $"widget-{widget.CPiUserWidget.WidgetId}",
                //Title = widget.CPiUserWidget.CPiWidget.Title,
                Title = _localizer[widget.WidgetTitle],
                ViewName = $"./Widgets/{widget.CPiUserWidget.CPiWidget.ViewName}",
                SeriesColors = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? null : widget.CPiUserWidget.CPiWidget.SeriesColors.Split('|'),
                Icon = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.Icon) ? DefaultWidgetIcon(widget.CPiUserWidget.CPiWidget.ViewName) : widget.CPiUserWidget.CPiWidget.Icon,
                CanExpand = widget.CPiUserWidget.CPiWidget.CanExpand,
                CanExportPDF = widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == null || widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == true ? widget.CPiUserWidget.CPiWidget.CanExport : false,
                CanExportExcel = widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == null || widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == true ? !string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.ExportViewModel) : false,
                UserSettings = new JObject(),
                WidgetSettings = new JObject(),
                Template = widget.CPiUserWidget.CPiWidget.Template,
                LabelTemplate = widget.CPiUserWidget.CPiWidget.LabelTemplate,
                TooltipTemplate = widget.CPiUserWidget.CPiWidget.TooltipTemplate,
                Policy = widget.CPiUserWidget.CPiWidget.Policy,
                CanDrillDown = widget.CPiUserWidget.CPiWidget.CanDrillDown,
                CanExportPpt = widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == null || widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == true ? widget.CPiUserWidget.CPiWidget.CanExportPpt : false,
                CreatorId = widget.CPiUserWidget.CPiWidget.CreatorId,
                CanEmail = widget.CPiUserWidget.CPiWidget.CanEmail,
                CanCopy = widget.CPiUserWidget.CPiWidget.QueryId == null,
                CanEditTitle = widget.CPiUserWidget.CPiWidget.CanEditTitle
            };

            if (queueNext)
            {
                int nextIndex = widgets.IndexOf(widget) + 1;
                if (nextIndex < widgets.Count())
                {
                    widgetViewModel.NextId = widgets[nextIndex].CPiUserWidget.Id;
                }
            }

            try
            {
                widget.HasRespOffice = User.HasRespOfficeFilter();
                widget.EntityFilterType = User.GetEntityFilterType();

                widget.IsAdmin = User.IsAdmin();
                widget.UserRoles = User.GetRoles();
                widget.MyUserType = User.GetUserType();

                widget.isRefresh = isRefresh;
                
                widgetViewModel.Data = await _dashboardManager.GetData(widget);
            }
            catch (Exception e)
            {
                _logger.LogError(e.Message);
            }

            if (!string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.Settings))
            {
                try
                {
                    widgetViewModel.WidgetSettings = JObject.Parse(widget.CPiUserWidget.CPiWidget.Settings);
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                }
            }

            if (!string.IsNullOrEmpty(widget.CPiUserWidget.Settings))
            {
                try
                {
                    JObject settings = JObject.Parse(widget.CPiUserWidget.Settings);
                    widgetViewModel.UserSettings = settings;

                    if (settings.Property("ViewMode") != null)
                    {
                        widgetViewModel.ViewMode = settings["ViewMode"].Value<int>();
                    }
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                }
            }
            else if (string.IsNullOrEmpty(widget.CPiUserWidget.Settings) && widgetViewModel.WidgetSettings.Property("ViewMode") != null)
            {
                try
                {
                    widgetViewModel.ViewMode = widgetViewModel.WidgetSettings["ViewMode"].Value<int>();
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                }
            }

            return PartialView("_Widget", widgetViewModel);
        }

        [HttpPost]
        public async Task<JsonResult> CopyWidget(int id, int loadedWidgets, int widgetCategory)
        {
            List<UserWidgetViewModel> widgets = await GetUserWidgets(widgetCategory);
            UserWidgetViewModel widget = widgets.Find(w => w.CPiUserWidget.Id == id);

            bool allWidgetsLoaded = (widgets.Count() == loadedWidgets);       
            
            if (widget != null)
            {
                try
                {
                    UserWidgetViewModel lastUserWidget = widgets.LastOrDefault();
                    CPiUserWidget newUserWidget = new CPiUserWidget()
                    {
                        UserId = UserId,
                        WidgetId = widget.CPiUserWidget.WidgetId,
                        SortOrder = lastUserWidget == null ? 0 : lastUserWidget.CPiUserWidget.SortOrder + 1,
                        WidgetCategory = widgetCategory,
                        Settings = widget.CPiUserWidget.Settings
                    };

                    await _dashboardManager.AddUserWidget(newUserWidget);
                    return Json(new { success = true, message = _localizer["Widget successfully copied."], allWidgetsLoaded = allWidgetsLoaded, newId = newUserWidget.Id });
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);                    
                }
            }
            return Json(new { success = false, message = _localizer["Unable to copy widget."], allWidgetsLoaded = allWidgetsLoaded });
        }

        [HttpPost]
        public async Task<JsonResult> RemoveWidget(int id, int widgetCategory)
        {
            CPiUserWidget widget = await _dashboardManager.GetUserWidget(UserId, id);

            if (widget != null)
            {
                try
                {
                    ////Set widgetCategory = 0, instead of removing it from tblCPiUserWidget so user settings for the widget is still there
                    //widget.WidgetCategory = 0;
                    //await _dashboardManager.UpdateWidget(widget);
                    await _dashboardManager.RemoveUserWidget(widget);

                    List<CPiUserWidget> userWidgets = await GetCPiUserWidgets(widgetCategory);
                    await _dashboardManager.SortUserWidgets(userWidgets);

                    return Json(new { success = true, message = _localizer["Widget successfully removed."] });
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                    return Json(new { success = false, message = _localizer["Unable to remove widget."] });
                }
            }
            return Json(new { success = false, message = _localizer["Error removing widget."] });
        }

        [HttpPost]
        public async Task<JsonResult> RemoveWidgetsByCategory(int widgetCategory)
        {            
            try
            {                
                await _dashboardManager.RemoveWidgetsByCategory(UserId, widgetCategory);
                return Json(new { success = true, message = _localizer["Widgets successfully removed."] });
            }
            catch (Exception e)
            {
                _logger.LogError(e.Message);
                return Json(new { success = false, message = _localizer["Unable to remove widgets."] });
            }
        }

        [HttpPost]
        public async Task<JsonResult> DeleteWidget(int id, int widgetCategory)
        {
            var widgetModel = await _dashboardManager.GetUserWidgetModel(UserId, id);
            CPiWidget widget = await _dashboardManager.GetCPiWidget(widgetModel.CPiUserWidget.WidgetId);
            var userWidgetsForDelete = await _dashboardManager.GetUserCustomWidgets(widgetModel.CPiUserWidget.WidgetId);

            if (widget != null)
            {
                try
                {
                    await _dashboardManager.RemoveUserWidget(userWidgetsForDelete);
                    await _dashboardManager.RemoveCPiWidget(widget);

                    List<CPiUserWidget> userWidgets = await GetCPiUserWidgets(widgetCategory);
                    await _dashboardManager.SortUserWidgets(userWidgets);

                    return Json(new { success = true, message = _localizer["Widget successfully deleted."] });
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                    return Json(new { success = false, message = _localizer["Unable to remove widget."] });
                }
            }

            return Json(new { success = false, message = _localizer["Error deleting widget."] });
        }

        [HttpPost]
        public async Task<JsonResult> SortUserWidget(int userWidgetId, int newIndex, int widgetCategory)
        {
            List<CPiUserWidget> widgets = await GetCPiUserWidgets(widgetCategory);
            CPiUserWidget widget = widgets.Find(w => w.Id == userWidgetId);

            if (widget != null)
            {
                try
                {
                    await _dashboardManager.MoveUserWidget(widget, newIndex, widgets);
                    return Json(new { success = true, message = _localizer["Widget successfully moved."] });
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                    return Json(new { success = false, message = _localizer["Unable to move widget."] });
                }
            }
            return Json(new { success = false, message = _localizer["Error sorting widgets."] });
        }

        [HttpPost]
        public async Task<JsonResult> GetAvailableWidgets()
        {
            var menuItems = await GetAvailableWidgetList();
            return Json(menuItems.OrderBy(w => w.Title));
        }

        private async Task<List<AddWidgetMenuViewModel>> GetAvailableWidgetList()
        {
            List<CPiWidget> widgets = await _dashboardManager.GetAddWidgetMenuItems(UserId);
            List<AddWidgetMenuViewModel> menuItems = new List<AddWidgetMenuViewModel>();

            var tmkSettings = await _tmkSettings.GetSetting();
            var patSettings = await _patSettings.GetSetting();
            var gmSettings = await _gmSettings.GetSetting();
            var dmsSettings = await _dmsSettings.GetSetting();
            var isAMSIntegrated = User.IsAMSIntegrated();

            foreach (CPiWidget widget in widgets)
            {
                if (await Authorize(widget.Policy))
                {
                    try
                    {
                        var systemCategories = widget.SystemCategory.Split(',').ToList().Select(t => t.Trim());
                        if (!systemCategories.Any()) continue;

                        foreach (var cat in systemCategories)
                        {
                            var widgetSystem = "";
                            if (cat.ToLower().Equals("patent") && User.HasDashboardAccess(SystemType.Patent)) widgetSystem = "pat";
                            else if (cat.ToLower().Equals("rts") && User.HasDashboardAccess(SystemType.Patent) && patSettings.IsRTSOn) widgetSystem = "pat";
                            else if (cat.ToLower().Equals("inventorawards") && User.HasDashboardAccess(SystemType.Patent) && patSettings.IsInventorAwardOn) widgetSystem = "inventorawards";
                            else if (cat.ToLower().Equals("trademark") && User.HasDashboardAccess(SystemType.Trademark)) widgetSystem = "tmk";
                            else if (cat.ToLower().Equals("trademarklink") && User.HasDashboardAccess(SystemType.Trademark) && tmkSettings.IsTLOn) widgetSystem = "tmk";
                            else if (cat.ToLower().Equals("generalmatter") && User.HasDashboardAccess(SystemType.GeneralMatter)) widgetSystem = "gm";
                            else if (cat.ToLower().Equals("ams") || (cat.ToLower().Equals("amsintegrated") && User.HasDashboardAccess(SystemType.AMS) && isAMSIntegrated)) widgetSystem = "ams";
                            else if (cat.ToLower().Equals("amsstandalone") && !User.HasDashboardAccess(SystemType.Patent) && User.HasDashboardAccess(SystemType.AMS)) widgetSystem = "ams";
                            else if (cat.ToLower().Equals("dms") && User.HasDashboardAccess(SystemType.DMS)) widgetSystem = "dms";
                            else if (cat.ToLower().Equals("dmsinitialdate") && (dmsSettings.IsInventorInitialOn || dmsSettings.IsESignatureOn) && User.HasDashboardAccess(SystemType.DMS)) widgetSystem = "dms";
                            else if (cat.ToLower().Equals("shared") && User.HasDashboardAccess(SystemType.Shared)) widgetSystem = "shared";
                            else if (cat.ToLower().Equals("shareddedocket") && ((patSettings.IsDeDocketOn && User.HasDashboardAccess(SystemType.Patent)) || (tmkSettings.IsDeDocketOn && User.HasDashboardAccess(SystemType.Trademark)) || (gmSettings.IsDeDocketOn && User.HasDashboardAccess(SystemType.GeneralMatter)))) widgetSystem = "shared";
                            else if (cat.ToLower().Equals("shareddelegation") && (patSettings.IsDelegationOn && User.HasDashboardAccess(SystemType.Patent))) widgetSystem = "shared";
                            else if (cat.ToLower().Equals("searchrequest") && User.HasDashboardAccess(SystemType.SearchRequest)) widgetSystem = "searchrequest";
                            else if (cat.ToLower().Equals("patclearance") && User.HasDashboardAccess(SystemType.PatClearance)) widgetSystem = "patclearance";
                            else if (cat.ToLower().Equals("product") && ((patSettings.IsProductsOn && widget.Policy.Contains("CanAccessPatentProducts") && User.HasDashboardAccess(SystemType.Patent)) || (tmkSettings.IsProductsOn && widget.Policy.Contains("CanAccessTrademarkProducts") && User.HasDashboardAccess(SystemType.Trademark)) || (gmSettings.IsProductsOn && widget.Policy.Contains("CanAccessGeneralMatterProducts") && User.HasDashboardAccess(SystemType.GeneralMatter)))) widgetSystem = "product";
                            else if (cat.ToLower().Equals("customwidget")) widgetSystem = "customwidget";

                            if (!string.IsNullOrEmpty(widgetSystem)) menuItems.Add(new AddWidgetMenuViewModel() { System = widgetSystem, Id = widget.Id, Title = _localizer[widget.Title].ToString(), Icon = string.IsNullOrEmpty(widget.Icon) ? DefaultWidgetIcon(widget.ViewName) : widget.Icon });
                        }
                    }
                    catch (Exception e)
                    {
                        _logger.LogError(e.Message);
                    }
                }
            }
            return menuItems;
        }

        [HttpPost]
        public async Task<JsonResult> SaveSetting(int id, string setting)
        {
            CPiUserWidget widget = await _dashboardManager.GetUserWidget(UserId, id);

            if (widget != null)
            {
                JObject widgetSettings = new JObject();
                if (!string.IsNullOrEmpty(widget.Settings))
                {
                    widgetSettings = JObject.Parse(widget.Settings);
                }
                JObject settings = JObject.Parse(setting);

                foreach (var token in settings)
                {
                    widgetSettings[token.Key] = token.Value;
                }

                widget.Settings = JsonConvert.SerializeObject(widgetSettings);

                try
                {
                    await _dashboardManager.UpdateWidget(widget);
                    return Json(new { success = true, message = "Widget successfully updated." });
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                    return Json(new { success = false, message = "Unable to update widget." });
                }
            }

            return Json(new { success = false, message = "Error updating widget." });
        }

        [HttpPost]
        public async Task<JsonResult> SaveWidgetTitle(int userWidgetId, string widgetTitle)
        {
            CPiUserWidget widget = await _dashboardManager.GetUserWidget(UserId, userWidgetId);

            if (widget != null)
            {
                if (!string.IsNullOrEmpty(widgetTitle))
                {
                    widget.UserTitle = widgetTitle.Trim();
                }

                try
                {
                    await _dashboardManager.UpdateWidget(widget);
                    return Json(new { success = true, message = "Widget successfully updated." });
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                    return Json(new { success = false, message = "Unable to update widget." });
                }
            }
            return Json(new { success = false, message = "Error updating widget." });
        }

        private string DefaultWidgetIcon(string viewName)
        {
            string defaultIcon;

            viewName = viewName.ToLower();

            if (viewName.IndexOf("bar") >= 0 || viewName.IndexOf("column") >= 0)
            {
                defaultIcon = "fa fa-chart-bar";
            }
            else if (viewName.IndexOf("donut") >= 0 || viewName.IndexOf("pie") >= 0)
            {
                defaultIcon = "fa fa-chart-pie";
            }
            else
            {
                defaultIcon = "fa fa-chart-area";
            }

            return defaultIcon;
        }

        private async Task<bool> Authorize(string requirements)
        {
            try
            {
                var policies = requirements.Split(',').ToList().Select(p => p.Trim());
                if (!policies.Any())
                    return true;

                foreach (var policy in policies)
                {
                    if (string.IsNullOrEmpty(policy) || policy == "*" || (await _authorizationService.AuthorizeAsync(User, policy)).Succeeded)
                        return true;
                }
            }
            catch (Exception e)
            {
                _logger.LogError(e.Message);
            }

            return false;
        }

        private async Task<List<UserWidgetViewModel>> GetUserWidgets(int widgetCategory)
        {
            List<UserWidgetViewModel> enabledUserWidgets = await _dashboardManager.GetUserWidgets(UserId, widgetCategory);
            List<UserWidgetViewModel> userWidgets = new List<UserWidgetViewModel>();

            foreach (var widget in enabledUserWidgets)
            {
                if (await Authorize(widget.CPiUserWidget.CPiWidget.Policy))
                {
                    userWidgets.Add(widget);
                }
            }

            return userWidgets;
        }

        private async Task<List<CPiUserWidget>> GetCPiUserWidgets(int widgetCategory)
        {
            List<UserWidgetViewModel> enabledUserWidgets = await _dashboardManager.GetUserWidgets(UserId, widgetCategory);
            List<CPiUserWidget> userWidgets = new List<CPiUserWidget>();

            foreach (var widget in enabledUserWidgets)
            {
                if (await Authorize(widget.CPiUserWidget.CPiWidget.Policy))
                {
                    userWidgets.Add(widget.CPiUserWidget);
                }
            }

            return userWidgets;
        }

        #region Get data for map widgets
        [HttpPost]
        public async Task<object> GetUserWidgetData(int userWidgetId)
        {
            return await _dashboardManager.GetData(await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId));
        }
        #endregion

        #region Export widget data to Excel
        [HttpGet]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> GetUserWidgetDataToExport(int userWidgetId)
        {
            var widgetModel = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            // For custom widget
            if (widgetModel.CPiUserWidget.CPiWidget.QueryId != null)
            {
                string SQLExpr = await GetSQLExpr((int) widgetModel.CPiUserWidget.CPiWidget.QueryId);
                if (SQLExpr == null)
                    return null;
                var dt = _dataQueryService.RunCRQuery(SQLExpr, UserId, User.GetEntityFilterType() != CPiEntityType.None, User.HasRespOfficeFilter());

                var settings = await _patSettings.GetSetting();

                var imageFolder = _documentHelper.GetDocumentBasePath();
                //var cwFileStream = await _exportHelper.DataTableToExcelMemoryStream(dt, widgetModel.CPiUserWidget.CPiWidget.Title, "image", imageFolder, settings.DQExportImageSize);
                var cwFileStream = await _exportHelper.DataTableToExcelMemoryStream(dt, widgetModel.CPiUserWidget.UserTitle, "image", imageFolder, settings.DQExportImageSize);

                return File(cwFileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), "ExportResult.xlsx");
            }

            widgetModel.IsExport = true;

            //var data = await _dashboardManager.GetExportData(widgetModel);
            //return File(data.ToArray(), ImageHelper.GetContentType(".xlsx"), $"references.xlsx");

            var data = await _dashboardManager.GetData(widgetModel);
            string ExportViewModel = widgetModel.CPiUserWidget.CPiWidget.ExportViewModel;
            var fileStream = new MemoryStream();
            if (!string.IsNullOrEmpty(ExportViewModel)) {
                try
                {                    
                    if (ExportViewModel == "PatPortfolioByStatusExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<PatPortfolioByStatusExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "TmkPortfolioByStatusExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<TmkPortfolioByStatusExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "GMPortfolioByStatusExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<GMPortfolioByStatusExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "AmsCaseListExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<AmsCaseListExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "AmsInstructionsToCpiExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<AmsInstructionsToCpiExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "AmsMainCaseListExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<AmsMainCaseListExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "PatAttyCaseLoadExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<PatAttyCaseLoadExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "TmkAttyCaseLoadExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<TmkAttyCaseLoadExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "QuickDocketExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<QuickDocketExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "TmcPortfolioByStatusExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<TmcPortfolioByStatusExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "SharedCaseListViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<SharedCaseListViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "PatInventionExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<PatInventionExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "PTOTransactionExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<PTOTransactionExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "PacPortfolioByStatusExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<PacPortfolioByStatusExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "PatPatentWatchExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<PatPatentWatchExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "DmsPortfolioByStatusExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<DmsPortfolioByStatusExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "PatInventorAwardExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<PatInventorAwardExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "ActionDueListExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<ActionDueListExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                    else if (ExportViewModel == "DMSPatentPortfolioByStatusExportViewModel")
                    {
                        fileStream = await _exportHelper.ListToExcelMemoryStream(((IEnumerable)data).Cast<DMSPatentPortfolioByStatusExportViewModel>().ToList(), "Sheet1", _localizer, false);
                    }
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                }                
            }            

            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), $"ExportResult.xlsx");
        }

        [HttpPost]
        public Microsoft.AspNetCore.Mvc.ActionResult ExportToExcel(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }

        public async Task<string> GetSQLExpr(int id)
        {
            var dataQuery = await _dataQueryService.GetByIdAsync(id);
            if (dataQuery != null)
            {
                if (dataQuery.IsShared || dataQuery.OwnedBy.ToLower() == User.Identity.Name)
                    return dataQuery.SQLExpr;
                throw new InvalidOperationException(_localizer["You don't have permission for the report data source."]);
            }
            return null;
        }
        #endregion

        #region Dashboard Setting Popup
        [HttpGet()]
        public async Task<IActionResult> DashboardSetting()
        {
            return PartialView("_DashboardSettings");
        }

        public async Task<IActionResult> GetWidgetSystem(string property, string text, FilterType filterType, string requiredRelation = "", int widgetCategory = 0)
        {            
            var availableWidgets = await GetAvailableWidgetList();
            var availableSystems = availableWidgets.Select(d => d.System).Distinct().ToList();

            var widgetSystems = new List<SelectListItem>()
            {
                new SelectListItem()
                {
                    Text = _localizer["All"].ToString(),
                    Value = "all"
                }
            };

            if (widgetCategory != 7)
            {
                widgetSystems.AddRange(WidgetSystem.Systems.Where(d => availableSystems.Contains(d.Name))
                                            .OrderBy(o => o.SortOrder)
                                            .Select(d => new SelectListItem()
                                            {
                                                Text = _localizer[d.DisplayName].Value.ToString(),
                                                Value = d.Name
                                            })
                                            .ToList());                
            }
            
            return Json(widgetSystems);
        }

        public async Task<IActionResult> GetWidgetTitles(string property, string text, FilterType filterType, string requiredRelation = "", string widgetSystem = "", int widgetCategory = 0)
        {
            var availableWidgets = await GetAvailableWidgetList();

            var data = availableWidgets
                .Where(d => (widgetCategory != 7 && (d.System == widgetSystem || widgetSystem == "all") && d.System != "customwidget")
                    || (widgetCategory == 7 && d.System == "customwidget")
                )
                .OrderBy(o => o.Title)
                .Select(d => new { WidgetTitle = d.Title })
                .ToList();

            return Json(data);
        }

        public async Task<IActionResult> WidgetMenuRead([DataSourceRequest] DataSourceRequest request, string widgetSystem, int widgetCategory, List<int> selectedIds, string widgetTitle)
        {
            var availableWidgets = await GetAvailableWidgetList();

            var data = availableWidgets
                    .Where(d => ((widgetCategory != 7 && (d.System == widgetSystem || widgetSystem == "all") && d.System != "customwidget")
                            || (widgetCategory == 7 && d.System == "customwidget"))
                        && (!selectedIds.Any() || !selectedIds.Contains(d.Id))
                        && (string.IsNullOrEmpty(widgetTitle) || d.Title.ToLower().Contains(widgetTitle.ToLower()))
                    )
                    .OrderBy(o => o.Title)
                    .ToList();

            return Json(data.ToDataSourceResult(request));            
        }

        [HttpPost]
        public async Task<IActionResult> SaveDashboardSetting(List<DashboardSettingViewModel> dashboardSettings, List<WidgetSettingViewModel>? widgetSettings) 
        {
            if (dashboardSettings.Any())
            {
                var categoryList = WidgetCategory.Categories.Select(d => d.Id).ToList();
                                
                foreach (var category in dashboardSettings)
                {
                    if (categoryList.Any(d => d == category.CatId) && category.WidgetIds != null)
                    {
                        //Get all user's widgets in the category
                        List<UserWidgetViewModel> widgets = await GetUserWidgets((int)category.CatId);

                        //Get all user's unassigned widgets
                        List<UserWidgetViewModel> unassignedWidgets = await GetUserWidgets(0);

                        var widgetSortOrder = 0;
                        UserWidgetViewModel lastUserWidget = widgets.LastOrDefault();
                        if (lastUserWidget == null)
                        {
                            widgetSortOrder = 0;
                        }
                        else
                        {
                            widgetSortOrder = lastUserWidget.CPiUserWidget.SortOrder + 1;
                        }

                        foreach (var widgetId in category.WidgetIds)
                        {
                            UserWidgetViewModel widget = widgets.Find(w => w.CPiUserWidget.WidgetId == widgetId);
                            UserWidgetViewModel unassignedWidget = unassignedWidgets.Find(w => w.CPiUserWidget.WidgetId == widgetId);

                            var widgetSetting = "{}";
                            var widgetTitle = "";
                            var objSetting = widgetSettings.Where(d => d.Id == widgetId).FirstOrDefault();
                            if (objSetting != null)
                            {
                                widgetSetting = objSetting.Setting;                                
                                widgetTitle = objSetting.Title;
                            }

                            //Re-add unassigned widget
                            if (unassignedWidget != null)
                            {
                                try
                                {                                       
                                    CPiUserWidget userWidget = unassignedWidget.CPiUserWidget;
                                    userWidget.WidgetCategory = category.CatId ?? 0;
                                    userWidget.SortOrder = widgetSortOrder;
                                    userWidget.Settings = widgetSetting;
                                    userWidget.UserTitle = !string.IsNullOrEmpty(widgetTitle) ? widgetTitle : null;
                                    await _dashboardManager.UpdateWidget(userWidget);
                                }
                                catch (Exception e)
                                {
                                    _logger.LogError(e.Message);
                                }
                            }
                            //Add new widget (never been added before)
                            else if (widget == null)
                            {
                                try
                                {
                                    CPiUserWidget newUserWidget = new CPiUserWidget()
                                    {
                                        UserId = UserId,
                                        WidgetId = widgetId,
                                        SortOrder = widgetSortOrder,
                                        WidgetCategory = category.CatId ?? 0,
                                        Settings = widgetSetting,
                                        UserTitle = !string.IsNullOrEmpty(widgetTitle) ? widgetTitle : null
                                    };

                                    await _dashboardManager.AddUserWidget(newUserWidget);
                                }
                                catch (Exception e)
                                {
                                    _logger.LogError(e.Message);
                                }
                            }
                            widgetSortOrder++;
                        }
                    }
                }
            } 
            return Ok();
        }

        [HttpPost]
        public async Task<PartialViewResult> GetPreviewWidgetDetail(int widgetId, bool isRefresh = false, string? widgetSettings = "{}", string? title = null)
        {
            var cpiWidget = await _dashboardManager.GetCPiWidget(widgetId);
            var widgetTitle = title ?? cpiWidget.Title;
            if (Regex.IsMatch(widgetTitle, @"\s*\[.*?\]\s*"))
            {
                widgetTitle = _dashboardManager.WidgetTitleLocalizer(widgetTitle).Result;
            }

            UserWidgetViewModel widget = new UserWidgetViewModel()
            {
                CPiUserWidget = new CPiUserWidget()
                {
                    Id = 0,
                    UserId = User.GetUserIdentifier(),
                    WidgetId = widgetId,
                    SortOrder = 0,
                    Settings = widgetSettings,
                    WidgetCategory = 0,
                    UserTitle = widgetTitle,
                    CPiWidget = cpiWidget
                },
                WidgetTitle = widgetTitle
            };            

            WidgetViewModel widgetViewModel;

            widgetViewModel = new WidgetViewModel()
            {                
                Id = widget.CPiUserWidget.CPiWidget.Id,
                WidgetId = widget.CPiUserWidget.CPiWidget.Id,
                Name = $"widget-{widget.CPiUserWidget.CPiWidget.Id}",                
                Title = _localizer[widget.WidgetTitle],
                ViewName = $"./Widgets/{widget.CPiUserWidget.CPiWidget.ViewName}",
                SeriesColors = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? null : widget.CPiUserWidget.CPiWidget.SeriesColors.Split('|'),
                Icon = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.Icon) ? DefaultWidgetIcon(widget.CPiUserWidget.CPiWidget.ViewName) : widget.CPiUserWidget.CPiWidget.Icon,
                CanExpand = widget.CPiUserWidget.CPiWidget.CanExpand,
                CanExportPDF = widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == null || widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == true ? widget.CPiUserWidget.CPiWidget.CanExport : false,
                CanExportExcel = widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == null || widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == true ? !string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.ExportViewModel) : false,
                UserSettings = new JObject(),
                WidgetSettings = new JObject(),
                Template = widget.CPiUserWidget.CPiWidget.Template,
                LabelTemplate = widget.CPiUserWidget.CPiWidget.LabelTemplate,
                TooltipTemplate = widget.CPiUserWidget.CPiWidget.TooltipTemplate,
                Policy = widget.CPiUserWidget.CPiWidget.Policy,
                CanDrillDown = widget.CPiUserWidget.CPiWidget.CanDrillDown,
                CanExportPpt = widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == null || widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == true ? widget.CPiUserWidget.CPiWidget.CanExportPpt : false,
                CreatorId = widget.CPiUserWidget.CPiWidget.CreatorId,
                CanEmail = widget.CPiUserWidget.CPiWidget.CanEmail,
                CanCopy = widget.CPiUserWidget.CPiWidget.QueryId == null,
                CanEditTitle = widget.CPiUserWidget.CPiWidget.CanEditTitle
            };

            try
            {
                widget.HasRespOffice = User.HasRespOfficeFilter();
                widget.EntityFilterType = User.GetEntityFilterType();

                widget.IsAdmin = User.IsAdmin();
                widget.UserRoles = User.GetRoles();
                widget.MyUserType = User.GetUserType();

                widget.isRefresh = isRefresh;

                widgetViewModel.Data = await _dashboardManager.GetData(widget);
            }
            catch (Exception e)
            {
                _logger.LogError(e.Message);
            }

            if (!string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.Settings))
            {
                try
                {
                    widgetViewModel.WidgetSettings = JObject.Parse(widget.CPiUserWidget.CPiWidget.Settings);
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                }
            }

            if (!string.IsNullOrEmpty(widget.CPiUserWidget.Settings))
            {
                try
                {
                    JObject settings = JObject.Parse(widget.CPiUserWidget.Settings);
                    widgetViewModel.UserSettings = settings;
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                }
            }

            return PartialView("_WidgetPreview", widgetViewModel);
        }
        #endregion

        #region Copy Widget
        [HttpGet()]
        public async Task<IActionResult> WidgetCopy(int widgetId, int widgetCategory)
        {
            ViewData["WidgetCategory"] = widgetCategory;
            return PartialView("_WidgetCopy", widgetId);
        }

        [HttpPost]
        public async Task<PartialViewResult> GetCopyPreviewWidgetDetail(int widgetId, bool isRefresh = false, string? widgetSettings = "{}", string? title = null)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, widgetId);  
           
            WidgetViewModel widgetViewModel;

            widgetViewModel = new WidgetViewModel()
            {
                Id = widget.CPiUserWidget.CPiWidget.Id,
                WidgetId = widget.CPiUserWidget.CPiWidget.Id,
                Name = $"widget-{widget.CPiUserWidget.CPiWidget.Id}",
                Title = !string.IsNullOrEmpty(title) ? title : _localizer[widget.WidgetTitle],
                ViewName = $"./Widgets/{widget.CPiUserWidget.CPiWidget.ViewName}",
                SeriesColors = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? null : widget.CPiUserWidget.CPiWidget.SeriesColors.Split('|'),
                Icon = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.Icon) ? DefaultWidgetIcon(widget.CPiUserWidget.CPiWidget.ViewName) : widget.CPiUserWidget.CPiWidget.Icon,
                CanExpand = widget.CPiUserWidget.CPiWidget.CanExpand,
                CanExportPDF = widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == null || widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == true ? widget.CPiUserWidget.CPiWidget.CanExport : false,
                CanExportExcel = widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == null || widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == true ? !string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.ExportViewModel) : false,
                UserSettings = new JObject(),
                WidgetSettings = new JObject(),
                Template = widget.CPiUserWidget.CPiWidget.Template,
                LabelTemplate = widget.CPiUserWidget.CPiWidget.LabelTemplate,
                TooltipTemplate = widget.CPiUserWidget.CPiWidget.TooltipTemplate,
                Policy = widget.CPiUserWidget.CPiWidget.Policy,
                CanDrillDown = widget.CPiUserWidget.CPiWidget.CanDrillDown,
                CanExportPpt = widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == null || widget.CPiUserWidget.CPiWidget.CanCustomWidgetExport == true ? widget.CPiUserWidget.CPiWidget.CanExportPpt : false,
                CreatorId = widget.CPiUserWidget.CPiWidget.CreatorId,
                CanEmail = widget.CPiUserWidget.CPiWidget.CanEmail,
                CanCopy = widget.CPiUserWidget.CPiWidget.QueryId == null,
                CanEditTitle = widget.CPiUserWidget.CPiWidget.CanEditTitle
            };

            if (!string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.Settings))
            {
                try
                {
                    widgetViewModel.WidgetSettings = JObject.Parse(widget.CPiUserWidget.CPiWidget.Settings);
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                }
            }


            if (!string.IsNullOrEmpty(widgetSettings) && widgetSettings != "{}")
            {
                try
                {
                    JObject settings = JObject.Parse(widgetSettings);
                    widgetViewModel.UserSettings = settings;
                    widget.CPiUserWidget.Settings = widgetSettings;
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                }
            }
            else if (!string.IsNullOrEmpty(widget.CPiUserWidget.Settings))
            {
                try
                {
                    JObject settings = JObject.Parse(widget.CPiUserWidget.Settings);
                    widgetViewModel.UserSettings = settings;
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                }
            }

            try
            {
                widget.HasRespOffice = User.HasRespOfficeFilter();
                widget.EntityFilterType = User.GetEntityFilterType();

                widget.IsAdmin = User.IsAdmin();
                widget.UserRoles = User.GetRoles();
                widget.MyUserType = User.GetUserType();

                widget.isRefresh = isRefresh;

                widgetViewModel.Data = await _dashboardManager.GetData(widget);
            }
            catch (Exception e)
            {
                _logger.LogError(e.Message);
            }           

            return PartialView("_WidgetCopyPreview", widgetViewModel);
        }

        [HttpPost]
        public async Task<IActionResult> SaveWidgetCopy(int userWidgetId, int category, string? widgetSettings = "{}", string? title = null)
        {
            if (userWidgetId > 0)
            {                
                var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
                if (widget != null)
                {
                    try
                    {
                        //Get all user's widgets in the category
                        List<UserWidgetViewModel> widgets = await GetUserWidgets(category);

                        var widgetSortOrder = 0;

                        if (widgets != null && widgets.Count > 0) widgetSortOrder = widgets.Last().CPiUserWidget.SortOrder + 1;
                        else widgetSortOrder = 0;
                        
                        //Add new widget (never been added before)
                        CPiUserWidget newUserWidget = new CPiUserWidget()
                        {
                            UserId = UserId,
                            WidgetId = widget.CPiUserWidget.WidgetId,
                            SortOrder = widgetSortOrder,
                            WidgetCategory = category == 0 ? widget.CPiUserWidget.WidgetCategory : category,
                            Settings = !string.IsNullOrEmpty(widgetSettings) && widgetSettings != "{}" ? widgetSettings : widget.CPiUserWidget.Settings,
                            UserTitle = !string.IsNullOrEmpty(title) ? title : widget.WidgetTitle
                        };

                        await _dashboardManager.AddUserWidget(newUserWidget);
                        return Json(new { success = true, message = _localizer["Widget copied successfully."] });
                    }
                    catch (Exception e)
                    {
                        _logger.LogError(e.Message);
                    }
                }                
            }
            return Json(new { success = false, message = _localizer["Unable to copy widget."] });
        }
        #endregion

        #region Misc.
        public async Task<IActionResult> GetUpdatedByList(string property, string text, FilterType filterType)
        {
            //var data = await _dashboardManager.GetUpdatedByList();

            List<string> data = new List<string>();

            if (User.IsInSystem(SystemType.Patent))
            {
                var invUpd = await _inventionService.QueryableList.Where(i => i.UpdatedBy != null)
                                                   .Select(i => i.UpdatedBy).Distinct().ToListAsync();
                var appUpd = await _countryApplicationService.CountryApplications.Where(ca => ca.UpdatedBy != null)
                                        .Select(ca => ca.UpdatedBy).Distinct().ToListAsync();
                var patActUpd = await _patActionDueService.QueryableList.Where(act => act.UpdatedBy != null)
                                        .Select(act => act.UpdatedBy).Distinct().ToListAsync();
                data.AddRange(invUpd);
                data.AddRange(appUpd);
                data.AddRange(patActUpd);
            }

            if (User.IsInSystem(SystemType.Trademark))
            {
                var tmkUpd = await _trademarkService.TmkTrademarks.Where(t => t.UpdatedBy != null)
                                    .Select(t => t.UpdatedBy).Distinct().ToListAsync();
                var tmkActUpd = await _tmkActionDueService.QueryableList.Where(act => act.UpdatedBy != null)
                                        .Select(act => act.UpdatedBy).Distinct().ToListAsync();
                data.AddRange(tmkUpd);
                data.AddRange(tmkActUpd);
            }
            
            if (User.IsInSystem(SystemType.GeneralMatter))
            {
                var gmUpd = await _matterService.QueryableList.Where(g => g.UpdatedBy != null)
                                    .Select(g => g.UpdatedBy).Distinct().ToListAsync();
                var gmActUpd = await _gmActionDueService.QueryableList.Where(act => act.UpdatedBy != null)
                                        .Select(act => act.UpdatedBy).Distinct().ToListAsync();
                data.AddRange(gmUpd);
                data.AddRange(gmActUpd);
            }            
           
            var dataList = data.Select(d => new { UpdatedBy = d }).Distinct().ToList();
            return Json(dataList);
        }

        public async Task<IActionResult> GetDeDocketInstructionList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var instructionList = _dedocketInstructionService.QueryableList;
            var list = QueryHelper.BuildCriteria(instructionList, property, text, filterType, requiredRelation).OrderBy(property);
            var result = await list.Select(i => i.Instruction).ToListAsync();
            var dataList = result.Select(d => new { Instruction = d }).Distinct().ToList();
            return Json(dataList);
        }

        public async Task<IActionResult> GetDeDocketInstructedByList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var result = await _quickDocketRepository.CombinedDeDocketInstructedBy("|P|T|G|");
            if (!string.IsNullOrEmpty(text)) result = result.Where(c => c.InstructedBy.StartsWith(text)).ToList();
            var dataList = result.Select(d => new { InstructedBy = d.InstructedBy }).Distinct().ToList();
            return Json(dataList);
        }

        public async Task<IActionResult> GetActivityLogUserList(string property, string text, FilterType filterType)
        {            
            var data = await _activityLogger.QueryableList.AsNoTracking().Where(d => !string.IsNullOrEmpty(d.UserId)).Select(d => new { d.UserId }).Distinct().OrderBy(o => o.UserId).ToListAsync();            
            return Json(data);
        }

        public async Task<IActionResult> GetIndicatorList(string property, string text, FilterType filterType)
        {
            List<string> data = new List<string>();

            if (User.IsInSystem(SystemType.Patent))
            {
                var patIndicator = await _patDueDateService.QueryableList.Where(i => i.Indicator != null)
                                                   .Select(i => i.Indicator).Distinct().ToListAsync();                
                data.AddRange(patIndicator);
            }

            if (User.IsInSystem(SystemType.Trademark))
            {
                var tmkIndicator = await _tmkDueDateService.QueryableList.Where(t => t.Indicator != null)
                                    .Select(t => t.Indicator).Distinct().ToListAsync();                
                data.AddRange(tmkIndicator);
            }

            if (User.IsInSystem(SystemType.GeneralMatter))
            {                
                var gmIndicator = await _gmDueDateService.QueryableList.Where(act => act.Indicator != null)
                                        .Select(act => act.Indicator).Distinct().ToListAsync();
                data.AddRange(gmIndicator);
            }

            if (User.IsInSystem(SystemType.DMS))
            {                
                var dmsIndicator = await _dmsDueDateService.QueryableList.Where(act => act.Indicator != null)
                                        .Select(act => act.Indicator).Distinct().ToListAsync();
                data.AddRange(dmsIndicator);
            }

            var dataList = data.Select(d => new { Indicator = d }).Distinct().ToList();
            return Json(dataList);
        }

        public async Task<IActionResult> GetTrademarkNameIdList(string property, string text, FilterType filterType)
        {
            var trademarks = TmkTrademarks;
            var list = await trademarks
                .Where(t => t.TrademarkName != null && t.TrademarkName != "")
                .GroupBy(grp => grp.TrademarkName)
                .Select(t => new { TrademarkName = t.Key, TmkId = t.First().TmkId })
                .OrderBy(c => c.TrademarkName)
                .ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetPatKeywordList(string property, string text, FilterType filterType)
        {            
            var list = await PatKeywords.Where(t => t.Keyword != null && t.Keyword != "")
                .GroupBy(grp => grp.Keyword)
                .Select(t => new { Keyword = t.Key, KwId = t.First().KwdId })
                .OrderBy(c => c.Keyword)
                .ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetUserGroupList(string property, string text, FilterType filterType)
        {
            var userGroups = await _groupManager.GetGroups().Select(g => new GroupListViewModel { Id = g.Id, Name = g.Name })
                                                      .OrderBy(g => g.Name)
                                                      .ToListAsync();
            return Json(userGroups);
        }

        public async Task<IActionResult> GetUserList(string property, string text, FilterType filterType)
        {
            var users = await _userManager.Users.Select(g => new PickListViewModel { Id = g.Id, Name = g.FirstName + " " + g.LastName + "(" + g.Email + ")" }).Distinct()
                                                    .OrderBy(g => g.Name)
                                                    .ToListAsync();
            return Json(users);
        }
        #endregion               

        #region Drill-down  
        public IActionResult WidgetDetail(int widgetId)
        {
            ViewBag.WidgetId = widgetId;
            return View("_Detail");
        }
              
        [HttpPost]
        public async Task<Microsoft.AspNetCore.Mvc.PartialViewResult> GetWidgetDetail(int userWidgetId)
        {
            UserWidgetViewModel widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);            
            WidgetViewModel widgetViewModel;

            widgetViewModel = new WidgetViewModel()
            {
                //Id = widget.CPiUserWidget.WidgetId,
                Id = widget.CPiUserWidget.Id,
                WidgetId = widget.CPiUserWidget.WidgetId,
                Name = $"widget-{widget.CPiUserWidget.WidgetId}",
                //Title = widget.CPiUserWidget.CPiWidget.Title,
                Title = _localizer[widget.WidgetTitle],
                ViewName = $"./Widgets/{widget.CPiUserWidget.CPiWidget.ViewName}",
                SeriesColors = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? null : widget.CPiUserWidget.CPiWidget.SeriesColors.Split('|'),
                Icon = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.Icon) ? DefaultWidgetIcon(widget.CPiUserWidget.CPiWidget.ViewName) : widget.CPiUserWidget.CPiWidget.Icon,
                CanExpand = widget.CPiUserWidget.CPiWidget.CanExpand,
                CanExportPDF = widget.CPiUserWidget.CPiWidget.CanExport,
                CanExportExcel = !string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.ExportViewModel),
                UserSettings = new JObject(),
                WidgetSettings = new JObject(),
                Template = widget.CPiUserWidget.CPiWidget.Template,
                LabelTemplate = widget.CPiUserWidget.CPiWidget.LabelTemplate,
                TooltipTemplate = widget.CPiUserWidget.CPiWidget.TooltipTemplate,
                Policy = widget.CPiUserWidget.CPiWidget.Policy,
                IsDetail = true,
                CanEmail = widget.CPiUserWidget.CPiWidget.CanEmail                
            };

            try
            {
                widget.HasRespOffice = User.HasRespOfficeFilter();
                widget.EntityFilterType = User.GetEntityFilterType();

                widget.IsAdmin = User.IsAdmin();
                widget.UserRoles = User.GetRoles();
                widget.MyUserType = User.GetUserType();

                widgetViewModel.Data = await _dashboardManager.GetData(widget);
            }
            catch (Exception e)
            {
                _logger.LogError(e.Message);
            }

            if (!string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.Settings))
            {
                try
                {
                    widgetViewModel.WidgetSettings = JObject.Parse(widget.CPiUserWidget.CPiWidget.Settings);
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                }
            }

            if (!string.IsNullOrEmpty(widget.CPiUserWidget.Settings))
            {
                try
                {
                    JObject settings = JObject.Parse(widget.CPiUserWidget.Settings);
                    widgetViewModel.UserSettings = settings;                    
                }
                catch (Exception e)
                {
                    _logger.LogError(e.Message);
                }
            }            

            return PartialView("_WidgetDetail", widgetViewModel);
        }

        #region DMS
        public async Task<IActionResult> DMSPortfolioByStatusDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string appStatus)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var entityFilterType = User.GetEntityFilterType();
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
            }

            var model = countryApps.Select(t => new DMSPatentPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     AppId = t.AppId,
                                                     InvId = t.InvId,
                                                     DMSId = t.Invention != null ? t.Invention.DMSId ?? 0 : 0,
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
                                                 });

            if (!string.IsNullOrEmpty(appStatus) && appStatus.Contains("|"))
            {
                var statusFilter = appStatus.Split("|").ToList();
                model = model.Where(ca => !statusFilter.Contains(ca.Status));
            }
            else
            {
                model = model.Where(ca => string.IsNullOrEmpty(appStatus) || ca.Status == appStatus);
            }

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.AppId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> DMSPortfolioByStatusDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string appStatus = filters.appStatus ?? "";
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            var entityFilterType = User.GetEntityFilterType();
            var reviewerId = await _disclosureService.GetUserReviewerId(entityFilterType);

            //No need to filter inventorId, CountryApplications already has entity filter for inventor
            var model = _countryApplicationService.CountryApplications;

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

                    model = _cpiDbContext.GetRepository<CountryApplication>().QueryableList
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
            }           

            if (!string.IsNullOrEmpty(appStatus) && appStatus.Contains("|"))
            {
                var statusFilter = appStatus.Split("|").ToList();
                model = model.Where(ca => !statusFilter.Contains(ca.ApplicationStatus));
                appStatus = _localizer["Other"];
            }
            else
            {
                model = model.Where(ca => string.IsNullOrEmpty(appStatus) || ca.ApplicationStatus == appStatus);
            }

            var data = await model.Select(t => new DMSPatentPortfolioByStatusExportViewModel()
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
            })
                                    .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                    .ToListAsync();

            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], appStatus));
        }
        #endregion

        #region PATENT
        public async Task<IActionResult> PatPortfolioByStatusDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string appStatus)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var activeSwitch = widget.CPiUserWidget.GetSetting<int?>("ActiveSwitch");
            var includeInactive = activeSwitch == null ? false : (activeSwitch == -1);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var model = _countryApplicationService.CountryApplications
                                                .Where(ca => (includeInactive || ca.PatApplicationStatus.ActiveSwitch)
                                                    //&& (string.IsNullOrEmpty(appStatus) || ca.ApplicationStatus == appStatus)
                                                    && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID)))
                                                 .Select(t => new PatPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     AppId = t.AppId,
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
                                                 });

            if (!string.IsNullOrEmpty(appStatus) && appStatus.Contains("|"))
            {
                var statusFilter = appStatus.Split("|").ToList();
                model = model.Where(ca => !statusFilter.Contains(ca.Status));
            }
            else
            {
                model = model.Where(ca => string.IsNullOrEmpty(appStatus) || ca.Status == appStatus);
            }

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.AppId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> PatPortfolioByStatusDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string appStatus = filters.appStatus ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var activeSwitch = widget.CPiUserWidget.GetSetting<int?>("ActiveSwitch");
            var includeInactive = activeSwitch == null ? false : (activeSwitch == -1);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var model = _countryApplicationService.CountryApplications
                                                .Where(ca => (includeInactive || ca.PatApplicationStatus.ActiveSwitch)
                                                    //&& (string.IsNullOrEmpty(appStatus) || ca.ApplicationStatus == appStatus)
                                                    && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID)));                                 

            if (!string.IsNullOrEmpty(appStatus) && appStatus.Contains("|"))
            {
                var statusFilter = appStatus.Split("|").ToList();
                model = model.Where(ca => !statusFilter.Contains(ca.ApplicationStatus));
                appStatus = _localizer["Other"];
            }
            else
            {
                model = model.Where(ca => string.IsNullOrEmpty(appStatus) || ca.ApplicationStatus == appStatus);
            }

            var data = await model.Select(t => new PatPortfolioByStatusExportViewModel()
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
                                    .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                    .ToListAsync();

            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], appStatus));
        }

        public async Task<IActionResult> PatAttorneyCaseLoadDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string attorney, string countryGroup)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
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
            var model = _patDueDateService.QueryableList
                                        .Where(d => d.DateTaken == null
                                                    && d.PatActionDue.CountryApplication.PatApplicationStatus.ActiveSwitch
                                                    && (!clientFilter.Any() || clientFilter.Contains(d.PatActionDue.CountryApplication.Invention.Client.ClientID))
                                                    && (
                                                        (!attyPosFilter.Any() &&
                                                                (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney1ID ?? 0)
                                                                                   || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                                   || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                                   || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                                   || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0))
                                                             ) ||
                                                            (attyPosFilter.Contains(1) && d.PatActionDue.CountryApplication.Invention.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney1ID ?? 0))) ||
                                                            (attyPosFilter.Contains(2) && d.PatActionDue.CountryApplication.Invention.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0))) ||
                                                            (attyPosFilter.Contains(3) && d.PatActionDue.CountryApplication.Invention.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0))) ||
                                                            (attyPosFilter.Contains(4) && d.PatActionDue.CountryApplication.Invention.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0))) ||
                                                            (attyPosFilter.Contains(5) && d.PatActionDue.CountryApplication.Invention.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0)))
                                                       )
                                                    && (!statusFilter.Any() || statusFilter.Contains(d.PatActionDue.CountryApplication.PatApplicationStatus.StatusId))
                                                    && (d.PatActionDue.CountryApplication.Invention.Attorney1ID != null
                                                            || d.PatActionDue.CountryApplication.Invention.Attorney2ID != null
                                                            || d.PatActionDue.CountryApplication.Invention.Attorney3ID != null
                                                            || d.PatActionDue.CountryApplication.Invention.Attorney4ID != null
                                                            || d.PatActionDue.CountryApplication.Invention.Attorney5ID != null)
                                                    && (string.IsNullOrEmpty(attorney)
                                                || (attyPosFilter.Contains(1) && d.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyCode == attorney)
                                                || (attyPosFilter.Contains(2) && d.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyCode == attorney)
                                                || (attyPosFilter.Contains(3) && d.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyCode == attorney)
                                                || (attyPosFilter.Contains(4) && d.PatActionDue.CountryApplication.Invention.Attorney4.AttorneyCode == attorney)
                                                || (attyPosFilter.Contains(5) && d.PatActionDue.CountryApplication.Invention.Attorney5.AttorneyCode == attorney)
                                                || (!attyPosFilter.Any() && (d.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyCode == attorney
                                                        || d.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyCode == attorney
                                                        || d.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyCode == attorney
                                                        || d.PatActionDue.CountryApplication.Invention.Attorney4.AttorneyCode == attorney
                                                        || d.PatActionDue.CountryApplication.Invention.Attorney5.AttorneyCode == attorney))
                                            )
                                                    && (string.IsNullOrEmpty(countryGroup) || (countryGroup == (d.PatActionDue.CountryApplication.Country == "US" ? "US" : "FOREIGN")))
                                                    && (!showOfficeAtions || d.PatActionDue.IsOfficeAction)
                                            )
                                        .Select(t => new PatAttyCaseLoadDrillDownViewModel()
                                        {
                                            ActId = t.ActId,
                                            CaseNumber = t.PatActionDue.CountryApplication.CaseNumber,
                                            Country = t.PatActionDue.CountryApplication.Country,
                                            SubCase = t.PatActionDue.CountryApplication.SubCase,
                                            CaseType = t.PatActionDue.CountryApplication.CaseType,
                                            AppTitle = t.PatActionDue.CountryApplication.AppTitle,
                                            Status = t.PatActionDue.CountryApplication.ApplicationStatus,
                                            AppNumber = t.PatActionDue.CountryApplication.AppNumber,
                                            FilDate = t.PatActionDue.CountryApplication.FilDate,
                                            PubNumber = t.PatActionDue.CountryApplication.PubNumber,
                                            PubDate = t.PatActionDue.CountryApplication.PubDate,
                                            PatNumber = t.PatActionDue.CountryApplication.PatNumber,
                                            IssDate = t.PatActionDue.CountryApplication.IssDate,
                                            ActionType = t.PatActionDue.ActionType,
                                            BaseDate = t.PatActionDue.BaseDate,
                                            ActionDue = t.ActionDue,
                                            DueDate = t.DueDate,
                                            Indicator = t.Indicator,
                                            Attorney1Code = t.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyCode,
                                            Attorney1Name = t.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyName,
                                            Attorney2Code = t.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyCode,
                                            Attorney2Name = t.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyName,
                                            Attorney3Code = t.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyCode,
                                            Attorney3Name = t.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyName,
                                            Attorney4Code = t.PatActionDue.CountryApplication.Invention.Attorney4.AttorneyCode,
                                            Attorney4Name = t.PatActionDue.CountryApplication.Invention.Attorney4.AttorneyName,
                                            Attorney5Code = t.PatActionDue.CountryApplication.Invention.Attorney5.AttorneyCode,
                                            Attorney5Name = t.PatActionDue.CountryApplication.Invention.Attorney5.AttorneyName,
                                        });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.ActId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> PatAttorneyCaseLoadDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string attorney = filters.attorney ?? "";
            string countryGroup = filters.countryGroup ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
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

            var data = await _patDueDateService.QueryableList
                                .Where(d => d.DateTaken == null
                                            && d.PatActionDue.CountryApplication.PatApplicationStatus.ActiveSwitch
                                            && (!clientFilter.Any() || clientFilter.Contains(d.PatActionDue.CountryApplication.Invention.Client.ClientID))
                                            && (
                                                (!attyPosFilter.Any() &&
                                                        (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney1ID ?? 0)
                                                                            || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0)
                                                                            || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0)
                                                                            || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0)
                                                                            || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0))
                                                        ) ||
                                                    (attyPosFilter.Contains(1) && d.PatActionDue.CountryApplication.Invention.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney1ID ?? 0))) ||
                                                    (attyPosFilter.Contains(2) && d.PatActionDue.CountryApplication.Invention.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney2ID ?? 0))) ||
                                                    (attyPosFilter.Contains(3) && d.PatActionDue.CountryApplication.Invention.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney3ID ?? 0))) ||
                                                    (attyPosFilter.Contains(4) && d.PatActionDue.CountryApplication.Invention.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney4ID ?? 0))) ||
                                                    (attyPosFilter.Contains(5) && d.PatActionDue.CountryApplication.Invention.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(d.PatActionDue.CountryApplication.Invention.Attorney5ID ?? 0)))
                                                )
                                            && (!statusFilter.Any() || statusFilter.Contains(d.PatActionDue.CountryApplication.PatApplicationStatus.StatusId))
                                            && (d.PatActionDue.CountryApplication.Invention.Attorney1ID != null
                                                    || d.PatActionDue.CountryApplication.Invention.Attorney2ID != null
                                                    || d.PatActionDue.CountryApplication.Invention.Attorney3ID != null
                                                    || d.PatActionDue.CountryApplication.Invention.Attorney4ID != null
                                                    || d.PatActionDue.CountryApplication.Invention.Attorney5ID != null)
                                            && (string.IsNullOrEmpty(attorney) 
                                                || (attyPosFilter.Contains(1) && d.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyCode == attorney)
                                                || (attyPosFilter.Contains(2) && d.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyCode == attorney)
                                                || (attyPosFilter.Contains(3) && d.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyCode == attorney)
                                                || (attyPosFilter.Contains(4) && d.PatActionDue.CountryApplication.Invention.Attorney4.AttorneyCode == attorney)
                                                || (attyPosFilter.Contains(5) && d.PatActionDue.CountryApplication.Invention.Attorney5.AttorneyCode == attorney)
                                                || (!attyPosFilter.Any() && (d.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyCode == attorney 
                                                        || d.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyCode == attorney 
                                                        || d.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyCode == attorney
                                                        || d.PatActionDue.CountryApplication.Invention.Attorney4.AttorneyCode == attorney
                                                        || d.PatActionDue.CountryApplication.Invention.Attorney5.AttorneyCode == attorney))
                                            )
                                            && (string.IsNullOrEmpty(countryGroup) || (countryGroup == (d.PatActionDue.CountryApplication.Country == "US" ? "US" : "FOREIGN")))
                                            && (!showOfficeAtions || d.PatActionDue.IsOfficeAction)
                                        )
                                .Select(t => new PatAttyCaseLoadExportViewModel()
                                {
                                    CaseNumber = t.PatActionDue.CountryApplication.CaseNumber,
                                    Country = t.PatActionDue.CountryApplication.Country,
                                    SubCase = t.PatActionDue.CountryApplication.SubCase,
                                    CaseType = t.PatActionDue.CountryApplication.CaseType,
                                    AppTitle = t.PatActionDue.CountryApplication.AppTitle,
                                    Status = t.PatActionDue.CountryApplication.ApplicationStatus,
                                    AppNumber = t.PatActionDue.CountryApplication.AppNumber,
                                    FilDate = t.PatActionDue.CountryApplication.FilDate,
                                    PubNumber = t.PatActionDue.CountryApplication.PubNumber,
                                    PubDate = t.PatActionDue.CountryApplication.PubDate,
                                    PatNumber = t.PatActionDue.CountryApplication.PatNumber,
                                    IssDate = t.PatActionDue.CountryApplication.IssDate,
                                    ActionType = t.PatActionDue.ActionType,
                                    BaseDate = t.PatActionDue.BaseDate,
                                    ActionDue = t.ActionDue,
                                    DueDate = t.DueDate,
                                    Indicator = t.Indicator,
                                    Attorney1Code = t.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyCode,
                                    Attorney1Name = t.PatActionDue.CountryApplication.Invention.Attorney1.AttorneyName,
                                    Attorney2Code = t.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyCode,
                                    Attorney2Name = t.PatActionDue.CountryApplication.Invention.Attorney2.AttorneyName,
                                    Attorney3Code = t.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyCode,
                                    Attorney3Name = t.PatActionDue.CountryApplication.Invention.Attorney3.AttorneyName,
                                    Attorney4Code = t.PatActionDue.CountryApplication.Invention.Attorney4.AttorneyCode,
                                    Attorney4Name = t.PatActionDue.CountryApplication.Invention.Attorney4.AttorneyName,
                                    Attorney5Code = t.PatActionDue.CountryApplication.Invention.Attorney5.AttorneyCode,
                                    Attorney5Name = t.PatActionDue.CountryApplication.Invention.Attorney5.AttorneyName,
                                })
                                .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], attorney));
        }

        public async Task<IActionResult> PatAgentCaseStatusDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string agent, string appStatus)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            var agentCodes = widget.CPiUserWidget.GetSetting<JArray>("Agents");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            var agentFilter = agentCodes == null ? new List<int>() : agentCodes.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var model = _countryApplicationService.CountryApplications
                                        .Where(ca => agentFilter.Contains(ca.AgentID ?? 0)
                                            && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                            && (string.IsNullOrEmpty(agent) || ca.Agent.AgentCode == agent)
                                            && (string.IsNullOrEmpty(appStatus)
                                                    || (appStatus == (ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                                        (
                                                                            ((ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null)
                                                                                && ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)
                                                                                && ca.PatApplicationStatus.ActiveSwitch
                                                                            ) ? "Pending" :
                                                                            (
                                                                                ((ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null)
                                                                                        && ca.PatApplicationStatus.ActiveSwitch
                                                                                ) ? "Granted" :
                                                                                (!ca.PatApplicationStatus.ActiveSwitch ? "Inactive" : null)
                                                                            )
                                                                        )
                                                                    )
                                                        )
                                                )
                                            && ((ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                                        (
                                                                            ((ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null)
                                                                                && ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)
                                                                                && ca.PatApplicationStatus.ActiveSwitch
                                                                            ) ? "Pending" :
                                                                            (
                                                                                ((ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null)
                                                                                        && ca.PatApplicationStatus.ActiveSwitch
                                                                                ) ? "Granted" :
                                                                                (!ca.PatApplicationStatus.ActiveSwitch ? "Inactive" : null)
                                                                            )
                                                                        )
                                                                    ) != null)
                                        )
                                        .Select(t => new PatPortfolioByStatusDrillDownViewModel()
                                        {
                                            AppId = t.AppId,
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
                                        });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.AppId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> PatAgentCaseStatusDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string agent = filters.agent ?? "";
            string appStatus = filters.appStatus ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var agentCodes = widget.CPiUserWidget.GetSetting<JArray>("Agents");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var agentFilter = agentCodes == null ? new List<int>() : agentCodes.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var data = await _countryApplicationService.CountryApplications
                                                .Where(ca => agentFilter.Contains(ca.AgentID ?? 0)
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                        && (string.IsNullOrEmpty(agent) || ca.Agent.AgentCode == agent)
                                                        && (string.IsNullOrEmpty(appStatus)
                                                                || (appStatus == (ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                                                    (
                                                                                        ((ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null)
                                                                                            && ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)
                                                                                            && ca.PatApplicationStatus.ActiveSwitch
                                                                                        ) ? "Pending" :
                                                                                        (
                                                                                            ((ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null)
                                                                                                    && ca.PatApplicationStatus.ActiveSwitch
                                                                                            ) ? "Granted" :
                                                                                            (!ca.PatApplicationStatus.ActiveSwitch ? "Inactive" : null)
                                                                                        )
                                                                                    )
                                                                                )
                                                                    )
                                                            )
                                                        && ((ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                                                    (
                                                                                        ((ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null)
                                                                                            && ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)
                                                                                            && ca.PatApplicationStatus.ActiveSwitch
                                                                                        ) ? "Pending" :
                                                                                        (
                                                                                            ((ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null)
                                                                                                    && ca.PatApplicationStatus.ActiveSwitch
                                                                                            ) ? "Granted" :
                                                                                            (!ca.PatApplicationStatus.ActiveSwitch ? "Inactive" : null)
                                                                                        )
                                                                                    )
                                                                                ) != null)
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
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], agent));
        }

        public async Task<IActionResult> PatAttorneyCaseStatusDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string attorney, string appStatus)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            var attyPositions = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var attyCodes = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            var attyPositionFilter = attyPositions == null ? new List<int>() { 3 } : attyPositions.Select(a => (int)a).ToList();
            var attyFilter = attyCodes == null ? new List<int>() : attyCodes.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var model = _countryApplicationService.CountryApplications
                                    .Where(ca => (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                            && ((!attyPositionFilter.Any() &&
                                                    (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0)
                                                                       || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0)
                                                                       || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0)
                                                                       || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0)
                                                                       || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0))
                                                 ) ||
                                                (attyPositionFilter.Contains(1) && ca.Invention.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0))) ||
                                                (attyPositionFilter.Contains(2) && ca.Invention.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0))) ||
                                                (attyPositionFilter.Contains(3) && ca.Invention.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0))) ||
                                                (attyPositionFilter.Contains(4) && ca.Invention.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0))) ||
                                                (attyPositionFilter.Contains(5) && ca.Invention.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0))))
                                            && (string.IsNullOrEmpty(attorney)
                                                                || (attyPositionFilter.Contains(1) && ca.Invention.Attorney1.AttorneyCode == attorney)
                                                                || (attyPositionFilter.Contains(2) && ca.Invention.Attorney2.AttorneyCode == attorney)
                                                                || (attyPositionFilter.Contains(3) && ca.Invention.Attorney3.AttorneyCode == attorney)
                                                                || (attyPositionFilter.Contains(4) && ca.Invention.Attorney4.AttorneyCode == attorney)
                                                                || (attyPositionFilter.Contains(5) && ca.Invention.Attorney5.AttorneyCode == attorney)
                                                                || (!attyPositionFilter.Any() && (ca.Invention.Attorney1.AttorneyCode == attorney
                                                                                || ca.Invention.Attorney2.AttorneyCode == attorney
                                                                                || ca.Invention.Attorney3.AttorneyCode == attorney
                                                                                || ca.Invention.Attorney4.AttorneyCode == attorney
                                                                                || ca.Invention.Attorney5.AttorneyCode == attorney))
                                                        )
                                            && (string.IsNullOrEmpty(appStatus)
                                                || (appStatus == (ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                                    (
                                                                        ((ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null)
                                                                            && ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)
                                                                            && ca.PatApplicationStatus.ActiveSwitch
                                                                        ) ? "Pending" :
                                                                        (
                                                                            ((ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null)
                                                                                    && ca.PatApplicationStatus.ActiveSwitch
                                                                            ) ? "Granted" :
                                                                            (!ca.PatApplicationStatus.ActiveSwitch ? "Inactive" : null)
                                                                        )
                                                                    )
                                                                )
                                                    )
                                                )
                                            && ((ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                                    (
                                                                        ((ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null)
                                                                            && ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)
                                                                            && ca.PatApplicationStatus.ActiveSwitch
                                                                        ) ? "Pending" :
                                                                        (
                                                                            ((ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null)
                                                                                    && ca.PatApplicationStatus.ActiveSwitch
                                                                            ) ? "Granted" :
                                                                            (!ca.PatApplicationStatus.ActiveSwitch ? "Inactive" : null)
                                                                        )
                                                                    )
                                                                ) != null)
                                           )
                                        .Select(t => new PatPortfolioByStatusDrillDownViewModel()
                                        {
                                            AppId = t.AppId,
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
                                        });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.AppId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> PatAttorneyCaseStatusDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string attorney = filters.attorney ?? "";
            string appStatus = filters.appStatus ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var attyPositions = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var attyCodes = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            var attyPositionFilter = attyPositions == null ? new List<int>() { 3 } : attyPositions.Select(a => (int)a).ToList();
            var attyFilter = attyCodes == null ? new List<int>() : attyCodes.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var data = await _countryApplicationService.CountryApplications
                                                .Where(ca => (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                    && ((!attyPositionFilter.Any() &&
                                                                (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0))
                                                         ) ||
                                                            (attyPositionFilter.Contains(1) && ca.Invention.Attorney1ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0))) ||
                                                            (attyPositionFilter.Contains(2) && ca.Invention.Attorney2ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0))) ||
                                                            (attyPositionFilter.Contains(3) && ca.Invention.Attorney3ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0))) ||
                                                            (attyPositionFilter.Contains(4) && ca.Invention.Attorney4ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0))) ||
                                                            (attyPositionFilter.Contains(5) && ca.Invention.Attorney5ID != null && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0))))
                                                    && (string.IsNullOrEmpty(attorney) 
                                                                || (attyPositionFilter.Contains(1) && ca.Invention.Attorney1.AttorneyCode == attorney)
                                                                || (attyPositionFilter.Contains(2) && ca.Invention.Attorney2.AttorneyCode == attorney)
                                                                || (attyPositionFilter.Contains(3) && ca.Invention.Attorney3.AttorneyCode == attorney)
                                                                || (attyPositionFilter.Contains(4) && ca.Invention.Attorney4.AttorneyCode == attorney)
                                                                || (attyPositionFilter.Contains(5) && ca.Invention.Attorney5.AttorneyCode == attorney)
                                                                || (!attyPositionFilter.Any() && (ca.Invention.Attorney1.AttorneyCode == attorney 
                                                                                || ca.Invention.Attorney2.AttorneyCode == attorney 
                                                                                || ca.Invention.Attorney3.AttorneyCode == attorney
                                                                                || ca.Invention.Attorney4.AttorneyCode == attorney
                                                                                || ca.Invention.Attorney5.AttorneyCode == attorney))
                                                        )
                                                    && (string.IsNullOrEmpty(appStatus)
                                                        || (appStatus == (ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                                            (
                                                                                ((ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null)
                                                                                    && ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)
                                                                                    && ca.PatApplicationStatus.ActiveSwitch
                                                                                ) ? "Pending" :
                                                                                (
                                                                                    ((ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null)
                                                                                            && ca.PatApplicationStatus.ActiveSwitch
                                                                                    ) ? "Granted" :
                                                                                    (!ca.PatApplicationStatus.ActiveSwitch ? "Inactive" : null)
                                                                                )
                                                                            )
                                                                        )
                                                            )
                                                        )
                                                    && ((ca.ApplicationStatus == "Unfiled" ? "Not Filed" :
                                                                            (
                                                                                ((ca.FilDate != null || ca.AppNumber != "" && ca.AppNumber != null)
                                                                                    && ca.IssDate == null && (ca.PatNumber == "" || ca.PatNumber == null)
                                                                                    && ca.PatApplicationStatus.ActiveSwitch
                                                                                ) ? "Pending" :
                                                                                (
                                                                                    ((ca.IssDate != null || ca.PatNumber != "" && ca.PatNumber != null)
                                                                                            && ca.PatApplicationStatus.ActiveSwitch
                                                                                    ) ? "Granted" :
                                                                                    (!ca.PatApplicationStatus.ActiveSwitch ? "Inactive" : null)
                                                                                )
                                                                            )
                                                                        ) != null)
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
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], attorney));
        }

        public async Task<IActionResult> PatNumPatentsExpiringDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string year)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var yearRange = widget.CPiUserWidget.GetSetting<int>("YearRange") != 0 ? widget.CPiUserWidget.GetSetting<int>("YearRange") : 1;

            var yearStart = DateTime.Now.Year;
            var yearEnd = DateTime.Now.Year + yearRange;

            var model = _countryApplicationService.CountryApplications
                                                .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true
                                                            && ((DateTime)ca.ExpDate).Year >= yearStart && ((DateTime)ca.ExpDate).Year < yearEnd
                                                            && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                            && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0))
                                                            && (string.IsNullOrEmpty(year) || year == (((DateTime)ca.ExpDate).Year.ToString()))
                                                    )
                                                 .Select(t => new PatPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     AppId = t.AppId,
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
                                                 });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.AppId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> PatNumPatentsExpiringDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string year = filters.year ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var yearRange = widget.CPiUserWidget.GetSetting<int>("YearRange") != 0 ? widget.CPiUserWidget.GetSetting<int>("YearRange") : 1;

            var yearStart = DateTime.Now.Year;
            var yearEnd = DateTime.Now.Year + yearRange;

            var data = await _countryApplicationService.CountryApplications
                                                .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true
                                                            && ((DateTime)ca.ExpDate).Year >= yearStart && ((DateTime)ca.ExpDate).Year < yearEnd
                                                            && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                            && (!attyFilter.Any() || attyFilter.Contains(ca.Invention.Attorney1ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney2ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney3ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney4ID ?? 0)
                                                                                   || attyFilter.Contains(ca.Invention.Attorney5ID ?? 0))
                                                            && (string.IsNullOrEmpty(year) || year == (((DateTime)ca.ExpDate).Year.ToString()))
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
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], year));
        }

        public async Task<IActionResult> PatPortfolioByCountryDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string country)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var model = _countryApplicationService.CountryApplications
                                                .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                        && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.CountryID))
                                                        && (string.IsNullOrEmpty(country) || (country == ca.Country))
                                                    )
                                                 .Select(t => new PatPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     AppId = t.AppId,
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
                                                 });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.AppId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> PatPortfolioByCountryDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string country = filters.country ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var data = await _countryApplicationService.CountryApplications
                                                .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                        && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.CountryID))
                                                        && (string.IsNullOrEmpty(country) || (country == ca.Country))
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
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], country));
        }

        public async Task<IActionResult> PatPortfolioByClientDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string client)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var model = _countryApplicationService.CountryApplications
                                                .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true && ca.Invention.ClientID != null
                                                        && (clientFilter.Count == 0 || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                        && (string.IsNullOrEmpty(client) || (client == ca.Invention.Client.ClientCode))
                                                    )
                                                 .Select(t => new PatPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     AppId = t.AppId,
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
                                                 });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.AppId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> PatPortfolioByClientDetailExportExcel(string filtersJSON)
        {
            var patSettings = await _patSettings.GetSetting();
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string client = filters.client ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var data = await _countryApplicationService.CountryApplications
                                                .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true && ca.Invention.ClientID != null
                                                        && (clientFilter.Count == 0 || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                        && (string.IsNullOrEmpty(client) || (client == ca.Invention.Client.ClientCode))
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
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], client));
        }

        public async Task<IActionResult> PatPortfolioByFilingTypeDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string filingType, string appStatus)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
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

            var model = _countryApplicationService.CountryApplications
                                                .Where(ca => (showInactive || ca.PatApplicationStatus.ActiveSwitch == true)
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.ClientID ?? 0))
                                                        && (!caseTypesFilter.Any() || !caseTypesFilter.Contains(ca.PatCaseType.CaseTypeId))
                                                        && (!countryFilter.Any() || !countryFilter.Contains(ca.PatCountry.CountryID))
                                                        && (string.IsNullOrEmpty(filingType) || (filingType == ca.CaseType))
                                                        && (string.IsNullOrEmpty(appStatus) || (appStatus == ca.ApplicationStatus))
                                                    )
                                                 .Select(t => new PatPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     AppId = t.AppId,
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
                                                 });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.AppId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> PatPortfolioByFilingTypeDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string filingType = filters.filingType ?? "";
            string appStatus = filters.appStatus ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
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

            var data = await _countryApplicationService.CountryApplications
                                                .Where(ca => (showInactive || ca.PatApplicationStatus.ActiveSwitch == true)
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.ClientID ?? 0))
                                                        && (!caseTypesFilter.Any() || !caseTypesFilter.Contains(ca.PatCaseType.CaseTypeId))
                                                        && (!countryFilter.Any() || !countryFilter.Contains(ca.PatCountry.CountryID))
                                                        && (string.IsNullOrEmpty(filingType) || (filingType == ca.CaseType))
                                                        && (string.IsNullOrEmpty(appStatus) || (appStatus == ca.ApplicationStatus))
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
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle] + " - {0}.xlsx", filingType));
        }

        public async Task<IActionResult> PatInactiveCasesByClientDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string client, string appStatus)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            var inactiveStatuses = widget.CPiUserWidget.GetSetting<JArray>("ApplicationStatuses");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");

            var inactiveStatusFilter = inactiveStatuses == null ? new List<int>() : inactiveStatuses.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var model = _countryApplicationService.CountryApplications
                                    .Where(ca => !ca.PatApplicationStatus.ActiveSwitch && ca.Invention.ClientID != null
                                                && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.CountryID))
                                                && (!inactiveStatusFilter.Any() || inactiveStatusFilter.Contains(ca.PatApplicationStatus.StatusId))
                                                && (string.IsNullOrEmpty(client) || ca.Invention.Client.ClientCode == client)
                                                && (string.IsNullOrEmpty(appStatus) || ca.ApplicationStatus == appStatus)
                                               )
                                        .Select(t => new PatPortfolioByStatusDrillDownViewModel()
                                        {
                                            AppId = t.AppId,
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
                                        });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.AppId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> PatInactiveCasesByClientDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string client = filters.client ?? "";
            string appStatus = filters.appStatus ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var inactiveStatuses = widget.CPiUserWidget.GetSetting<JArray>("ApplicationStatuses");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");

            var inactiveStatusFilter = inactiveStatuses == null ? new List<int>() : inactiveStatuses.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var data = await _countryApplicationService.CountryApplications
                                                .Where(ca => !ca.PatApplicationStatus.ActiveSwitch && ca.Invention.ClientID != null
                                                && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.CountryID))
                                                && (!inactiveStatusFilter.Any() || inactiveStatusFilter.Contains(ca.PatApplicationStatus.StatusId))
                                                && (string.IsNullOrEmpty(client) || ca.Invention.Client.ClientCode == client)
                                                && (string.IsNullOrEmpty(appStatus) || ca.ApplicationStatus == appStatus)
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
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle] + " - {0}.xlsx", client));
        }

        public async Task<IActionResult> PatNewPatentThisYearDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string country, string appStatus)
        {
            var patSettings = await _patSettings.GetSetting();

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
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

            var model = _countryApplicationService.CountryApplications
                                                .Where(ca => ((string.IsNullOrEmpty(appStatus) && ((ca.FilDate >= startDate && ca.FilDate <= endDate) || (ca.IssDate >= startDate && ca.IssDate <= endDate))) || (appStatus == "Filed" && ca.FilDate >= startDate && ca.FilDate <= endDate)
                                                            || (appStatus == "Issued" && ca.IssDate >= startDate && ca.IssDate <= endDate))
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                        && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.CountryID))
                                                        && (!caseTypesFilter.Any() || caseTypesFilter.Contains(ca.PatCaseType.CaseTypeId))
                                                        && (string.IsNullOrEmpty(country) || (country == ca.Country))
                                                    )
                                                 .Select(t => new PatPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     AppId = t.AppId,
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
                                                 });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.AppId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> PatNewPatentThisYearDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string country = filters.country ?? "";
            string appStatus = filters.appStatus ?? "";

            var patSettings = await _patSettings.GetSetting();

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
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

            var data = await _countryApplicationService.CountryApplications
                                                .Where(ca => ((string.IsNullOrEmpty(appStatus) && ((ca.FilDate >= startDate && ca.FilDate <= endDate) || (ca.IssDate >= startDate && ca.IssDate <= endDate))) || (appStatus == "Filed" && ca.FilDate >= startDate && ca.FilDate <= endDate)
                                                            || (appStatus == "Issued" && ca.IssDate >= startDate && ca.IssDate <= endDate))
                                                        && (!clientFilter.Any() || clientFilter.Contains(ca.Invention.Client.ClientID))
                                                        && (!countryFilter.Any() || countryFilter.Contains(ca.PatCountry.CountryID))
                                                        && (!caseTypesFilter.Any() || caseTypesFilter.Contains(ca.PatCaseType.CaseTypeId))
                                                        && (string.IsNullOrEmpty(country) || (country == ca.Country))                                                        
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
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], country));
        }


        public async Task<IActionResult> PatentCenterEGrantRead([DataSourceRequest] DataSourceRequest request, int userWidgetId, string? tempSettings)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            var downloadedSwitch = widget.CPiUserWidget != null ? widget.CPiUserWidget.GetSetting<int?>("DownloadedSwitch") : 1;

            if (!string.IsNullOrEmpty(tempSettings))
            {
                try
                {
                    JObject parsedSettings = JObject.Parse(tempSettings);
                    downloadedSwitch = parsedSettings != null ? parsedSettings.GetValue("DownloadedSwitch")?.ToObject<int>() : 1;                    
                }
                catch (Exception ex)
                {
                    var error = ex.Message;
                }
            }

            var downloadedOnly = downloadedSwitch == null ? false : (downloadedSwitch == -1);

            var startDate = new DateTime(2023, 4, 18);

            var dataList = await _countryApplicationService.CountryApplications
                                    .Where(ca => ca.PatApplicationStatus.ActiveSwitch == true
                                                && ca.Country == "US"
                                                && ca.IssDate.Value.Date >= startDate.Date
                                                //&& !string.IsNullOrEmpty(ca.AppNumber)
                                                && ((downloadedOnly == false && !ca.EGrantDownloadeds.Any()) || (downloadedOnly == true && ca.EGrantDownloadeds.Any()))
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
                                        AppNumber = g.AppNumber,
                                        IssDate = g.IssDate,
                                        ExpDate = g.ExpDate,
                                        CustomCheck = g.EGrantDownloadeds.Any()
                                    })
                                    .OrderBy(t => t.IssDate)
                                    .ToListAsync();

            var appIds = dataList.Select(d => d.AppId).ToList();
            dataList.AddRange(await _rtsService.RTSSearchIFWs.Where(d => d.Description.ToLower() == "egrant day-of notification"
                                                            && (!appIds.Any() || !appIds.Contains(d.RTSSearch.CountryApplication.AppId))
                                                            && ((downloadedOnly == false && !d.RTSSearch.CountryApplication.EGrantDownloadeds.Any()) || (downloadedOnly == true && d.RTSSearch.CountryApplication.EGrantDownloadeds.Any()))
                                                        )
                                                        .Select(d => new PatCaseListViewModel()
                                                        {
                                                            AppId = d.RTSSearch.CountryApplication.AppId,
                                                            CaseNumber = d.RTSSearch.CountryApplication.CaseNumber,
                                                            Country = d.RTSSearch.CountryApplication.Country,
                                                            SubCase = d.RTSSearch.CountryApplication.SubCase,
                                                            CaseType = d.RTSSearch.CountryApplication.CaseType,
                                                            AppTitle = d.RTSSearch.CountryApplication.AppTitle,
                                                            PatNumber = d.RTSSearch.CountryApplication.PatNumber,
                                                            AppNumber = d.RTSSearch.CountryApplication.AppNumber,
                                                            IssDate = d.RTSSearch.CountryApplication.IssDate,
                                                            ExpDate = d.RTSSearch.CountryApplication.ExpDate,
                                                            CustomCheck = d.RTSSearch.CountryApplication.EGrantDownloadeds.Any()
                                                        })
                                                        .OrderBy(t => t.IssDate)
                                                        .ToListAsync());

            dataList = dataList.Distinct().ToList();

            foreach (var app in dataList)
            {
                var links = (await _weblinkService.GetWebLinks(app.AppId ?? 0, "Patent", "FormLink", ""));
                app.WLMainId = links.Where(d => d.MainCode.ToLower() == "US-eGrant".ToLower()).Select(d => d.MainId).FirstOrDefault();
            }

            return Json(dataList.ToDataSourceResult(request));            
        }

        public async Task<IActionResult> PatentCenterEGrantUpdate(
           [Bind(Prefix = "updated")] IList<PatCaseListViewModel> updated)
        {
            if (updated.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                
                var userName = User.GetUserName();
                var lastUpdate = DateTime.Now;
                var added = updated.Where(d => d.CustomCheck == true)
                                    .Select(d => new PatEGrantDownloaded()
                                    {
                                        AppId = (int)d.AppId,
                                        CreatedBy = userName,
                                        UpdatedBy = userName,
                                        DateCreated = lastUpdate,
                                        LastUpdate = lastUpdate
                                    }).Distinct().ToList();
                if (added.Any())
                {
                    await _eGrantDownloadedService.Add(added);
                }

                var deletedIds = updated.Where(d => d.CustomCheck == false).Select(d => d.AppId).Distinct().ToList();
                var deleted = await _eGrantDownloadedService.QueryableList.Where(d => deletedIds.Contains(d.AppId)).Distinct().ToListAsync();

                if (deleted.Any())
                {
                    await _eGrantDownloadedService.Delete(deleted);
                }

                return Ok(new { success = _localizer["Updated successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> ActiveCasesWithInactiveTerminalDisclaimerRead([DataSourceRequest] DataSourceRequest request, int userWidgetId, string? tempSettings)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            var checkedSwitch = widget.CPiUserWidget != null ? widget.CPiUserWidget.GetSetting<int?>("CheckedSwitch") : 1; 
            var attorneys = widget.CPiUserWidget != null ? widget.CPiUserWidget.GetSetting<JArray>("Attorneys") : new JArray();
            var attorneyPos = widget.CPiUserWidget != null ? widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions") : new JArray();
            var clients = widget.CPiUserWidget != null ? widget.CPiUserWidget.GetSetting<JArray>("Clients") : new JArray();

            if (!string.IsNullOrEmpty(tempSettings))
            {
                try
                {
                    JObject parsedSettings = JObject.Parse(tempSettings);
                    checkedSwitch = parsedSettings != null ? parsedSettings.GetValue("CheckedSwitch")?.ToObject<int>() : 1;
                    attorneys = parsedSettings != null ? parsedSettings.GetValue("Attorneys")?.ToObject<JArray>() : new JArray();
                    attorneyPos = parsedSettings != null ? parsedSettings.GetValue("AttorneyPositions")?.ToObject<JArray>() : new JArray();
                    clients = parsedSettings != null ? parsedSettings.GetValue("Clients")?.ToObject<JArray>() : new JArray();
                }
                catch (Exception ex)
                {
                    var error = ex.Message;
                }
            }

            var checkedOnly = checkedSwitch == null ? false : (checkedSwitch == -1);
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var attyPosFilter = attorneyPos == null ? new List<int>() : attorneyPos.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var startDate = new DateTime(2023, 4, 18);

            var dataList = await _countryApplicationService.CountryApplications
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
                                    .Select(g => new PatCaseListViewModel()
                                    {
                                        AppId = g.AppId,
                                        CaseNumber = g.CaseNumber,
                                        Country = g.Country,
                                        SubCase = g.SubCase,
                                        CaseType = g.CaseType,
                                        AppTitle = g.AppTitle,
                                        PatNumber = g.PatNumber,
                                        AppNumber = g.AppNumber,
                                        IssDate = g.IssDate,
                                        ExpDate = g.ExpDate,
                                        FilDate = g.FilDate,
                                        CustomCheck = g.TerminalDisclaimerCheckeds != null ? g.TerminalDisclaimerCheckeds.Any() : false
                                    })
                                    .OrderBy(t => t.IssDate)
                                    .ToListAsync();               

            return Json(dataList.ToDataSourceResult(request));
        }

        public async Task<IActionResult> ActiveCasesWithInactiveTerminalDisclaimerUpdate(
           [Bind(Prefix = "updated")] IList<PatCaseListViewModel> updated)
        {
            if (updated.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var userName = User.GetUserName();
                var lastUpdate = DateTime.Now;
                var added = updated.Where(d => d.CustomCheck == true && d.AppId > 0)
                                    .Select(d => new PatTerminalDisclaimerChecked()
                                    {
                                        AppId = (int)d.AppId!,
                                        CreatedBy = userName,
                                        UpdatedBy = userName,
                                        DateCreated = lastUpdate,
                                        LastUpdate = lastUpdate
                                    }).Distinct().ToList();
                if (added.Any())
                {
                    await _patTerminalDisclaimerCheckedService.Add(added);
                }

                var deletedIds = updated.Where(d => d.CustomCheck == false).Select(d => d.AppId).Distinct().ToList();
                var deleted = await _patTerminalDisclaimerCheckedService.QueryableList.Where(d => deletedIds.Contains(d.AppId)).Distinct().ToListAsync();

                if (deleted.Any())
                {
                    await _patTerminalDisclaimerCheckedService.Delete(deleted);
                }

                return Ok(new { success = _localizer["Updated successfully."].ToString() });
            }
            return Ok();
        }
        #endregion

        #region TRADEMARK
        public async Task<IActionResult> TmkPortfolioByStatusDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string tmkStatus)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var activeSwitch = widget.CPiUserWidget.GetSetting<int?>("ActiveSwitch");
            var includeInactive = activeSwitch == null ? false : (activeSwitch == -1);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var model = _trademarkService.TmkTrademarks
                                                .Where(tmk => (includeInactive || tmk.TmkTrademarkStatus.ActiveSwitch)
                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                    //&& (string.IsNullOrEmpty(tmkStatus) || tmk.TrademarkStatus == tmkStatus)
                                                    )
                                                 .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     TmkId = t.TmkId,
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
                                                     RegDate = t.RegDate
                                                 });

            if (!string.IsNullOrEmpty(tmkStatus) && tmkStatus.Contains("|"))
            {
                var statusFilter = tmkStatus.Split("|").ToList();
                model = model.Where(tmk => !statusFilter.Contains(tmk.Status));
            }
            else
            {
                model = model.Where(tmk => string.IsNullOrEmpty(tmkStatus) || tmk.Status == tmkStatus);
            }

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.TmkId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> TmkPortfolioByStatusDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string tmkStatus = filters.tmkStatus ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var activeSwitch = widget.CPiUserWidget.GetSetting<int?>("ActiveSwitch");
            var includeInactive = activeSwitch == null ? false : (activeSwitch == -1);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var model = _trademarkService.TmkTrademarks
                                                .Where(tmk => (includeInactive || tmk.TmkTrademarkStatus.ActiveSwitch)
                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                    //&& (string.IsNullOrEmpty(tmkStatus) || tmk.TrademarkStatus == tmkStatus)
                                                    );                                                 

            if (!string.IsNullOrEmpty(tmkStatus) && tmkStatus.Contains("|"))
            {
                var statusFilter = tmkStatus.Split("|").ToList();
                model = model.Where(tmk => !statusFilter.Contains(tmk.TrademarkStatus));
                tmkStatus = _localizer["Other"];
            }
            else
            {
                model = model.Where(tmk => string.IsNullOrEmpty(tmkStatus) || tmk.TrademarkStatus == tmkStatus);
            }

            var data = await model.Select(t => new TmkPortfolioByStatusExportViewModel()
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
                                    NextRenewalDate = t.NextRenewalDate
                                })
                                .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                .ToListAsync();

            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], tmkStatus));
        }

        public async Task<IActionResult> TmkAttorneyCaseLoadDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string attorney, string countryGroup)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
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

            var model = _tmkDueDateService.QueryableList
                            .Where(d => d.DateTaken == null
                                        && d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.ActiveSwitch
                                        && (!clientFilter.Any() || clientFilter.Contains(d.TmkActionDue.TmkTrademark.Client.ClientID))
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
                                        && (d.TmkActionDue.TmkTrademark.Attorney1ID != null
                                                || d.TmkActionDue.TmkTrademark.Attorney2ID != null
                                                || d.TmkActionDue.TmkTrademark.Attorney3ID != null
                                                || d.TmkActionDue.TmkTrademark.Attorney4ID != null
                                                || d.TmkActionDue.TmkTrademark.Attorney5ID != null)
                                        && (string.IsNullOrEmpty(attorney)
                                                            || (attyPosFilter.Contains(1) && d.TmkActionDue.TmkTrademark.Attorney1.AttorneyCode == attorney)
                                                            || (attyPosFilter.Contains(2) && d.TmkActionDue.TmkTrademark.Attorney2.AttorneyCode == attorney)
                                                            || (attyPosFilter.Contains(3) && d.TmkActionDue.TmkTrademark.Attorney3.AttorneyCode == attorney)
                                                            || (attyPosFilter.Contains(4) && d.TmkActionDue.TmkTrademark.Attorney4.AttorneyCode == attorney)
                                                            || (attyPosFilter.Contains(5) && d.TmkActionDue.TmkTrademark.Attorney5.AttorneyCode == attorney)
                                                            || (!attyPosFilter.Any() && (d.TmkActionDue.TmkTrademark.Attorney1.AttorneyCode == attorney
                                                                                    || d.TmkActionDue.TmkTrademark.Attorney2.AttorneyCode == attorney
                                                                                    || d.TmkActionDue.TmkTrademark.Attorney3.AttorneyCode == attorney
                                                                                    || d.TmkActionDue.TmkTrademark.Attorney4.AttorneyCode == attorney
                                                                                    || d.TmkActionDue.TmkTrademark.Attorney5.AttorneyCode == attorney))
                                                        )
                                        && (string.IsNullOrEmpty(countryGroup) || (countryGroup == (d.TmkActionDue.TmkTrademark.Country == "US" ? "US" : "FOREIGN")))
                                        && (!showOfficeAtions || d.TmkActionDue.IsOfficeAction)
                                )
                            .Select(t => new TmkAttyCaseLoadDrillDownViewModel()
                            {
                                ActId = t.ActId,
                                CaseNumber = t.TmkActionDue.TmkTrademark.CaseNumber,
                                Country = t.TmkActionDue.TmkTrademark.Country,
                                SubCase = t.TmkActionDue.TmkTrademark.SubCase,
                                CaseType = t.TmkActionDue.TmkTrademark.CaseType,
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
                            });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.ActId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> TmkAttorneyCaseLoadDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string attorney = filters.attorney ?? "";
            string countryGroup = filters.countryGroup ?? "";
            
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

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

            var data = await _tmkDueDateService.QueryableList
                                        .Where(d => d.DateTaken == null
                                                    && d.TmkActionDue.TmkTrademark.TmkTrademarkStatus.ActiveSwitch
                                                    && (!clientFilter.Any() || clientFilter.Contains(d.TmkActionDue.TmkTrademark.Client.ClientID))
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
                                                    && (d.TmkActionDue.TmkTrademark.Attorney1ID != null
                                                            || d.TmkActionDue.TmkTrademark.Attorney2ID != null
                                                            || d.TmkActionDue.TmkTrademark.Attorney3ID != null
                                                            || d.TmkActionDue.TmkTrademark.Attorney4ID != null
                                                            || d.TmkActionDue.TmkTrademark.Attorney5ID != null)
                                                    && (string.IsNullOrEmpty(attorney)
                                                            || (attyPosFilter.Contains(1) && d.TmkActionDue.TmkTrademark.Attorney1.AttorneyCode == attorney)
                                                            || (attyPosFilter.Contains(2) && d.TmkActionDue.TmkTrademark.Attorney2.AttorneyCode == attorney)
                                                            || (attyPosFilter.Contains(3) && d.TmkActionDue.TmkTrademark.Attorney3.AttorneyCode == attorney)
                                                            || (attyPosFilter.Contains(4) && d.TmkActionDue.TmkTrademark.Attorney4.AttorneyCode == attorney)
                                                            || (attyPosFilter.Contains(5) && d.TmkActionDue.TmkTrademark.Attorney5.AttorneyCode == attorney)
                                                            || (!attyPosFilter.Any() && (d.TmkActionDue.TmkTrademark.Attorney1.AttorneyCode == attorney 
                                                                                    || d.TmkActionDue.TmkTrademark.Attorney2.AttorneyCode == attorney 
                                                                                    || d.TmkActionDue.TmkTrademark.Attorney3.AttorneyCode == attorney
                                                                                    || d.TmkActionDue.TmkTrademark.Attorney4.AttorneyCode == attorney
                                                                                    || d.TmkActionDue.TmkTrademark.Attorney5.AttorneyCode == attorney))
                                                        )
                                                    && (string.IsNullOrEmpty(countryGroup) || (countryGroup == (d.TmkActionDue.TmkTrademark.Country == "US" ? "US" : "FOREIGN")))
                                                    && (!showOfficeAtions || d.TmkActionDue.IsOfficeAction)
                                            )
                                        .Select(t => new TmkAttyCaseLoadExportViewModel()
                                        {
                                            CaseNumber = t.TmkActionDue.TmkTrademark.CaseNumber,
                                            Country = t.TmkActionDue.TmkTrademark.Country,
                                            SubCase = t.TmkActionDue.TmkTrademark.SubCase,
                                            CaseType = t.TmkActionDue.TmkTrademark.CaseType,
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
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], attorney));
        }

        public async Task<IActionResult> TmkAgentCaseStatusDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string agent, string tmkStatus)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            var agentCodes = widget.CPiUserWidget.GetSetting<JArray>("Agents");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            var agentFilter = agentCodes == null ? new List<int>() : agentCodes.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var model = _trademarkService.TmkTrademarks
                                        .Where(tmk => agentFilter.Contains(tmk.AgentID ?? 0)
                                            && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                            && (string.IsNullOrEmpty(agent) || tmk.Agent.AgentCode == agent)
                                            && (string.IsNullOrEmpty(tmkStatus)
                                                    || (tmkStatus == (tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                                    (((tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                                        ? "Pending" :
                                                                        (((tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                                            ? "Registered" : (!tmk.TmkTrademarkStatus.ActiveSwitch ? "Inactive" : null))
                                                                    ))
                                                        )
                                                )
                                            && ((tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                                    (((tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                                        ? "Pending" :
                                                                        (((tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                                            ? "Registered" : (!tmk.TmkTrademarkStatus.ActiveSwitch ? "Inactive" : null))
                                                                    )) != null)
                                        )
                                        .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                        {
                                            TmkId = t.TmkId,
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
                                            RegDate = t.RegDate
                                        });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.TmkId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> TmkAgentCaseStatusDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string agent = filters.agent ?? "";
            string tmkStatus = filters.tmkStatus ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var agentCodes = widget.CPiUserWidget.GetSetting<JArray>("Agents");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var agentFilter = agentCodes == null ? new List<int>() : agentCodes.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var data = await _trademarkService.TmkTrademarks
                                                .Where(tmk => agentFilter.Contains(tmk.AgentID ?? 0)
                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                    && (string.IsNullOrEmpty(agent) || tmk.Agent.AgentCode == agent)
                                                    && (string.IsNullOrEmpty(tmkStatus)
                                                            || (tmkStatus == (tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                                            (((tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                                                ? "Pending" :
                                                                                (((tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                                                    ? "Registered" : (!tmk.TmkTrademarkStatus.ActiveSwitch ? "Inactive" : null))
                                                                            ))
                                                                )
                                                        )
                                                    && ((tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                                            (((tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                                                ? "Pending" :
                                                                                (((tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                                                    ? "Registered" : (!tmk.TmkTrademarkStatus.ActiveSwitch ? "Inactive" : null))
                                                                            )) != null)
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
                                                     NextRenewalDate = t.NextRenewalDate
                                                 })
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], agent));
        }

        public async Task<IActionResult> TmkAttorneyCaseStatusDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string attorney, string tmkStatus)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            var attyPositions = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var attyCodes = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var attyPositionFilter = attyPositions == null ? new List<int>() { 3 } : attyPositions.Select(a => (int)a).ToList();
            var attyFilter = attyCodes == null ? new List<int>() : attyCodes.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var model = _trademarkService.TmkTrademarks
                            .Where(tmk =>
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
                                && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                && (string.IsNullOrEmpty(attorney) 
                                    || (attyPositionFilter.Contains(1) && tmk.Attorney1.AttorneyCode == attorney)
                                    || (attyPositionFilter.Contains(2) && tmk.Attorney2.AttorneyCode == attorney)
                                    || (attyPositionFilter.Contains(3) && tmk.Attorney3.AttorneyCode == attorney)
                                    || (attyPositionFilter.Contains(4) && tmk.Attorney4.AttorneyCode == attorney)
                                    || (attyPositionFilter.Contains(5) && tmk.Attorney5.AttorneyCode == attorney)
                                    || (!attyPositionFilter.Any() && (tmk.Attorney1.AttorneyCode == attorney 
                                            || tmk.Attorney2.AttorneyCode == attorney 
                                            || tmk.Attorney3.AttorneyCode == attorney
                                            || tmk.Attorney4.AttorneyCode == attorney
                                            || tmk.Attorney5.AttorneyCode == attorney))
                                    )
                                && (string.IsNullOrEmpty(tmkStatus)
                                    || (tmkStatus == (tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                        (((tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                            ? "Pending" :
                                                            (((tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                            ? "Registered" : (!tmk.TmkTrademarkStatus.ActiveSwitch ? "Inactive" : null))
                                                        )
                                                    )
                                        )
                                    )
                                && ((tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                        (((tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                            ? "Pending" :
                                                            (((tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                            ? "Registered" : (!tmk.TmkTrademarkStatus.ActiveSwitch ? "Inactive" : null))
                                                        )
                                                    ) != null)
                            )
                            .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                            {
                                TmkId = t.TmkId,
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
                                RegDate = t.RegDate
                            });


            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.TmkId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> TmkAttorneyCaseStatusDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string attorney = filters.attorney ?? "";
            string tmkStatus = filters.tmkStatus ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var attyPositions = widget.CPiUserWidget.GetSetting<JArray>("AttorneyPositions");
            var attyCodes = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var attyPositionFilter = attyPositions == null ? new List<int>() { 3 } : attyPositions.Select(a => (int)a).ToList();
            var attyFilter = attyCodes == null ? new List<int>() : attyCodes.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var data = await _trademarkService.TmkTrademarks
                                    .Where(tmk =>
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
                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                        && (string.IsNullOrEmpty(attorney)
                                            || (attyPositionFilter.Contains(1) && tmk.Attorney1.AttorneyCode == attorney)
                                            || (attyPositionFilter.Contains(2) && tmk.Attorney2.AttorneyCode == attorney)
                                            || (attyPositionFilter.Contains(3) && tmk.Attorney3.AttorneyCode == attorney)
                                            || (attyPositionFilter.Contains(4) && tmk.Attorney4.AttorneyCode == attorney)
                                            || (attyPositionFilter.Contains(5) && tmk.Attorney5.AttorneyCode == attorney)
                                            || (!attyPositionFilter.Any() && (tmk.Attorney1.AttorneyCode == attorney
                                                    || tmk.Attorney2.AttorneyCode == attorney
                                                    || tmk.Attorney3.AttorneyCode == attorney
                                                    || tmk.Attorney4.AttorneyCode == attorney
                                                    || tmk.Attorney5.AttorneyCode == attorney))
                                            )
                                        && (string.IsNullOrEmpty(tmkStatus)
                                            || (tmkStatus == (tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                                (((tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                                    ? "Pending" :
                                                                    (((tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                                    ? "Registered" : (!tmk.TmkTrademarkStatus.ActiveSwitch ? "Inactive" : null))
                                                                )
                                                            )
                                                )
                                            )
                                        && ((tmk.TrademarkStatus == "Unfiled" ? "Not Filed" :
                                                                (((tmk.FilDate != null || tmk.AppNumber != "" && tmk.AppNumber != null) && (tmk.RegDate == null && (tmk.RegNumber == "" || tmk.RegNumber == null)) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                                    ? "Pending" :
                                                                    (((tmk.RegDate != null || tmk.RegNumber != "" && tmk.RegNumber != null) && tmk.TmkTrademarkStatus.ActiveSwitch)
                                                                    ? "Registered" : (!tmk.TmkTrademarkStatus.ActiveSwitch ? "Inactive" : null))
                                                                )
                                                            ) != null)
                                    )
                                    .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                    {
                                        TmkId = t.TmkId,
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
                                        RegDate = t.RegDate
                                    })
                                    .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                    .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], attorney));
        }

        public async Task<IActionResult> TmkPortfolioByCountryDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string country)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var model = _trademarkService.TmkTrademarks
                                                .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true
                                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                        && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                        && (string.IsNullOrEmpty(country) || (country == tmk.Country))
                                                    )
                                                 .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     TmkId = t.TmkId,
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
                                                     RegDate = t.RegDate
                                                 });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.TmkId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> TmkPortfolioByCountryDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string country = filters.country ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var data = await _trademarkService.TmkTrademarks
                                                .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true
                                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                        && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                        && (string.IsNullOrEmpty(country) || (country == tmk.Country))
                                                    )
                                                 .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     TmkId = t.TmkId,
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
                                                     RegDate = t.RegDate
                                                 })
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], country));
        }

        public async Task<IActionResult> TmkPortfolioByClientDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string client)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var model = _trademarkService.TmkTrademarks
                                                .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true && tmk.ClientID != null
                                                        && (clientFilter.Any() && clientFilter.Contains(tmk.Client.ClientID))
                                                        && (string.IsNullOrEmpty(client) || (client == tmk.Client.ClientCode))
                                                    )
                                                 .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     TmkId = t.TmkId,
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
                                                     RegDate = t.RegDate
                                                 });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.TmkId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> TmkPortfolioByClientDetailExportExcel(string filtersJSON)
        {
            var patSettings = await _patSettings.GetSetting();
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string client = filters.client ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            var data = await _trademarkService.TmkTrademarks
                                                .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true && tmk.ClientID != null
                                                        && (clientFilter.Any() && clientFilter.Contains(tmk.Client.ClientID))
                                                        && (string.IsNullOrEmpty(client) || (client == tmk.Client.ClientCode))
                                                    )
                                                 .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     TmkId = t.TmkId,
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
                                                     RegDate = t.RegDate
                                                 })
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], client));
        }

        public async Task<IActionResult> TmkPortfolioByMarkTypeDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string markType)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var model = _trademarkService.TmkTrademarks
                                                .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true
                                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                        && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                        && (string.IsNullOrEmpty(markType) || (markType == tmk.MarkType))
                                                        && !string.IsNullOrEmpty(tmk.MarkType)
                                                    )
                                                 .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     TmkId = t.TmkId,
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
                                                     RegDate = t.RegDate
                                                 });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.TmkId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> TmkPortfolioByMarkTypeDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string markType = filters.markType ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var data = await _trademarkService.TmkTrademarks
                                                .Where(tmk => tmk.TmkTrademarkStatus.ActiveSwitch == true
                                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                        && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                        && !string.IsNullOrEmpty(tmk.MarkType)
                                                        && (string.IsNullOrEmpty(markType) || (markType == tmk.MarkType))
                                                    )
                                                 .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     TmkId = t.TmkId,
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
                                                     RegDate = t.RegDate
                                                 })
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], markType));
        }

        public async Task<IActionResult> TmkInactiveCasesByClientDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string client, string status)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            var inactiveStatuses = widget.CPiUserWidget.GetSetting<JArray>("Statuses");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");

            var inactiveStatusFilter = inactiveStatuses == null ? new List<int>() : inactiveStatuses.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var model = _trademarkService.TmkTrademarks
                                        .Where(tmk => !tmk.TmkTrademarkStatus.ActiveSwitch && tmk.ClientID != null
                                                && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                && (!inactiveStatusFilter.Any() || inactiveStatusFilter.Contains(tmk.TmkTrademarkStatus.TrademarkStatusId))
                                                && (string.IsNullOrEmpty(client) || tmk.Client.ClientCode == client)
                                                && (string.IsNullOrEmpty(status) || tmk.TrademarkStatus == status)
                                               )
                                        .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                        {
                                            TmkId = t.TmkId,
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
                                            RegDate = t.RegDate
                                        });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.TmkId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> TmkInactiveCasesByClientDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string client = filters.client ?? "";
            string status = filters.status ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var inactiveStatuses = widget.CPiUserWidget.GetSetting<JArray>("Statuses");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");

            var inactiveStatusFilter = inactiveStatuses == null ? new List<int>() : inactiveStatuses.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var data = await _trademarkService.TmkTrademarks
                                            .Where(tmk => !tmk.TmkTrademarkStatus.ActiveSwitch && tmk.ClientID != null
                                                    && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                    && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                    && (!inactiveStatusFilter.Any() || inactiveStatusFilter.Contains(tmk.TmkTrademarkStatus.TrademarkStatusId))
                                                    && (string.IsNullOrEmpty(client) || tmk.Client.ClientCode == client)
                                                    && (string.IsNullOrEmpty(status) || tmk.TrademarkStatus == status)
                                                   )
                                                 .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     TmkId = t.TmkId,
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
                                                     RegDate = t.RegDate
                                                 })
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle] + " - {0}.xlsx", client));
        }

        public async Task<IActionResult> TmkPortfolioRenewalRateDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string year)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            DateTime today = DateTime.Now.Date;

            var model = _trademarkService.TmkTrademarks                                
                                    .Where(m => m.LastRenewalDate != null && m.TmkTrademarkStatus.ActiveSwitch == true
                                        && ((DateTime)m.LastRenewalDate).Year <= today.Year && ((DateTime)m.LastRenewalDate).Year >= (today.Year - 5)
                                        && (!countryFilter.Any() || countryFilter.Contains(m.TmkCountry.CountryID))
                                        && (!clientFilter.Any() || clientFilter.Contains(m.Client.ClientID))
                                        && (string.IsNullOrEmpty(year) || (year == ((DateTime)m.LastRenewalDate).Year.ToString()))
                                    )
                                    .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                    {
                                        TmkId = t.TmkId,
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
                                        LastRenewalDate = t.LastRenewalDate,
                                        NextRenewalDate = t.NextRenewalDate
                                    });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.TmkId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> TmkPortfolioRenewalRateDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string year = filters.year ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            DateTime today = DateTime.Now.Date;

            var data = await _trademarkService.TmkTrademarks                                                
                                                .Where(m => m.LastRenewalDate != null && m.TmkTrademarkStatus.ActiveSwitch == true
                                                    && ((DateTime)m.LastRenewalDate).Year <= today.Year && ((DateTime)m.LastRenewalDate).Year >= (today.Year - 5)
                                                    && (!countryFilter.Any() || countryFilter.Contains(m.TmkCountry.CountryID))
                                                    && (!clientFilter.Any() || clientFilter.Contains(m.Client.ClientID))
                                                    && (string.IsNullOrEmpty(year) || (year == ((DateTime)m.LastRenewalDate).Year.ToString()))
                                                )
                                                 .Select(t => new TmkPortfolioImageExportViewModel()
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
                                                     LastRenewalDate = t.LastRenewalDate,
                                                     NextRenewalDate = t.NextRenewalDate,
                                                     ImageFile = t.Images.FirstOrDefault(i => (bool)i.IsDefault).DocFileName
                                                 })
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();

            var imageFolder = _docViewModelService.GetDocumentBasePath();
            var excludeColumns = new List<string>();
            //var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false, "ImageFile", imageFolder, 50, false, excludeColumns);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], year));            
        }

        public async Task<IActionResult> TmkNewTrademarkThisYearDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string country, string tmkStatus)
        {
            var tmkSettings = await _tmkSettings.GetSetting();

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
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

            var model = _trademarkService.TmkTrademarks
                                                .Where(tmk => ((string.IsNullOrEmpty(tmkStatus) && ((tmk.FilDate >= startDate && tmk.FilDate <= endDate) || (tmk.RegDate >= startDate && tmk.RegDate <= endDate))) || (tmkStatus == "Filed" && tmk.FilDate >= startDate && tmk.FilDate <= endDate)
                                                            || (tmkStatus == "Registered" && tmk.RegDate >= startDate && tmk.RegDate <= endDate))
                                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                        && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                        && (!caseTypesFilter.Any() || caseTypesFilter.Contains(tmk.TmkCaseType.CaseTypeId))
                                                        && (string.IsNullOrEmpty(country) || (country == tmk.Country))
                                                    )
                                                 .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     TmkId = t.TmkId,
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
                                                     RegDate = t.RegDate
                                                 });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.TmkId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> TmkNewTrademarkThisYearDetailExportExcel(string filtersJSON)
        {
            var tmkSettings = await _tmkSettings.GetSetting();

            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string country = filters.country ?? "";
            string tmkStatus = filters.tmkStatus ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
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

            var data = await _trademarkService.TmkTrademarks
                                                .Where(tmk => ((string.IsNullOrEmpty(tmkStatus) && ((tmk.FilDate >= startDate && tmk.FilDate <= endDate) || (tmk.RegDate >= startDate && tmk.RegDate <= endDate))) || (tmkStatus == "Filed" && tmk.FilDate >= startDate && tmk.FilDate <= endDate)
                                                            || (tmkStatus == "Registered" && tmk.RegDate >= startDate && tmk.RegDate <= endDate))
                                                        && (!clientFilter.Any() || clientFilter.Contains(tmk.Client.ClientID))
                                                        && (!countryFilter.Any() || countryFilter.Contains(tmk.TmkCountry.CountryID))
                                                        && (!caseTypesFilter.Any() || caseTypesFilter.Contains(tmk.TmkCaseType.CaseTypeId))
                                                        && (string.IsNullOrEmpty(country) || (country == tmk.Country))
                                                    )
                                                 .Select(t => new TmkPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     TmkId = t.TmkId,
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
                                                     RegDate = t.RegDate
                                                 })
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], country));
        }
        #endregion

        #region GENERAL MATTER
        public async Task<IActionResult> GMPortfolioByStatusDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string matStatus)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var activeSwitch = widget.CPiUserWidget.GetSetting<int?>("ActiveSwitch");
            var includeInactive = activeSwitch == null ? false : (activeSwitch == -1);

            var model = _matterService.QueryableList
                                        .Where(m => (includeInactive || m.GMMatterStatus.ActiveSwitch)
                                            //&& (string.IsNullOrEmpty(matStatus) || m.MatterStatus == matStatus)
                                            )
                                            .Select(t => new GMPortfolioByStatusDrillDownViewModel()
                                            {
                                                MatId = t.MatId,
                                                CaseNumber = t.CaseNumber,
                                                SubCase = t.SubCase,
                                                MatterType = t.MatterType,
                                                MatterTitle = t.MatterTitle,
                                                Status = t.MatterStatus,
                                                EffectiveOpenDate = t.EffectiveOpenDate,
                                                TerminationEndDate = t.TerminationEndDate,
                                                ResultRoyalty = t.ResultRoyalty
                                            });

            if (!string.IsNullOrEmpty(matStatus) && matStatus.Contains("|"))
            {
                var statusFilter = matStatus.Split("|").ToList();
                model = model.Where(m => !statusFilter.Contains(m.Status));
            }
            else
            {
                model = model.Where(m => string.IsNullOrEmpty(matStatus) || m.Status == matStatus);
            }

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.MatId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GMPortfolioByStatusDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string matStatus = filters.matStatus ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var activeSwitch = widget.CPiUserWidget.GetSetting<int?>("ActiveSwitch");
            var includeInactive = activeSwitch == null ? false : (activeSwitch == -1);

            var model = _matterService.QueryableList
                                                .Where(ca => (includeInactive || ca.GMMatterStatus.ActiveSwitch)
                                                    //&& (string.IsNullOrEmpty(matStatus) || ca.MatterStatus == matStatus)
                                                    );                                                 

            if (!string.IsNullOrEmpty(matStatus) && matStatus.Contains("|"))
            {
                var statusFilter = matStatus.Split("|").ToList();
                model = model.Where(m => !statusFilter.Contains(m.MatterStatus));
                matStatus = _localizer["Other"];
            }
            else
            {
                model = model.Where(m => string.IsNullOrEmpty(matStatus) || m.MatterStatus == matStatus);
            }

            var data = await model.Select(t => new GMPortfolioByStatusExportViewModel()
                                    {
                                        CaseNumber = t.CaseNumber,
                                        SubCase = t.SubCase,
                                        MatterType = t.MatterType,
                                        MatterTitle = t.MatterTitle,
                                        Status = t.MatterStatus,
                                        EffectiveOpenDate = t.EffectiveOpenDate,
                                        TerminationEndDate = t.TerminationEndDate,
                                        ResultRoyalty = t.ResultRoyalty
                                    })
                                    .OrderBy(app => app.CaseNumber).ThenBy(app => app.SubCase)
                                    .ToListAsync();

            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], matStatus));
        }

        public async Task<IActionResult> GmInactiveCasesByClientDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string client, string status)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            var inactiveStatuses = widget.CPiUserWidget.GetSetting<JArray>("Statuses");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");

            var inactiveStatusFilter = inactiveStatuses == null ? new List<int>() : inactiveStatuses.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var model = _matterService.QueryableList
                                        .Where(mat => !mat.GMMatterStatus.ActiveSwitch && mat.ClientID != null
                                                && (!clientFilter.Any() || clientFilter.Contains(mat.Client.ClientID))
                                                && (!countryFilter.Any() || mat.Countries.Any(ctry => countryFilter.Contains(ctry.GMCountry.CountryID)))
                                                && (!inactiveStatusFilter.Any() || inactiveStatusFilter.Contains(mat.GMMatterStatus.MatterStatusID))
                                                && (string.IsNullOrEmpty(client) || mat.Client.ClientCode == client)
                                                && (string.IsNullOrEmpty(status) || mat.MatterStatus == status)
                                               )
                                        .Select(t => new GMPortfolioByStatusDrillDownViewModel()
                                        {
                                            MatId = t.MatId,
                                            CaseNumber = t.CaseNumber,
                                            SubCase = t.SubCase,
                                            MatterType = t.MatterType,
                                            MatterTitle = t.MatterTitle,
                                            Status = t.MatterStatus,
                                            EffectiveOpenDate = t.EffectiveOpenDate,
                                            TerminationEndDate = t.TerminationEndDate,
                                            ResultRoyalty = t.ResultRoyalty
                                        });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.MatId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GmInactiveCasesByClientDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string client = filters.client ?? "";
            string status = filters.status ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var inactiveStatuses = widget.CPiUserWidget.GetSetting<JArray>("Statuses");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");

            var inactiveStatusFilter = inactiveStatuses == null ? new List<int>() : inactiveStatuses.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var data = await _matterService.QueryableList
                                                .Where(mat => !mat.GMMatterStatus.ActiveSwitch && mat.ClientID != null
                                                        && (!clientFilter.Any() || clientFilter.Contains(mat.Client.ClientID))
                                                        && (!countryFilter.Any() || mat.Countries.Any(ctry => countryFilter.Contains(ctry.GMCountry.CountryID)))
                                                        && (!inactiveStatusFilter.Any() || inactiveStatusFilter.Contains(mat.GMMatterStatus.MatterStatusID))
                                                        && (string.IsNullOrEmpty(client) || mat.Client.ClientCode == client)
                                                        && (string.IsNullOrEmpty(status) || mat.MatterStatus == status)
                                                        )
                                                .Select(t => new GMPortfolioByStatusDrillDownViewModel()
                                                {
                                                    MatId = t.MatId,
                                                    CaseNumber = t.CaseNumber,
                                                    SubCase = t.SubCase,
                                                    MatterType = t.MatterType,
                                                    MatterTitle = t.MatterTitle,
                                                    Status = t.MatterStatus,
                                                    EffectiveOpenDate = t.EffectiveOpenDate,
                                                    TerminationEndDate = t.TerminationEndDate,
                                                    ResultRoyalty = t.ResultRoyalty
                                                })
                                                .OrderBy(app => app.CaseNumber).ThenBy(app => app.SubCase)
                                                .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle] + " - {0}.xlsx", client));
        }

        public async Task<IActionResult> GmNumAgreementsExpiringDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string year)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var yearRange = widget.CPiUserWidget.GetSetting<int>("YearRange") != 0 ? widget.CPiUserWidget.GetSetting<int>("YearRange") : 1;

            var yearStart = DateTime.Now.Year;
            var yearEnd = DateTime.Now.Year + yearRange;

            var model = _matterService.QueryableList.Where(mat => mat.GMMatterStatus.ActiveSwitch && mat.MatterType.ToLower() == "agreement"
                                                           && ((DateTime)mat.TerminationEndDate).Year >= yearStart && ((DateTime)mat.TerminationEndDate).Year < yearEnd
                                                           && (!clientFilter.Any() || clientFilter.Contains(mat.Client.ClientID))
                                                           && (!attyFilter.Any() || mat.Attorneys.Any(atty => attyFilter.Contains(atty.AttorneyID)))
                                                           && (string.IsNullOrEmpty(year) || year == ((DateTime)mat.TerminationEndDate).Year.ToString())
                                                    )
                                                 .Select(t => new GMPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     MatId = t.MatId,
                                                     CaseNumber = t.CaseNumber,
                                                     SubCase = t.SubCase,
                                                     MatterType = t.MatterType,
                                                     MatterTitle = t.MatterTitle,
                                                     Status = t.MatterStatus,
                                                     EffectiveOpenDate = t.EffectiveOpenDate,
                                                     TerminationEndDate = t.TerminationEndDate,
                                                     ResultRoyalty = t.ResultRoyalty
                                                 });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.MatId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GmNumAgreementsExpiringDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string year = filters.year ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var yearRange = widget.CPiUserWidget.GetSetting<int>("YearRange") != 0 ? widget.CPiUserWidget.GetSetting<int>("YearRange") : 1;

            var yearStart = DateTime.Now.Year;
            var yearEnd = DateTime.Now.Year + yearRange;

            var data = await _matterService.QueryableList.Where(mat => mat.GMMatterStatus.ActiveSwitch && mat.MatterType.ToLower() == "agreement"
                                                           && ((DateTime)mat.TerminationEndDate).Year >= yearStart && ((DateTime)mat.TerminationEndDate).Year < yearEnd
                                                           && (!clientFilter.Any() || clientFilter.Contains(mat.Client.ClientID))
                                                           && (!attyFilter.Any() || mat.Attorneys.Any(atty => attyFilter.Contains(atty.AttorneyID)))
                                                           && (string.IsNullOrEmpty(year) || year == ((DateTime)mat.TerminationEndDate).Year.ToString())
                                                    )
                                                 .Select(t => new GMPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     MatId = t.MatId,
                                                     CaseNumber = t.CaseNumber,
                                                     SubCase = t.SubCase,
                                                     MatterType = t.MatterType,
                                                     MatterTitle = t.MatterTitle,
                                                     Status = t.MatterStatus,
                                                     EffectiveOpenDate = t.EffectiveOpenDate,
                                                     TerminationEndDate = t.TerminationEndDate,
                                                     ResultRoyalty = t.ResultRoyalty
                                                 })
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], year));
        }

        public async Task<IActionResult> GmPortfolioByMatterTypeDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string matterType, string matterStatus)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var settings = widget.CPiUserWidget.GetSetting();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            //Exclude these
            var matterTypes = widget.CPiUserWidget.GetSetting<JArray>("MatterTypes");
            var matterTypesFilter = matterTypes == null ? new List<int>() : matterTypes.Select(a => (int)a).ToList();
            //Exclude these
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            bool showInactive = settings.Property("ShowInactive") != null ? settings["ShowInactive"].Value<bool>() : false;

            var model = _matterService.QueryableList
                                            .Where(mat => (showInactive || mat.GMMatterStatus.ActiveSwitch) && !string.IsNullOrEmpty(mat.MatterType)
                                                        && (!clientFilter.Any() || clientFilter.Contains(mat.ClientID ?? 0))
                                                        && (!matterTypesFilter.Any() || !matterTypesFilter.Contains(mat.GMMatterType.MatterTypeID))
                                                        && (!countryFilter.Any() || !mat.Countries.Any(ctry => countryFilter.Contains(ctry.GMCountry.CountryID)) || !mat.Countries.Any())
                                                        && (string.IsNullOrEmpty(matterType) || (matterType == mat.MatterType))
                                                        && (string.IsNullOrEmpty(matterStatus) || (matterStatus == mat.MatterStatus))
                                                    )
                                                 .Select(t => new GMPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     MatId = t.MatId,
                                                     CaseNumber = t.CaseNumber,
                                                     SubCase = t.SubCase,
                                                     MatterType = t.MatterType,
                                                     MatterTitle = t.MatterTitle,
                                                     Status = t.MatterStatus,
                                                     EffectiveOpenDate = t.EffectiveOpenDate,
                                                     TerminationEndDate = t.TerminationEndDate,
                                                     ResultRoyalty = t.ResultRoyalty
                                                 });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.MatId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GmPortfolioByMatterTypeDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string matterType = filters.matterType ?? "";
            string matterStatus = filters.matterStatus ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var settings = widget.CPiUserWidget.GetSetting();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            //Exclude these
            var matterTypes = widget.CPiUserWidget.GetSetting<JArray>("MatterTypes");
            var matterTypesFilter = matterTypes == null ? new List<int>() : matterTypes.Select(a => (int)a).ToList();
            //Exclude these
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            bool showInactive = settings.Property("ShowInactive") != null ? settings["ShowInactive"].Value<bool>() : false;

            var data = await _matterService.QueryableList
                                            .Where(mat => (showInactive || mat.GMMatterStatus.ActiveSwitch) && !string.IsNullOrEmpty(mat.MatterType)
                                                        && (!clientFilter.Any() || clientFilter.Contains(mat.ClientID ?? 0))
                                                        && (!matterTypesFilter.Any() || !matterTypesFilter.Contains(mat.GMMatterType.MatterTypeID))
                                                        && (!countryFilter.Any() || !mat.Countries.Any(ctry => countryFilter.Contains(ctry.GMCountry.CountryID)) || !mat.Countries.Any())
                                                        && (string.IsNullOrEmpty(matterType) || (matterType == mat.MatterType))
                                                        && (string.IsNullOrEmpty(matterStatus) || (matterStatus == mat.MatterStatus))
                                                    )
                                                 .Select(t => new GMPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     MatId = t.MatId,
                                                     CaseNumber = t.CaseNumber,
                                                     SubCase = t.SubCase,
                                                     MatterType = t.MatterType,
                                                     MatterTitle = t.MatterTitle,
                                                     Status = t.MatterStatus,
                                                     EffectiveOpenDate = t.EffectiveOpenDate,
                                                     TerminationEndDate = t.TerminationEndDate,
                                                     ResultRoyalty = t.ResultRoyalty
                                                 })
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle] + " - {0}.xlsx", matterType));
        }

        public async Task<IActionResult> GmNumLicensesExpiringDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string year)
        {
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var yearRange = widget.CPiUserWidget.GetSetting<int>("YearRange") != 0 ? widget.CPiUserWidget.GetSetting<int>("YearRange") : 1;

            var yearStart = DateTime.Now.Year;
            var yearEnd = DateTime.Now.Year + yearRange;

            var model = _matterService.QueryableList.Where(mat => mat.GMMatterStatus.ActiveSwitch && mat.MatterType.ToLower() == "license"
                                                           && ((DateTime)mat.TerminationEndDate).Year >= yearStart && ((DateTime)mat.TerminationEndDate).Year < yearEnd
                                                           && (!clientFilter.Any() || clientFilter.Contains(mat.Client.ClientID))
                                                           && (!attyFilter.Any() || mat.Attorneys.Any(atty => attyFilter.Contains(atty.AttorneyID)))
                                                           && (string.IsNullOrEmpty(year) || year == ((DateTime)mat.TerminationEndDate).Year.ToString())
                                                    )
                                                 .Select(t => new GMPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     MatId = t.MatId,
                                                     CaseNumber = t.CaseNumber,
                                                     SubCase = t.SubCase,
                                                     MatterType = t.MatterType,
                                                     MatterTitle = t.MatterTitle,
                                                     Status = t.MatterStatus,
                                                     EffectiveOpenDate = t.EffectiveOpenDate,
                                                     TerminationEndDate = t.TerminationEndDate,
                                                     ResultRoyalty = t.ResultRoyalty
                                                 });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.MatId).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GmNumLicensesExpiringDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string year = filters.year ?? "";

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var yearRange = widget.CPiUserWidget.GetSetting<int>("YearRange") != 0 ? widget.CPiUserWidget.GetSetting<int>("YearRange") : 1;

            var yearStart = DateTime.Now.Year;
            var yearEnd = DateTime.Now.Year + yearRange;

            var data = await _matterService.QueryableList.Where(mat => mat.GMMatterStatus.ActiveSwitch && mat.MatterType.ToLower() == "license"
                                                           && ((DateTime)mat.TerminationEndDate).Year >= yearStart && ((DateTime)mat.TerminationEndDate).Year < yearEnd
                                                           && (!clientFilter.Any() || clientFilter.Contains(mat.Client.ClientID))
                                                           && (!attyFilter.Any() || mat.Attorneys.Any(atty => attyFilter.Contains(atty.AttorneyID)))
                                                           && (string.IsNullOrEmpty(year) || year == ((DateTime)mat.TerminationEndDate).Year.ToString())
                                                    )
                                                 .Select(t => new GMPortfolioByStatusDrillDownViewModel()
                                                 {
                                                     MatId = t.MatId,
                                                     CaseNumber = t.CaseNumber,
                                                     SubCase = t.SubCase,
                                                     MatterType = t.MatterType,
                                                     MatterTitle = t.MatterTitle,
                                                     Status = t.MatterStatus,
                                                     EffectiveOpenDate = t.EffectiveOpenDate,
                                                     TerminationEndDate = t.TerminationEndDate,
                                                     ResultRoyalty = t.ResultRoyalty
                                                 })
                                                 .OrderBy(app => app.CaseNumber).ThenBy(app => app.SubCase)
                                                 .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], year));
        }
        #endregion

        #region AMS
        public async Task<IActionResult> AMSExpendituresByCountryDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string country)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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

            var model = _amsDueService.QueryableList
                                            .Where(d => (d.ClientInstructionType == "Y" || d.CPIInstructionType == "PAY")
                                                && d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                                && (string.IsNullOrEmpty(country) || country == d.AMSMain.Country)
                                            )
                                            .Where(GetClientFilterExpression(clientFilter))
                                            .Select(g => new AmsCaseListDrillDownViewModel()
                                            {
                                                Id = g.DueID,
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.Id).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> AMSExpendituresByCountryDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string country = filters.country ?? "";

            var amsSettings = await _amsSettings.GetSetting();

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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

            var data = await _amsDueService.QueryableList
                                            .Where(d => (d.ClientInstructionType == "Y" || d.CPIInstructionType == "PAY")
                                                && d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                                && (string.IsNullOrEmpty(country) || country == d.AMSMain.Country)
                                            )
                                            .Where(GetClientFilterExpression(clientFilter))
                                            .Select(g => new AmsCaseListExportViewModel()
                                            {
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            })
                                            .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                            .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], country));
        }

        public async Task<IActionResult> AMSExpendituresByClientDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string client)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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

            var selectedClient = !string.IsNullOrEmpty(client) ? new List<string>() { client } : new List<string>();

            var model = _amsDueService.QueryableList
                                            .Where(d => (d.ClientInstructionType == "Y" || d.CPIInstructionType == "PAY")
                                                && d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                            )
                                            .Where(GetClientFilterExpression(clientFilter))
                                            .Where(GetClientFilterExpression(selectedClient))
                                            .Select(g => new AmsCaseListDrillDownViewModel()
                                            {
                                                Id = g.DueID,
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.Id).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> AMSExpendituresByClientDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string client = filters.client ?? "";

            var amsSettings = await _amsSettings.GetSetting();

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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

            var selectedClient = !string.IsNullOrEmpty(client) ? new List<string>() { client } : new List<string>();

            var data = await _amsDueService.QueryableList
                                            .Where(d => (d.ClientInstructionType == "Y" || d.CPIInstructionType == "PAY")
                                                && d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                            )
                                            .Where(GetClientFilterExpression(clientFilter))
                                            .Where(GetClientFilterExpression(selectedClient))
                                            .Select(g => new AmsCaseListExportViewModel()
                                            {
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,                                                
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            })
                                            .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                            .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], client));
        }

        public async Task<IActionResult> AMSAnnuitiesDueThisYearByCountryDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string country)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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

            var model = _amsDueService.QueryableList
                                            .Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                        && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                                        && (string.IsNullOrEmpty(country) || country == d.AMSMain.Country)
                                                    )
                                            .Where(GetClientFilterExpression(clientFilter))
                                            .Select(g => new AmsCaseListDrillDownViewModel()
                                            {
                                                Id = g.DueID,
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.Id).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> AMSAnnuitiesDueThisYearByCountryDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string country = filters.country ?? "";

            var amsSettings = await _amsSettings.GetSetting();

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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

            var data = await _amsDueService.QueryableList
                                            .Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                        && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                                        && (string.IsNullOrEmpty(country) || country == d.AMSMain.Country)
                                                    )
                                            .Where(GetClientFilterExpression(clientFilter))
                                            .Select(g => new AmsCaseListExportViewModel()
                                            {
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            })
                                            .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                            .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], country));
        }

        public async Task<IActionResult> AMSAnnuitiesDueThisYearByClientDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string client)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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

            var selectedClient = !string.IsNullOrEmpty(client) ? new List<string>() { client } : new List<string>();

            var model = _amsDueService.QueryableList
                                            .Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                        && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID)) 
                                                    )
                                            .Where(GetClientFilterExpression(clientFilter))
                                            .Where(GetClientFilterExpression(selectedClient))
                                            .Select(g => new AmsCaseListDrillDownViewModel()
                                            {
                                                Id = g.DueID,
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.Id).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> AMSAnnuitiesDueThisYearByClientDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string client = filters.client ?? "";

            var amsSettings = await _amsSettings.GetSetting();

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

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

            var selectedClient = !string.IsNullOrEmpty(client) ? new List<string>() { client } : new List<string>();

            var data = await _amsDueService.QueryableList
                                            .Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                        && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                                    )
                                            .Where(GetClientFilterExpression(clientFilter))
                                            .Where(GetClientFilterExpression(selectedClient))
                                            .Select(g => new AmsCaseListExportViewModel()
                                            {
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            })
                                            .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                            .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], client));
        }

        public async Task<IActionResult> AMSProjectedAnnuityCostByCountryDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string country)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var statusCodeFilter = widget.CPiUserWidget.GetSetting<int>("StatusCode") != 0 ? widget.CPiUserWidget.GetSetting<int>("StatusCode") : 2;

            DateTime today = DateTime.Now.Date;
            DateTime startDate = new DateTime(today.Year, 1, 1); // today.FirstDayOfYear();
            DateTime endDate = new DateTime(startDate.Year + 1, 12, 31); // today.LastDayOfYear();                                                                        

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(2);
                }
                else
                {
                    endDate = endDate.AddYears(1);
                }
            }

            var annuities = _amsDueService.ProjectionList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                                    && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                                                );

            if (clientFilter.Count > 0)
            {
                if (User.IsAMSIntegrated())
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                else
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
            }

            if (statusCodeFilter != 2)
            {
                //status is active for selected year if annuity is already paid
                if (statusCodeFilter == 1)
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate != null || d.AMSMain.PatApplicationStatus.ActiveSwitch);
                else
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate == null && !d.AMSMain.PatApplicationStatus.ActiveSwitch);
            }

            var model = annuities.Where(d => string.IsNullOrEmpty(country) || country == d.AMSMain.Country)                                            
                                .Select(g => new AmsCaseListDrillDownViewModel()
                                {
                                    Id = g.DueID,
                                    CaseNumber = g.AMSMain.CaseNumber,
                                    Country = g.AMSMain.Country,
                                    SubCase = g.AMSMain.SubCase,
                                    CPICaseType = g.AMSMain.CPICaseType,
                                    CPIStatus = g.AMSMain.CPIStatus,
                                    CPITitle = g.AMSMain.CPITitle,
                                    CPIAppNo = g.AMSMain.CPIAppNo,
                                    CPIFilDate = g.AMSMain.CPIFilDate,
                                    CPIPubNo = g.AMSMain.CPIPubNo,
                                    CPIPubDate = g.AMSMain.CPIPubDate,
                                    CPIPatNo = g.AMSMain.CPIPatNo,
                                    CPIIssDate = g.AMSMain.CPIIssDate,
                                    CPIExpireDate = g.AMSMain.CPIExpireDate,
                                    AnnuityDueDate = g.AnnuityDueDate,
                                    AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                    CPIClientCode = g.AMSMain.CPIClientCode
                                });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.Id).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> AMSProjectedAnnuityCostByCountryDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string country = filters.country ?? "";

            var amsSettings = await _amsSettings.GetSetting();

            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var statusCodeFilter = widget.CPiUserWidget.GetSetting<int>("StatusCode") != 0 ? widget.CPiUserWidget.GetSetting<int>("StatusCode") : 2;

            DateTime today = DateTime.Now.Date;
            DateTime startDate = new DateTime(today.Year, 1, 1); // today.FirstDayOfYear();
            DateTime endDate = new DateTime(startDate.Year + 1, 12, 31); // today.LastDayOfYear();                                                                        

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(2);
                }
                else
                {
                    endDate = endDate.AddYears(1);
                }
            }

            var annuities = _amsDueService.ProjectionList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                                    && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                                                );

            if (clientFilter.Count > 0)
            {
                if (User.IsAMSIntegrated())
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                else
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
            }

            if (statusCodeFilter != 2)
            {
                //status is active for selected year if annuity is already paid
                if (statusCodeFilter == 1)
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate != null || d.AMSMain.PatApplicationStatus.ActiveSwitch);
                else
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate == null && !d.AMSMain.PatApplicationStatus.ActiveSwitch);
            }

            var data = await annuities.Where(d => string.IsNullOrEmpty(country) || country == d.AMSMain.Country)
                                            .Select(g => new AmsCaseListExportViewModel()
                                            {
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            })
                                            .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                            .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], country));
        }

        public async Task<IActionResult> AMSProjectedAnnuityCostByClientDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string client)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var statusCodeFilter = widget.CPiUserWidget.GetSetting<int>("StatusCode") != 0 ? widget.CPiUserWidget.GetSetting<int>("StatusCode") : 2;

            DateTime today = DateTime.Now.Date;
            DateTime startDate = new DateTime(today.Year, 1, 1); // today.FirstDayOfYear();
            DateTime endDate = new DateTime(startDate.Year + 1, 12, 31); // today.LastDayOfYear();                                                                        

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(2);
                }
                else
                {
                    endDate = endDate.AddYears(1);
                }
            }
            
            var selectedClient = !string.IsNullOrEmpty(client) ? new List<string>() { client } : new List<string>();
            
            var annuities = _amsDueService.ProjectionList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate)
                                .Where(GetProjectionClientFilterExpression(clientFilter))
                                .Where(GetProjectionClientFilterExpression(selectedClient));

            if (statusCodeFilter != 2)
            {
                //status is active for selected year if annuity is already paid
                if (statusCodeFilter == 1)
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate != null || d.AMSMain.PatApplicationStatus.ActiveSwitch);
                else
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate == null && !d.AMSMain.PatApplicationStatus.ActiveSwitch);
            }

            var model = annuities.Select(g => new AmsCaseListDrillDownViewModel()
                                {
                                    Id = g.DueID,
                                    CaseNumber = g.AMSMain.CaseNumber,
                                    Country = g.AMSMain.Country,
                                    SubCase = g.AMSMain.SubCase,
                                    CPICaseType = g.AMSMain.CPICaseType,
                                    CPIStatus = g.AMSMain.CPIStatus,
                                    CPITitle = g.AMSMain.CPITitle,
                                    CPIAppNo = g.AMSMain.CPIAppNo,
                                    CPIFilDate = g.AMSMain.CPIFilDate,
                                    CPIPubNo = g.AMSMain.CPIPubNo,
                                    CPIPubDate = g.AMSMain.CPIPubDate,
                                    CPIPatNo = g.AMSMain.CPIPatNo,
                                    CPIIssDate = g.AMSMain.CPIIssDate,
                                    CPIExpireDate = g.AMSMain.CPIExpireDate,
                                    AnnuityDueDate = g.AnnuityDueDate,
                                    AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                    CPIClientCode = g.AMSMain.CPIClientCode
                                });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.Id).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> AMSProjectedAnnuityCostByClientDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string client = filters.client ?? "";

            var amsSettings = await _amsSettings.GetSetting();
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var statusCodeFilter = widget.CPiUserWidget.GetSetting<int>("StatusCode") != 0 ? widget.CPiUserWidget.GetSetting<int>("StatusCode") : 2;

            DateTime today = DateTime.Now.Date;
            DateTime startDate = new DateTime(today.Year, 1, 1); // today.FirstDayOfYear();
            DateTime endDate = new DateTime(startDate.Year + 1, 12, 31); // today.LastDayOfYear();                                                                        

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(2);
                }
                else
                {
                    endDate = endDate.AddYears(1);
                }
            }

            var selectedClient = !string.IsNullOrEmpty(client) ? new List<string>() { client } : new List<string>();

            var annuities = _amsDueService.ProjectionList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate)
                                            .Where(GetProjectionClientFilterExpression(clientFilter))
                                            .Where(GetProjectionClientFilterExpression(selectedClient));

            if (statusCodeFilter != 2)
            {
                //status is active for selected year if annuity is already paid
                if (statusCodeFilter == 1)
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate != null || d.AMSMain.PatApplicationStatus.ActiveSwitch);
                else
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate == null && !d.AMSMain.PatApplicationStatus.ActiveSwitch);
            }

            var data = await annuities.Select(g => new AmsCaseListExportViewModel()
                                            {
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            })
                                            .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                            .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], client));
        }

        public async Task<IActionResult> AMSProjectedAnnuityCostBreakdownDetailRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters, int userWidgetId, string year)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);
            var projectionYears = widget.CPiUserWidget.GetSetting<int>("ProjectionYears") != 0 ? widget.CPiUserWidget.GetSetting<int>("ProjectionYears") : 2;
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var statusCodeFilter = widget.CPiUserWidget.GetSetting<int>("StatusCode") != 0 ? widget.CPiUserWidget.GetSetting<int>("StatusCode") : 2;

            DateTime today = DateTime.Now.Date;
            var startDate = today.FirstDayOfYear();
            var endDate = startDate.AddYears(projectionYears).AddDays(-1);

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                    endDate = endDate.AddYears(projectionYears - 1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1).AddYears(projectionYears - 1);
                }
                else
                {
                    endDate = endDate.AddYears(projectionYears - 1);
                }
            }

            var annuities = _amsDueService.ProjectionList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate);

            if (clientFilter.Count > 0)
            {
                if (User.IsAMSIntegrated())
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                else
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
            }

            if (statusCodeFilter != 2)
            {
                //status is active for selected year if annuity is already paid
                if (statusCodeFilter == 1)
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate != null || d.AMSMain.PatApplicationStatus.ActiveSwitch);
                else
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate == null && !d.AMSMain.PatApplicationStatus.ActiveSwitch);
            }

            var model = annuities.Where(d => string.IsNullOrEmpty(year) || year == d.AnnuityYear)
                                .Select(g => new AmsCaseListDrillDownViewModel()
                                {
                                    Id = g.DueID,
                                    CaseNumber = g.AMSMain.CaseNumber,
                                    Country = g.AMSMain.Country,
                                    SubCase = g.AMSMain.SubCase,
                                    CPICaseType = g.AMSMain.CPICaseType,
                                    CPIStatus = g.AMSMain.CPIStatus,
                                    CPITitle = g.AMSMain.CPITitle,
                                    CPIAppNo = g.AMSMain.CPIAppNo,
                                    CPIFilDate = g.AMSMain.CPIFilDate,
                                    CPIPubNo = g.AMSMain.CPIPubNo,
                                    CPIPubDate = g.AMSMain.CPIPubDate,
                                    CPIPatNo = g.AMSMain.CPIPatNo,
                                    CPIIssDate = g.AMSMain.CPIIssDate,
                                    CPIExpireDate = g.AMSMain.CPIExpireDate,
                                    AnnuityDueDate = g.AnnuityDueDate,
                                    AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                    CPIClientCode = g.AMSMain.CPIClientCode
                                });

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.Id).ToArrayAsync();

            var result = new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };

            return Json(result);
        }

        [HttpPost()]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> AMSProjectedAnnuityCostBreakdownDetailExportExcel(string filtersJSON)
        {
            // convert json array to search filter class object
            List<QueryFilterViewModel> mainSearchFilters = new List<QueryFilterViewModel>();
            dynamic filters = JsonConvert.DeserializeObject(filtersJSON);
            int userWidgetId = filters.userWidgetId;
            string year = filters.year ?? "";

            var amsSettings = await _amsSettings.GetSetting();
            var widget = await _dashboardManager.GetUserWidgetModel(UserId, userWidgetId);

            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);
            var projectionYears = widget.CPiUserWidget.GetSetting<int>("ProjectionYears") != 0 ? widget.CPiUserWidget.GetSetting<int>("ProjectionYears") : 2;
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var statusCodeFilter = widget.CPiUserWidget.GetSetting<int>("StatusCode") != 0 ? widget.CPiUserWidget.GetSetting<int>("StatusCode") : 2;

            DateTime today = DateTime.Now.Date;
            var startDate = today.FirstDayOfYear();
            var endDate = startDate.AddYears(projectionYears).AddDays(-1);

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                    endDate = endDate.AddYears(projectionYears - 1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1).AddYears(projectionYears - 1);
                }
                else
                {
                    endDate = endDate.AddYears(projectionYears - 1);
                }
            }

            var annuities = _amsDueService.ProjectionList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate);

            if (clientFilter.Count > 0)
            {
                if (User.IsAMSIntegrated())
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                else
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
            }

            if (statusCodeFilter != 2)
            {
                //status is active for selected year if annuity is already paid
                if (statusCodeFilter == 1)
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate != null || d.AMSMain.PatApplicationStatus.ActiveSwitch);
                else
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate == null && !d.AMSMain.PatApplicationStatus.ActiveSwitch);
            }

            var data = await annuities.Where(d => string.IsNullOrEmpty(year) || year == d.AnnuityYear)
                                            .Select(g => new AmsCaseListExportViewModel()
                                            {
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            })
                                            .OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase)
                                            .ToListAsync();
            var fileStream = await _exportHelper.ListToExcelMemoryStream(data, "Sheet1", _localizer, false);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), string.Format(_localizer[widget.WidgetTitle + " - {0}.xlsx"], year));
        }
        #endregion

        private Expression<Func<AMSDue, bool>> GetClientFilterExpression(List<string> clientFilter)
        {
            if (User.IsAMSIntegrated())
                return d => (clientFilter.Count == 0 || clientFilter.Contains(d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode));
            else
                return d => (clientFilter.Count == 0 || clientFilter.Contains(d.AMSMain.CPIClient));
        }

        private Expression<Func<AMSProjection, bool>> GetProjectionClientFilterExpression(List<string> clientFilter)
        {
            if (User.IsAMSIntegrated())
                return d => (clientFilter.Count == 0 || clientFilter.Contains(d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode));
            else
                return d => (clientFilter.Count == 0 || clientFilter.Contains(d.AMSMain.CPIClient));
        }
        #endregion

        #region PowerPoint
        [HttpPost]
        public Microsoft.AspNetCore.Mvc.ActionResult ExportToPowerPoint(string contentType, string base64, string fileName)
        {            
            var templatePath = System.IO.Path.Combine(_hostingEnvironment.ContentRootPath, @"Resources", "WidgetTemplate.pptx");

            using (var templateFile = System.IO.File.Open(templatePath, FileMode.Open, FileAccess.ReadWrite))
            {
                using (var stream = new MemoryStream())
                {
                    templateFile.CopyTo(stream);

                    var imgBytes = Convert.FromBase64String(base64);
                    var widgetTitle = fileName.Split("|")[0];
                    var widgetType = fileName.Split("|")[1];

                    using (PresentationDocument myPres = PresentationDocument.Open(stream, true))
                    {
                        // Get the first slide, using the GetFirstSlide method.
                        SlidePart slidePart1 = GetFirstSlide(myPres);

                        UpdateSlideTitle(ref slidePart1, widgetTitle);
                        AddImagePart(ref slidePart1, ref imgBytes, widgetType);

                        myPres.PresentationPart.Presentation.Save();
                    }

                    stream.Seek(0, SeekOrigin.Begin);//scroll to stream start point

                    return File(stream.ToArray(), ImageHelper.GetContentType(".pptx"), widgetTitle + ".pptx");
                }
            }            
        }

        [HttpPost]
        public Microsoft.AspNetCore.Mvc.ActionResult ExportPowerPointList([FromBody]List<ExportPPTWidget> widgets)
        {            
            try
            {                
                var templatePath = System.IO.Path.Combine(_hostingEnvironment.ContentRootPath, @"Resources", "WidgetTemplate.pptx");

                using (var templateFile = System.IO.File.Open(templatePath, FileMode.Open, FileAccess.ReadWrite))
                {
                    using (var stream = new MemoryStream())
                    {
                        templateFile.CopyTo(stream);

                        using (PresentationDocument myPres = PresentationDocument.Open(stream, true))
                        {
                            var presentationPart = myPres.PresentationPart;

                            //Prepare first slide
                            var fisrtFileName = widgets[0].WidgetTitle;
                            var firstImgBytes = Convert.FromBase64String(widgets[0].WidgetData);
                            var firstWidgetTitle = fisrtFileName.Split("|")[0];
                            var firstWidgetType = fisrtFileName.Split("|")[1];
                            // Get the first slide, using the GetFirstSlide method.
                            SlidePart firstSlidePart = GetFirstSlide(myPres);

                            // Prepare new slides
                            widgets.RemoveAt(0);
                            foreach(var widget in widgets)
                            {
                                var nextFileName = widget.WidgetTitle;
                                var nextImgBytes = Convert.FromBase64String(widget.WidgetData);
                                var nextWidgetTitle = nextFileName.Split("|")[0];
                                var nextWidgetType = nextFileName.Split("|")[1];

                                //Clone slide
                                SlidePart nextSlidePart = CloneSlide(firstSlidePart);
                                //Append next slide
                                AppendSlide(ref presentationPart, ref nextSlidePart);
                                //Update slide title
                                UpdateSlideTitle(ref nextSlidePart, nextWidgetTitle);
                                //Update slide image
                                AddImagePart(ref nextSlidePart, ref nextImgBytes, nextWidgetType);
                            }

                            UpdateSlideTitle(ref firstSlidePart, firstWidgetTitle);
                            AddImagePart(ref firstSlidePart, ref firstImgBytes, firstWidgetType);                                                       

                            myPres.PresentationPart.Presentation.Save();
                        }

                        stream.Seek(0, SeekOrigin.Begin);//scroll to stream start point
                                                
                        //Save file to temporay folder for download
                        if (stream != null)
                        {
                            string fileGuid = Guid.NewGuid().ToString();
                            var fileName = fileGuid + ".pptx";
                            var filePath = GetTemporaryFolder(fileName);
                            using (var fileStream = System.IO.File.Create(filePath))
                            {
                                stream.CopyTo(fileStream);
                            }
                            return Ok(new { isSuccess = true, fileGuid = fileGuid });
                        }
                    }                        
                }
            }
            catch (Exception e)
            {
                _logger.LogError(e.Message);                
            }
            return Ok();
        }

        [HttpGet]
        public async Task<ActionResult> GetPPTExportList(string fileGuid)
        {
            try
            {
                if (!string.IsNullOrEmpty(fileGuid))
                {
                    var fileName = fileGuid + ".pptx";
                    var filePath = GetTemporaryFolder(fileName);
                    FileInfo file = new FileInfo(filePath);

                    if (file.Exists)
                    {
                        var memorySrteam = new MemoryStream();
                        using (var fs = file.OpenRead())
                        {
                            fs.CopyTo(memorySrteam);
                        }
                        System.IO.File.Delete(filePath);
                        return File(memorySrteam.ToArray(), ImageHelper.GetContentType(".pptx"), $"DashboardExport.pptx");
                    }                    
                }
            }
            catch (Exception e)
            {                
                _logger.LogError(e.Message);                
            }
            return new EmptyResult();
        }

        public static SlidePart GetFirstSlide(PresentationDocument presentationDocument)
        {
            // Get relationship ID of the first slide
            PresentationPart part = presentationDocument.PresentationPart;
            SlideId slideId = part.Presentation.SlideIdList.GetFirstChild<SlideId>();
            string relId = slideId.RelationshipId;

            // Get the slide part by the relationship ID.
            SlidePart slidePart = (SlidePart)part.GetPartById(relId);

            return slidePart;
        }

        public static SlidePart CloneSlide(SlidePart templatePart)
        {
            var presentationPart = templatePart.GetParentParts().OfType<PresentationPart>().Single();

            Slide currentSlide = (Slide)templatePart.Slide.CloneNode(true);
            var cloneSlidePart = presentationPart.AddNewPart<SlidePart>();
            currentSlide.Save(cloneSlidePart);

            cloneSlidePart.AddPart(templatePart.SlideLayoutPart);

            return cloneSlidePart;
        }

        public static void AppendSlide(ref PresentationPart presentationPart, ref SlidePart newSlidePart)
        {
            SlideIdList slideIdList = presentationPart.Presentation.SlideIdList;
                        
            var maxSlideId = slideIdList.ChildElements.Cast<SlideId>().Max(x => x.Id.Value);

            var id = maxSlideId + 1;

            SlideId newSlideId = new SlideId();
            slideIdList.Append(newSlideId);
            newSlideId.Id = id;
            newSlideId.RelationshipId = presentationPart.GetIdOfPart(newSlidePart);
        }

        public static void AddImagePart(ref SlidePart slidePart, ref byte[] imageBytes, string widgetType)
        {
            long oX = 2325000, oY = 1180000, eX = 4500000, eY = 4500000;
            if (widgetType == "map") { oX = 0; oY = 1180000; eX = 9144000L; eY = 4858000L; }

            ImagePart ip = slidePart.AddImagePart(ImagePartType.Jpeg, "rId2");
            Stream imgStream = new MemoryStream(imageBytes);
            imgStream.Position = 0;
            ip.FeedData(imgStream);

            P.Picture picture = new P.Picture
                        (
                            new P.NonVisualPictureProperties
                            (
                                new P.NonVisualDrawingProperties() { Id = (UInt32Value)1026U, Name = "Photo", Description = "" },
                                new P.NonVisualPictureDrawingProperties
                                (
                                    new D.PictureLocks() { NoChangeAspect = true }
                                ),
                                new ApplicationNonVisualDrawingProperties()
                            ),
                            new P.BlipFill
                            (
                                new D.Blip
                                    (
                                        new D.NonVisualPicturePropertiesExtensionList()
                                    )
                                { Embed = "rId2" },
                                new D.Stretch
                                (
                                    new D.FillRectangle()
                                )
                            ),
                            new P.ShapeProperties
                            (
                                new D.Transform2D
                                (
                                    new D.Offset() { X = oX, Y = oY },
                                    new D.Extents() { Cx = eX, Cy = eY }
                                ),
                                new D.PresetGeometry
                                (
                                    new D.AdjustValueList()
                                )
                                { Preset = D.ShapeTypeValues.Rectangle }
                            )
                        );

            slidePart.Slide.CommonSlideData.ShapeTree.AppendChild<P.Picture>(picture);
        }

        public static void UpdateSlideTitle (ref SlidePart slidePart, string widgetTitle)
        {
            if (slidePart.Slide != null)
            {
                foreach (var paragraph in slidePart.Slide.Descendants<DocumentFormat.OpenXml.Drawing.Paragraph>())
                {
                    foreach (var text in paragraph.Descendants<DocumentFormat.OpenXml.Drawing.Text>())
                    {
                        if (text.Text == "[[Title]]") text.Text = widgetTitle;
                    }
                }
            }
        }

        protected string GetTemporaryFolder(string fileName)
        {           
            var path = System.IO.Path.Combine(Directory.GetCurrentDirectory(), @"UserFiles\Temporary Folder\Dashboard");            
            var fullPath = System.IO.Path.Combine(path, fileName);
            var file = new FileInfo(fullPath);

            try
            {
                if (!Directory.Exists(path))
                {
                    System.IO.Directory.CreateDirectory(path);
                }
                else if (file.Exists && System.IO.File.GetCreationTime(fullPath) < DateTime.Now.AddSeconds(-30))
                {
                    System.IO.File.Delete(fullPath);
                }
            }
            catch (Exception e)
            {
                if (Directory.Exists(path))
                {
                    //unable to delete file, use different filename
                    fileName = GetNextFileName(fullPath);
                    fullPath = System.IO.Path.Combine(path, fileName);
                }
            }

            return fullPath;
        }

        protected string GetNextFileName(string fullPath)
        {
            var count = 1;
            var fileNameOnly = System.IO.Path.GetFileNameWithoutExtension(fullPath);
            var extension = System.IO.Path.GetExtension(fullPath);
            var path = System.IO.Path.GetDirectoryName(fullPath);
            var newFullPath = fullPath;
            do
            {
                var tempFileName = fileNameOnly + " " + count.ToString();
                newFullPath = System.IO.Path.Combine(path, tempFileName + extension);
                count++;

                try
                {
                    System.IO.File.Delete(newFullPath);
                }
                catch (Exception ex)
                {
                }

            } while (System.IO.File.Exists(newFullPath));

            return newFullPath;
        }
        #endregion       
    }   
}