using System.Text;
using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Microsoft.Net.Http.Headers;
using Newtonsoft.Json;
using OpenIddict.Validation.AspNetCore;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Shared;
using R10.Core.Entities.Trademark;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Web.Areas.GeneralMatter.Services;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using R10.Web.Services.DocumentStorage;
using R10.Web.Services.SharePoint;
using R10.Web.Services;
using SmartFormat.Utilities;
using static Microsoft.EntityFrameworkCore.DbLoggerCategory;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;
using Microsoft.Extensions.Options;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using R10.Core.Services.GeneralMatter;
using Microsoft.VisualBasic;
using DocuSign.eSign.Model;

namespace R10.Web.Areas.Shared.Controllers
{
    [Area("Shared"), Authorize(AuthenticationSchemes = AuthSchemes, Policy = SharedAuthorizationPolicy.CanAccessDueDateList)]
    public class QuickDocketController : BaseController
    {
        private readonly UserManager<CPiUser> _userManager;
        private readonly IOuickDocketViewModelService _QuickDocketDTOService;
        private readonly IQuickDocketService _quickDocketService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IAuthorizationService _authService;
        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly ISystemSettings<TmkSetting> _tmkSettings;
        private readonly ISystemSettings<GMSetting> _gmSettings;
        private readonly ISystemSettings<DefaultSetting> _defaultSettings;
        private readonly IReportService _reportService;
        private readonly IHostingEnvironment _env;
        private readonly ExportHelper _exportHelper;
        private readonly IStringLocalizer<QuickDocketExportViewModel> _qdLocalizer;
        private readonly IPatActionDueViewModelService _patActionDueViewModelService;
        private readonly ITmkActionDueViewModelService _tmkActionDueViewModelService;
        private readonly IGMActionDueViewModelService _gmActionDueViewModelService;
        private readonly IDocumentService _docService;
        private readonly IDocumentStorage _documentStorage;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly ISystemSettings<DefaultSetting> _settings;
        private readonly IDueDateService<PatActionDue, PatDueDate> _patDueDateService;
        private readonly IDueDateService<TmkActionDue, TmkDueDate> _tmkDueDateService;
        private readonly IDueDateService<GMActionDue, GMDueDate> _gmDueDateService;
        private readonly IApplicationDbContext _repository;
        private readonly ISharePointViewModelService _sharePointViewModelService;

        private const string AuthSchemes = "Identity.Application" + "," + OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme;

        public QuickDocketController(IAuthorizationService authService, 
            UserManager<CPiUser> userManager, 
                                    IOuickDocketViewModelService QuickDocketDTOService,
                                    IQuickDocketService quickDocketService, IMapper mapper,
                                    IStringLocalizer<SharedResource> localizer,
                                    ISystemSettings<PatSetting> patSettings,
                                    ISystemSettings<TmkSetting> tmkSettings,
                                    ISystemSettings<GMSetting> gmSettings,
                                    ISystemSettings<DefaultSetting> defaultSettings,
                                    IReportService reportService,
                                    IHostingEnvironment env,
                                    ExportHelper exportHelper,
                                    IStringLocalizer<QuickDocketExportViewModel> qdLocalizer,
                                    IPatActionDueViewModelService patActionDueViewModelService,
                                    ITmkActionDueViewModelService tmkActionDueViewModelService,
                                    IGMActionDueViewModelService gmActionDueViewModelService,
                                    IDocumentService docService, IDocumentStorage documentStorage, ISharePointService sharePointService, 
                                    IOptions<GraphSettings> graphSettings, ISystemSettings<DefaultSetting> settings,
                                    IDueDateService<PatActionDue, PatDueDate> patDueDateService, IDueDateService<TmkActionDue, TmkDueDate> tmkDueDateService,
                                    IDueDateService<GMActionDue, GMDueDate> gmDueDateService, IApplicationDbContext repository, ISharePointViewModelService sharePointViewModelService)
        {
            _authService = authService;
            _userManager = userManager;
            _QuickDocketDTOService = QuickDocketDTOService;
            _quickDocketService = quickDocketService;
            _mapper = mapper;
            _localizer = localizer;
            _patSettings = patSettings;
            _tmkSettings = tmkSettings;
            _gmSettings = gmSettings;
            _defaultSettings = defaultSettings;
            _reportService = reportService;
            _env = env;
            _exportHelper = exportHelper;
            _qdLocalizer = qdLocalizer;
            _patActionDueViewModelService = patActionDueViewModelService;
            _tmkActionDueViewModelService = tmkActionDueViewModelService;
            _gmActionDueViewModelService = gmActionDueViewModelService;
            _docService = docService;
            _documentStorage = documentStorage;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
            _settings = settings;
            _patDueDateService = patDueDateService;
            _tmkDueDateService = tmkDueDateService;
            _gmDueDateService = gmDueDateService;
            _repository = repository;
            _sharePointViewModelService = sharePointViewModelService;
        }

