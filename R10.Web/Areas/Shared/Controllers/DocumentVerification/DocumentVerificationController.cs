using System.Text;
using ActiveQueryBuilder.View.DatabaseSchemaView;
using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using Microsoft.Net.Http.Headers;
using Newtonsoft.Json;
using OpenIddict.Validation.AspNetCore;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Documents;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.GlobalSearch;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Shared;
using R10.Core.Entities.Trademark;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Core.Queries.Shared;
using R10.Core.Services.Documents;
using R10.Core.Services.GeneralMatter;
using R10.Core.Services.Shared;
using R10.Web.Areas.GeneralMatter.Services;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services.SharePoint;
using R10.Web.Services;
using SmartFormat.Utilities;
using Sustainsys.Saml2.Metadata;
using static Microsoft.EntityFrameworkCore.DbLoggerCategory;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using System.Data.SqlTypes;
using DocumentFormat.OpenXml.Wordprocessing;
using Microsoft.Graph;

namespace R10.Web.Areas.Shared.Controllers
{
    [Area("Shared"), Authorize(Policy = SharedAuthorizationPolicy.CanAccessDocumentVerification)]
    public class DocumentVerificationController : BaseController
    {
        private readonly UserManager<CPiUser> _userManager;
        private readonly ICPiUserGroupManager _groupManager;
        private readonly IDocumentVerificationViewModelService _docVerificationDTOService;
        private readonly IDocumentService _docService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly ISystemSettings<TmkSetting> _tmkSettings;
        private readonly ISystemSettings<GMSetting> _gmSettings;
        private readonly ISystemSettings<DefaultSetting> _defaultSettings;
        private readonly IReportService _reportService;
        private readonly ExportHelper _exportHelper;        

        private readonly IActionDueService<PatActionDue, PatDueDate> _patActionDueService;
        private readonly IParentEntityService<PatActionType, PatActionParameter> _patActionTypeService;
        private readonly IPatActionDueViewModelService _patActionDueViewModelService;
        private readonly ICountryApplicationService _countryApplicationService;

        private readonly IActionDueService<TmkActionDue, TmkDueDate> _tmkActionDueService;
        private readonly IParentEntityService<TmkActionType, TmkActionParameter> _tmkActionTypeService;
        private readonly ITmkActionDueViewModelService _tmkActionDueViewModelService;
        private readonly ITmkTrademarkService _tmkTrademarkService;

        private readonly IActionDueService<GMActionDue, GMDueDate> _gmActionDueService;
        private readonly IParentEntityService<GMActionType, GMActionParameter> _gmActionTypeService;
        private readonly IGMActionDueViewModelService _gmActionDueViewModelService;
        private readonly IGMMatterService _gmMatterService;
        private readonly IGMMatterCountryService _gmMatterCountryService;

        private readonly IGlobalSearchService _globalSearchService;
        private readonly IAuthorizationService _authService;
        private readonly IApplicationDbContext _repository;

        private readonly ISharePointService _sharePointService;
        private readonly ISharePointViewModelService _sharePointViewModelService;
        private readonly GraphSettings _graphSettings;

        public DocumentVerificationController(IAuthorizationService authService,
            UserManager<CPiUser> userManager,
            ICPiUserGroupManager groupManager,
            IDocumentVerificationViewModelService docVerificationDTOService,
            IDocumentService docService,
            IMapper mapper,
            IStringLocalizer<SharedResource> localizer,
            ISystemSettings<PatSetting> patSettings,
            ISystemSettings<TmkSetting> tmkSettings,
            ISystemSettings<GMSetting> gmSettings,
            ISystemSettings<DefaultSetting> defaultSettings,
            IReportService reportService,
            ExportHelper exportHelper,
            IActionDueService<PatActionDue, PatDueDate> patActionDueService,
            IParentEntityService<PatActionType, PatActionParameter> patActionTypeService,
            IPatActionDueViewModelService patActionDueViewModelService,
            ICountryApplicationService countryApplicationService,
            IActionDueService<TmkActionDue, TmkDueDate> tmkActionDueService,
            IParentEntityService<TmkActionType, TmkActionParameter> tmkActionTypeService,
            ITmkActionDueViewModelService tmkActionDueViewModelService,
            ITmkTrademarkService tmkTrademarkService,
            IActionDueService<GMActionDue, GMDueDate> gmActionDueService,
            IParentEntityService<GMActionType, GMActionParameter> gmActionTypeService,
            IGMActionDueViewModelService gmActionDueViewModelService,
            IGMMatterService gmMatterService,
            IGMMatterCountryService gmMatterCountryService,
            IGlobalSearchService globalSearchService,
            IApplicationDbContext repository,
            ISharePointService sharePointService,
            ISharePointViewModelService sharePointViewModelService,
            IOptions<GraphSettings> graphSettings)
        {
            _userManager = userManager;
            _groupManager = groupManager;
            _docVerificationDTOService = docVerificationDTOService;
            _docService = docService;
            _mapper = mapper;
            _localizer = localizer;
            _patSettings = patSettings;
            _tmkSettings = tmkSettings;
            _gmSettings = gmSettings;
            _defaultSettings = defaultSettings;
            _reportService = reportService;
            _exportHelper = exportHelper;

            _patActionDueService = patActionDueService;
            _patActionTypeService = patActionTypeService;
            _patActionDueViewModelService = patActionDueViewModelService;
            _countryApplicationService = countryApplicationService;

            _tmkActionDueService = tmkActionDueService;
            _tmkActionTypeService = tmkActionTypeService;
            _tmkActionDueViewModelService = tmkActionDueViewModelService;
            _tmkTrademarkService = tmkTrademarkService;

            _gmActionDueService = gmActionDueService;
            _gmActionTypeService = gmActionTypeService;
            _gmActionDueViewModelService = gmActionDueViewModelService;
            _gmMatterService = gmMatterService;
            _gmMatterCountryService = gmMatterCountryService;

            _globalSearchService = globalSearchService;
            _authService = authService;
            _repository = repository;

            _sharePointService = sharePointService;
            _sharePointViewModelService = sharePointViewModelService;
            _graphSettings = graphSettings.Value;
        }

