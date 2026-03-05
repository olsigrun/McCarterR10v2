using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Microsoft.Extensions.Options;
using OpenIddict.Validation.AspNetCore;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.FormExtract;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Shared;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Services;
using R10.Web.Services.DocumentStorage;
using R10.Web.Services.FormExtract;
using R10.Web.Services.SharePoint;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using static R10.Web.Helpers.ImageHelper;


namespace R10.Web.Areas.Shared.Controllers
{
    [Area("Shared"), Authorize(AuthenticationSchemes = AuthSchemes, Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class FormIFWController : BaseController
    {
        private readonly AzureFormRecognizer _azureFormRecognizer;
        private readonly IFormIFWService _ifwService;
        private readonly IRTSService _rtsService;
        private readonly ICountryApplicationService _ctryAppService;
        private readonly IDueDateService<PatActionDue, PatDueDate> _dueDateService;
        private readonly IParentEntityService<PatActionType, PatActionParameter> _actionTypeService;

        private readonly IFormIFWViewModelService _ifwViewModelService;
        private readonly IFormExtractViewModelService _formExtractViewModelService;
        private readonly IDocumentStorage _documentStorage;
        private readonly IDocumentPermission _documentPermission;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IAuthorizationService _authService;
        private readonly ISystemSettings<PatSetting> _settings;

        private readonly GraphSettings _graphSettings;
        private readonly ISharePointService _sharePointService;

        private const string AuthSchemes = "Identity.Application" + "," + OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme;

        public FormIFWController(
                    AzureFormRecognizer azureFormRecognizer, 
                    IFormIFWService ifwService, 
                    IRTSService rtsService,
                    ICountryApplicationService ctryAppService,
                    IDueDateService<PatActionDue, PatDueDate> dueDateService,
                    IParentEntityService<PatActionType, PatActionParameter> actionTypeService,
                    IFormIFWViewModelService ifwViewModelService, 
                    IFormExtractViewModelService formExtractViewModelService,
                    IDocumentStorage documentStorage,
                    IDocumentPermission documentPermission,
                    IStringLocalizer<SharedResource> localizer,
                    IAuthorizationService authService,
                    ISystemSettings<PatSetting> settings,
                    ISharePointService sharePointService,
                    IOptions<GraphSettings> graphSettings)
        {
            _azureFormRecognizer = azureFormRecognizer;
            _ifwService = ifwService;
            _rtsService = rtsService;
            _ctryAppService = ctryAppService;
            _dueDateService = dueDateService;
            _actionTypeService = actionTypeService;

            _ifwViewModelService = ifwViewModelService;
            _formExtractViewModelService = formExtractViewModelService;

            _documentStorage = documentStorage;
            _documentPermission = documentPermission;
            _localizer = localizer;
            _authService = authService;
            _settings = settings;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
        }

        [HttpPost]
        public async Task<IActionResult> IFWMassExtract()
        {
            var settings = await _settings.GetSetting();

            //if (!settings.IsCognitiveSearchOn) //same CPI client module package
            //    return Ok();

            var hasIDSAutoDocket = await _settings.GetValue<bool>("RTS", "HasPAIR_IDS_Download");
            var idsCitedByExaminerDesc = await _settings.GetValue<string>("RTS", "IFWReferencesFromExaminerDesc");

            var ifws = await _rtsService.RTSSearchApplicableIFWs
                                  .Where(r => r.FormIFWDocType.IsEnabled && r.FormIFWDocType.FormIFWFormType.IsEnabled && r.AIParseDate == null)
                                  .Include(r=> r.RTSSearch)
                                  .Include(r=>r.FormIFWDocType).ThenInclude(d=> d.FormIFWActMaps)
                                  .OrderBy(r => r.PLAppID).ThenByDescending(r => r.OrderOfEntry)
                                  .ToListAsync();
            var userName = "PO";

            foreach (var ifw in ifws) {
                var fileName = settings.IsSharePointIntegrationOn ? ifw.DocName : ifw.FileName;
                var scanPages = ifw.FormIFWDocType.ScanPages;

                if (hasIDSAutoDocket && ifw.Description.ToLower() == idsCitedByExaminerDesc.ToLower())
                {
                    //parse it by page
                    for (int i = 0; i < ifw.NoPages; i++)
                    {
                        var tempFilePath = await CreateTempFile(ifw.RTSSearch.PMSAppId, fileName, ifw.PageStart + i, 1, scanPages);
                        if (!string.IsNullOrEmpty(tempFilePath))
                        {
                            var modelId = ifw.FormIFWDocType.ModelId;
                            var scanPageList = ScanPagesToList(scanPages, 1);
                            var extractedData = await _azureFormRecognizer.AnalyzeFormFile(modelId, tempFilePath, scanPageList);

                            // save analysis result
                            await _ifwService.SaveExtractedData(ifw.IFWId, ifw.DocTypeId, extractedData, userName, false);
                        }
                    }
                    await _ifwService.GenIFWIDSRecords(ifw.IFWId, userName);
                }
                else
                {
                    var tempFilePath = await CreateTempFile(ifw.RTSSearch.PMSAppId, fileName, ifw.PageStart, ifw.NoPages, scanPages);
                    if (!string.IsNullOrEmpty(tempFilePath))
                    {

                        // analyze
                        var modelId = ifw.FormIFWDocType.ModelId;
                        var scanPageList = ScanPagesToList(scanPages, ifw.NoPages);

                        var extractedData = await _azureFormRecognizer.AnalyzeFormFile(modelId, tempFilePath, scanPageList);

                        // save analysis result
                        await _ifwService.SaveExtractedData(ifw.IFWId, ifw.DocTypeId, extractedData, userName);

                        //generate actions
                        if (ifw.FormIFWDocType.FormIFWActMaps != null && ifw.FormIFWDocType.FormIFWActMaps.Any(m => m.IsGenAction))
                        {
                            await _ifwService.GenIFWAct(ifw.IFWId, userName);
                        }
                    }
                }
                
            }
            return Ok();
        }

        // search results
        public IActionResult SearchRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var ifws = _rtsService.RTSSearchIFWs.Where(r => r.FormIFWDocType.IsEnabled && r.FormIFWDocType.FormIFWFormType.IsEnabled);
            ifws = _ifwViewModelService.AddCriteria(ifws, mainSearchFilters);

            var result = ifws.ProjectTo<FormIFWResultsViewModel>().ToList();
            result.ForEach(r => {
                r.WasParsed = r.AIParseDate != null;
                r.WasActGen = r.AIActionGenDate != null;
            });
            return Json(result.ToDataSourceResult(request));
        }

        // detail for record selected in searh result grid
        public async Task<IActionResult> GetIFWDetailView(string formType, int ifwId)                // don't make async to avoid concurrency issues
        {
            var view = await _ifwViewModelService.GetDetailViewAsync(formType);
            if (string.IsNullOrEmpty(view) || view == "_EmptyView")
            {
                return PartialView("_EmptyView", _localizer["Sorry, the search form for this screen is missing."]);
            }
            var ifw = _rtsService.RTSSearchIFWs.Where(i => i.IFWId == ifwId);
            var model = ifw.ProjectTo<FormIFWDetailViewModel>().FirstOrDefault();

            return PartialView($"../FormExtract/{view}", model);
        }

        #region Extract Data Tab
        public IActionResult ExtractedDataRead([DataSourceRequest] DataSourceRequest request, int ifwId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            // refresh UsageId in extracted data
            _ifwService.UpdateExtractedDataUsageId();

            var model = _ifwService.FormIFWDataExtracts.Where(d => d.IFWId == ifwId)
                            .OrderBy(e => e.FormIFWFieldUsage.EntryOrder)
                            .Select(e => new FormDataViewModel { FieldName = e.FieldName, FieldLabel = e.FormIFWFieldUsage.FieldLabel, FieldData = e.FieldData, Confidence = e.Confidence })
                            .ToList();

            return Json(model.ToDataSourceResult(request));

        }

        // extract IFW form data
        //public async Task<IActionResult> ExtractActionFormData(int plAppId, int ifwId, int docTypeId, string fileName, int pageStart, int noPages, string scanPages)
        //{
        //    if (!await _documentPermission.HasPermission(User, "Patent", ScreenCode.RTS, plAppId, fileName, CPiSavedFileType.Image))
        //        return BadRequest(_localizer["File not found."]);


        //    // create temp file
        //    var tempFilePath = await CreateTempFile(fileName, pageStart, noPages, scanPages);
        //    if (string.IsNullOrEmpty(tempFilePath))
        //        return BadRequest(_localizer["File not found."]);

        //    // analyze
        //    var modelId = await _rtsService.RTSSearchIFWs.Where(i => i.IFWId == ifwId).Select(i => i.FormIFWDocType.ModelId).FirstOrDefaultAsync();
        //    var scanPageList = ScanPagesToList(scanPages, noPages);
        //    var extractedData = await _azureFormRecognizer.AnalyzeFormFile(modelId, tempFilePath, scanPageList);

        //    // save analysis result
        //    await _ifwService.SaveExtractedData(ifwId, docTypeId, extractedData, User.GetUserName());

        //    return Ok();
        //}

        public async Task<IActionResult> UpdateAIInclude (int ifwId, bool aiInclude)
        {
            await _ifwService.UpdateAIInclude(ifwId, aiInclude);
            return Ok();
        }
        #endregion

        #region Action Tab (OLD mapping)
        // return IFW action view
        public async Task<IActionResult> GetActionMapView(int ifwId, int docTypeId)
        {
            var model = new FormIFWActionViewModel()
            {
                IFWId = ifwId,
                DocTypeId = docTypeId,
                ActionDue = await _ifwService.GetIFWActionDue(ifwId)
            };

            return PartialView("../FormExtract/_DetailIFWActionMap", model);
        }

        public IActionResult GetActionMapEditView(int docTypeId)
        {
            return PartialView("../FormExtract/_DetailIFWActionMapEdit", docTypeId);
        }

        // IFW action mapping read
        public async Task<IActionResult> IFWActionMapRead([DataSourceRequest] DataSourceRequest request, int docTypeId, DateTime? dueDate = null)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var result = await _ifwService.FormIFWActionMaps.Where(m => m.DocTypeId == docTypeId).ToListAsync();
            if (dueDate != null)
            {
                var dueDateVal = (DateTime)dueDate;
                // compute mapping table due dates
                result.ForEach(r => {
                    var newDueDate = dueDateVal.AddDays(r.Dy).AddMonths(r.Mo).AddYears(r.Yr);
                    r.DueDate = newDueDate;
                });
            }
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> IFWActionMapUpdate([DataSourceRequest] DataSourceRequest request, int mapId)
        {
            var model = await _ifwViewModelService.CreateActionMapEditorViewModel(0, mapId);
            return PartialView("../FormExtract/_DetailIFWActionMapEditor", model);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> IFWActionMapAdd([DataSourceRequest] DataSourceRequest request, int docTypeId)
        {
            var model = await _ifwViewModelService.CreateActionMapEditorViewModel(docTypeId, 0);
            return PartialView("../FormExtract/_DetailIFWActionMapEditor", model);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> IFWActionMapDelete([Bind(Prefix = "deleted")] FormIFWActionMap deleted)
        {
            if (deleted.MapId > 0)
            {
                await _ifwService.UpdateActionMap(User.GetUserName(), new List<FormIFWActionMap>(), new List<FormIFWActionMap>(), new List<FormIFWActionMap>() { deleted });
                return Ok(new { success = _localizer["Action Map has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> IFWActionMapSave(FormIFWActionMap model)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            UpdateEntityStamps(model, model.MapId);
            if (model.MapId > 0)
                await _ifwService.UpdateActionMap(User.GetUserName(), new List<FormIFWActionMap>(), new List<FormIFWActionMap>() { model }, new List<FormIFWActionMap>());
            else
                await _ifwService.UpdateActionMap(User.GetUserName(), new List<FormIFWActionMap>() { model }, new List<FormIFWActionMap>(), new List<FormIFWActionMap>());

            var success = _localizer["Action Map has been saved successfully."].ToString();
            return Ok(new { success = success });

        }

        public async Task<IActionResult> PMSActionRead([DataSourceRequest] DataSourceRequest request, int ifwId, int daysRange = 5, bool outstandingOnly = false)
        {
            var ifwActionDue = await _ifwService.GetIFWActionDue(ifwId);
            var ifwDueDate = (DateTime)ifwActionDue.DueDate;

            var appId = _rtsService.RTSSearchIFWs.Where(ifw => ifw.IFWId == ifwId).Select(ifw => ifw.RTSSearch.PMSAppId).FirstOrDefaultAsync().Result;

            var result = await _dueDateService.QueryableList
                                   .Where(d => d.PatActionDue.AppId == appId && (!outstandingOnly || d.DateTaken == null)
                                                && (d.DueDate >= ifwDueDate.AddDays(-daysRange) && d.DueDate <= ifwDueDate.AddDays(daysRange)))
                                   .Select(d => new FormPMSActionViewModel
                                   {
                                       ParentId = d.PatActionDue.AppId,
                                       ActId = d.PatActionDue.ActId,
                                       DDId = d.DDId,
                                       ActionType = d.PatActionDue.ActionType,
                                       ActionDue = d.ActionDue,
                                       DueDate = d.DueDate,
                                       DateTaken = d.DateTaken,
                                       Indicator = d.Indicator,
                                       IsEqualDueDate = d.DueDate == ifwDueDate
                                   })
                                   .ToListAsync();

            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GenIFWAction(int ifwId, string mapIds)
        {
            var result = await _ifwService.GenIFWAction(ifwId, mapIds, User.GetUserName());
            return Json(result);
        }
        #endregion

        #region Action Tab (NEW mapping)
        // return IFW action view (NEW)
        public async Task<IActionResult> GetActMapView(int ifwId, int docTypeId)
        {
            var model = new FormIFWActionViewModel()
            {
                IFWId = ifwId,
                DocTypeId = docTypeId,
                ActionDue = await _ifwService.GetIFWActionDue(ifwId)
            };

            if (model.ActionDue.TermMonth != null )
            {
                model.PMSActionType = _ifwService.FormIFWActMapsPat.FirstOrDefault(p => p.Term == model.ActionDue.TermMonth && p.FormIFWActMap.DocTypeId == docTypeId).PMSActionType;
                model.MapHdrId = _ifwService.FormIFWActMapsPat.FirstOrDefault(p => p.Term == model.ActionDue.TermMonth && p.FormIFWActMap.DocTypeId == docTypeId).MapHdrId;
            }

            return PartialView("../FormExtract/_DetailIFWActMap", model);
        }

        // IFW action mapping read
        public async Task<IActionResult> IFWActMapRead([DataSourceRequest] DataSourceRequest request, DateTime baseDate, int docTypeId, int? termMonth)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var dueDates = new List<FormIFWDueDateViewModel>();

            if (termMonth != null)
            {
                var term = (int)termMonth;
                var actionType = _ifwService.FormIFWActMapsPat.FirstOrDefault(p => p.Term == term && p.FormIFWActMap.DocTypeId == docTypeId).PMSActionType;

                dueDates = await _actionTypeService.ChildService.QueryableList.AsNoTracking().Where(p => p.ActionType.ActionType == actionType)
                                        .ProjectTo<FormIFWDueDateViewModel>().ToListAsync();
                // compute mapping table due dates
                dueDates.ForEach(r => {
                    var newDueDate = baseDate.AddDays(r.Dy).AddMonths(r.Mo).AddYears(r.Yr);
                    r.DueDate = newDueDate;
                });
            }

            return Json(dueDates.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GenIFWAct(int ifwId)
        {
            var result = await _ifwService.GenIFWAct(ifwId, User.GetUserName());
            return Json(result);
        }
        #endregion

        #region Other Info tab

        public async Task<IActionResult> GetOtherInfoView(int ifwId)
        {
            var pmsAppId = _rtsService.RTSSearchIFWs.Where(r => r.IFWId == ifwId).Select(r => r.RTSSearch.PMSAppId).FirstOrDefault();
            var remarks = await _ctryAppService.CountryApplications.Where(c => c.AppId == pmsAppId).Select(c => c.Remarks).FirstOrDefaultAsync();
            var model = new FormIFWOtherInfoViewModel()
            {
                IFWId = ifwId,
                AppId = pmsAppId,
                AppRemarks = remarks
            };

            return PartialView("../FormExtract/_DetailIFWOtherInfo", model);
        }

        // read extracted data for remarks
        public async Task<IActionResult> OtherInfoRead([DataSourceRequest] DataSourceRequest request, int ifwId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var result = await _ifwService.GetIFWActionRemarksData(ifwId);
            result.Each(itm => {
                if (string.IsNullOrEmpty(itm.FieldData))
                    itm.LabelAndData = "";
                else
                    itm.LabelAndData = _localizer[itm.FieldLabel].ToString() + ": " + itm.FieldData;
            });

            return Json(result.ToDataSourceResult(request));
        }

        // update remarks
        public async Task<IActionResult> UpdateAppRemarks (int appId, string newRemarks)
        {
            if(!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            var application = await _ctryAppService.GetById(appId);
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            var canModifyRemarks = hasRespOfficeFilter ? (await _authService.AuthorizeAsync(User, application.RespOffice, PatentAuthorizationPolicy.RemarksOnlyModifyByRespOffice)).Succeeded : (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.RemarksOnlyModify)).Succeeded;
            if (!canModifyRemarks) throw new NoRecordPermissionException();

            application.Remarks = newRemarks;
            UpdateEntityStamps(application, application.AppId);
            
            PatIDSRelatedCasesInfo idsInfo = null;

            var dateCreated = DateTime.Now;
            await _ctryAppService.UpdateCountryApplication(application, idsInfo, dateCreated);
            
            var updatedRemarks = await _ctryAppService.CountryApplications.Where(c => c.AppId == appId).Select(c => new { Remarks = c.Remarks }).FirstOrDefaultAsync();
            
            return Json(updatedRemarks);
        }

        #endregion

        #region Doc Preview Tab
        //public async Task<IActionResult> PreviewDocument(int plAppId, string fileName, int pageStart, int noPages)
        //{
        //    if (!await _documentPermission.HasPermission(User, "Patent", ScreenCode.RTS, plAppId, fileName, CPiSavedFileType.Image))
        //        return BadRequest(_localizer["File not found."]);

        //    // create temp file
        //    var tempFilePath = await CreateTempFile(fileName, pageStart, noPages);

        //    return RedirectToAction("GetTempFileDocumentViewer", "DocViewer", new { docFileName = tempFilePath });
        //}
        #endregion

        #region Helpers
        // extract pages from IFW pdf file, save and return file/path
        private async Task<string> CreateTempFile(int appId, string fileName, int pageStart, int noPages, string scanPages = "")
        {
            var file = new CPIFile();
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                var graphClient = _sharePointService.GetGraphClientByClientCredentials();
                var ctryApp = await _ctryAppService.GetById(appId);
                if (ctryApp != null)
                {
                    Stream stream = null;
                    if (settings.IsSharePointIntegrationByMetadataOn)
                    {
                        stream = await graphClient.DownloadSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, "", fileName);
                    }
                    else {
                        var recKey = SharePointViewModelService.BuildRecKey(ctryApp.CaseNumber, ctryApp.Country, ctryApp.SubCase);
                        var folders = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Application, recKey);
                        var path = string.Join("/", folders);
                        stream = await graphClient.DownloadSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, path, fileName);
                    }
                    
                    if (stream != null)
                    {
                        file.Stream = stream;
                        file.FileName = fileName;
                    }
                    else file = null;
                }
                else file = null;
            }
            else {
                file = await _documentStorage.GetFileStream("Patent", fileName, ImageHelper.CPiSavedFileType.Image);
            }
            
            if (file != null)
            {
                // extract applicable doc pages of the IFW to a temp file
                var folder = Path.Combine(Directory.GetCurrentDirectory(), @"UserFiles\Temporary Folder", User.GetUserName());
                if (!Directory.Exists(folder))
                    Directory.CreateDirectory(folder);
                var tempFilePath = Path.Combine(folder, file.FileName);

                ExtractPdfPages(file.Stream, tempFilePath, pageStart, noPages, scanPages);

                if (System.IO.File.Exists(tempFilePath))
                   return tempFilePath;

            }
            return null;
        }

        // extract IFW pdf file pages
        private void ExtractPdfPages(Stream fileStream, string tempFilePath, int pageStart, int noPages, string scanPages)
        {
            int[] extractPages = new int[noPages];
            for (var i = 0; i <= noPages - 1; i++)
            {
                extractPages[i] = pageStart + i;
            }

            if (scanPages.Length > 0)
            {
                var recognizerPages = RecognizerScanPages(extractPages, scanPages);
                Helper.ExtractPdfPage(fileStream, recognizerPages, tempFilePath);
            }
            else
            {
                Helper.ExtractPdfPage(fileStream, extractPages, tempFilePath);
            }
        }

        private int[] RecognizerScanPages(int[] pdfPages, string scanPages)
        {
            var pageList = new List<int>();
            int maxPage = pdfPages.Length;

            var aPages = scanPages.Split(",");
            for (int i = 0; i < aPages.Length; i++)
            {
                if (aPages[i].Contains("-"))
                {
                    var aSubPages = aPages[i].Split("-");
                    int first;
                    int second;
                    if (Int32.TryParse(aSubPages[0], out first) && Int32.TryParse(aSubPages[1], out second))
                    {
                        for (int j = first; j <= second && j >= 1 && j <= maxPage; j++)
                        {
                            pageList.Add(pdfPages[j - 1]);
                        }
                    }
                }
                else
                {
                    int num;
                    if (Int32.TryParse(aPages[i], out num))
                    {
                        if (num >= 1 && num <= maxPage)
                            pageList.Add(pdfPages[num - 1]);
                    }

                }
            }
            return pageList.ToArray();
        }

        // filters the pages to submit to Azure Form Recognizer
        private List<string> ScanPagesToList(string scanPages, int maxPage)
        {
            var pageList = new List<string>();

            var aPages = scanPages.Split(",");
            for (int i = 0; i < aPages.Length; i++)
            {
                if (aPages[i].Contains("-"))
                {
                    var aSubPages = aPages[i].Split("-");
                    int first;
                    int second;
                    if (Int32.TryParse(aSubPages[0], out first) && Int32.TryParse(aSubPages[1], out second))
                    {
                        for (int j = first; j <= second && j >= 1 && j <= maxPage; j++)
                        {
                            pageList.Add(j.ToString());
                        }
                    }
                }
                else
                {
                    int num;
                    if (Int32.TryParse(aPages[i], out num))
                    {
                        if (num >= 1 && num <= maxPage)
                            pageList.Add(num.ToString());
                    }

                }
            }
            return pageList;
        }

        #endregion

        #region Pick List
        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var applications = _ifwViewModelService.CtryAppsWithIFW;
            if (request.PageSize > 0)
            {
                if (string.IsNullOrEmpty(text))
                {
                    if (request.Filters.Any())
                    {
                        text = (string)((FilterDescriptor)request.Filters[0]).Value;
                    }
                }

                var list = QueryHelper.BuildQueryablePicklist(applications, property, text, filterType);
                request.Filters.Clear();
                var result = await list.ToDataSourceResultAsync(request);
                result.Data = (result.Data as List<string>).Select(d => new Dictionary<string, string> { { property, d } });
                return Json(result);
            }

            return Json(await QueryHelper.GetPicklistDataAsync(applications, property, text, filterType, requiredRelation));
        }

        public async Task<IActionResult> GetIFWFormTypeList(string property, string text, FilterType filterType)
        {
            var formTypes = _ifwService.FormIFWFormTypes;

            formTypes = formTypes.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<FormIFWFormType>(property);
            var list = await formTypes.OrderBy(orderBy).Where(f => f.IsEnabled).Select(f => new { FormType = f.FormType, FormName = f.FormName }).ToListAsync();

            return Json(list);
        }

        public async Task<IActionResult> GetIFWDocTypeList(string property, string text, FilterType filterType)
        {
            var docTypes = _ifwService.FormIFWDocTypes;

            docTypes = docTypes.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<FormIFWDocType>(property);
            var list = await docTypes.OrderBy(orderBy).Where(d => d.IsEnabled && d.FormIFWFormType.IsEnabled).Select(f => new { DocDesc = f.DocDesc }).ToListAsync();

            return Json(list);
        }

        public async Task<IActionResult> GetPicklistActionMap([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var applications = _ifwService.FormIFWActionMaps;
            if (request.PageSize > 0)
            {
                if (string.IsNullOrEmpty(text))
                {
                    if (request.Filters.Any())
                    {
                        text = (string)((FilterDescriptor)request.Filters[0]).Value;
                    }
                }

                var list = QueryHelper.BuildQueryablePicklist(applications, property, text, filterType);
                request.Filters.Clear();
                var result = await list.ToDataSourceResultAsync(request);
                result.Data = (result.Data as List<string>).Select(d => new Dictionary<string, string> { { property, d } });
                return Json(result);
            }

            return Json(await QueryHelper.GetPicklistDataAsync(applications, property, text, filterType, requiredRelation));
        }
        #endregion

    }
}