        //only to filter records by system type, still uses the Shared permission 
        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
        public async Task<IActionResult> Patent()
        {
            return await Startup(SystemTypeCode.Patent);
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
        public async Task<IActionResult> Trademark()
        {
            return await Startup(SystemTypeCode.Trademark);
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
        public async Task<IActionResult> GeneralMatter()
        {
            return await Startup(SystemTypeCode.GeneralMatter);
        }

        [Authorize(Policy = DMSAuthorizationPolicy.CanAccessDueDateList)]
        public async Task<IActionResult> DMS()
        {
            return await Startup(SystemTypeCode.DMS);
        }

        public async Task<IActionResult> Index()
        {
            var systems = User.GetSystems();

            if (systems.Any(s=> s==SystemType.Patent))
                return await Startup(SystemTypeCode.Patent);

            else if (systems.Any(s => s == SystemType.Trademark))
                return await Startup(SystemTypeCode.Trademark);
            else 
                return await Startup(SystemTypeCode.GeneralMatter);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "quickDocketSearchResults",
                Title = _localizer["Quick Docket"].ToString(),
                GridPageSize = 8
            };
            return PartialView("Index", model);
        }

        public async Task<IActionResult> QuickDocket_Read([DataSourceRequest] DataSourceRequest request, QuickDocketSearchCriteriaViewModel searchCriteria)
        {
            if (ModelState.IsValid)
            {
                var settings = await _defaultSettings.GetSetting();
                var result = await _QuickDocketDTOService.GetQuickDocket(searchCriteria);
                var list = result.ToDataSourceResult(request);
                foreach (QuickDocketDTO item in list.Data)
                {
                    //item.CanEditRemarks = !settings.IsDeDocketOn && await CanEditRemarks(item.System, item.RespOffice);
                    item.CanEditRemarks = await CanEditRemarks(item.System, item.RespOffice);
                    item.CanViewRemarks = await CanViewRemarks(item.System, item.RespOffice);
                    item.CanEditInstruction = settings.IsDeDocketOn && CanDeDocket(item.System, item.RespOffice);
                    item.CanViewInstruction = settings.IsDeDocketOn && item.CanViewRemarks;
                    item.CanCompleteInstruction = settings.IsDeDocketOn && await CanCompleteInstruction(item.System, item.RespOffice);
                    item.CanEditAction = await CanEditAction(item.System, item.RespOffice);
                    
                }
                return Json(list);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        public IActionResult Scheduler_Read([DataSourceRequest] DataSourceRequest request, QuickDocketSearchCriteriaViewModel searchCriteria)
        {
            if (ModelState.IsValid)
            {
                var result = _QuickDocketDTOService.GetQuickDocketScheduler(searchCriteria);
                var list = result.ToDataSourceResult(request);
                return Json(list);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        public IActionResult UpdateDateTakenScreen()
        {
            return PartialView("_DateTakenEntry");
        }

        [HttpPost]
        public async Task<IActionResult> UpdateDateTaken(QuickDocketMassUpdateViewModel dateParam, string searchCriteria)
        {
            if (ModelState.IsValid)
            {
                var criteria = JsonConvert.DeserializeObject<QuickDocketSearchCriteriaViewModel>(searchCriteria);
                if (criteria != null && dateParam != null) {
                    
                    //current date
                    if (dateParam.DateType == "1") {
                        dateParam.SpecificDate = DateTime.Now.Date;
                    }

                    if (criteria.Patent == SystemTypeCode.Patent)
                    {
                        var canModify = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;
                        if (!canModify) criteria.Patent = null;
                    }

                    if (criteria.Trademark == SystemTypeCode.Trademark)
                    {
                        var canModify =  (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded;
                        if (!canModify) criteria.Trademark = null;
                    }

                    if (criteria.GeneralMatter == SystemTypeCode.GeneralMatter)
                    {
                        var canModify = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.FullModify)).Succeeded;
                        if (!canModify) criteria.GeneralMatter = null;
                    }

                    if (criteria.DMS == SystemTypeCode.DMS)
                    {
                        var canModify =  (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded;
                        if (!canModify) criteria.DMS = null;
                    }
                    await _QuickDocketDTOService.UpdateQuickDocket(criteria,dateParam.DateType,dateParam.SpecificDate,User.GetUserName());
                }
                return Ok();
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost]
        public async Task<IActionResult> Save(List<QuickDocketDTO> data) {

            if (ModelState.IsValid)
            {
                foreach (var item in data) {
                    if (item.DateTakenDirty) {
                        var allowed = await CanEditAction(item.System, item.RespOffice);
                        if (!allowed)
                            throw new NoRecordPermissionException();

                        if (item.System == SystemTypeCode.Patent)
                        {
                            await SavePatDateTaken(item);
                        }
                        else if (item.System == SystemTypeCode.Trademark)
                        {
                            await SaveTmkDateTaken(item);
                        }
                        else if (item.System == SystemTypeCode.GeneralMatter)
                        {
                            await SaveGMDateTaken(item);
                        }
                        else if (item.System == SystemTypeCode.DMS)
                        {
                            await SaveDMSDateTaken(item);
                        }
                    }

                    if (item.RemarksDirty)
                    {
                        var allowed = await CanEditRemarks(item.System, item.RespOffice);
                        if (!allowed)
                            throw new NoRecordPermissionException();

                        if (item.System == SystemTypeCode.Patent)
                        {
                            await SavePatActionDueRemarks(item);
                        }
                        else if (item.System == SystemTypeCode.Trademark)
                        {
                            await SaveTmkActionDueRemarks(item);
                        }
                        else if (item.System == SystemTypeCode.GeneralMatter)
                        {
                            await SaveGMActionDueRemarks(item);
                        }
                        else if (item.System == SystemTypeCode.DMS)
                        {
                            await SaveDMSActionDueRemarks(item);
                        }
                    }
                }
                return Ok();
            }
            return BadRequest(ModelState);
            
        }

        [HttpPost]
        public async Task<IActionResult> SaveRemarks(QuickDocketDTO viewModel)
        {
            if (ModelState.IsValid)
            {
                var allowed = await CanEditRemarks(viewModel.System, viewModel.RespOffice);
                if (!allowed)
                    throw new NoRecordPermissionException();

                if (viewModel.System == SystemTypeCode.Patent)
                {
                    return await SavePatActionDueRemarks(viewModel);
                }
                else if (viewModel.System == SystemTypeCode.Trademark)
                {
                    return await SaveTmkActionDueRemarks(viewModel);
                }
                else if (viewModel.System == SystemTypeCode.GeneralMatter)
                {
                    return await SaveGMActionDueRemarks(viewModel);
                }
                else if (viewModel.System == SystemTypeCode.DMS)
                {
                    return await SaveDMSActionDueRemarks(viewModel);
                }
                return Ok();
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        [HttpPost]
        public async Task<IActionResult> SaveDeDocket(DueDateDeDocket viewModel)
        {
            if (ModelState.IsValid)
            {
                var docRequired = await _quickDocketService.DeDocketInstructions.Where(i => i.Instruction == viewModel.Instruction && i.DocumentRequired).FirstOrDefaultAsync();
                if (docRequired != null && Request.Form.Files.Count==0)
                {
                    return BadRequest(_localizer["Please upload a document first for instruction:"].ToString() + " " + viewModel.Instruction);
                }

                UpdateEntityStamps(viewModel, viewModel.DeDocketId);
                await ApplyDeDocketLogic(viewModel);

                if (Request.Form.Files.Count > 0)
                {
                    var formFile = Request.Form.Files[0];
                    var origFileName = formFile.FileName.Split("\\").Last();
                    var fileExtension = formFile.FileName.Split(".").Last();
                    var fileName = "";
                    var fileId = 0;
                    var driveItem = new SharePointGraphDriveItemKeyViewModel();

                    var settings = await _settings.GetSetting();

                    if (settings.IsSharePointIntegrationOn)
                    {
                        bool existing = false;
                        if (viewModel.System == SystemTypeCode.Patent)
                        {
                            existing = await _patDueDateService.DueDateDeDockets.AnyAsync(ddd => ddd.DDId == viewModel.DDId && ddd.DocFile == formFile.FileName);
                        }
                        else if (viewModel.System == SystemTypeCode.Trademark)
                        {
                            existing = await _tmkDueDateService.DueDateDeDockets.AnyAsync(ddd => ddd.DDId == viewModel.DDId && ddd.DocFile == formFile.FileName);
                        }
                        else if (viewModel.System == SystemTypeCode.GeneralMatter)
                        {
                            existing = await _gmDueDateService.DueDateDeDockets.AnyAsync(ddd => ddd.DDId == viewModel.DDId && ddd.DocFile == formFile.FileName);
                        }

                        if (existing)
                        {
                            return BadRequest(_localizer["File is already existing for this due date record, please use a different file name."].Value);
                        }

                        String recKey = "";
                        List<string> folders = null;
                        var docLibrary = "";
                        if (viewModel.System == SystemTypeCode.Patent)
                        {
                            
                            var dueDate = await _patDueDateService.QueryableList.Where(dd => dd.DDId == viewModel.DDId).Include(dd => dd.PatActionDue).FirstOrDefaultAsync();
                            if (dueDate != null)
                            {
                                recKey = SharePointViewModelService.BuildActionDueDateRecKey(dueDate.PatActionDue.CaseNumber, dueDate.PatActionDue.Country, dueDate.PatActionDue.SubCase, dueDate.PatActionDue.ActionType, dueDate.PatActionDue.BaseDate, dueDate.ActionDue);
                                folders = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.DeDocket, recKey);
                                docLibrary = SharePointDocLibrary.Patent;
                            }
                        }
                        else if (viewModel.System == SystemTypeCode.Trademark)
                        {
                            var dueDate = await _tmkDueDateService.QueryableList.Where(dd => dd.DDId == viewModel.DDId).Include(dd => dd.TmkActionDue).FirstOrDefaultAsync();
                            if (dueDate != null)
                            {
                                recKey = SharePointViewModelService.BuildActionDueDateRecKey(dueDate.TmkActionDue.CaseNumber, dueDate.TmkActionDue.Country, dueDate.TmkActionDue.SubCase, dueDate.TmkActionDue.ActionType, dueDate.TmkActionDue.BaseDate, dueDate.ActionDue);
                                folders = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.DeDocket, recKey);
                                docLibrary = SharePointDocLibrary.Trademark;
                            }
                        }
                        else if (viewModel.System == SystemTypeCode.GeneralMatter)
                        {
                            var dueDate = await _gmDueDateService.QueryableList.Where(dd => dd.DDId == viewModel.DDId).Include(dd => dd.GMActionDue).FirstOrDefaultAsync();
                            if (dueDate != null)
                            {
                                recKey = SharePointViewModelService.BuildGMActionDueDateRecKey(dueDate.GMActionDue.CaseNumber, dueDate.GMActionDue.SubCase, dueDate.GMActionDue.ActionType, dueDate.GMActionDue.BaseDate, dueDate.ActionDue);
                                folders = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.DeDocket, recKey);
                                docLibrary = SharePointDocLibrary.GeneralMatter;
                            }

                        }

                        if (!string.IsNullOrEmpty(recKey)) {
                            using (var stream = new MemoryStream())
                            {
                                formFile.CopyTo(stream);
                                stream.Position = 0;
                                var graphClient = _sharePointService.GetGraphClient();
                                driveItem = await graphClient.UploadSiteFile(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, docLibrary, folders, stream, formFile.FileName);
                                fileName = formFile.FileName;
                            }
                        }

                    }
                    else
                    {
                        fileId = await _docService.AddFileToFileHandler(formFile.FileName, User.GetUserName());
                        fileName = fileId + "." + fileExtension;
                        await SaveUploadedDocument(formFile, fileName, (int)viewModel.ActId, viewModel.System);
                    }

                    DueDateDeDocket deDocket=null;
                    if (viewModel.System == SystemTypeCode.Patent)
                    {
                        deDocket = await _patDueDateService.UpdateDeDocketFileInfo(viewModel.DDId, viewModel.DeDocketId, fileName, fileId, User.GetUserName(), driveItem.DriveItemId);
                    }
                    else if (viewModel.System == SystemTypeCode.Trademark)
                    {
                        deDocket = await _tmkDueDateService.UpdateDeDocketFileInfo(viewModel.DDId, viewModel.DeDocketId, fileName, fileId, User.GetUserName(), driveItem.DriveItemId);
                    }
                    else if (viewModel.System == SystemTypeCode.GeneralMatter)
                    {
                        deDocket = await _gmDueDateService.UpdateDeDocketFileInfo(viewModel.DDId, viewModel.DeDocketId, fileName, fileId, User.GetUserName(), driveItem.DriveItemId);
                    }
                    if (deDocket != null)
                    {
                        viewModel.DeDocketId = deDocket.DeDocketId;
                        viewModel.tStamp = deDocket.tStamp;
                        viewModel.DocFile = deDocket.DocFile;
                        viewModel.FileId = deDocket.FileId;
                        viewModel.DriveItemId = deDocket.DriveItemId;
                    }
                }

                if (viewModel.System == SystemTypeCode.Patent)
                {
                    var model = _mapper.Map<DueDateDeDocket, PatDueDateDeDocket>(viewModel);
                    return await SavePatDueDateDeDocket(model);
                }
                else if (viewModel.System == SystemTypeCode.Trademark)
                {
                    var model = _mapper.Map<DueDateDeDocket, TmkDueDateDeDocket>(viewModel);
                    return await SaveTmkDueDateDeDocket(model);
                }
                else if (viewModel.System == SystemTypeCode.GeneralMatter)
                {
                    var model = _mapper.Map<DueDateDeDocket, GMDueDateDeDocket>(viewModel);
                    return await SaveGMDueDateDeDocket(model);
                }


                return BadRequest();
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        public async Task<IActionResult> GetDeDocketEntry(int ddId, int deDocketId, string system, string respOffice) {
            var model = new DueDateDeDocket();
            
            if ("PTG".Contains(system)) {
                if (system == SystemTypeCode.Patent)
                {
                    model = await _quickDocketService.PatDueDateDeDockets.Where(ddk => ddk.DeDocketId == deDocketId).FirstOrDefaultAsync();
                    if (model == null) {
                        model = new PatDueDateDeDocket();
                    }
                    model.Indicator = await _patDueDateService.QueryableList.Where(dd => dd.DDId == ddId).Select(dd => dd.Indicator).FirstOrDefaultAsync();
                }
                else if (system == SystemTypeCode.Trademark)
                {
                    model = await _quickDocketService.TmkDueDateDeDockets.Where(ddk => ddk.DeDocketId == deDocketId).FirstOrDefaultAsync();
                    if (model == null) {
                        model = new TmkDueDateDeDocket();
                    }
                    model.Indicator = await _tmkDueDateService.QueryableList.Where(dd => dd.DDId == ddId).Select(dd => dd.Indicator).FirstOrDefaultAsync();
                }
                else 
                {
                    model = await _quickDocketService.GMDueDateDeDockets.Where(ddk => ddk.DeDocketId == deDocketId).FirstOrDefaultAsync();
                    if (model == null) {
                        model = new GMDueDateDeDocket();
                    }
                    model.Indicator = await _gmDueDateService.QueryableList.Where(dd => dd.DDId == ddId).Select(dd => dd.Indicator).FirstOrDefaultAsync();
                }
                model.System = system;
                model.DDId = ddId;
                model.CanDeDocket = CanDeDocket(system, respOffice);
                model.CanCompleteInstruction = await CanCompleteInstruction(system, respOffice);

                var settings = await _settings.GetSetting();
                if (settings.IsSharePointIntegrationOn)
                {
                    model.CanUploadDocument = await _sharePointViewModelService.IsAuthenticatedToSharePoint(User);
                }
                return PartialView("_DeDocketEntry", model);
                
            }
            else
            return BadRequest();
        }

        public IActionResult Scheduler()
        {
            return PartialView("_Scheduler");
        }

        public async Task<IActionResult> DefaultSettings(string systemType)
        {
            var defaultSettings = await GetDefaultSettings();

            if (defaultSettings.SystemTypes == "") {
                defaultSettings.SystemTypes = systemType;
            }
            defaultSettings.Systems = await GetAvailableSystemTypes();
            return PartialView("_DefaultSettings", defaultSettings);
        }

        [HttpPost]
        public async Task<IActionResult> SaveSettings(QuickDocketDefaultSettingsViewModel defaultSettings)
        {
            if (ModelState.IsValid)
            {
                await UpdateDefaultPageSettings(defaultSettings);

                var user = await _userManager.GetUserAsync(User);
                var setting = await _quickDocketService.GetSettingByNameAsync("QuickDocket");

                var userSetting = await _quickDocketService.GetUserSettingsAsync(user.Id, setting.Id);
                if (userSetting != null)
                {
                    userSetting.Settings = GenerateQuickDocketSettings(defaultSettings);
                    await _quickDocketService.UpdateUserSettingsAsync(userSetting);
                }
                else
                {
                    setting = await _quickDocketService.GetSettingByNameAsync("DefaultPage");
                    userSetting.UserId = user.Id;
                    userSetting.SettingId = setting.Id;
                    userSetting.Settings = GenerateQuickDocketSettings(defaultSettings);
                    await _quickDocketService.AddUserSettingsAsync(userSetting);
                }

                return Json(userSetting.Id);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        public async Task<IActionResult> ExportToExcel(string exportCriteria)
        {
            var criteria = JsonConvert.DeserializeObject<QuickDocketSearchCriteriaViewModel>(exportCriteria);
            var result = await _QuickDocketDTOService.GetQuickDocket(criteria);

            var viewModel = _mapper.Map<List<QuickDocketDTO>, List<QuickDocketExportViewModel>>(result);
            viewModel.ForEach(c => { c.FilDate = null; c.IssRegDate = null; c.InstructionDate = null; });

            var settings = await _defaultSettings.GetSetting();
            List<string> hiddenColumns = new List<string>();

            if (!settings.IsDeDocketOn)
            {
                hiddenColumns.Add("Instruction");
                hiddenColumns.Add("DeDocketRemarks");
                hiddenColumns.Add("InstructedBy");
                hiddenColumns.Add("InstructionDateString");
                hiddenColumns.Add("InstructionCompletedString");
            }
            var imageFolder = settings.ImageFolder;

            var fileStream = await _exportHelper.ListToExcelMemoryStream(viewModel, "Quick Docket", _qdLocalizer, true, "", imageFolder, 50, false, hiddenColumns);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), $"QuickDocket.xlsx");
            
        }

        [HttpPost]
        public async Task<IActionResult> ExportToCalendar(string? exportCriteria, string? exportLocation, string? exportFileName)
        {
            if (ModelState.IsValid)
            {
                var criteria = JsonConvert.DeserializeObject<QuickDocketSearchCriteriaViewModel>(exportCriteria);
                var list = _QuickDocketDTOService.GetQuickDocketScheduler(criteria);
                var ics = buildStringForICS(list);
                var buffer = Encoding.ASCII.GetBytes(ics);
                var settings = await _settings.GetSetting();

                if (exportLocation == "public") {
                    if (string.IsNullOrEmpty(exportFileName))
                        exportFileName = User.GetUserIdentifier();

                    await CalendarExportPublic(buffer, exportFileName,settings.IsSharePointIntegrationOn);

                    //var virtualPath = Request.Scheme + "://" + Request.Host + Request.PathBase + "/ics/" + exportFileName;
                    var virtualPath = Request.Scheme + "://" + Request.Host + Url.Action("GetCalendarFile", "FileViewer", new { area = "",fileName= exportFileName});
                    var message = _localizer[$"Calendar has been exported successfully."].ToString();
                    return Json(new { location = virtualPath, message });

                }
               
                Response.Headers.Add("content-disposition", "attachment;filename=CPiDueDate.ics");
                return new FileContentResult(buffer, new MediaTypeHeaderValue("text/calendar"));
                
            }
            return BadRequest(ModelState);
        }

        [HttpPost]
        public async Task<IActionResult> ScheduledExport() {
            var qdSetting = await _quickDocketService.GetSettingByNameAsync("QuickDocket");
            var userSettings = await _quickDocketService.GetAllUsersSettingsAsync(qdSetting.Id);
            var settings = await _settings.GetSetting();

            foreach (var setting in userSettings) {
                //var exportFileName = setting.CPiUser.Email.Split("@")[0];
                var exportFileName = setting.CPiUser.Id;
                var fullPath = Path.Combine(_env.WebRootPath, "ics", exportFileName + ".ics");

                //only if has exported before
                if (System.IO.File.Exists(fullPath)) {
                    var defaultSettings = JsonConvert.DeserializeObject<QuickDocketDefaultSettingsViewModel>(setting.Settings);
                    var criteria = _QuickDocketDTOService.GetSearchCriteria(defaultSettings);
                    AddSystemTypeCriteria(criteria);
                    criteria.InBehalfOf = setting.CPiUser.Email;

                    var list = _QuickDocketDTOService.GetQuickDocketScheduler(criteria);
                    var ics = buildStringForICS(list);
                    var buffer = Encoding.ASCII.GetBytes(ics);

                    await CalendarExportPublic(buffer, exportFileName, settings.IsSharePointIntegrationOn);
                }
            }
            return Ok();
        }

        [HttpPost]
        public IActionResult Print([FromBody] QuickDocketSearchCriteriaViewModel model)
        {
            var CriteriaModel = _QuickDocketDTOService.GetQuickDocketSearchCriteria(model);
            CriteriaModel.InBehalfOf = User.GetEmail();
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(CriteriaModel, ReportType.SharedQuickDocket).Result;
            }

            return BadRequest(ModelState);
        }

        public async  Task<IActionResult> GetInventionId(int actId,string? country)
        {
            if (!string.IsNullOrEmpty(country))
            {
                var action = await _repository.PatActionDues.Where(ad => ad.ActId == actId).Include(ad => ad.CountryApplication).FirstOrDefaultAsync();
                var id = action.CountryApplication.InvId;
                return Json(id);
            }
            else {
                var action = await _repository.PatActionDueInvs.Where(ad => ad.ActId == actId).FirstOrDefaultAsync();
                return Json(action.InvId);
            }
            
            
        }

        public async Task<IActionResult> GetParentId(string systemType, int actId)
        {
            var id = 0;
            switch (systemType) {
                case SystemTypeCode.Patent:
                    var patAction = await _repository.PatActionDues.Where(ad => ad.ActId == actId).Include(ad => ad.CountryApplication).FirstOrDefaultAsync();
                    id = patAction.CountryApplication.AppId;
                    break;
                case SystemTypeCode.Trademark:
                    var tmkAction = await _repository.TmkActionDues.Where(ad => ad.ActId == actId).Include(ad => ad.TmkTrademark).FirstOrDefaultAsync();
                    id = tmkAction.TmkTrademark.TmkId;
                    break;
                case SystemTypeCode.GeneralMatter:
                    var gmAction = await _repository.GMActionsDue.Where(ad => ad.ActId == actId).Include(ad => ad.GMMatter).FirstOrDefaultAsync();
                    id = gmAction.GMMatter.MatId;
                    break;
                
                default:
                    var dmsAction = await _repository.DMSActionDues.Where(ad => ad.ActId == actId).Include(ad => ad.Disclosure).FirstOrDefaultAsync();
                    id = dmsAction.Disclosure.DMSId;
                    break;
            }

            
            return Json(id);
        }

        //private void CalendarExportPublic(byte[] buffer, string exportFileName) {
        //    if (!exportFileName.EndsWith(".ics"))
        //    {
        //        exportFileName = exportFileName + ".ics";
        //    }
        //    var stream = new MemoryStream(buffer);
        //    var fullPath = Path.Combine(_env.WebRootPath, "ics", exportFileName);
        //    using (Stream destination = System.IO.File.Open(fullPath, FileMode.Create))
        //    {
        //        stream.CopyTo(destination);
        //    }
        //}

        private async Task CalendarExportPublic(byte[] buffer, string exportFileName, bool isSharePointIntegrationOn)
        {
            if (!exportFileName.EndsWith(".ics"))
            {
                exportFileName = exportFileName + ".ics";
            }

            if (isSharePointIntegrationOn)
            {
                using (var stream = new MemoryStream(buffer))
                {
                    var graphClient = _sharePointService.GetGraphClientByClientCredentials();
                    var result = await graphClient.UploadSiteFile(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Calendar, new List<string>(), stream, exportFileName);
                }

            }
            else {
                var fullPath = _documentStorage.BuildPath(_documentStorage.CalendarFileFolder, "", exportFileName);
                await _documentStorage.DeleteFile(fullPath);
                await _documentStorage.SaveFile(buffer, fullPath, null);
            }
            
        }

        private async Task<IActionResult> Startup(string systemType)
        {
            var model =  new PageViewModel()
                    {
                        Page = PageType.Search,
                        PageId = "quickDocketSearch",
                        Title = "", //_localizer["Quick Docket Search"].ToString(),
                        SystemType=systemType
                    };

            var defaultSettings = await GetDefaultSettings();
            var searchCriteria = GetSearchCriteria(defaultSettings);
         
            searchCriteria.Systems = await GetAvailableSystemTypes();
            ViewBag.SearchCriteriaViewModel = searchCriteria;

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        private async Task<List<QuickDocketSystemTypeViewModel>> GetAvailableSystemTypes() {
            var systems = User.GetSystemTypes();
            var qdSystems = new List<QuickDocketSystemTypeViewModel>();

            if (systems.Any(s=> s.SystemId==SystemType.Patent))  {
                qdSystems.Add(new QuickDocketSystemTypeViewModel {SystemName= SystemType.Patent, SystemId = SystemType.Patent, TypeId = "P" });

                var patSettings = await _patSettings.GetSetting();
                if (patSettings.IsRTSOn)
                   qdSystems.Add(new QuickDocketSystemTypeViewModel { SystemName = "PTO Actions", SystemId = "PTOActions", TypeId = "L" });
            }

            if (systems.Any(s => s.SystemId == SystemType.Trademark))
            {
                qdSystems.Add(new QuickDocketSystemTypeViewModel { SystemName = SystemType.Trademark, SystemId = SystemType.Trademark, TypeId = "T" });

                var tmkSettings = await _tmkSettings.GetSetting();
                if (tmkSettings.IsTLOn)
                    qdSystems.Add(new QuickDocketSystemTypeViewModel { SystemName = "Trademark Links", SystemId = "TrademarkLinks", TypeId = "M" });
            }
            if (systems.Any(s => s.SystemId == SystemType.GeneralMatter))
            {
                qdSystems.Add(new QuickDocketSystemTypeViewModel { SystemName = "General Matter", SystemId = "GeneralMatter", TypeId = "G" });
            }
            if (systems.Any(s => s.SystemId == SystemType.DMS))
            {
                qdSystems.Add(new QuickDocketSystemTypeViewModel { SystemName = "Invention Disclosure", SystemId = "DMS", TypeId = "D" });
            }
            if (systems.Any(s => s.SystemId == SystemType.AMS))
            {
                qdSystems.Add(new QuickDocketSystemTypeViewModel { SystemName = "AMS", SystemId = "AMS", TypeId = "A" });
            }
            return qdSystems;
        }

        private async Task<QuickDocketDefaultSettingsViewModel> GetDefaultSettings()
        {
            var user = await _userManager.GetUserAsync(User);
            var setting = await _quickDocketService.GetSettingByNameAsync("QuickDocket");
            var defaultSettings = await _quickDocketService.GetUserSettingsAsync(user.Id, setting.Id);

            if (defaultSettings == null)
            {
                var userSetting = await CreateUserQuickDocketSetting();
                if (userSetting != null)
                    return JsonConvert.DeserializeObject<QuickDocketDefaultSettingsViewModel>(userSetting.Settings);
                else
                    return null;
            }

            var settings = JsonConvert.DeserializeObject<QuickDocketDefaultSettingsViewModel>(defaultSettings.Settings);
            return settings;
        }

        private async Task<CPiUserSetting> CreateUserQuickDocketSetting()
        {
            var userSetting = new CPiUserSetting();
            var user = await _userManager.GetUserAsync(User);
            var setting = await _quickDocketService.GetSettingByNameAsync("QuickDocket");

            userSetting.UserId = user.Id;
            userSetting.SettingId = setting.Id;
            userSetting.Settings = GenerateQuickDocketSettings();

            await _quickDocketService.AddUserSettingsAsync(userSetting);
            return userSetting;
        }


        private string GenerateQuickDocketSettings()
        {
            var viewModel = new QuickDocketDefaultSettingsViewModel();
            var entity = _mapper.Map<QuickDocketDefaultSettingsDTO>(viewModel);
            entity.SystemTypes = GetSystemTypes(viewModel);
           
            return JsonConvert.SerializeObject(entity);
        }

        private string GenerateQuickDocketSettings(QuickDocketDefaultSettingsViewModel defaultSettings)
        {
            var entity = _mapper.Map<QuickDocketDefaultSettingsDTO>(defaultSettings);
            entity.SystemTypes = GetSystemTypes(defaultSettings);
            entity.FilterAtty = GetFilterAttorneys(defaultSettings);
            //ConvertNullToString(ref entity);
            return JsonConvert.SerializeObject(entity);
        }

        private QuickDocketSearchCriteriaViewModel GetSearchCriteria(QuickDocketDefaultSettingsViewModel defaultSettings)
        {
            return _QuickDocketDTOService.GetSearchCriteria(defaultSettings);
        }

        private async Task<bool> CanEditRemarks(string systemType,string respOffice)
        {
            // cannot edit PTO actions remarks (copied from R8)
            if (!"PTGD".Contains(systemType))
                return false;

            if (User.IsAdmin())
                return true;

            if (systemType == SystemTypeCode.Patent) // || systemType == SystemTypeCode.PTOActions
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);

                if (hasRespOfficeFilter)
                {
                    return (await _authService.AuthorizeAsync(User, respOffice, PatentAuthorizationPolicy.FullModifyByRespOffice)).Succeeded ||
                           (await _authService.AuthorizeAsync(User, respOffice, PatentAuthorizationPolicy.RemarksOnlyModifyByRespOffice)).Succeeded;
                }
                return (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded ||
                       (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.RemarksOnlyModify)).Succeeded;
            }
            else if (systemType == SystemTypeCode.Trademark) //|| systemType == SystemTypeCode.TrademarkLinks
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);

                if (hasRespOfficeFilter)
                {
                    return (await _authService.AuthorizeAsync(User, respOffice, TrademarkAuthorizationPolicy.FullModifyByRespOffice)).Succeeded ||
                           (await _authService.AuthorizeAsync(User, respOffice, TrademarkAuthorizationPolicy.RemarksOnlyModifyByRespOffice)).Succeeded;
                }
                return (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded ||
                       (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.RemarksOnlyModify)).Succeeded;
            }
            else if (systemType == SystemTypeCode.GeneralMatter)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.GeneralMatter);

                if (hasRespOfficeFilter)
                {
                    return (await _authService.AuthorizeAsync(User, respOffice, GeneralMatterAuthorizationPolicy.FullModifyByRespOffice)).Succeeded ||
                           (await _authService.AuthorizeAsync(User, respOffice, GeneralMatterAuthorizationPolicy.RemarksOnlyModifyByRespOffice)).Succeeded;
                }
                return (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.FullModify)).Succeeded ||
                       (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.RemarksOnlyModify)).Succeeded;
            }