        #region Main
        //only to filter records by system type, still uses the Shared permission 
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessDocumentVerification)]
        public async Task<IActionResult> Patent()
        {
            return await Startup(SystemTypeCode.Patent);
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessDocumentVerification)]
        public async Task<IActionResult> Trademark()
        {
            return await Startup(SystemTypeCode.Trademark);
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessDocumentVerification)]
        public async Task<IActionResult> GeneralMatter()
        {
            return await Startup(SystemTypeCode.GeneralMatter);
        }

        public async Task<IActionResult> Index()
        {
            var systems = User.GetSystems();
            if (systems.Any(s => s == SystemType.Patent))
                return await Startup(SystemTypeCode.Patent);
            else if (systems.Any(s => s == SystemType.Trademark))
                return await Startup(SystemTypeCode.Trademark);
            else if (systems.Any(s => s == SystemType.GeneralMatter))
                return await Startup(SystemTypeCode.GeneralMatter);
            else
                return await Startup(SystemTypeCode.Patent);
        }

        private async Task<IActionResult> Startup(string systemType)
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "documentVerificationSearch",
                Title = "",
                SystemType = systemType,
                GridPageSize = 8
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        public async Task<IActionResult> GetDocVerificationCount()
        {
            var toDoItemCount = 0;

            var patSettings = await _patSettings.GetSetting();
            var tmkSettings = await _tmkSettings.GetSetting();
            var gmSettings = await _gmSettings.GetSetting();

            var canAccessPatDocVer = patSettings.IsDocumentVerificationOn && (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessDocumentVerification)).Succeeded;
            var canAccessTmkDocVer = tmkSettings.IsDocumentVerificationOn && (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CanAccessDocumentVerification)).Succeeded;
            var canAccessGmDocVer = gmSettings.IsDocumentVerificationOn && (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.CanAccessDocumentVerification)).Succeeded;

            if (!canAccessPatDocVer && !canAccessTmkDocVer && !canAccessGmDocVer)
                return Json(new { ToDoItemCount = toDoItemCount });
                        
            var userId = User.GetUserIdentifier();
            var userGroupIds = await _groupManager.CPiUserGroups.Where(d => d.UserId == userId).Select(d => d.GroupId).Distinct().ToListAsync();

            ///1. Get count of documents without actions/verifications and (IsActRequired and CheckAct) are both checked in tblDocDocument/tblSharePointFile
            ///2. New Documents tab - Get count of new uploaded/un-verified document
            ///2.1 New uploaded documents: tblDocDocument with FolderId = 0, tblSharePointFile with DocLibrary = Orphanage
            ///2.2 Un-verified documents: documents already linked to a record but IsVerified is unchecked and user is a responsible of the doc

            ////1
            toDoItemCount += await _docService.DocDocuments
                                .Where(v => v.IsActRequired && v.CheckAct
                                    && v.DocResponsibles.Any(dp => dp.UserId == userId || userGroupIds.Contains(dp.GroupId ?? 0))
                                    && (!v.DocVerifications.Any() || v.DocVerifications.Any(dv => dv.ActionTypeID > 0))
                                    && ((canAccessPatDocVer
                                            && v.DocFolder.SystemType.ToUpper() == SystemTypeCode.Patent.ToUpper()
                                            && v.DocFolder.DataKey.ToLower() == "appid")
                                        || (canAccessTmkDocVer
                                            && v.DocFolder.SystemType.ToUpper() == SystemTypeCode.Trademark.ToUpper()
                                            && v.DocFolder.DataKey.ToLower() == "tmkid")
                                        || (canAccessGmDocVer
                                            && v.DocFolder.SystemType.ToUpper() == SystemTypeCode.GeneralMatter.ToUpper()
                                            && v.DocFolder.DataKey.ToLower() == "matid"))
                                ).CountAsync();

            //2.1 
            toDoItemCount += await _docService.DocDocuments
                                .Where(d => (string.IsNullOrEmpty(d.DocFolder.SystemType) && string.IsNullOrEmpty(d.DocFolder.DataKey) && d.DocFolder.DataKeyValue == 0))
                                .CountAsync();

            //2.2
            toDoItemCount += await _docService.DocDocuments
                                .Where(d => d.DocResponsibles.Any(r => r.UserId == userId || userGroupIds.Contains(r.GroupId ?? 0))
                                    && !d.IsVerified
                                    && ((canAccessPatDocVer
                                            && d.DocFolder.SystemType.ToUpper() == SystemTypeCode.Patent.ToUpper()
                                            && d.DocFolder.DataKey.ToLower() == "appid")
                                        || (canAccessTmkDocVer
                                            && d.DocFolder.SystemType.ToUpper() == SystemTypeCode.Trademark.ToUpper()
                                            && d.DocFolder.DataKey.ToLower() == "tmkid")
                                        || (canAccessGmDocVer
                                            && d.DocFolder.SystemType.ToUpper() == SystemTypeCode.GeneralMatter.ToUpper()
                                            && d.DocFolder.DataKey.ToLower() == "matid"))
                                 ).CountAsync();

            return Json(new { ToDoItemCount = toDoItemCount });
        }

        public async Task<IActionResult> DocVerification()
        {
            var userId = User.GetUserIdentifier();
            ViewData["DefaultResponsibleId"] = userId;

            var systemTypes = "";
            if ((await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessDocumentVerification)).Succeeded)
                systemTypes += "|" + SystemTypeCode.Patent;
            if ((await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CanAccessDocumentVerification)).Succeeded)
                systemTypes += "|" + SystemTypeCode.Trademark;
            if ((await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.CanAccessDocumentVerification)).Succeeded)
                systemTypes += "|" + SystemTypeCode.GeneralMatter;

            return await Startup(systemTypes);
        }
        #endregion

        #region Documents tab
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "documentVerificationSearchResults",
                Title = _localizer["Document Verification"].ToString(),
                GridPageSize = 8
            };
            return PartialView("Index", model);
        }

        public async Task<IActionResult> DocVerification_Read([DataSourceRequest] DataSourceRequest request, DocumentVerificationSearchCriteriaViewModel searchCriteria)
        {
            if (ModelState.IsValid)
            {   
                var list = new DataSourceResult();
                var data = await _docVerificationDTOService.GetDocVerificationDocuments(searchCriteria);
                if (data != null && data.Count > 0)
                {
                    data.ForEach(d => d.DocLibrary = _sharePointViewModelService.GetDocLibraryFromSystemTypeCode(d.System));
                }
                list = data.ToDataSourceResult(request);

                return Json(list);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        public async Task<IActionResult> DeleteLinkedAction(List<int> verifyIds)
        {
            var deleteList = await _docService.DocVerifications.Where(d => verifyIds.Contains(d.VerifyId)).ToListAsync();            
            if (deleteList.Any())
            {
                var userName = User.GetUserName();
                await _docService.UpdateDocVerifications(0, userName, new List<DocVerification>(), new List<DocVerification>(), deleteList);
            }
            return Ok(new { success = _localizer["Action(s) has been deleted successfully."].ToString() });
        }

        #endregion

        #region Actions tab
        public async Task<IActionResult> ActionVerification_Read([DataSourceRequest] DataSourceRequest request, DocumentVerificationSearchCriteriaViewModel searchCriteria)
        {
            if (ModelState.IsValid)
            {
                var list = new DataSourceResult();
                //Keep sorting from stored proc
                request.Sorts.Clear();
                var data = await _docVerificationDTOService.GetDocVerificationActions(searchCriteria);
                if (data != null && data.Count > 0)
                {
                    data.ForEach(d => d.DocLibrary = _sharePointViewModelService.GetDocLibraryFromSystemTypeCode(d.System));
                }
                list = data.ToDataSourceResult(request);
                return Json(list);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost]
        public async Task<IActionResult> SaveActionVerify(int actId, string system, DateTime? verifiedDate)
        {
            if (actId > 0 && !string.IsNullOrEmpty(system))
            {
                verifiedDate = verifiedDate == DateTime.MinValue ? null : verifiedDate != null ? verifiedDate.Value.Date : null;
                await _docService.UpdateVerificationActionVerify(new List<string> { system + "|" + actId.ToString() }, verifiedDate, User.GetUserName());
                await _UpdateDocVerified(new List<string> { system + "|" + actId.ToString() });
                return Ok();
            }
            else
            {
                return BadRequest();
            }
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveAllActionVerify(DateTime verifiedDate, string selectedIds)
        {
            var temp = selectedIds.Split("|").Where(d => !string.IsNullOrEmpty(d)).ToList();
            var keyIds = temp.Select(d => d.Substring(0, 1) + "|" + d.Substring(1)).ToList();
            await _docService.UpdateVerificationActionVerify(keyIds, verifiedDate, User.GetUserName());
            await _UpdateDocVerified(keyIds);
            return Ok();
        }

        private async Task _UpdateDocVerified(List<string> keyIds)
        {
            var docList = new List<DocDocument>();
            foreach (var item in keyIds)
            {
                var keyArr = item.Split("|");
                var systemType = keyArr[0];
                var actId = keyArr[1];
                var keyId = 0;
                var temp = int.TryParse(actId, out keyId);

                if (keyId > 0)
                {
                    if (systemType.ToLower() == "p")
                    {
                        docList.AddRange(await _docService.DocDocuments.Where(d => d.DocVerifications.Any(v => v.ActId == keyId) && d.DocFolder.SystemType.ToLower() == SystemTypeCode.Patent.ToLower() && d.DocFolder.DataKey.ToLower() == "appid" && d.DocFolder.ScreenCode.ToLower() == ScreenCode.Application.ToLower())
                                        .Include(d => d.DocFolder).Include(d => d.DocFile).Distinct().ToListAsync()); 
                    }
                    if (systemType.ToLower() == "t")
                    {
                        docList.AddRange(await _docService.DocDocuments.Where(d => d.DocVerifications.Any(v => v.ActId == keyId) && d.DocFolder.SystemType.ToLower() == SystemTypeCode.Trademark.ToLower() && d.DocFolder.DataKey.ToLower() == "tmkid" && d.DocFolder.ScreenCode.ToLower() == ScreenCode.Trademark.ToLower())
                                        .Include(d => d.DocFolder).Include(d => d.DocFile).Distinct().ToListAsync());
                    }
                    if (systemType.ToLower() == "g")
                    {
                        docList.AddRange(await _docService.DocDocuments.Where(d => d.DocVerifications.Any(v => v.ActId == keyId) && d.DocFolder.SystemType == SystemTypeCode.GeneralMatter && d.DocFolder.DataKey.ToLower() == "matid" && d.DocFolder.ScreenCode.ToLower() == ScreenCode.GeneralMatter.ToLower())
                                        .Include(d => d.DocFolder).Include(d => d.DocFile).Distinct().ToListAsync());
                    }
                }
            }

            if (docList.Count > 0)
            {
                var userName = User.GetUserName();
                var settings = await _defaultSettings.GetSetting();
                
                foreach (var doc in docList)
                {                    
                    if (!doc.IsVerified)
                    {
                        doc.IsVerified = true;
                        await _docService.UpdateDocuments(userName, new List<DocDocument>() { doc }, new List<DocDocument>(), new List<DocDocument>(), doc.DocFolder);

                        if (settings.IsSharePointIntegrationOn)
                        {
                            var graphClient = _sharePointService.GetGraphClient();
                            var site = graphClient.GetSiteWithLists(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName).Result;

                            var driveItemId = doc.DocFile.DriveItemId;
                            var docLibrary = _sharePointViewModelService.GetDocLibraryFromSystemTypeCode(doc.DocFolder.SystemType);
                            var list = site.Lists.Where(l => l.Name == docLibrary).FirstOrDefault();

                            if (list != null)
                            {
                                await graphClient.MarkVerified(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, docLibrary, driveItemId, site.Id, list.Id);
                            }
                        }
                    }
                    
                }
            }
        }
        #endregion

        #region New Documents tab
        public async Task<IActionResult> NewDocGrid_Read([DataSourceRequest] DataSourceRequest request, DocumentVerificationSearchCriteriaViewModel searchCriteria)
        {
            if (ModelState.IsValid)
            {                
                var result = await _docVerificationDTOService.GetDocVerificationNewDocs(searchCriteria);
                if (result != null && result.Count > 0)
                {
                    result.ForEach(d => d.DocLibrary = _sharePointViewModelService.GetDocLibraryFromSystemTypeCode(d.SystemType));
                }
                var list = result.ToDataSourceResult(request);                
                return Json(list);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpGet()]
        public async Task<IActionResult> SearchLink(string ids, string docNames)
        {
            var systemTypes = new List<QuickDocketSystemTypeViewModel>();
            if ((await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessDocumentVerification)).Succeeded)
                systemTypes.Add(new QuickDocketSystemTypeViewModel { SystemName = SystemType.Patent, SystemId = SystemType.Patent, TypeId = SystemTypeCode.Patent });

            if ((await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CanAccessDocumentVerification)).Succeeded)
                systemTypes.Add(new QuickDocketSystemTypeViewModel { SystemName = SystemType.Trademark, SystemId = SystemType.Trademark, TypeId = SystemTypeCode.Trademark });

            if ((await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.CanAccessDocumentVerification)).Succeeded)
                systemTypes.Add(new QuickDocketSystemTypeViewModel { SystemName = "General Matter", SystemId = SystemType.GeneralMatter, TypeId = SystemTypeCode.GeneralMatter });

            ViewData["SystemTypes"] = systemTypes;
            ViewData["DocumentNames"] = docNames;

            return PartialView("_SearchLinkRecord", ids);
        }

        private async Task<List<QuickDocketSystemTypeViewModel>> GetAvailableSystemTypes()
        {
            var systems = User.GetSystemTypes();
            var qdSystems = new List<QuickDocketSystemTypeViewModel>();

            if (systems.Any(s => s.SystemId == SystemType.Patent) && (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanUploadDocuments)).Succeeded)
                qdSystems.Add(new QuickDocketSystemTypeViewModel { SystemName = SystemType.Patent, SystemId = SystemType.Patent, TypeId = SystemTypeCode.Patent });

            if (systems.Any(s => s.SystemId == SystemType.Trademark) && (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CanUploadDocuments)).Succeeded)
                qdSystems.Add(new QuickDocketSystemTypeViewModel { SystemName = SystemType.Trademark, SystemId = SystemType.Trademark, TypeId = SystemTypeCode.Trademark });

            if (systems.Any(s => s.SystemId == SystemType.GeneralMatter) && (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.CanUploadDocuments)).Succeeded)
                qdSystems.Add(new QuickDocketSystemTypeViewModel { SystemName = "General Matter", SystemId = SystemType.GeneralMatter, TypeId = SystemTypeCode.GeneralMatter });

            return qdSystems;
        }

        public async Task<IActionResult> SearchLinkRead([DataSourceRequest] DataSourceRequest request, string searchTerm, string systemIds)
        {
            //using global search for searching records to link to documents
            if (string.IsNullOrEmpty(searchTerm) || string.IsNullOrEmpty(systemIds)) return Ok();

            var systemList = systemIds.Split("|").ToList();
            
            var objParam = new GSParamDTO()
            {
                SearchMode = "a",
                SystemScreens = "",
                BasicSearchTerm = "",
                MoreFilters = new List<GSMoreFilter>(),
                DataFilters = new List<GSDataFilterBase>() { new GSDataFilterBase() { FieldId = 0, OrderEntry = 0, Criteria = "", LogicalOperator = "", LeftParen = "", RightParen = "" } },
                DocFilters = new List<GSDocFilterBase>()
            };

            var searchFieldSettings = await GetSearchSettings();
            var savedFieldIds = new List<int>();
            if (!string.IsNullOrEmpty(searchFieldSettings))
                savedFieldIds = JsonConvert.DeserializeObject<List<int>>(searchFieldSettings);

            var searchFields = await _repository.DocVerificationSearchFields.AsNoTracking()
                                        .Where(d => systemList.Contains(d.GSField.GSScreen.SystemType) 
                                            && (savedFieldIds.Count == 0 || savedFieldIds.Contains(d.KeyId))
                                        )
                                        .Select(d => new GSDataFilterBase()
                                        {
                                            FieldId = d.FieldId,
                                            OrderEntry = d.EntryOrder,
                                            Criteria = searchTerm,
                                            LogicalOperator = "",
                                            LeftParen = "",
                                            RightParen = ""
                                        }).ToListAsync();

            if (!searchFields.Any())
                throw new Exception(_localizer["Please select field(s) to search."]);

            objParam.DataFilters = searchFields;

            var result = (await _globalSearchService.RunGlobalSearchDB(User.GetEmail(), User.HasRespOfficeFilter(), User.HasEntityFilter(), objParam))
                            .Select(d => new DocVerificationSearchLinkViewModel()
                            {
                                Link = d.Link,
                                SystemName = d.SystemName,
                                ScreenName = d.ScreenName,
                                FieldValues = d.FieldValues,
                                IsActRequired = false,
                                Responsible = null                              
                            });
            var list = result.ToDataSourceResult(request);
            return Json(list);
        }

        [HttpGet()]
        public async Task<IActionResult> SearchSettings(string systemTypes)
        {
            var customOrder = new List<string>() { "P", "T", "G " };
            var searchFields = await _repository.DocVerificationSearchFields.AsNoTracking()
                                        .Where(d => string.IsNullOrEmpty(systemTypes) || systemTypes.Contains(d.GSField.GSScreen.SystemType))
                                        .Select(d => new DocVerificationSearchFieldViewModel()
                                        {
                                            KeyId = d.KeyId,
                                            EntryOrder = d.EntryOrder,
                                            System = d.GSField.GSScreen.SystemType,
                                            FieldLabel = d.FieldLabel,
                                            IsEnabled = d.IsEnabled
                                        })
                                        .ToListAsync();

            var viewModel = searchFields.OrderBy(o => customOrder.IndexOf(o.System)).ToList();

            var searchSettings = await GetSearchSettings();

            if (!string.IsNullOrEmpty(searchSettings))
            {
                var savedSettings = JsonConvert.DeserializeObject<List<int>>(searchSettings);

                var unselectedFields = viewModel.Where(d => !savedSettings.Contains(d.KeyId)).ToList();
                unselectedFields.ForEach(d => { d.IsEnabled = false; });
            }

            return PartialView("_SearchSettings", viewModel);
        }

        [HttpPost]
        public async Task<IActionResult> EditSearchSettings(List<int> keyIds)
        {
            var settings = JsonConvert.SerializeObject(keyIds);
            if (!string.IsNullOrEmpty(settings))
            {
                var user = await _userManager.GetUserAsync(User);
                var setting = await GetSettingByNameAsync("DocVerificationSearch");

                if (setting != null)
                {
                    var userSetting = await GetUserSettingsAsync(user.Id, setting.Id);
                    if (userSetting != null)
                    {
                        userSetting.Settings = settings;
                        await UpdateUserSettingsAsync(userSetting);
                    }
                    else
                    {
                        userSetting = new CPiUserSetting();
                        userSetting.UserId = user.Id;
                        userSetting.SettingId = setting.Id;
                        userSetting.Settings = settings;
                        await AddUserSettingsAsync(userSetting);
                    }
                }
            }
            return Ok();
        }

        private async Task<string> GetSearchSettings()
        {
            var user = await _userManager.GetUserAsync(User);
            var setting = await GetSettingByNameAsync("DocVerificationSearch");

            if (setting != null)
            {
                var userSetting = await GetUserSettingsAsync(user.Id, setting.Id);
                if (userSetting != null)
                    return userSetting.Settings;

                return string.Empty;
            }
            return string.Empty;
        }

        private async Task<CPiSetting> GetSettingByNameAsync(string name)
        {
            return await _repository.CPiSettings.Where(d => d.Name == name).AsNoTracking().FirstOrDefaultAsync();
        }

        private async Task<CPiUserSetting> GetUserSettingsAsync(string userId, int settingId)
        {
            return await _repository.CPiUserSettings.Where(u => u.UserId == userId && u.SettingId == settingId).AsNoTracking().FirstOrDefaultAsync();
        }

        private async Task UpdateUserSettingsAsync(CPiUserSetting userSetting)
        {
            _repository.CPiUserSettings.Update(userSetting);
            await _repository.SaveChangesAsync();
        }

        private async Task AddUserSettingsAsync(CPiUserSetting userSetting)
        {
            _repository.CPiUserSettings.Add(userSetting);
            await _repository.SaveChangesAsync();
        }
        #endregion

        #region Lookup        

        public async Task<IActionResult> GetDocVerificationLinkedDoc(string property, string text, FilterType filterType, string systemType)
        {
            var settings = await _defaultSettings.GetSetting();
            var docNames = new List<string>();
            docNames = await _docService.DocDocuments
                                .Where(d => d.DocName != null && d.IsActRequired
                                    && (d.DocVerifications.Any(dv => dv.ActId != null || dv.ActionTypeID != null))
                                    && (systemType == null
                                           || (systemType.Contains("P") && d.DocFolder.ScreenCode.ToLower() == "ca" && d.DocFolder.DataKey.ToLower() == "appid")
                                           || (systemType.Contains("T") && d.DocFolder.ScreenCode.ToLower() == "tmk" && d.DocFolder.DataKey.ToLower() == "tmkid")
                                           || (systemType.Contains("G") && d.DocFolder.ScreenCode.ToLower() == "gm" && d.DocFolder.DataKey.ToLower() == "matid"))
                                )
                                .Select(d => d.DocName).Distinct().ToListAsync();

            return Json(docNames.Select(d => new {DocName = d }).ToList());
        }

        public async Task<IActionResult> GetDocVerificationVerifiedBy(string property, string text, FilterType filterType, string systemType)
        {
            var data = new List<string>();

            if (systemType.Contains("P"))
            {
                data.AddRange(await _patActionDueService.QueryableList.Where(d => !string.IsNullOrEmpty(d.VerifiedBy)).Select(d => d.VerifiedBy).ToListAsync());
            }
            if (systemType.Contains("T"))
            {
                data.AddRange(await _tmkActionDueService.QueryableList.Where(d => !string.IsNullOrEmpty(d.VerifiedBy)).Select(d => d.VerifiedBy).ToListAsync());
            }
            if (systemType.Contains("G"))
            {
                data.AddRange(await _gmActionDueService.QueryableList.Where(d => !string.IsNullOrEmpty(d.VerifiedBy)).Select(d => d.VerifiedBy).ToListAsync());
            }

            return Json(data.Select(d => new { VerifiedBy = d }).Distinct().ToList());
        }

        public async Task<IActionResult> GetDocVerificationActionType(string property, string text, FilterType filterType, string systemType)
        {
            var actions = new List<DocumentVerificationLookupViewModel>();
            var idList = new List<DocVerificationActionTypeListViewModel>();

            idList.AddRange(await _docService.DocVerifications
                                        .Where(d => (systemType.Contains("P") && d.DocDocument.DocFolder.DataKey.ToLower() == "appid")
                                            || (systemType.Contains("T") && d.DocDocument.DocFolder.DataKey.ToLower() == "tmkid")
                                            || (systemType.Contains("G") && d.DocDocument.DocFolder.DataKey.ToLower() == "matid"))
                                        .Select(d => new DocVerificationActionTypeListViewModel
                                        {
                                            ActId = d.ActId ?? 0,
                                            ActionTypeId = d.ActionTypeID ?? 0,
                                            SystemType = d.DocDocument.DocFolder.SystemType
                                        })
                                        .ToListAsync());

            if (systemType.Contains("P"))
            {
                var actIds = idList.Where(d => d.ActId > 0 && d.SystemType.ToUpper() == SystemTypeCode.Patent).Select(d => d.ActId).ToList();
                var actionTypeIds = idList.Where(d => d.ActionTypeId > 0 && d.SystemType.ToUpper() == SystemTypeCode.Patent).Select(d => d.ActionTypeId).ToList();

                actions.AddRange(await _patActionDueService.QueryableList.Where(d => actIds.Contains(d.ActId))
                                        .Select(d => new DocumentVerificationLookupViewModel
                                        {
                                            Id = "ActId|" + d.ActId.ToString(),
                                            ActionType = d.ActionType,
                                            BaseDate = d.BaseDate.ToString("dd-MMM-yyyy")
                                        })
                                        .ToListAsync());

                actions.AddRange(await _patActionTypeService.QueryableList.Where(d => actionTypeIds.Contains(d.ActionTypeID))
                                        .Select(d => new DocumentVerificationLookupViewModel
                                        {
                                            Id = "ActionTypeId|" + d.ActionTypeID.ToString(),
                                            ActionType = d.ActionType,
                                            BaseDate = ""
                                        })
                                        .ToListAsync());
            }
            else if (systemType.Contains("T"))
            {
                var actIds = idList.Where(d => d.ActId > 0 && d.SystemType.ToUpper() == SystemTypeCode.Trademark).Select(d => d.ActId).ToList();
                var actionTypeIds = idList.Where(d => d.ActionTypeId > 0 && d.SystemType.ToUpper() == SystemTypeCode.Trademark).Select(d => d.ActionTypeId).ToList();

                actions.AddRange(await _patActionDueService.QueryableList.Where(d => actIds.Contains(d.ActId))
                                        .Select(d => new DocumentVerificationLookupViewModel
                                        {
                                            Id = "ActId|" + d.ActId.ToString(),
                                            ActionType = d.ActionType,
                                            BaseDate = d.BaseDate.ToString("dd-MMM-yyyy")
                                        })
                                        .ToListAsync());

                actions.AddRange(await _patActionTypeService.QueryableList.Where(d => actionTypeIds.Contains(d.ActionTypeID))
                                        .Select(d => new DocumentVerificationLookupViewModel
                                        {
                                            Id = "ActionTypeId|" + d.ActionTypeID.ToString(),
                                            ActionType = d.ActionType,
                                            BaseDate = ""
                                        })
                                        .ToListAsync());
            }
            else if (systemType.Contains("G"))
            {
                var actIds = idList.Where(d => d.ActId > 0 && d.SystemType.ToUpper() == SystemTypeCode.GeneralMatter).Select(d => d.ActId).ToList();
                var actionTypeIds = idList.Where(d => d.ActionTypeId > 0 && d.SystemType.ToUpper() == SystemTypeCode.GeneralMatter).Select(d => d.ActionTypeId).ToList();

                actions.AddRange(await _patActionDueService.QueryableList.Where(d => actIds.Contains(d.ActId))
                                        .Select(d => new DocumentVerificationLookupViewModel
                                        {
                                            Id = "ActId|" + d.ActId.ToString(),
                                            ActionType = d.ActionType,
                                            BaseDate = d.BaseDate.ToString("dd-MMM-yyyy")
                                        })
                                        .ToListAsync());

                actions.AddRange(await _patActionTypeService.QueryableList.Where(d => actionTypeIds.Contains(d.ActionTypeID))
                                        .Select(d => new DocumentVerificationLookupViewModel
                                        {
                                            Id = "ActionTypeId|" + d.ActionTypeID.ToString(),
                                            ActionType = d.ActionType,
                                            BaseDate = ""
                                        })
                                        .ToListAsync());
            }

            return Json(actions);
        }

        public async Task<IActionResult> GetDocumentName([DataSourceRequest] DataSourceRequest request, string systemType)
        {
            var docNames = new List<string>();
            docNames.AddRange(await _docService.DocDocuments.Where(d => d.DocName != null
                                        && (
                                            (((!d.IsVerified && !d.IsActRequired)
                                                    || (!d.IsVerified && d.IsActRequired)
                                                    || (d.IsVerified && d.IsActRequired))
                                                && (systemType == null
                                                || (systemType.Contains("P") && d.DocFolder.ScreenCode.ToLower() == "ca"
                                                        && d.DocFolder.DataKey.ToLower() == "appid")
                                                || (systemType.Contains("T") && d.DocFolder.ScreenCode.ToLower() == "tmk"
                                                        && d.DocFolder.DataKey.ToLower() == "tmkid")
                                                || (systemType.Contains("G") && d.DocFolder.ScreenCode.ToLower() == "gm"
                                                        && d.DocFolder.DataKey.ToLower() == "matid")))
                                                    || d.FolderId == 0)
                                    )
                                    .Select(d => d.DocName).Distinct().ToListAsync());

            return Json(docNames.Select(d => new { DocName = d }).ToDataSourceResult(request));
        }
        
        public async Task<IActionResult> GetDocumentCreatedBy(string property, string text, FilterType filterType, string systemType)
        {
            var createdBys = new List<string>();
            createdBys.AddRange(await _docService.DocDocuments.Where(d => d.DocName != null
                                        && ((d.IsActRequired &&
                                                (systemType == null
                                                    || (systemType.Contains("P") && d.DocFolder.ScreenCode.ToLower() == "ca"
                                                            && d.DocFolder.DataKey.ToLower() == "appid")
                                                    || (systemType.Contains("T") && d.DocFolder.ScreenCode.ToLower() == "tmk"
                                                            && d.DocFolder.DataKey.ToLower() == "tmkid")
                                                    || (systemType.Contains("G") && d.DocFolder.ScreenCode.ToLower() == "gm"
                                                            && d.DocFolder.DataKey.ToLower() == "matid")))
                                            || d.FolderId == 0)
                                        )
                                        .Select(d => d.DocFile.CreatedBy).Distinct().ToListAsync());

            return Json(createdBys.Select(d => new { CreatedBy = d }).ToList());
        }

        public async Task<IActionResult> GetActionCreatedBy(string property, string text, FilterType filterType, string systemType)
        {   
            var actCreatedBys = new List<string>();
            var actIdList = new List<DocVerificationActionTypeListViewModel>();

            actIdList.AddRange(await _docService.DocVerifications.Where(d => d.ActId > 0 && d.DocDocument.IsActRequired &&
                                        (systemType == null
                                            || (systemType.Contains("P") && d.DocDocument.DocFolder.ScreenCode.ToLower() == "ca"
                                                    && d.DocDocument.DocFolder.DataKey.ToLower() == "appid")
                                            || (systemType.Contains("T") && d.DocDocument.DocFolder.ScreenCode.ToLower() == "tmk"
                                                    && d.DocDocument.DocFolder.DataKey.ToLower() == "tmkid")
                                            || (systemType.Contains("G") && d.DocDocument.DocFolder.ScreenCode.ToLower() == "gm"
                                                    && d.DocDocument.DocFolder.DataKey.ToLower() == "matid"))
                                    ).Select(d => new DocVerificationActionTypeListViewModel
                                    {
                                        ActId = d.ActId ?? 0,
                                        SystemType = d.DocDocument.DocFolder.SystemType
                                    })
                                    .Distinct().ToListAsync());


            if (systemType.Contains("P"))
            {
                var patActIds = actIdList.Where(d => d.SystemType.ToUpper() == SystemTypeCode.Patent).Select(d => d.ActId).ToList();
                actCreatedBys.AddRange(await _patActionDueService.QueryableList.Where(d => patActIds.Contains(d.ActId)).Select(d => d.CreatedBy).ToListAsync());
            }
            if (systemType.Contains("T"))
            {
                var tmkActIds = actIdList.Where(d => d.SystemType.ToUpper() == SystemTypeCode.Trademark).Select(d => d.ActId).ToList();
                actCreatedBys.AddRange(await _tmkActionDueService.QueryableList.Where(d => tmkActIds.Contains(d.ActId)).Select(d => d.CreatedBy).ToListAsync());
            }
            if (systemType.Contains("G"))
            {
                var gmActIds = actIdList.Where(d => d.SystemType.ToUpper() == SystemTypeCode.GeneralMatter).Select(d => d.ActId).ToList();
                actCreatedBys.AddRange(await _gmActionDueService.QueryableList.Where(d => gmActIds.Contains(d.ActId)).Select(d => d.CreatedBy).ToListAsync());
            }

            return Json(actCreatedBys.Select(d => new { CreatedBy = d }).Distinct().OrderBy(o => o.CreatedBy).ToList());
        }

        public async Task<IActionResult> GetResponsibleList(string property, string text, FilterType filterType, string systemType)
        {
            var userIds = new List<string>();
            var groupIds = new List<int>();

            var responsibleIds = await _docService.DocResponsibles
                                        .Where(d => d.DocDocument.DocId > 0 && ((d.UserId != "" && d.UserId != null) || (d.GroupId != null && d.GroupId > 0))
                                            && (systemType == null
                                                || (systemType.Contains("P") && d.DocDocument.DocFolder.ScreenCode.ToLower() == "ca"
                                                        && d.DocDocument.DocFolder.DataKey.ToLower() == "appid")
                                                || (systemType.Contains("T") && d.DocDocument.DocFolder.ScreenCode.ToLower() == "tmk"
                                                        && d.DocDocument.DocFolder.DataKey.ToLower() == "tmkid")
                                                || (systemType.Contains("G") && d.DocDocument.DocFolder.ScreenCode.ToLower() == "gm"
                                                        && d.DocDocument.DocFolder.DataKey.ToLower() == "matid"))
                                        )
                                        .Select(d => new { UserId = d.UserId, GroupId = d.GroupId }).ToListAsync();

            userIds.AddRange(responsibleIds.Where(d => !string.IsNullOrEmpty(d.UserId)).Select(d => d.UserId).Distinct().ToList());
            groupIds.AddRange(responsibleIds.Where(d => d.GroupId > 0).Select(d => d.GroupId ?? 0).Distinct().ToList());

            var responsibleList = _userManager.Users
                                        .Select(d => new { d.Id, d.FirstName, d.LastName })
                                        .AsEnumerable()
                                        .Where(d => userIds.Contains(d.Id))
                                        .Select(d => new { Responsible = d.FirstName + " " + d.LastName, ResponsibleId = d.Id.ToString() }).ToList();

            responsibleList.AddRange(_groupManager.QueryableList
                                        .Select(d => new { d.Id, d.Name })
                                        .AsEnumerable()
                                        .Where(d => groupIds.Contains(d.Id))
                                        .Select(d => new { Responsible = d.Name, ResponsibleId = d.Id.ToString() }).ToList());

            //Add current user
            var userId = User.GetUserIdentifier();
            var userName = User.GetFullName();
            if (!responsibleList.Any(d => d.ResponsibleId == userId.ToString()))
                responsibleList.Add(new { Responsible = userName, ResponsibleId = userId });

            return Json(responsibleList);
        }
        #endregion

        #region Upload/Update Documents        
        public async Task<IActionResult> GetDocResponsibleCombinedList(string property, string text, FilterType filterType)
        {
            var data = await _groupManager.GetGroups()
                                                .Select(g => new { Name = g.Name, Id = g.Id.ToString() })
                                                .Distinct().OrderBy(g => g.Name).ToListAsync();

            data.AddRange(await _userManager.Users.Select(g => new { Name = g.FirstName + " " + g.LastName, Id = g.Id })
                                                .Distinct().OrderBy(g => g.Name).ToListAsync());

            return Json(data);
        }

        public async Task<IActionResult> GetCorrespondingActList(string property, string text, FilterType filterType, int parentId, string screenCode = "", string docLibraryFolder = "")
        {           
            var systemType = "";
            if (screenCode.ToUpper() == ScreenCode.Application.ToUpper() || docLibraryFolder.ToUpper() == SharePointDocLibraryFolder.Application.ToUpper())
                systemType = SystemTypeCode.Patent;
            else if (screenCode.ToUpper() == ScreenCode.Trademark.ToUpper() || docLibraryFolder.ToUpper() == SharePointDocLibraryFolder.Trademark.ToUpper())
                systemType = SystemTypeCode.Trademark;
            else if (screenCode.ToUpper() == ScreenCode.GeneralMatter.ToUpper() || docLibraryFolder.ToUpper() == SharePointDocLibraryFolder.GeneralMatter.ToUpper())
                systemType = SystemTypeCode.GeneralMatter;

            if (string.IsNullOrEmpty(systemType) || parentId <= 0)
                return Ok();

            if (systemType == SystemTypeCode.Patent)
            {
                var app = await _countryApplicationService.GetById(parentId);

                var actions = await _patActionDueService.QueryableList.Where(d => d.AppId == parentId)
                                    .Select(d => new { 
                                        KeyId = "ActId|" + d.ActId.ToString(), 
                                        ActionType = d.ActionType ?? "", 
                                        BaseDate = d.BaseDate.ToString("dd-MMM-yyyy"),
                                        Source = d.ComputerGenerated == true ? "CL" : "OA"
                                    })
                                    .ToListAsync();

                actions.AddRange((await _patActionTypeService.QueryableList
                                    .Where(d => d.Country == app.Country || string.IsNullOrEmpty(d.Country))
                                    .Select(d => new
                                    {
                                        KeyId = "ActionTypeID|" + d.ActionTypeID.ToString(),
                                        ActionType = d.ActionType,
                                        BaseDate = "",
                                        Source = "OA"
                                    })
                                    .Distinct()
                                    .ToListAsync())
                                    .Where(d => !actions.Any() || !actions.Any(ad => ad.ActionType == d.ActionType))
                                    .ToList());

                return Json(actions.OrderBy(o => o.ActionType).ToList());
            }
            else if (systemType == SystemTypeCode.Trademark)
            {
                var tmk = await _tmkTrademarkService.GetByIdAsync(parentId);

                var actions = await _tmkActionDueService.QueryableList.Where(d => d.TmkId == parentId)
                                    .Select(d => new { 
                                        KeyId = "ActId|" + d.ActId.ToString(), 
                                        ActionType = d.ActionType, 
                                        BaseDate = d.BaseDate.ToString("dd-MMM-yyyy"),
                                        Source = d.ComputerGenerated == true ? "CL" : "OA"
                                    })
                                    .ToListAsync();

                actions.AddRange((await _tmkActionTypeService.QueryableList
                                    .Where(d => d.Country == tmk.Country || string.IsNullOrEmpty(d.Country))
                                    .Select(d => new { 
                                        KeyId = "ActionTypeID|" + d.ActionTypeID.ToString(), 
                                        ActionType = d.ActionType, 
                                        BaseDate = "",
                                        Source = "OA"
                                    })
                                    .Distinct().ToListAsync()).Where(d => !actions.Any() || !actions.Any(ad => ad.ActionType == d.ActionType)).ToList());

                return Json(actions.OrderBy(o => o.ActionType).ToList());
            }
            else if (systemType == SystemTypeCode.GeneralMatter)
            {
                var gmCountries = await _gmMatterCountryService.QueryableList.Where(d => d.MatId == parentId).Select(d => d.Country).ToListAsync();

                var actions = await _gmActionDueService.QueryableList.Where(d => d.MatId == parentId)
                                    .Select(d => new { 
                                        KeyId = "ActId|" + d.ActId.ToString(), 
                                        ActionType = d.ActionType, 
                                        BaseDate = d.BaseDate.ToString("dd-MMM-yyyy"),
                                        Source = d.ComputerGenerated == true ? "CL" : "OA"
                                    })
                                    .ToListAsync();

                actions.AddRange((await _gmActionTypeService.QueryableList
                                    .Where(d => string.IsNullOrEmpty(d.Country) || (!gmCountries.Any() || gmCountries.Contains(d.Country)))
                                    .Select(d => new { 
                                        KeyId = "ActionTypeID|" + d.ActionTypeID.ToString(), 
                                        ActionType = d.ActionType, 
                                        BaseDate = "",
                                        Source = "OA"
                                    })
                                    .Distinct().ToListAsync()).Where(d => !actions.Any() || !actions.Any(ad => ad.ActionType == d.ActionType)).ToList());

                return Json(actions.OrderBy(o => o.ActionType).ToList());
            }

            return Ok();
        }
                
        public async Task<IActionResult> DocVerificationRead([DataSourceRequest] DataSourceRequest request, int docId = 0, string documentLink = "", string driveItemId = "", string docLibraryFolder = "", string randomGuid = "")
        {
            var settings = await _defaultSettings.GetSetting();

            var verifications = new List<DocVerificationViewModel>();

            if (settings.IsSharePointIntegrationOn)
            {
                verifications = await _docService.DocVerifications.ProjectTo<DocVerificationViewModel>()
                                .Where(t => (!string.IsNullOrEmpty(driveItemId) && t.DocDocument.DocFile.DriveItemId == driveItemId) || (!string.IsNullOrEmpty(randomGuid) && t.RandomGuid == randomGuid))
                                .ToListAsync();

                var screenCode = "";
                if (docLibraryFolder.ToUpper() == SharePointDocLibraryFolder.Application.ToUpper())
                    screenCode = ScreenCode.Application;
                else if (docLibraryFolder.ToUpper() == SharePointDocLibraryFolder.Trademark.ToUpper())
                    screenCode = ScreenCode.Trademark;
                else if (docLibraryFolder.ToUpper() == SharePointDocLibraryFolder.GeneralMatter.ToUpper())
                    screenCode = ScreenCode.GeneralMatter;

                verifications = await CreateViewModelForDocVerification(verifications, screenCode);

                if (verifications.Count == 1) verifications.ForEach(d => { d.CanDelete = false; });

                return Json(verifications.ToDataSourceResult(request));
            }
            else
            {
                verifications = await _docService.DocVerifications.ProjectTo<DocVerificationViewModel>()
                                        .Where(t => (docId > 0 && t.DocId == docId) || (!string.IsNullOrEmpty(randomGuid) && t.RandomGuid == randomGuid))
                                        .ToListAsync();

                var docLinkArr = documentLink.Split("|");
                var screenCode = docLinkArr[1];
                verifications = await CreateViewModelForDocVerification(verifications, screenCode);

                if (verifications.Count == 1) verifications.ForEach(d => { d.CanDelete = false; });

                return Json(verifications.ToDataSourceResult(request));
            }                       
        }
                
        public async Task<IActionResult> DocVerificationUpdate([DataSourceRequest] DataSourceRequest request, byte[]? tStamp,
            [Bind(Prefix = "updated")] IList<DocVerification> updated,
            [Bind(Prefix = "new")] IList<DocVerification> added,
            [Bind(Prefix = "deleted")] IList<DocVerification> deleted,
            int docId = 0, string driveItemId = "", string documentLink = "")
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var updatedDups = updated.Where(d => d.ActionTypeID > 0).GroupBy(grp => new { grp.ActionTypeID, grp.BaseDate }).Where(d => d.Count() > 1).Any();
                var addedDups = added.Where(d => d.ActionTypeID > 0).GroupBy(grp => new { grp.ActionTypeID, grp.BaseDate }).Where(d => d.Count() > 1).Any();

                if (updatedDups || addedDups)
                {
                    ModelState.AddModelError("Actions", _localizer["Unable to save record as this will create duplicate entries in the database."]);
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                }

                var settings = await _defaultSettings.GetSetting();
                if (settings.IsSharePointIntegrationOn)
                {
                    var docDocument = await _docService.DocDocuments.Where(d => d.DocFile.DriveItemId == driveItemId).FirstOrDefaultAsync();
                    if (docDocument == null) docId = 0;
                    else docId = docDocument.DocId;
                }                

                foreach (var item in updated)
                {
                    if (item.DocId == 0 && !string.IsNullOrEmpty(item.RandomGuid)) item.DocId = null;
                    UpdateEntityStamps(item, item.VerifyId);
                }
                foreach (var item in added)
                {
                    item.DocId = docId;
                    if (item.DocId == 0 && !string.IsNullOrEmpty(item.RandomGuid)) item.DocId = null;
                    UpdateEntityStamps(item, item.VerifyId);
                }                

                await _docService.UpdateDocVerifications(docId, User.GetUserName(), updated, added, deleted, documentLink);
                return Ok();
            }
            return Ok();
        }

        public async Task<IActionResult> DocVerificationDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] DocVerificationDetail deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deleted.VerifyId > 0)
            {
                UpdateEntityStamps(deleted, deleted.VerifyId);
                await _docService.UpdateDocVerifications(deleted.DocId ?? 0, User.GetUserName(), new List<DocVerification>(), new List<DocVerification>(), new List<DocVerification>() { _mapper.Map<DocVerification>(deleted) });
            }
            return Ok();
        }

        private async Task<List<DocVerificationViewModel>> CreateViewModelForDocVerification(List<DocVerificationViewModel> viewModels, string screenCode)
        {
            foreach (var item in viewModels)
            {
                if (screenCode.ToUpper() == ScreenCode.Application.ToUpper())
                {
                    if (item.ActId > 0)
                    {
                        var action = await _patActionDueService.QueryableList.Where(d => d.ActId == item.ActId).FirstOrDefaultAsync();
                        if (action != null)
                        {
                            item.ActionType = action.ActionType;
                            item.BaseDate = action.BaseDate;
                            item.VerifiedBy = action.VerifiedBy;
                            item.DateVerified = action.DateVerified;
                        }
                    }
                    else if (item.ActionTypeID > 0 && item.ActId == 0)
                    {
                        item.ActionType = await _patActionTypeService.QueryableList.Where(d => d.ActionTypeID == item.ActionTypeID).Select(d => d.ActionType).FirstOrDefaultAsync();
                    }
                }
                else if (screenCode.ToUpper() == ScreenCode.Trademark.ToUpper())
                {
                    if (item.ActId > 0)
                    {
                        var action = await _tmkActionDueService.QueryableList.Where(d => d.ActId == item.ActId).FirstOrDefaultAsync();
                        if (action != null)
                        {
                            item.ActionType = action.ActionType;
                            item.BaseDate = action.BaseDate;
                            item.VerifiedBy = action.VerifiedBy;
                            item.DateVerified = action.DateVerified;
                        }
                    }
                    else if (item.ActionTypeID > 0 && item.ActId == 0)
                    {
                        item.ActionType = await _tmkActionTypeService.QueryableList.Where(d => d.ActionTypeID == item.ActionTypeID).Select(d => d.ActionType).FirstOrDefaultAsync();
                    }
                }
                else if (screenCode.ToUpper() == ScreenCode.GeneralMatter.ToUpper())
                {
                    if (item.ActId > 0)
                    {
                        var action = await _gmActionDueService.QueryableList.Where(d => d.ActId == item.ActId).FirstOrDefaultAsync();
                        if (action != null)
                        {
                            item.ActionType = action.ActionType;
                            item.BaseDate = action.BaseDate;
                            item.VerifiedBy = action.VerifiedBy;
                            item.DateVerified = action.DateVerified;
                        }
                    }
                    else if (item.ActionTypeID > 0 && item.ActId == 0)
                    {
                        item.ActionType = await _gmActionTypeService.QueryableList.Where(d => d.ActionTypeID == item.ActionTypeID).Select(d => d.ActionType).FirstOrDefaultAsync();
                    }
                }
            }

            if (viewModels.Count == 1) viewModels.ForEach(d => { d.CanDelete = false; });

            return viewModels;
        }
        #endregion
    }
}