using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Threading.Tasks;
using ActiveQueryBuilder.View.DatabaseSchemaView;
using ActiveQueryBuilder.Web.Server.Models;
using AutoMapper;
using ClosedXML.Excel;
using DocumentFormat.OpenXml.Wordprocessing;
using DocuSign.eSign.Model;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.StaticFiles;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Core.Services.Shared;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Services;
using R10.Web.Services.DocumentStorage;
using R10.Web.Services.SharePoint;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = IDSAuthorizationPolicy.CanAccessSystem)]
    public class PatIDSController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly ICountryApplicationService _applicationService;
        private readonly IPatIDSService _idsService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IStringLocalizer<IDSNonPatLiteratureExportViewModel> _nonPatLocalizer;
        private readonly IStringLocalizer<IDSRelatedCaseExportViewModel> _relatedCaseLocalizer;
        private readonly IViewModelService<PatIDSRelatedCaseCopyDTO> _viewModelService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly ExportHelper _exportHelper;
        private readonly IDocumentStorage _documentStorage;
        private readonly IRTSService _rtsService;
        private readonly IMapper _mapper;
        private readonly IDocumentService _docService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly ISharePointViewModelService _sharePointViewModelService;

        private const string _IDSRefSharePointFolder = "References";
        private const string _IDSNonPatSharePointFolder = "Non-Patent Literature";

        public PatIDSController(ICountryApplicationService applicationService, IPatIDSService idsService, 
            IStringLocalizer<SharedResource> localizer, IAuthorizationService authService, 
            IViewModelService<PatIDSRelatedCaseCopyDTO> viewModelService, 
            ISystemSettings<PatSetting> settings,
            IStringLocalizer<IDSNonPatLiteratureExportViewModel> nonPatLocalizer, IStringLocalizer<IDSRelatedCaseExportViewModel> relatedCaseLocalizer,
            ExportHelper exportHelper, IDocumentStorage documentStorage,IRTSService rtsService,
            IMapper mapper, IDocumentService docService, ISharePointService sharePointService, IOptions<GraphSettings> graphSettings,
            ISharePointViewModelService sharePointViewModelService)
        {
            _applicationService = applicationService;
            _idsService = idsService;
            _rtsService = rtsService;
            _localizer = localizer;
            _nonPatLocalizer = nonPatLocalizer;
            _relatedCaseLocalizer = relatedCaseLocalizer;
            _authService = authService;
            _viewModelService = viewModelService;
            _settings = settings;
            _exportHelper = exportHelper;
            _documentStorage = documentStorage;
            _mapper = mapper;
            _docService = docService;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
            _sharePointViewModelService = sharePointViewModelService;
        }

        public IActionResult GetIDSInfo(int appId, string idsMenuChoice)
        {
            if (idsMenuChoice == "References")
            {
                return RedirectToAction(nameof(GetReferences), new { appId = appId });
            }
            else
            {
                return RedirectToAction(nameof(GetNonPatLiteratures), new { appId = appId });
            }
        }

        public IActionResult GetIDSCopyScreen(int appId, string idsMenuChoice)
        {
            ViewBag.AppId = appId;
            if (idsMenuChoice == "References")
            {
                return PartialView("_ReferencesCopy");
            }
            else
            {
                return PartialView("_NonPatLiteratureCopy");
            }
        }

        public async Task<IActionResult> ExportToExcel(int appId, string idsMenuChoice)
        {
            if (idsMenuChoice == "References")
            {
                return await RelatedCasesExport(appId);
            }
            else
            {
                return await NonPatLiteratureExport(appId);
            }
        }

        public IActionResult PFSPickListTemplate(string numType)
        {
            string numberLabel;
            string dateLabel;
            switch (numType)
            {
                case "U":
                    numberLabel = "Publication No.";
                    dateLabel = "Publication Date";
                    break;

                default:
                    numberLabel = "Patent No.";
                    dateLabel = "Issue Date";
                    break;
            }

            ViewBag.NumberLabel = _localizer[numberLabel];
            ViewBag.DateLabel = _localizer[dateLabel];
            return PartialView("_IDSPFSPickList");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> FormatPFS([FromBody] RTSPFSSearchOutput data)
        {
            await _rtsService.FormatInpadocIDS(data.Country, data.CaseType, data.NumberType, data);
            return Json(data);
        }

        public async Task<IActionResult> ImportFromINPADOCSelection(int appId, string idsMenuChoice)
        {
            var appRecord = await _applicationService.GetById(appId);
            if (appRecord != null) {
                var numbersTried = new List<string>();

                for (int i = 0; i < 3; i++)
                {
                    var searchInput = new RTSPFSSearchInput { SearchCaseType = appRecord.CaseType, SearchCountry = appRecord.Country };
                    if (!string.IsNullOrEmpty(appRecord.PatNumber) && !numbersTried.Any(n=> n== WebLinksNumberType.PatRegNo))
                    {
                        searchInput.SearchDate = appRecord.IssDate;
                        searchInput.SearchNo = appRecord.PatNumber;
                        searchInput.SearchNumberType = WebLinksNumberType.PatRegNo;
                        numbersTried.Add(WebLinksNumberType.PatRegNo);
                    }
                    else if (!string.IsNullOrEmpty(appRecord.AppNumber) && !numbersTried.Any(n => n == WebLinksNumberType.AppNo))
                    {
                        searchInput.SearchDate = appRecord.FilDate;
                        searchInput.SearchNo = appRecord.AppNumber;
                        searchInput.SearchNumberType = WebLinksNumberType.AppNo;
                        numbersTried.Add(WebLinksNumberType.AppNo);
                    }
                    else if (!string.IsNullOrEmpty(appRecord.PubNumber) && !numbersTried.Any(n => n == WebLinksNumberType.PubNo))
                    {
                        searchInput.SearchDate = appRecord.PubDate;
                        searchInput.SearchNo = appRecord.PubNumber;
                        searchInput.SearchNumberType = WebLinksNumberType.PubNo;
                        numbersTried.Add(WebLinksNumberType.PubNo);
                    }

                    if (!string.IsNullOrEmpty(searchInput.SearchNo))
                    {
                        var result = await _rtsService.SearchInpadocCitation(searchInput);

                        if (result.Count > 0) {
                            RTSPFSCitationHeader source;
                            //prioritize the record with matching dates
                            source = result.Where(c => c.FilDate == appRecord.FilDate || c.PubDate == appRecord.PubDate || c.IssDate == appRecord.IssDate).FirstOrDefault();
                            if (source == null) {
                                source = result.FirstOrDefault();
                            }
                            source.FilDateDisplay = source.FilDate.FormatToDisplay();
                            source.PubDateDisplay = source.PubDate.FormatToDisplay();
                            source.IssDateDisplay = source.IssDate.FormatToDisplay();

                            return PartialView("_IDSImportINPADOC", source);
                        }
                    }
                } //for loop
                //return BadRequest(_localizer["No match or no citations found in INPADOC, maybe the case is not granted yet."].ToString());
                return BadRequest(_localizer["No match or no citations found in INPADOC."].ToString());
            }
            return BadRequest();
        }

        [HttpPost]
        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ImportFromINPADOC(int appId, List<RTSPFSCited> citedSelected, List<RTSPFSNPL> nplSelected) {
            if (citedSelected.Count > 0 || nplSelected.Count > 0)
            {
                var relatedCases = new List<PatIDSRelatedCase>();
                foreach (var cited in citedSelected.OrderBy(c=> c.CitId)) {
                    var relatedCase = new PatIDSRelatedCase { 
                               AppId = appId, 
                               RelatedAppId = 0, 
                               ActiveSwitch = true, 
                               ReliedUpon = true, 
                               MatchTypeUsed = "Cited",
                               RelatedCountry = cited.Country,
                               KindCode = cited.ComputedKD,
                               RelatedFirstNamedInventor=cited.FirstInventor + (!string.IsNullOrEmpty(cited.FirstInventor) ? " et al." : ""),
                               DataSource="INP"
                    };
                    if (cited.DocNoType == "P")
                    {
                        relatedCase.RelatedPatNumber = cited.ComputedDocNo.Trim();
                        relatedCase.RelatedIssDate = cited.DocDate;
                    }
                    else {
                        relatedCase.RelatedPubNumber = cited.ComputedDocNo.Trim();
                        relatedCase.RelatedPubDate = cited.DocDate;
                    }
                    UpdateEntityStamps(relatedCase,0);
                    relatedCases.Add(relatedCase);
                }

                //remove dupes
                var existing = await _idsService.GetIDSRelatedCases(appId);
                var itemsToRemove = new List<PatIDSRelatedCase>();
                foreach (var item in relatedCases)
                {
                    var prev = existing.FirstOrDefault(r => r.RelatedCountry == item.RelatedCountry &&
                        (r.RelatedPubNumber ?? "") == (item.RelatedPubNumber ?? "") && r.RelatedPubDate == item.RelatedPubDate &&
                        (r.RelatedPatNumber ?? "") == (item.RelatedPatNumber ?? "") && r.RelatedIssDate == item.RelatedIssDate);
                    if (prev != null)
                    {
                        itemsToRemove.Add(item);
                    }
                }
                if (itemsToRemove.Any())
                {
                    foreach (var item in itemsToRemove)
                    {
                        relatedCases.Remove(item);
                    }
                }

                var npls = new List<PatIDSNonPatLiterature>();
                foreach (var npl in nplSelected.OrderBy(c => c.CitId))
                {
                    var nonPat = new PatIDSNonPatLiterature
                    {
                        AppId = appId,
                        ActiveSwitch = true,
                        NonPatLiteratureInfo = npl.NPLText,
                        DataSource="INP"
                    };
                    UpdateEntityStamps(nonPat, 0);
                    npls.Add(nonPat);
                }

                if (relatedCases.Any())
                  await _idsService.IDSRelatedCasesSave(appId, User.GetUserName(), relatedCases);

                if (npls.Any())
                    await _idsService.NonPatLiteratureUpdate(appId, User.GetUserName(), new List<PatIDSNonPatLiterature>(), npls);

                return Ok(new { success = _localizer["IDS records have been imported successfully"].ToString() });
            }
            else {
                return BadRequest(_localizer["No record was selected for import"].ToString());
            }
            
        }

        public async Task<IActionResult> GetIDSCopyToFamilyScreen(int appId, int relatedCasesId)
        {
            var appRecord = await _applicationService.GetById(appId);
            if (appRecord != null)
            {
                ViewBag.AppId = appId;
                ViewBag.RelatedCasesId = relatedCasesId;

                var settings = await _settings.GetSetting();
                var vm = new PatIDSCopyFamilyActionDTO
                {
                    AppId = appId,
                    Country = appRecord.Country,
                    ActionToGenerate = settings.IDSCopyActionToGenerate,
                    BaseDate = DateTime.Now.Date,
                    DueDate = DateTime.Now.Date.AddMonths(1),
                    Indicator = "Due Date",
                    RelatedCasesIds = new List<int> { relatedCasesId }
                };
                await GetFileIDSDetails("File IDS", appRecord.Country, vm);
                vm.DueDateFormatted = vm.DueDate.ToString("dd-MMM-yyyy");
                return PartialView("_ReferenceCopyToFamily", vm);
            }
            throw new NoRecordPermissionException();
        }

        [HttpPost]
        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> IDSCopyToFamily(PatIDSCopyFamilyActionDTO selection)
        {
            //selection.DueDate = selection.BaseDate.AddMonths(1);
            await _idsService.CopyIDSRelatedCasesToFamily(selection, User.GetUserName());
            return Ok(new { success = _localizer["IDS reference has been copied successfully"].ToString() });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var idsInfos = this.IDSRelatedCases;
            return Json(await QueryHelper.GetPicklistDataAsync(idsInfos, property, text, filterType, requiredRelation));
        }

        public async Task<IActionResult> GetIDSInfoPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var idsInfos = this.IDSRelatedCasesInfos;
            return Json(await QueryHelper.GetPicklistDataAsync(idsInfos, property, text, filterType, requiredRelation));
        }

        public async Task<IActionResult> GetIDSNonPatPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var idsInfos = this.IDSNonPatLiteratures;
            return Json(await QueryHelper.GetPicklistDataAsync(idsInfos, property, text, filterType, requiredRelation));
        }

        [HttpPost]
        public async Task<IActionResult> DownloadIDSRefImage(int parentId, string selection)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                var list = await _idsService.IDSRelatedCases.Where(n => n.AppId == parentId && !string.IsNullOrEmpty(n.DocFilePath))
                    .Select(n=> new SharePointDocumentDownloadViewModel {Name=n.DocFilePath })
                    .AsNoTracking().ToListAsync();
                return await DownloadSharePointFiles(parentId, "R", list);
            }
            else {
                return await DownloadImage(parentId, selection, false);
            }
        }

        [HttpPost]
        public async Task<IActionResult> DownloadIDSNonPatImage(int parentId, string selection)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                var list = await _idsService.IDSNonPatLiteratures.Where(n => n.AppId == parentId && !string.IsNullOrEmpty(n.DocFilePath))
                    .Select(n => new SharePointDocumentDownloadViewModel { Name = n.DocFilePath })
                    .AsNoTracking().ToListAsync();
                return await DownloadSharePointFiles(parentId, "N", list);
            }
            else
            {
                return await DownloadImage(parentId, selection, true);
            }
        }

        private async Task<IActionResult> DownloadSharePointFiles(int appId, string refType, List<SharePointDocumentDownloadViewModel> selectionList)
        {
            var application = await _applicationService.GetById(Convert.ToInt32(appId));
            if (application != null)
            {
                var recKey = SharePointViewModelService.BuildRecKey(application.CaseNumber, application.Country, application.SubCase);
                var folders = SharePointViewModelService.GetDocumentFolders(refType == "R" ? _IDSRefSharePointFolder : _IDSNonPatSharePointFolder, recKey);
                var path = string.Join("/", folders);

                if (selectionList.Count > 0)
                {
                    var graphClient = _sharePointService.GetGraphClient();
                    await graphClient.DownloadSiteDriveItems(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.IDS, path, selectionList);

                    byte[] compressedFiles = null;
                    using (var memoryStream = new MemoryStream())
                    {
                        using (var zip = new ZipArchive(memoryStream, ZipArchiveMode.Create, true))
                        {
                            foreach (var file in selectionList)
                            {
                                if (file.FileBytes != null)
                                {
                                    var fileName = file.Name;
                                    ZipArchiveEntry zipItem = zip.CreateEntry(fileName);
                                    using (var originalStream = new MemoryStream(file.FileBytes))
                                    {
                                        using (var entryStream = zipItem.Open())
                                        {
                                            originalStream.CopyTo(entryStream);
                                        }
                                    }
                                }
                            }
                        }
                        compressedFiles = memoryStream.ToArray();
                    }
                    var stream = new MemoryStream(compressedFiles);
                    return new FileStreamResult(stream, "application/zip") { FileDownloadName = "Data.zip" };
                }

            }
            return BadRequest();
        }

        private async Task<IActionResult> DownloadImage(int parentId, string selection, bool isNonPat)
        {
            await _applicationService.GetById(parentId); //this validates the record permission

            var selectedImages = await CreateViewModelForDownload(parentId, selection, isNonPat);
            if (selectedImages.Any()) {
                var compressFile = _documentStorage.CompressDocuments(selectedImages, SystemType.Patent, User.GetUserName());
                var stream = new MemoryStream(compressFile);
                return new FileStreamResult(stream, "application/zip") { FileDownloadName = "Data.zip" };
            }
            return Ok();
        }

        public async Task<List<DocDocumentListViewModel>> CreateViewModelForDownload(int parentId, string selection, bool isNonPat)
        {
            var keys = selection.Split(',');
            var selectionList = keys.Select(k => new DocDocumentListViewModel { DocId = Convert.ToInt32(k) });
            var docs = new List<DocDocumentListViewModel>();

            if (isNonPat) {
                var list = await IDSNonPatLiteratures.Where(n => n.AppId == parentId).AsNoTracking().ToListAsync();
                list.ForEach(nonPatLiterature =>
                {
                    if (nonPatLiterature.FileId > 0)
                    {
                        var docFile = _idsService.DocFiles.FirstOrDefault(f => f.FileId == nonPatLiterature.FileId);
                        if (docFile != null)
                        {
                            docs.Add(new DocDocumentListViewModel
                            {
                                DocId = nonPatLiterature.NonPatLiteratureId,
                                UserFileName = docFile.UserFileName,
                                DocFileName = docFile.DocFileName,
                            });
                        }
                    }
                });
            }
            else
            {
                var list = await _idsService.IDSRelatedCases.Where(n => n.AppId == parentId).AsNoTracking().ToListAsync();
                list.ForEach(idsRef =>
                {
                    if (idsRef.FileId > 0)
                    {
                        var docFile = _idsService.DocFiles.FirstOrDefault(f => f.FileId == idsRef.FileId);
                        if (docFile != null)
                        {
                            docs.Add(new DocDocumentListViewModel
                            {
                                DocId = idsRef.RelatedCasesId,
                                UserFileName = docFile.UserFileName,
                                DocFileName = docFile.DocFileName,
                            });
                        }
                    }
                });
            }


            docs = docs.Where(d => selectionList.Any(s => s.DocId == d.DocId) && !string.IsNullOrEmpty(d.DocFileName)).ToList();
            return docs;
        }

        protected IQueryable<CountryApplication> CountryApplications => _applicationService.CountryApplications;

        protected IQueryable<PatIDSNonPatLiterature> IDSNonPatLiteratures
        {
            get { return _idsService.IDSNonPatLiteratures; }
        }
        protected IQueryable<PatIDSRelatedCasesInfo> IDSRelatedCasesInfos
        {
            get
            {
                return _idsService.IDSRelatedCasesInfos.Where(r =>
                    this.CountryApplications.Any(c => c.AppId == r.AppId));
            }
        }

        protected IQueryable<PatIDSRelatedCaseDTO> IDSRelatedCases
        {
            get
            {
                return _idsService.IDSRelatedCasesDTO.Where(r =>
                    this.CountryApplications.Any(c => c.AppId == r.AppIdConnect));
            }
        }

        #region IDSRelatedCases
        [HttpGet()]
        public async Task<IActionResult> GetReferences(int appId)
        {
            var permission = new DetailPagePermission();
            if (! await _applicationService.ShouldLockRecord(appId)) {
                permission.AddIDSSecurityPolicies();
                await permission.ApplyDetailPagePermission(User, _authService);
            }
            
            var viewModel = new ChildViewModel {Id = appId, Permission=permission};

            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                ViewBag.IsAuthenticatedToSharePoint = await _sharePointViewModelService.IsAuthenticatedToSharePoint(User);
            }
            return PartialView("_ReferencesList",viewModel);
        }

        public async Task<IActionResult> RelatedCasesRead([DataSourceRequest] DataSourceRequest request, int appId)
        {
            var relatedCases = (await _idsService.GetIDSRelatedCases(appId));

            relatedCases.ForEach(r => {
                r.Relationship = ComputeRelationship(r.MatchTypeUsed);
                r.AppIDConnect = appId;
                });

            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                relatedCases.Each(r => r.CurrentDocFile = r.DocFilePath);
            }

            var result = relatedCases.ToDataSourceResult(request);
            return Json(result);
        }

        public IActionResult RelatedCasesAdd(int appId)
        {
            return PartialView("_ReferencesEntry", new PatIDSRelatedCaseDTO { AppId = appId, RelatedAppId = 0, ActiveSwitch = true, ReliedUpon = true, MatchTypeUsed="Cited"});
        }

        public async Task<IActionResult> RelatedCasesEdit(int relatedCasesId, int appId)
        {
            var relatedCase = await _idsService.GetIDSRelatedCase(relatedCasesId,appId);
            return PartialView("_ReferencesEntry", relatedCase);
        }


        public IActionResult RelatedCasesEditTemplate(PatIDSRelatedCaseDTO relatedCase)
        {
           return PartialView("_IDSReferenceEntry", relatedCase);
        }

        public async Task<List<CaseListDTO>> GetApplications(int appId, string caseNumber)
        {
            var applications = await _idsService.GetApplications(appId, caseNumber);
            return applications;
        }

        public async Task<IActionResult> GetCopyToFamilyRead([DataSourceRequest] DataSourceRequest request, int appId, int relatedCasesId, string relatedBy="C")
        {
            var applications = await _idsService.GetCopyToFamilyList(appId, relatedCasesId, relatedBy);
            var result = await applications.ToDataSourceResultAsync(request);
            return Json(result);
        }

        public async Task<IActionResult> ComputeIDSFileDueDate(DateTime baseDate, int actParamId)
        {
            DateTime dueDate;
            var actionParameter = await _applicationService.PatActionParameters.FirstOrDefaultAsync(p => p.ActParamId == actParamId);
            if (actionParameter != null)
            {
                dueDate = baseDate;
                if (actionParameter.Yr > 0)
                    dueDate = dueDate.AddYears(actionParameter.Yr);
                if (actionParameter.Mo > 0)
                    dueDate = dueDate.AddMonths(actionParameter.Mo);
                if (actionParameter.Dy > 0)
                    dueDate = dueDate.AddDays(actionParameter.Dy);
            }
            else {
                dueDate = baseDate.AddMonths(1);
            }
            return Json(new { dueDate, dueDateFormatted = dueDate.ToString("dd-MMM-yyyy") });

        }


        public async Task<PatIDSRelatedCase> GetApplicationInfo(int appId)
        {
            return await _idsService.GetIDSApplicationInfo(appId);
        }

        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> RelatedCaseSave([FromBody]PatIDSRelatedCase idsRelatedCase)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(idsRelatedCase, idsRelatedCase.RelatedCasesId);
                await _idsService.IDSRelatedCasesUpdate(idsRelatedCase);
                return Ok();
            }
            return BadRequest(ModelState);
        }

        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        [HttpPost]
        public async Task<IActionResult> RelatedCasesSave(List<PatIDSRelatedCase> idsRelatedCases)
        {
            if (ModelState.IsValid)
            {
                if (idsRelatedCases.Any()) {
                    foreach (var item in idsRelatedCases)
                    {
                       UpdateEntityStamps(item, item.RelatedCasesId);
                    }
                    var firstItem = idsRelatedCases.FirstOrDefault();
                    await _idsService.IDSRelatedCasesSave(firstItem.AppId, firstItem.UpdatedBy, idsRelatedCases);
                }
                
                return Ok();
            }
            return BadRequest(ModelState);
        }

        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        [HttpPost]
        public async Task<IActionResult> RelatedCaseDelete(PatIDSRelatedCase idsRelatedCase)
        {
           
            if (idsRelatedCase.RelatedCasesId >= 0)
            {
                UpdateEntityStamps(idsRelatedCase, idsRelatedCase.RelatedCasesId); //for stamping of the header record
                await _idsService.IDSRelatedCasesDelete(idsRelatedCase);
            }
            return Ok();

        }

        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedCasesUpdate([DataSourceRequest] DataSourceRequest request, int parentId, [Bind(Prefix = "updated")]IList<PatIDSRelatedCase> updatedRelatedCases,
            [Bind(Prefix = "new")]IList<PatIDSRelatedCase> newRelatedCases, [Bind(Prefix = "deleted")]IList<PatIDSRelatedCase> deletedRelatedCases)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            foreach (var item in updatedRelatedCases)
            {
                UpdateEntityStamps(item, item.RelatedCasesId);
            }
            if (updatedRelatedCases.Any())
                await _idsService.IDSRelatedCasesUpdate(parentId, User.GetUserName(), updatedRelatedCases);

            return Ok();
        }

        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedCasesDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] PatIDSRelatedCase deletedIdsRelatedCase)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deletedIdsRelatedCase.RelatedCasesId > 0)
            {
                UpdateEntityStamps(deletedIdsRelatedCase, deletedIdsRelatedCase.RelatedCasesId); //for stamping of the header record
                await _idsService.IDSRelatedCasesDelete(deletedIdsRelatedCase);
            }
            return Ok();
        }

        public async Task<List<LookupDTO>> GetCopyRefCaseNumberList(int excludeAppId)
        {
            var list = await _idsService.GetCopyRefCaseNumberList(excludeAppId);
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyRefCountryList(int excludeAppId)
        {
            var list = await _idsService.GetCopyRefCountryList(excludeAppId);
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyRefSubCaseList(int excludeAppId)
        {
            var list = await _idsService.GetCopyRefSubCaseList(excludeAppId);
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyRefKeywordList(int excludeAppId)
        {
            var list = await _idsService.GetCopyRefKeywordList(excludeAppId);
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyRefInventorList(int excludeAppId)
        {
            var list = await _idsService.GetCopyRefInventorList(excludeAppId);
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyRefArtUnitList(int excludeAppId)
        {
            var list = await _idsService.GetCopyRefArtUnitList(excludeAppId);
            return list;
        }

        public async Task<IActionResult> CopyReferencesRead([DataSourceRequest] DataSourceRequest request, string? caseNumber, string? country, string? subCase, string? inventor, string? keyword, string? artUnit, bool activeOnly, int excludeAppId)
        {
            if (ModelState.IsValid)
            {
                var relatedCases = await _idsService.GetCopyIDSReferencesSources(caseNumber, country, subCase,
                    inventor, keyword, artUnit, activeOnly, excludeAppId);
                relatedCases.ForEach(r=> r.Relationship = ComputeRelationship(r.MatchTypeUsed));

                var result = relatedCases.AsQueryable();
                if (request.Sorts != null && request.Sorts.Any())
                    result = result.ApplySorting(request.Sorts);
                else
                    result = result.OrderBy(r => r.RelatedCaseNumber);

                var list = result.ToDataSourceResult(request);
                return Json(list);

            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        public async Task<IActionResult> CopyRelatedCasesRead([DataSourceRequest] DataSourceRequest request, string? caseNumber, string? country, string? subCase, string? inventor, string? keyword, string? artUnit, bool activeOnly, int excludeAppId)
        {
            if (ModelState.IsValid)
            {
                var relatedCases = await _idsService.GetCopyRelatedCasesSources(caseNumber, country, subCase,
                    inventor, keyword, artUnit, activeOnly,excludeAppId).ToDataSourceResultAsync(request);
                return Json(relatedCases);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost]
        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        public async Task CopyRelatedCases(int appId, RTSIDSCrossCheckCopyDTO[] from, int[] fromRelated)
        {
            var userId = User.GetUserName();
            var to = new int[] {appId};
            await _idsService.CopyIDSRelatedCases(to,from, fromRelated, userId);
        }

        [HttpPost]
        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        public async Task CopyRelatedCasesForIDSCrossCheck(string[] RefData, int[] ActionData)
        {
            var userId = User.GetUserName();
            List<RTSIDSCrossCheckCopyDTO> copyInfoList = new List<RTSIDSCrossCheckCopyDTO>();

            foreach (string d in RefData)
            {
                RTSIDSCrossCheckCopyDTO copy = new RTSIDSCrossCheckCopyDTO();
                var splitString = d.Split('-');
                copy.RelatedCasesId = int.Parse(splitString[0]);
                copy.BaseAppId = int.Parse(splitString[1]);
                copy.AppID = int.Parse(splitString[2]);
                copy.CopyToBase = splitString[3].Equals("1");
                copyInfoList.Add(copy);
            }
            var copyInfo = copyInfoList.ToArray();

            await _idsService.CopyIDSRelatedCases(copyInfo, ActionData, userId);
        }

        [HttpPost]
        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        public IActionResult CopyToFamily(int relatedCasesId, int[] appIds)
        {
            var userId = User.GetUserName();
            return Ok();
        }

        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> RelatedCasesUpload()
        {
            var relatedCasesId = Request.Form["RelatedCasesId"];
            var appId = Request.Form["AppId"];

            if (!string.IsNullOrEmpty(relatedCasesId) && Request.Form.Files.Count > 0)
            {
                var formFile = Request.Form.Files[0];
                var origFileName = formFile.FileName.Split("\\").Last();
                var fileExtension = formFile.FileName.Split(".").Last();
                var fileName = "";
                var fileId = 0;

                var settings = await _settings.GetSetting();

                if (settings.IsSharePointIntegrationOn)
                {
                    var parentId = Convert.ToInt32(appId);
                    var existing = await _idsService.IDSRelatedCases.Where(r => r.AppId == parentId && r.DocFilePath == formFile.FileName && r.RelatedCasesId != Convert.ToInt32(relatedCasesId)).AnyAsync();
                    if (existing) {
                        return BadRequest(_localizer["File is already existing for a different IDS record of this application, please use a different file name."].Value);
                    }

                    var application = await _applicationService.GetById(parentId);
                    if (application != null)
                    {
                        var recKey = SharePointViewModelService.BuildRecKey(application.CaseNumber, application.Country, application.SubCase);
                        var folders = SharePointViewModelService.GetDocumentFolders(_IDSRefSharePointFolder, recKey);

                        using (var stream = new MemoryStream())
                        {
                            formFile.CopyTo(stream);
                            stream.Position = 0;
                            var graphClient = _sharePointService.GetGraphClient();
                            await graphClient.UploadSiteFile(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.IDS, folders, stream, formFile.FileName);
                            fileName = formFile.FileName;
                        }
                    }
                }
                else {
                    fileId = await _docService.AddFileToFileHandler(formFile.FileName, User.GetUserName());
                    fileName = fileId + "." + fileExtension;
                    await SaveUploadedDocument(formFile, fileName, Convert.ToInt32(appId));
                }

                var idsRelatedCase = await _idsService.IDSRelatedCases.Where(r => r.RelatedCasesId == Convert.ToInt32(relatedCasesId)).FirstOrDefaultAsync();
                if (idsRelatedCase != null)
                {
                    idsRelatedCase.FileId = fileId;
                    idsRelatedCase.DocFilePath = fileName;
                    UpdateEntityStamps(idsRelatedCase, idsRelatedCase.RelatedCasesId);
                    await _idsService.IDSRelatedCasesUpdate(idsRelatedCase);
                }
                return Json(new { fileId, fileName, origFileName });
            }
            return BadRequest();
        }

        public async Task<IActionResult> GetSharePointPreviewUrl(string refType, string appId, string fileName)
        {
            var graphClient = _sharePointService.GetGraphClient();
            var previewUrl = "";

            var application = await _applicationService.GetById(Convert.ToInt32(appId));
            if (application != null)
            {
                var recKey = SharePointViewModelService.BuildRecKey(application.CaseNumber, application.Country, application.SubCase);
                var folders = SharePointViewModelService.GetDocumentFolders(refType == "R" ? _IDSRefSharePointFolder : _IDSNonPatSharePointFolder, recKey);

                previewUrl = await graphClient.GetSiteDriveItemPreviewUrl(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.IDS, folders, fileName);
            }
            return Json(new { previewUrl});
        }

        public async Task<IActionResult> DownloadSharePointFile(string refType, string appId, string fileName)
        {
            var graphClient = _sharePointService.GetGraphClient();
    
            var application = await _applicationService.GetById(Convert.ToInt32(appId));
            if (application != null)
            {
                var recKey = SharePointViewModelService.BuildRecKey(application.CaseNumber, application.Country, application.SubCase);
                var folders = SharePointViewModelService.GetDocumentFolders(refType == "R" ? _IDSRefSharePointFolder : _IDSNonPatSharePointFolder, recKey);
                var path = string.Join("/", folders);
                var stream = await graphClient.DownloadSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.IDS, path, fileName);
                if (stream != null)
                {
                    var mimeType = GetMimeTypeForFileExtension(fileName);
                    return new FileStreamResult(stream, mimeType) { FileDownloadName = fileName };
                }
            }
            return BadRequest();
        }

       
        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        [HttpPost]
        public async Task<IActionResult> RelatedCasesFileDelete(int relatedCasesId)
        {
            var idsRelatedCase = await _idsService.IDSRelatedCases.Where(r => r.RelatedCasesId == relatedCasesId).FirstOrDefaultAsync();
            if (idsRelatedCase != null)
            {
                string fileName = idsRelatedCase.DocFilePath;
                var fileId = idsRelatedCase.FileId;

                idsRelatedCase.FileId = null;
                idsRelatedCase.DocFilePath = null;
                UpdateEntityStamps(idsRelatedCase, idsRelatedCase.RelatedCasesId);
                await _idsService.IDSRelatedCasesUpdate(idsRelatedCase);

                var settings = await _settings.GetSetting();

                if (settings.IsSharePointIntegrationOn)
                {
                    var graphClient = _sharePointService.GetGraphClient();
                    var application = await _applicationService.GetById(idsRelatedCase.AppId);
                    if (application != null) {
                        var recKey = SharePointViewModelService.BuildRecKey(application.CaseNumber, application.Country, application.SubCase);
                        var folders = SharePointViewModelService.GetDocumentFolders(_IDSRefSharePointFolder, recKey);
                        await graphClient.DeleteSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.IDS, folders, fileName);
                    }
                }
                else {
                    var otherRec = await _idsService.IDSRelatedCases.Where(r => r.RelatedCasesId != relatedCasesId && r.FileId == fileId).FirstOrDefaultAsync();
                    if (otherRec == null)
                    {
                        await DeleteUploadedDocument(fileName);
                    }
                }

            }
            return Ok();
        }

        private async Task<IActionResult> RelatedCasesExport(int appId)
        {
            var relatedCases = (await _idsService.GetIDSRelatedCases(appId));
            relatedCases.ForEach(r => {
                r.Relationship = ComputeRelationship(r.MatchTypeUsed);
            });
            
            var viewModel = _mapper.Map<List<PatIDSRelatedCase>, List<IDSRelatedCaseExportViewModel>>(relatedCases);
            var fileStream = await _exportHelper.ListToExcelMemoryStream(viewModel, "Details", _relatedCaseLocalizer);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), $"references.xlsx");

        }

        #endregion
        #region NonPatent Literature
        [HttpGet()]
        public async Task<IActionResult> GetNonPatLiteratures(int appId)
        {
            var permission = new DetailPagePermission();
            if (!await _applicationService.ShouldLockRecord(appId))
            {
                permission.AddIDSSecurityPolicies();
                await permission.ApplyDetailPagePermission(User, _authService);
            }

            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                ViewBag.IsAuthenticatedToSharePoint = await _sharePointViewModelService.IsAuthenticatedToSharePoint(User);
            }
            var viewModel = new ChildViewModel { Id = appId, Permission = permission };
            return PartialView("_NonPatLiteratureList",viewModel);
        }

        public async Task<IActionResult> NonPatLiteratureRead([DataSourceRequest] DataSourceRequest request, int appId)
        {
            var nonPatLiteratures = (await _idsService.GetNonPatLiteratures(appId));
            var settings = await _settings.GetSetting();

            if (settings.IsSharePointIntegrationOn) {
                nonPatLiteratures.Each(r=> r.CurrentDocFile=r.DocFilePath);
            }

            var result = nonPatLiteratures.ToDataSourceResult(request);
            return Json(result);
        }

        public IActionResult NonPatLiteratureAdd(int appId)
        {
            return PartialView("_NonPatLiteratureEntry", new PatIDSNonPatLiterature { AppId = appId, ActiveSwitch = true });
        }

        public async Task<IActionResult> NonPatLiteratureEdit(int nonPatLiteratureId)
        {
            var relatedCase = await _idsService.GetNonPatLiterature(nonPatLiteratureId);
            return PartialView("_NonPatLiteratureEntry", relatedCase);
        }

        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> NonPatLiteratureUpload()
        {
            var nonPatLiteratureId = Request.Form["NonPatLiteratureId"];
            var appId = Request.Form["AppId"];

            if (!string.IsNullOrEmpty(nonPatLiteratureId) && Request.Form.Files.Count > 0)
            {
                var formFile = Request.Form.Files[0];
                var origFileName = formFile.FileName.Split("\\").Last();
                var fileExtension = formFile.FileName.Split(".").Last();
                var fileName = "";
                var fileId = 0;

                var settings = await _settings.GetSetting();

                if (settings.IsSharePointIntegrationOn)
                {
                    var parentId = Convert.ToInt32(appId);
                    var existing = await _idsService.IDSNonPatLiteratures.Where(r => r.AppId == parentId && r.DocFilePath == formFile.FileName && r.NonPatLiteratureId != Convert.ToInt32(nonPatLiteratureId)).AnyAsync();
                    if (existing)
                    {
                        return BadRequest(_localizer["File is already existing for a different IDS record of this application, please use a different file name."].Value);
                    }

                    var application = await _applicationService.GetById(parentId);
                    if (application != null)
                    {
                        var recKey = SharePointViewModelService.BuildRecKey(application.CaseNumber, application.Country, application.SubCase);
                        var folders = SharePointViewModelService.GetDocumentFolders(_IDSNonPatSharePointFolder, recKey);

                        using (var stream = new MemoryStream())
                        {
                            formFile.CopyTo(stream);
                            stream.Position = 0;
                            var graphClient = _sharePointService.GetGraphClient();
                            await graphClient.UploadSiteFile(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.IDS, folders, stream, formFile.FileName);
                            fileName = formFile.FileName;
                        }
                    }
                }
                else {
                    fileId = await _docService.AddFileToFileHandler(formFile.FileName, User.GetUserName());
                    fileName = fileId + "." + fileExtension;
                    await SaveUploadedDocument(formFile, fileName, Convert.ToInt32(appId));
                }

                var idsNonPatLiterature = await _idsService.GetNonPatLiterature(Convert.ToInt32(nonPatLiteratureId));
                if (idsNonPatLiterature !=null) {
                    idsNonPatLiterature.FileId = fileId;
                    idsNonPatLiterature.DocFilePath = fileName;
                    UpdateEntityStamps(idsNonPatLiterature, idsNonPatLiterature.NonPatLiteratureId);
                    await _idsService.NonPatLiteratureUpdate(idsNonPatLiterature);
                }
                return Json(new {fileId,fileName,origFileName}); 
            }
            return BadRequest();
        }

        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        [HttpPost]
        public async Task<IActionResult> NonPatLiteratureFileDelete(int nonPatLiteratureId)
        {
            var idsNonPatLiterature = await _idsService.GetNonPatLiterature(nonPatLiteratureId);
            if (idsNonPatLiterature != null)
            {
                string fileName = idsNonPatLiterature.DocFilePath;
                var fileId = idsNonPatLiterature.FileId;

                idsNonPatLiterature.FileId = null;
                idsNonPatLiterature.DocFilePath = null;
                UpdateEntityStamps(idsNonPatLiterature, idsNonPatLiterature.NonPatLiteratureId);
                await _idsService.NonPatLiteratureUpdate(idsNonPatLiterature);

                var settings = await _settings.GetSetting();

                if (settings.IsSharePointIntegrationOn)
                {
                    var graphClient = _sharePointService.GetGraphClient();
                    var application = await _applicationService.GetById((int)idsNonPatLiterature.AppId);
                    if (application != null)
                    {
                        var recKey = SharePointViewModelService.BuildRecKey(application.CaseNumber, application.Country, application.SubCase);
                        var folders = SharePointViewModelService.GetDocumentFolders(_IDSNonPatSharePointFolder, recKey);
                        await graphClient.DeleteSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.IDS, folders, fileName);
                    }
                }
                else {
                    var otherRec = await _idsService.IDSNonPatLiteratures.FirstOrDefaultAsync(n => n.NonPatLiteratureId != nonPatLiteratureId && n.FileId == fileId);
                    if (otherRec == null)
                    {
                        await DeleteUploadedDocument(fileName);
                    }
                }
                
            }
            return Ok();
        }

        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> NonPatLiteratureDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] PatIDSNonPatLiterature deletedIdsNonPatLiterature)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deletedIdsNonPatLiterature.NonPatLiteratureId > 0)
            {
                UpdateEntityStamps(deletedIdsNonPatLiterature, deletedIdsNonPatLiterature.NonPatLiteratureId); //for stamping of the header record
                await _idsService.NonPatLiteratureDelete(deletedIdsNonPatLiterature);
            }
            return Ok();
        }

        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> NonPatLiteratureUpdate([DataSourceRequest] DataSourceRequest request, int parentId, [Bind(Prefix = "updated")]IList<PatIDSNonPatLiterature> updatedNonPatLiteratures,
            [Bind(Prefix = "new")]IList<PatIDSNonPatLiterature> newNonPatLiteratures, [Bind(Prefix = "deleted")]IList<PatIDSNonPatLiterature> deletedNonPatLiteratures)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            foreach (var item in updatedNonPatLiteratures)
            {
                UpdateEntityStamps(item, item.NonPatLiteratureId);
            }
            foreach (var item in newNonPatLiteratures)
            {
                UpdateEntityStamps(item, item.NonPatLiteratureId);
            }

            if (updatedNonPatLiteratures.Any() || newNonPatLiteratures.Any())
                await _idsService.NonPatLiteratureUpdate(parentId, User.GetUserName(), updatedNonPatLiteratures, newNonPatLiteratures);

            return Ok();
        }

        private async Task<IActionResult> NonPatLiteratureExport(int appId)
        {
            var nonPatLiteratures = await _idsService.GetNonPatLiteratures(appId);
            var viewModel = _mapper.Map<List<PatIDSNonPatLiterature>, List<IDSNonPatLiteratureExportViewModel>>(nonPatLiteratures);
            var fileStream = await _exportHelper.ListToExcelMemoryStream(viewModel, "Details", _nonPatLocalizer);
            return File(fileStream.ToArray(), ImageHelper.GetContentType(".xlsx"), $"nonPat.xlsx");

        }

        public async Task<List<LookupDTO>> GetCopyNonPatCaseNumberList(int excludeAppId)
        {
            var list = await _idsService.GetCopyNonPatCaseNumberList(excludeAppId);
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyNonPatCountryList(int excludeAppId)
        {
            var list = await _idsService.GetCopyNonPatCountryList(excludeAppId);
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyNonPatSubCaseList(int excludeAppId)
        {
            var list = await _idsService.GetCopyNonPatSubCaseList(excludeAppId);
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyNonPatKeywordList(int excludeAppId)
        {
            var list = await _idsService.GetCopyNonPatKeywordList(excludeAppId);
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyNonPatInventorList(int excludeAppId)
        {
            var list = await _idsService.GetCopyNonPatInventorList(excludeAppId);
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyNonPatArtUnitList(int excludeAppId)
        {
            var list = await _idsService.GetCopyNonPatArtUnitList(excludeAppId);
            return list;
        }

        public async Task<IActionResult> CopyNonPatLiteratureRead([DataSourceRequest] DataSourceRequest request, string? caseNumber,
            string? country, string? subCase, string? inventor, string? keyword, string? artUnit, string? searchText, int excludeAppId)
        {
            if (ModelState.IsValid)
            {
                var list = _idsService.GetCopyNonPatLiteratureSources(caseNumber, country, subCase, inventor, keyword, artUnit, searchText, excludeAppId);
                //var groupedList = (await list.GroupBy(np => np.NonPatLiteratureInfo).Select(g => new IDSCopyNonPatSourceViewModel { NonPatLiteratureInfo = g.Key, NonPatLiteratureId = g.Min(cm => cm.NonPatLiteratureId) }).ToListAsync()).AsQueryable();
                //var result = CreateViewModelForNonPatGrid(request, groupedList);

                var vm = list.Select(g => new IDSCopyNonPatSourceViewModel { CaseNumber = g.CountryApplication.CaseNumber,
                    Country = g.CountryApplication.Country,
                    SubCase = g.CountryApplication.SubCase,
                    NonPatLiteratureInfo = g.NonPatLiteratureInfo, NonPatLiteratureId = g.NonPatLiteratureId });
                var result = vm.ToDataSourceResult(request);
                //var result = CreateViewModelForNonPatGrid(request, vm);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });

        }

        private CPiDataSourceResult CreateViewModelForNonPatGrid(DataSourceRequest request, IQueryable<IDSCopyNonPatSourceViewModel> list)
        {
            if (request.Sorts != null && request.Sorts.Any())
                list = list.ApplySorting(request.Sorts);
            else
                list = list.OrderBy(l => l.CaseNumber).ThenBy(l => l.Country).ThenBy(l => l.SubCase);

            var ids = list.Select(l => l.NonPatLiteratureId).ToArray();

            return new CPiDataSourceResult()
            {
                //Data = await list.ApplyPaging(request.Page, request.PageSize).ToListAsync(), //issue in copy
                Data = list.ApplyPaging(request.Page, request.PageSize).ToList(),
                Total = ids.Length,
                Ids = ids
            };
        }

        [HttpPost]
        [Authorize(Policy = IDSAuthorizationPolicy.FullModify)]
        public async Task CopyNonPatLiteratures(int appId, int[] from)
        {
            var userId = User.GetUserName();
            var to = new int[] { appId };
            await _idsService.CopyNonPatLiteratures(appId, from, userId);
        }
        #endregion

        protected string ComputeRelationship(string matchType)
        {
            if (matchType == "Cited")
                return _localizer["Reference Cited"];
            else 
                return _localizer["Referenced By"];
            
        }

        protected async Task GetFileIDSDetails(string actionType, string country, PatIDSCopyFamilyActionDTO model)
        {
            var actionTypeRecord = await _applicationService.PatActionTypes.Where(a => a.ActionType == actionType && (a.Country == country || string.IsNullOrEmpty(a.Country))).Include(a => a.ActionParameters).OrderByDescending(a => a.Country).FirstOrDefaultAsync();
            if (actionTypeRecord != null)
            {
                var actionParameter = actionTypeRecord.ActionParameters.FirstOrDefault(p => p.ActionDue == actionTypeRecord.ActionType);
                if (actionParameter == null)
                    actionParameter = actionTypeRecord.ActionParameters.FirstOrDefault(p => p.Indicator == "Due Date");

                if (actionParameter != null)
                {
                    var dueDate = model.BaseDate;
                    if (actionParameter.Yr > 0)
                        dueDate = dueDate.AddYears(actionParameter.Yr);
                    if (actionParameter.Mo > 0)
                        dueDate = dueDate.AddMonths(actionParameter.Mo);
                    if (actionParameter.Dy > 0)
                        dueDate = dueDate.AddDays(actionParameter.Dy);

                    model.ActParamId = actionParameter.ActParamId;
                    model.Indicator = actionParameter.Indicator;
                    model.DueDate = dueDate;
                }
            }
        }

        protected async Task SaveUploadedDocument(IFormFile formFile, string fileName, int appId) {
            var systemType = QuickEmailHelper.GetSystem(SystemTypeCode.Patent);
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.IDSReferences);
            await _documentStorage.SaveFile(formFile, fullPath, new DocumentStorageHeader
            {
                SystemType = SystemTypeCode.Patent,                 // global search consistency
                ScreenCode = ScreenCode.IDS,
                ParentId = appId.ToString(),
                DocumentType = DocumentLogType.IDSDoc
            });
        }

        protected async Task DeleteUploadedDocument(string fileName)
        {
            var systemType = QuickEmailHelper.GetSystem(SystemTypeCode.Patent);
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.IDSReferences);
            await _documentStorage.DeleteFile(fullPath);
        }

        protected string GetMimeTypeForFileExtension(string filePath)
        {
            const string DefaultContentType = "application/octet-stream";

            var provider = new FileExtensionContentTypeProvider();
            if (!provider.TryGetContentType(filePath, out string contentType))
            {
                contentType = DefaultContentType;
            }
            return contentType;
        }

    }
}