            else if (systemType == SystemTypeCode.DMS)
            {
                return (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded ||
                       (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.RemarksOnlyModify)).Succeeded;
            }
            return false;

        }

        private async Task<bool> CanEditAction(string systemType, string respOffice)
        {
            if (!"PTGD".Contains(systemType))
                return false;

            if (User.IsAdmin())
                return true;

            if (systemType == SystemTypeCode.Patent) 
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
                if (hasRespOfficeFilter)
                {
                    return (await _authService.AuthorizeAsync(User, respOffice, PatentAuthorizationPolicy.FullModifyByRespOffice)).Succeeded;
                }
                return (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;

            }
            else if (systemType == SystemTypeCode.Trademark) 
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
                if (hasRespOfficeFilter)
                {
                    return (await _authService.AuthorizeAsync(User, respOffice, TrademarkAuthorizationPolicy.FullModifyByRespOffice)).Succeeded;
                }
                return (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded;
            }

            else if (systemType == SystemTypeCode.GeneralMatter)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.GeneralMatter);

                if (hasRespOfficeFilter)
                {
                    return (await _authService.AuthorizeAsync(User, respOffice, GeneralMatterAuthorizationPolicy.FullModifyByRespOffice)).Succeeded;
                }
                return (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.FullModify)).Succeeded;
            }

            else if (systemType == SystemTypeCode.DMS)
            {
                return (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded;
            }
            return false;
        }

        private bool CanDeDocket(string systemType, string respOffice)
        {

            if (!"PTG".Contains(systemType))
                return false;

            if (User.IsAdmin())
                return false;

            if (systemType == SystemTypeCode.Patent) 
            {
                if (User.IsDeDocketer(SystemType.Patent, respOffice))
                    return true;

                //var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);

                //if (hasRespOfficeFilter)
                //{
                //    return (await _authService.AuthorizeAsync(User, respOffice, PatentAuthorizationPolicy.FullModifyByRespOffice)).Succeeded;
                //}
                //return (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;
            }
            else if (systemType == SystemTypeCode.Trademark) 
            {
                if (User.IsDeDocketer(SystemType.Trademark, respOffice))
                    return true;

                //var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);

                //if (hasRespOfficeFilter)
                //{
                //    return (await _authService.AuthorizeAsync(User, respOffice, TrademarkAuthorizationPolicy.FullModifyByRespOffice)).Succeeded;
                //}
                //return (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded;
            }
            else if (systemType == SystemTypeCode.GeneralMatter)
            {
                if (User.IsDeDocketer(SystemType.GeneralMatter, respOffice))
                    return true;

                //var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.GeneralMatter);

                //if (hasRespOfficeFilter)
                //{
                //    return (await _authService.AuthorizeAsync(User, respOffice, GeneralMatterAuthorizationPolicy.FullModifyByRespOffice)).Succeeded;
                //}
                //return (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.FullModify)).Succeeded;
            }

            return false;

        }

        private async Task<bool> CanCompleteInstruction(string systemType, string respOffice)
        {

            if (!"PTG".Contains(systemType))
                return false;

            if (User.IsAdmin())
                return true;

            if (systemType == SystemTypeCode.Patent)
            {
                if (User.IsDeDocketer(SystemType.Patent, respOffice))
                    return false;

                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
                if (hasRespOfficeFilter)
                {
                    return (await _authService.AuthorizeAsync(User, respOffice, PatentAuthorizationPolicy.FullModifyByRespOffice)).Succeeded;
                }
                return (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.FullModify)).Succeeded;
            }
            else if (systemType == SystemTypeCode.Trademark)
            {
                if (User.IsDeDocketer(SystemType.Trademark, respOffice))
                    return false;

                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
                if (hasRespOfficeFilter)
                {
                    return (await _authService.AuthorizeAsync(User, respOffice, TrademarkAuthorizationPolicy.FullModifyByRespOffice)).Succeeded;
                }
                return (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded;
            }
            else if (systemType == SystemTypeCode.GeneralMatter)
            {
                if (User.IsDeDocketer(SystemType.GeneralMatter, respOffice))
                    return false;

                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.GeneralMatter);
                if (hasRespOfficeFilter)
                {
                    return (await _authService.AuthorizeAsync(User, respOffice, GeneralMatterAuthorizationPolicy.FullModifyByRespOffice)).Succeeded;
                }
                return (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.FullModify)).Succeeded;
            }
            return false;
        }

        private async Task<bool> CanViewRemarks(string systemType, string respOffice)
        {
   
            if (User.IsAdmin())
                return true;

            if (systemType == SystemTypeCode.Patent || systemType == SystemTypeCode.PTOActions)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);

                if (hasRespOfficeFilter)
                {
                    return (!(await _authService.AuthorizeAsync(User, respOffice, PatentAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded);
                          
                }
                return (!(await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.LimitedRead)).Succeeded);
            }
            else if (systemType == SystemTypeCode.Trademark || systemType == SystemTypeCode.TrademarkLinks)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);

                if (hasRespOfficeFilter)
                {
                    return (!(await _authService.AuthorizeAsync(User, respOffice, TrademarkAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded);

                }
                return (!(await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.LimitedRead)).Succeeded);
            }
            else if (systemType == SystemTypeCode.GeneralMatter)
            {
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.GeneralMatter);

                if (hasRespOfficeFilter)
                {
                    return (!(await _authService.AuthorizeAsync(User, respOffice, GeneralMatterAuthorizationPolicy.LimitedReadByRespOffice)).Succeeded);

                }
                return (!(await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.LimitedRead)).Succeeded);
            }
            else if (systemType == SystemTypeCode.DMS)
            {
                //return (!(await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.LimitedRead)).Succeeded); //no limitedread in DMS
                return (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.CanAccessSystem)).Succeeded;
            }
            return false;

        }

        private string GetSystemTypes(QuickDocketDefaultSettingsViewModel viewModel)
        {
            var systemTypes = "";
            
            if (viewModel.Patent != null)
            {
                systemTypes = systemTypes + $"{SystemTypeCode.Patent}|";
            }

            if (viewModel.PTOActions != null)
            {
                systemTypes = systemTypes + $"{SystemTypeCode.PTOActions}|";
            }

            if (viewModel.Trademark != null)
            {
                systemTypes = systemTypes + $"{SystemTypeCode.Trademark}|";
            }
            

            if (viewModel.TrademarkLinks != null)
            {
                systemTypes = systemTypes + $"{SystemTypeCode.TrademarkLinks}|";
            }

            if (viewModel.GeneralMatter != null)
            {
                systemTypes = systemTypes + $"{SystemTypeCode.GeneralMatter}|";
            }

            if (viewModel.DMS != null)
            {
                systemTypes = systemTypes + $"{SystemTypeCode.DMS}|";
            }

            if (viewModel.AMS != null)
            {
                systemTypes = systemTypes + $"{SystemTypeCode.AMS}|";
            }

            if (string.IsNullOrWhiteSpace(systemTypes))
            {
                return string.Empty;
            }
            else
            {
                return systemTypes.Substring(0, systemTypes.Length - 1);
            }
        }

        private void AddSystemTypeCriteria(QuickDocketSearchCriteriaViewModel criteria)
        {
            var systemTypes = $"|{criteria.SystemTypes}|"; 

            if (systemTypes.Contains($"|{SystemTypeCode.Patent}|"))
            {
                criteria.Patent = SystemTypeCode.Patent;
            }

            if (systemTypes.Contains($"|{SystemTypeCode.PTOActions}|"))
            {
                criteria.PTOActions = SystemTypeCode.PTOActions;
            }

            if (systemTypes.Contains($"|{SystemTypeCode.Trademark}|"))
            {
                criteria.Trademark = SystemTypeCode.Trademark;
            }

            if (systemTypes.Contains($"|{SystemTypeCode.TrademarkLinks}|"))
            {
                criteria.TrademarkLinks = SystemTypeCode.TrademarkLinks;
            }

            if (systemTypes.Contains($"|{SystemTypeCode.GeneralMatter}|"))
            {
                criteria.GeneralMatter = SystemTypeCode.GeneralMatter;
            }

            if (systemTypes.Contains($"|{SystemTypeCode.DMS}|"))
            {
                criteria.DMS = SystemTypeCode.DMS;
            }

            if (systemTypes.Contains($"|{SystemTypeCode.AMS}|"))
            {
                criteria.AMS = SystemTypeCode.AMS;
            }
        }
        #region SaveRemarks
        private async Task<IActionResult> SavePatDueDateRemarks(QuickDocketDTO viewModel)
        {
            var patDueDate = new PatDueDate { DDId = viewModel.DDId, Remarks = viewModel.DueDateRemarks, tStamp = viewModel.tStamp };
            if (patDueDate.DDId > 0)
            {
                  UpdateEntityStamps(patDueDate, patDueDate.DDId);
                  await _quickDocketService.UpdatePatDueDateRemarks(patDueDate);
                  return Json(patDueDate.tStamp);
            }
            return new NoRecordFoundResult();
        }

        private async Task<IActionResult> SavePatActionDueRemarks(QuickDocketDTO viewModel)
        {
            var patActionDue = new PatActionDue { ActId = viewModel.ActId, Remarks = viewModel.ActionDueRemarks, tStamp = viewModel.tStamp };
            if (patActionDue.ActId > 0)
            {
                UpdateEntityStamps(patActionDue, patActionDue.ActId);
                await _quickDocketService.UpdatePatDueRemarks(patActionDue);
                return Json(patActionDue.tStamp);
            }
            return new NoRecordFoundResult();
        }

        private async Task<IActionResult> SaveTmkDueDateRemarks(QuickDocketDTO viewModel)
        {
            var tmkDueDate = new TmkDueDate { DDId = viewModel.DDId, Remarks = viewModel.DueDateRemarks, tStamp = viewModel.tStamp };
            if (tmkDueDate != null)
            {
                UpdateEntityStamps(tmkDueDate, tmkDueDate.DDId);
                await _quickDocketService.UpdateTmkDueDateRemarks(tmkDueDate);
                return Json(tmkDueDate.tStamp);
            }
            return new NoRecordFoundResult();
        }

        private async Task<IActionResult> SaveTmkActionDueRemarks(QuickDocketDTO viewModel)
        {
            var tmkActionDue = new TmkActionDue { ActId = viewModel.ActId, Remarks = viewModel.ActionDueRemarks, tStamp = viewModel.tStamp };
            if (tmkActionDue.ActId > 0)
            {
                UpdateEntityStamps(tmkActionDue, tmkActionDue.ActId);
                await _quickDocketService.UpdateTmkDueRemarks(tmkActionDue);
                return Json(tmkActionDue.tStamp);
            }
            return new NoRecordFoundResult();
        }

        private async Task<IActionResult> SaveGMDueDateRemarks(QuickDocketDTO viewModel)
        {
            var gmDueDate = new GMDueDate { DDId = viewModel.DDId, Remarks = viewModel.DueDateRemarks, tStamp = viewModel.tStamp };
            if (gmDueDate != null)
            {
                UpdateEntityStamps(gmDueDate, gmDueDate.DDId);
                await _quickDocketService.UpdateGMDueDateRemarks(gmDueDate);
                return Json(gmDueDate.tStamp);
            }
            return new NoRecordFoundResult();
        }

        private async Task<IActionResult> SaveGMActionDueRemarks(QuickDocketDTO viewModel)
        {
            var gmActionDue = new GMActionDue { ActId = viewModel.ActId, Remarks = viewModel.ActionDueRemarks, tStamp = viewModel.tStamp };
            if (gmActionDue.ActId > 0)
            {
                UpdateEntityStamps(gmActionDue, gmActionDue.ActId);
                await _quickDocketService.UpdateGMDueRemarks(gmActionDue);
                return Json(gmActionDue.tStamp);
            }
            return new NoRecordFoundResult();
        }

        private async Task<IActionResult> SaveDMSDueDateRemarks(QuickDocketDTO viewModel)
        {
            var dmsDueDate = new DMSDueDate { DDId = viewModel.DDId, Remarks = viewModel.DueDateRemarks, tStamp = viewModel.tStamp };
            if (dmsDueDate != null)
            {
                UpdateEntityStamps(dmsDueDate, dmsDueDate.DDId);
                await _quickDocketService.UpdateDMSDueDateRemarks(dmsDueDate);
                return Json(dmsDueDate.tStamp);
            }
            return new NoRecordFoundResult();
        }

        private async Task<IActionResult> SaveDMSActionDueRemarks(QuickDocketDTO viewModel)
        {
            var dmsActionDue = new DMSActionDue { ActId = viewModel.ActId, Remarks = viewModel.ActionDueRemarks, tStamp = viewModel.tStamp };
            if (dmsActionDue.ActId > 0)
            {
                UpdateEntityStamps(dmsActionDue, dmsActionDue.ActId);
                await _quickDocketService.UpdateDMSDueRemarks(dmsActionDue);
                return Json(dmsActionDue.tStamp);
            }
            return new NoRecordFoundResult();
        }
        #endregion

        #region SaveDateTaken
        private async Task<IActionResult> SavePatDateTaken(QuickDocketDTO viewModel)
        {
            if (!string.IsNullOrEmpty(viewModel.Country))
            {
                var patDueDate = new PatDueDate { DDId = viewModel.DDId, DateTaken = viewModel.DateTaken, tStamp = viewModel.ddTStamp };
                if (patDueDate.DDId > 0)
                {
                    UpdateEntityStamps(patDueDate, patDueDate.DDId);
                    await _quickDocketService.UpdatePatDateTaken(patDueDate);
                    return Json(patDueDate.tStamp);
                }
            }
            else {
                var patDueDate = new PatDueDateInv { DDId = viewModel.DDId, DateTaken = viewModel.DateTaken, tStamp = viewModel.ddTStamp };
                if (patDueDate.DDId > 0)
                {
                    UpdateEntityStamps(patDueDate, patDueDate.DDId);
                    await _quickDocketService.UpdatePatDateTakenInv(patDueDate);
                    return Json(patDueDate.tStamp);
                }
            }
            return new NoRecordFoundResult();
        }

        private async Task<IActionResult> SaveTmkDateTaken(QuickDocketDTO viewModel)
        {
            var tmkDueDate = new TmkDueDate { DDId = viewModel.DDId, DateTaken = viewModel.DateTaken, tStamp = viewModel.ddTStamp };
            if (tmkDueDate != null)
            {
                UpdateEntityStamps(tmkDueDate, tmkDueDate.DDId);
                await _quickDocketService.UpdateTmkDateTaken(tmkDueDate);
                return Json(tmkDueDate.tStamp);
            }
            return new NoRecordFoundResult();
        }


        private async Task<IActionResult> SaveGMDateTaken(QuickDocketDTO viewModel)
        {
            var gmDueDate = new GMDueDate { DDId = viewModel.DDId, DateTaken = viewModel.DateTaken, tStamp = viewModel.ddTStamp };
            if (gmDueDate != null)
            {
                UpdateEntityStamps(gmDueDate, gmDueDate.DDId);
                await _quickDocketService.UpdateGMDateTaken(gmDueDate);
                return Json(gmDueDate.tStamp);
            }
            return new NoRecordFoundResult();
        }


        private async Task<IActionResult> SaveDMSDateTaken(QuickDocketDTO viewModel)
        {
            var dmsDueDate = new DMSDueDate { DDId = viewModel.DDId, DateTaken = viewModel.DateTaken, tStamp = viewModel.ddTStamp };
            if (dmsDueDate != null)
            {
                UpdateEntityStamps(dmsDueDate, dmsDueDate.DDId);
                await _quickDocketService.UpdateDMSDateTaken(dmsDueDate);
                return Json(dmsDueDate.tStamp);
            }
            return new NoRecordFoundResult();
        }
        #endregion

        private async Task UpdateDefaultPageSettings(QuickDocketDefaultSettingsViewModel defaultSettings)
        {
            var user = await _userManager.GetUserAsync(User);
            var setting = await _quickDocketService.GetSettingByNameAsync("DefaultPage");

            var userSetting = new CPiUserSetting();
            var settings = await GenerateDefaultPageSettings(defaultSettings.IsDefaultPage);

            var defaultPage = User.GetDefaultPage();
            if (defaultPage != null)
            {
                userSetting = await _quickDocketService.GetUserSettingsAsync(user.Id, setting.Id);
                userSetting.Settings = settings;
                await _quickDocketService.UpdateUserSettingsAsync(userSetting);
            }
            else
            {
                userSetting.UserId = user.Id;
                userSetting.SettingId = setting.Id;
                userSetting.Settings = settings;
                await _quickDocketService.AddUserSettingsAsync(userSetting);
            }
        }

        private async Task<string> GenerateDefaultPageSettings(bool isDefaultPage)
        {
            var defaultPage = new CPiDefaultPage();
            string settings = string.Empty;

            if (isDefaultPage)
            {
                defaultPage = await _quickDocketService.GetDefaultPageByNameAsync("Quick Docket");
                settings = JsonConvert.SerializeObject(new { DefaultPageId = defaultPage.Id });
            }
            else
            {
                // todo: refactor needed. temporarily assign Patent as default page.
                defaultPage = await _quickDocketService.GetDefaultPageByNameAsync("Patent");
                settings = JsonConvert.SerializeObject(new { DefaultPageId = defaultPage.Id });
            }

            return settings;
        }

        private string GetFilterAttorneys(QuickDocketDefaultSettingsViewModel viewModel)
        {
            var filterAttorneys = "";

            if (viewModel.AttorneyFilter1 != null)
            {
                filterAttorneys = filterAttorneys + viewModel.AttorneyFilter1 + "|";
            }

            if (viewModel.AttorneyFilter2 != null)
            {
                filterAttorneys = filterAttorneys + viewModel.AttorneyFilter2 + "|";
            }

            if (viewModel.AttorneyFilter3 != null)
            {
                filterAttorneys = filterAttorneys + viewModel.AttorneyFilter3 + "|";
            }

            if (viewModel.AttorneyFilter4 != null)
            {
                filterAttorneys = filterAttorneys + viewModel.AttorneyFilter4 + "|";
            }

            if (viewModel.AttorneyFilter5 != null)
            {
                filterAttorneys = filterAttorneys + viewModel.AttorneyFilter5 + "|";
            }

            if (viewModel.AttorneyFilterR != null)
            {
                filterAttorneys = filterAttorneys + viewModel.AttorneyFilterR + "|";
            }

            if (viewModel.AttorneyFilterD != null)
            {
                filterAttorneys = filterAttorneys + viewModel.AttorneyFilterD + "|";
            }

            if (string.IsNullOrWhiteSpace(filterAttorneys))
            {
                return string.Empty;
            }
            else
            {
                return filterAttorneys.Substring(0, filterAttorneys.Length - 1);
            }
        }

        private async Task ApplyDeDocketLogic(DueDateDeDocket viewModel) {

            if (viewModel.DeDocketId == 0)
            {
                viewModel.InstructedBy = viewModel.UpdatedBy;
                viewModel.InstructionDate = viewModel.LastUpdate;
                if (viewModel.InstructionCompleted)
                {
                    viewModel.CompletedBy = viewModel.UpdatedBy;
                    viewModel.CompletedDate = viewModel.LastUpdate;
                }
                viewModel.HasNewInstruction = true;
            }
            else {
                var existing = new DueDateDeDocket();
                if (viewModel.System == SystemTypeCode.Patent)
                    existing = await _quickDocketService.PatDueDateDeDockets.FirstOrDefaultAsync(ddk=>ddk.DeDocketId== viewModel.DeDocketId);
                
                else if (viewModel.System == SystemTypeCode.Trademark)
                    existing = await _quickDocketService.TmkDueDateDeDockets.FirstOrDefaultAsync(ddk => ddk.DeDocketId == viewModel.DeDocketId);

                else
                    existing = await _quickDocketService.GMDueDateDeDockets.FirstOrDefaultAsync(ddk => ddk.DeDocketId == viewModel.DeDocketId);

                if (existing != null)
                {
                    viewModel.CreatedBy = existing.CreatedBy;
                    viewModel.DateCreated = existing.DateCreated;

                    if (viewModel.Instruction != existing.Instruction)
                    {
                        viewModel.InstructedBy = viewModel.UpdatedBy;
                        viewModel.InstructionDate = viewModel.LastUpdate;
                        viewModel.HasNewInstruction = true;
                    }
                    else {
                        viewModel.InstructedBy = existing.InstructedBy;
                        viewModel.InstructionDate = existing.InstructionDate;
                    }

                    if (viewModel.InstructionCompleted && !existing.InstructionCompleted)
                    {
                        viewModel.CompletedBy = viewModel.UpdatedBy;
                        viewModel.CompletedDate = viewModel.LastUpdate;
                    }
                }
            }
        }

        private async Task<IActionResult> SavePatDueDateDeDocket(PatDueDateDeDocket viewModel)
        {
            await _quickDocketService.UpdatePatDueDateDeDocket(viewModel);
            viewModel.CompletedDesc = viewModel.InstructionCompleted ? _localizer["Yes"] : _localizer["No"];

            var result = new QuickDocketDeDocketViewModel
            {
                DeDocketId=viewModel.DeDocketId,
                tStamp=viewModel.tStamp,
                Instruction=viewModel.Instruction,
                Remarks=viewModel.Remarks,
                InstructedBy=viewModel.InstructedBy,
                InstructionDate=viewModel.InstructionDate,
                CompletedDesc=viewModel.CompletedDesc
            };

            var settings = await _patSettings.GetSetting();
            if (settings.IsWorkflowOn && viewModel.HasNewInstruction)
            {
                var emailUrl = Url.Action("EmailDueDateDedocket", "ActionDue",new {area="Patent"});
                var actionDues = new List<ActionDueViewModel>();
                var actionDue = new ActionDueViewModel {
                    ActId=(int)viewModel.ActId,
                    Instruction=viewModel.Instruction,
                    DeDocketId = viewModel.DeDocketId

                };
                actionDues.Add(actionDue);
                var emailWorkflows = await _patActionDueViewModelService.NewDedocketInstructionWorkflow(actionDues, emailUrl);
                result.emailWorkflows = emailWorkflows;
                return Json(result);
            }

            return Json(result); 
        }

        private async Task<IActionResult> SaveTmkDueDateDeDocket(TmkDueDateDeDocket viewModel)
        {
            await _quickDocketService.UpdateTmkDueDateDeDocket(viewModel);
            viewModel.CompletedDesc = viewModel.InstructionCompleted ? _localizer["Yes"] : _localizer["No"];
            var result = new QuickDocketDeDocketViewModel
            {
                DeDocketId = viewModel.DeDocketId,
                tStamp = viewModel.tStamp,
                Instruction = viewModel.Instruction,
                Remarks = viewModel.Remarks,
                InstructedBy = viewModel.InstructedBy,
                InstructionDate = viewModel.InstructionDate,
                CompletedDesc = viewModel.CompletedDesc
            };

            var settings = await _tmkSettings.GetSetting();
            if (settings.IsWorkflowOn && viewModel.HasNewInstruction)
            {
                var emailUrl = Url.Action("EmailDueDateDedocket", "ActionDue", new { area = "Trademark" });
                var actionDues = new List<ActionDueViewModel>();
                var actionDue = new ActionDueViewModel
                {
                    ActId = (int)viewModel.ActId,
                    Instruction = viewModel.Instruction,
                    DeDocketId = viewModel.DeDocketId

                };
                actionDues.Add(actionDue);
                var emailWorkflows = await _tmkActionDueViewModelService.NewDedocketInstructionWorkflow(actionDues, emailUrl);
                result.emailWorkflows = emailWorkflows;
                return Json(result);
            }

            return Json(result);
        }

        private async Task<IActionResult> SaveGMDueDateDeDocket(GMDueDateDeDocket viewModel)
        {
            await _quickDocketService.UpdateGMDueDateDeDocket(viewModel);
            viewModel.CompletedDesc = viewModel.InstructionCompleted ? _localizer["Yes"] : _localizer["No"];
            var result = new QuickDocketDeDocketViewModel
            {
                DeDocketId = viewModel.DeDocketId,
                tStamp = viewModel.tStamp,
                Instruction = viewModel.Instruction,
                Remarks = viewModel.Remarks,
                InstructedBy = viewModel.InstructedBy,
                InstructionDate = viewModel.InstructionDate,
                CompletedDesc = viewModel.CompletedDesc
            };

            var settings = await _gmSettings.GetSetting();
            if (settings.IsWorkflowOn && viewModel.HasNewInstruction)
            {
                var emailUrl = Url.Action("EmailDueDateDedocket", "ActionDue", new { area = "GeneralMatter" });
                var actionDues = new List<ActionDueViewModel>();
                var actionDue = new ActionDueViewModel
                {
                    ActId = (int)viewModel.ActId,
                    Instruction = viewModel.Instruction,
                    DeDocketId = viewModel.DeDocketId

                };
                actionDues.Add(actionDue);
                var emailWorkflows = await _gmActionDueViewModelService.NewDedocketInstructionWorkflow(actionDues, emailUrl);
                result.emailWorkflows = emailWorkflows;
                return Json(result);
            }

            return Json(result);
        }

        private string buildStringForICS(List<QuickDocketSchedulerViewModel> list)
        {
            var dateFormat = "yyyyMMddTHHmmss";
            string[] calendarStart = { "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Computer Packages Inc//CPI Calendar//EN", "METHOD:PUBLISH"};
            var calendarContent = new string[8];
            var calendarBuilder = new StringBuilder();
            
            calendarBuilder.Append(string.Join(Environment.NewLine, calendarStart));
            calendarBuilder.Append(Environment.NewLine);

            foreach (var item in list)
            {
                var calendarDate = System.Convert.ToDateTime(item.DueDate);
                var dateString = calendarDate.ToString(dateFormat);

                calendarContent[0] = "BEGIN:VEVENT";
                calendarContent[1] = "DTSTART:" + dateString;
                calendarContent[2] = "DTEND:" + calendarDate.AddDays(1).ToString(dateFormat);
                calendarContent[3] = "DTSTAMP:" + DateTime.Now.ToString(dateFormat);
                calendarContent[4] = "UID:" + Guid.NewGuid().ToString();
                calendarContent[5] = "SUMMARY:" + item.Title;
                //calendarContent[6] = "DESCRIPTION:";
                calendarContent[6] = "DESCRIPTION:" + item.RecordTitle;
                calendarContent[7] = "END:VEVENT";

                calendarBuilder.Append(string.Join(Environment.NewLine, calendarContent));
                calendarBuilder.Append(Environment.NewLine);
            }
            calendarBuilder.Append("END:VCALENDAR");
            calendarBuilder.Append(Environment.NewLine);
            return calendarBuilder.ToString();
        }

        public IActionResult DelegateDueDate(string system, int actId, int ddId)
        {
            if (system == "T")
                return RedirectToAction("DelegateDueDate", "ActionDue", new { area = "Trademark", actId = actId, ddId = ddId});
            else if (system == "G")
                return RedirectToAction("DelegateDueDate", "ActionDue", new { area = "GeneralMatter", actId = actId, ddId = ddId });
            else
                return RedirectToAction("DelegateDueDate", "ActionDue", new { area = "Patent", actId = actId, ddId = ddId });
        }

        public IActionResult SchedulerEvents(QuickDocketSearchCriteriaViewModel searchCriteria)
        {
            if (ModelState.IsValid)
            {
                var model = _QuickDocketDTOService.GetQuickDocketScheduler(searchCriteria);
                return PartialView("_SchedulerEvents", model);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        protected async Task SaveUploadedDocument(IFormFile formFile, string fileName, int parentId, string systemTypeCode)
        {
            var systemType = QuickEmailHelper.GetSystem(systemTypeCode);
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.DeDocket);
            await _documentStorage.SaveFile(formFile, fullPath, new DocumentStorageHeader
            {
                SystemType = systemTypeCode,                 // global search consistency
                ScreenCode = ScreenCode.Action,
                ParentId = parentId.ToString(),
                DocumentType = DocumentLogType.ImageDoc
            });
        }
    }


}