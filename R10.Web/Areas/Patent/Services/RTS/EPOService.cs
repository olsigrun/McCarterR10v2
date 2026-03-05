using GleamTech.AspNet;
using iText.Kernel.Pdf;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Options;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using R10.Core.DTOs;
using R10.Core.Entities.Documents;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Core.Interfaces.Shared;
using R10.Core.Services.Shared;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Services;
using R10.Web.Services.SharePoint;
using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;

namespace R10.Web.Areas.Patent.Services
{
    public class EPOService : IEPOService
    {
        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly EPOMailboxSettings _epoMailboxSettings;

        private readonly ICountryApplicationService _applicationService;

        private readonly INumberFormatService _numberFormatService;
        private readonly IEntityService<PatEPOMailLog> _epoMailLogService;

        private readonly IDocumentService _docService;
        private readonly IDocumentsViewModelService _docViewModelService;

        private readonly GraphSettings _graphSettings;
        private readonly ISharePointService _sharePointService;
        private readonly ISharePointViewModelService _sharePointViewModelService;

        private readonly IParentEntityService<PatEPODocumentMap, PatEPODocumentMapGuide> _epoDocMap;

        public EPOService(
            ISystemSettings<PatSetting> patSettings,
            IOptions<EPOMailboxSettings> epoMailboxSettings,
            ICountryApplicationService applicationService,
            INumberFormatService numberFormatService,
            IEntityService<PatEPOMailLog> epoMailLogService,
            IDocumentService docService,
            IDocumentsViewModelService docViewModelService,
            ISharePointService sharePointService,
            ISharePointViewModelService sharePointViewModelService,
            IOptions<GraphSettings> graphSettings,
            IParentEntityService<PatEPODocumentMap, PatEPODocumentMapGuide> epoDocMap)
        {
            _patSettings = patSettings;
            _epoMailboxSettings = epoMailboxSettings.Value;
            
            _applicationService = applicationService;

            _numberFormatService = numberFormatService;
            _epoMailLogService = epoMailLogService;

            _docService = docService;
            _docViewModelService = docViewModelService;

            _sharePointService = sharePointService;
            _sharePointViewModelService = sharePointViewModelService;
            _graphSettings = graphSettings.Value;

            _epoDocMap = epoDocMap;
        }

        public bool IsAPIOn()
        {
            return _epoMailboxSettings.HasEPOApi;
        }

        public async Task<int> DownloadEPOMailDocuments(List<int> appIds, string userName, string userEmail, int logId = 0)
        {
            var resultCount = 0;
            var settings = await _patSettings.GetSetting();
            DateTime runDate = DateTime.Now;
            var searchField = _epoMailboxSettings.SearchOption == 3 ? "applicationNumber" : "userReference";

            var searchInput = new MailboxInput() { 
                access_token = "", 
                SearchField = searchField, 
                DiffTolerance = _epoMailboxSettings.DiffTolerance, 
                SearchInputs = new List<MailboxSearchInput>() 
            };

            //Get access_token
            var access_token = await GetAccessToken();

            if (string.IsNullOrEmpty(access_token)) throw new Exception("Missing access_token.");

            searchInput.access_token = access_token;

            //Check if record has AppNumber/PCTNumber and standardize value(s)
            //Get data from provided appIds
            var applications = await _applicationService.CountryApplications.AsNoTracking()
                                    .Where(d => (appIds == null || !appIds.Any() || appIds.Contains(d.AppId)))
                                    .Select(app => new
                                    {                                        
                                        app.AppId,
                                        app.CaseNumber,
                                        app.Country,
                                        app.SubCase,
                                        app.AppClientRef,
                                        app.PatNumber,
                                        app.PCTNumber,                                        
                                        app.CaseType,
                                        app.AppNumber,
                                        app.PubNumber,
                                        app.FilDate,
                                        app.PubDate,
                                        app.IssDate,
                                        app.PCTDate
                                    }).Distinct().ToListAsync();

            if (applications.Count > 0)
            {                   
                foreach (var app in applications)
                {
                    var parsedData = string.Empty;

                    if (_epoMailboxSettings.SearchOption == 0)
                    {
                        parsedData = app.CaseNumber;
                    }
                    else if (_epoMailboxSettings.SearchOption == 1)
                    {
                        parsedData = app.CaseNumber + app.Country + (string.IsNullOrEmpty(app.SubCase) ? "" : app.SubCase);
                    }
                    else if (_epoMailboxSettings.SearchOption == 2)
                    {
                        parsedData = app.AppClientRef;
                    }                    
                    else if (_epoMailboxSettings.SearchOption == 3)
                    {
                        //Standardize number(s)                        
                        WebLinksNumberInfoDTO tempData = new WebLinksNumberInfoDTO();
                        tempData.SystemType = WebLinksSystemType.Patent;
                        tempData.Country = app.Country;
                        tempData.CaseType = app.CaseType;
                        tempData.AppNumber = app.AppNumber;
                        tempData.PubNumber = app.PubNumber;
                        tempData.PatRegNumber = app.PatNumber;
                        tempData.FilDate = app.FilDate;
                        tempData.PubDate = app.PubDate;
                        tempData.IssRegDate = app.IssDate;
                        tempData.Number = _numberFormatService.CleanUpNumber(app.AppNumber ?? "");
                        tempData.NumberDate = app.FilDate;
                        tempData.NumberType = WebLinksNumberType.AppNo;

                        if (string.IsNullOrEmpty(tempData.Number)) continue;

                        try
                        {
                            parsedData = await _numberFormatService.FormatNumber(tempData, WebLinksTemplateType.Web);
                        }
                        catch (Exception ex) { var error = ex.Message; continue; }

                        if (parsedData.StartsWith("EP"))
                        {
                            var standardTemplates = await _numberFormatService.GetNumberTemplates(tempData.SystemType, tempData.Country, tempData.CaseType ?? "", tempData.NumberType, WebLinksTemplateType.Web, "");
                            parsedData = _numberFormatService.FormatNumber(tempData, standardTemplates, "\"EP\"YYNNNNNN+");
                        }

                        if (string.IsNullOrEmpty(parsedData)) continue;
                    }
                    else
                        parsedData = app.CaseNumber;                    

                    searchInput.SearchInputs.Add(new MailboxSearchInput() { AppId = app.AppId, SearchStr = parsedData });
                }
            }

            if (searchInput.SearchInputs == null || searchInput.SearchInputs.Count <= 0) return resultCount;

            //Get downloaded communicationIds
            var tempAppIds = searchInput.SearchInputs.Select(d => d.AppId).Distinct().ToList();
            var epoLogs = await _epoMailLogService.QueryableList.AsNoTracking().Where(d => tempAppIds.Contains(d.AppId)).ToListAsync();
            if (epoLogs != null && epoLogs.Count > 0)
            {
                foreach (var srchInput in searchInput.SearchInputs)
                {
                    var existing_commIds = epoLogs.Where(d => d.AppId == srchInput.AppId).Select(d => d.CommunicationId ?? "").Where(d => !string.IsNullOrEmpty(d)).ToList();
                    if (existing_commIds != null && existing_commIds.Count > 0) srchInput.ExistingCommIds = existing_commIds;
                }
            }
              
            string serviceUrl = settings.MyEPOURL ?? "";            

            if (string.IsNullOrEmpty(serviceUrl)) throw new Exception("Missing cpi api url.");            

            string searchUrl = $"{serviceUrl}/Mailbox/GetMailboxDocuments";
            //Passing data to api for getting pdf files in byte array
            using (var client = new HttpClient())
            {                
                client.Timeout = Timeout.InfiniteTimeSpan;                
                //client.Timeout = TimeSpan.FromMinutes(patIDSSearchApi.TimeOut);

                using (var request = new HttpRequestMessage())
                {
                    //Prepare and send request for processing - START
                    request.RequestUri = new Uri(searchUrl);
                    request.Method = HttpMethod.Get;

                    var jsonData = JsonConvert.SerializeObject(searchInput);
                    var postData = new StringContent(jsonData, Encoding.UTF8, "application/json");
                    request.Content = postData;

                    HttpResponseMessage response = await client.SendAsync(request);
                    if (response.StatusCode != System.Net.HttpStatusCode.OK)
                    {
                        var responseMsg = response.Content.ReadAsStringAsync().Result;
                        throw new Exception("Error within API: " + responseMsg);
                    };
                    var stringResponse = await response.Content.ReadAsStringAsync();
                    //Prepare and send request for processing - END

                    var result = JsonConvert.DeserializeObject<List<MailboxOutput>>(stringResponse);
                    //Got processed data
                    //Save files if found
                    if (result != null && result.Count() > 0)
                    {
                        var result_appIds = result.Select(d => d.AppId).Distinct().ToList();                        
                        var newLogs = new List<PatEPOMailLog>();

                        var epoMappings = await _epoDocMap.ChildService.QueryableList.AsNoTracking()
                                    .Where(d => d.Map != null && d.Map.Enabled && !string.IsNullOrEmpty(d.GuideFileName))                                    
                                    .Select(d => new 
                                    { 
                                        MapId = d.MapId,
                                        StopProcessing = d.Map!.StopProcessing,
                                        FileName = d.Map.FileName,
                                        MapOrderOfEntry = d.Map.OrderOfEntry,
                                        GuideFileName = d.GuideFileName,
                                        OrderOfEntry = d.OrderOfEntry
                                    }).OrderBy(o => o.MapOrderOfEntry).ThenBy(t => t.OrderOfEntry).ToListAsync();

                        foreach (var item in result)
                        {
                            if (item == null || item.Communications == null) continue;

                            //Save file(s) for each communicationId
                            foreach (var comm in item.Communications)
                            {
                                //Skip if communicationId is already in the log
                                if (epoLogs != null && epoLogs.Any(d => d.CommunicationId == comm.CommunicationId)) continue;

                                if (comm.Documents == null || comm.Documents.Count <= 0) continue;

                                //Logging
                                var newLog = new PatEPOMailLog()
                                {
                                    LogId = logId,
                                    AppId = item.AppId,
                                    SearchStr = searchInput.SearchInputs.FirstOrDefault(d => d.AppId == item.AppId)?.SearchStr,
                                    SearchField = searchField,
                                    CommunicationId = comm.CommunicationId,
                                    DispatchDate = comm.DispatchDate,
                                    CreatedBy = userName,
                                    UpdatedBy = userName,
                                    DateCreated = runDate,
                                    LastUpdate = runDate
                                };

                                if (comm.Documents.Count > 1)
                                {
                                    //Combine document(s) if EPO Document Mapping exists
                                    var commFileNames = comm.Documents.Where(d => !string.IsNullOrEmpty(d.FileName))
                                                                    .Select(d => new { 
                                                                        OriginalFileName = d.FileName, 
                                                                        CleansedFileName = Regex.Replace(d.FileName ?? "", @"\s+", " "), 
                                                                        Data = d.Data 
                                                                    })
                                                                    .ToList();                                    

                                    var mappings = epoMappings.Where(d => !string.IsNullOrEmpty(d.GuideFileName) 
                                                                && commFileNames.Any(c => c.CleansedFileName.ToLower() == d.GuideFileName.ToLower()))
                                                            .Select(d => new { d.MapId, d.StopProcessing, d.FileName, d.MapOrderOfEntry})
                                                            .Distinct().OrderBy(o => o.MapOrderOfEntry).ToList();

                                    if (mappings != null && mappings.Count > 0)
                                    {
                                        var stopProcessing = false;
                                        foreach (var mapping in mappings)
                                        {
                                            if (stopProcessing) break;

                                            if (mapping.StopProcessing) stopProcessing = true;

                                            var mappingFileNames = epoMappings.Where(d => d.MapId == mapping.MapId).OrderBy(o => o.OrderOfEntry).Select(d => d.GuideFileName).ToList();

                                            if (mappingFileNames != null && mappingFileNames.Count > 0)
                                            {
                                                var epoBytes = new List<byte[]>();
                                                foreach (var mappingFileName in mappingFileNames)
                                                {
                                                    if (string.IsNullOrEmpty(mappingFileName)) continue;
                                                    var epoDoc = commFileNames.Where(d => d.CleansedFileName.ToLower() == mappingFileName.ToLower()).FirstOrDefault();
                                                    if (epoDoc != null && epoDoc.Data != null) epoBytes.Add(epoDoc.Data);
                                                }

                                                if (epoBytes.Count > 0)
                                                {
                                                    byte[] combinedPdf = null;
                                                    // Create a MemoryStream to hold the combined PDF
                                                    using (MemoryStream ms = new MemoryStream())
                                                    {
                                                        // Initialize PDF writer
                                                        PdfWriter writer = new PdfWriter(ms);
                                                        // Initialize PDF document
                                                        PdfDocument pdf = new PdfDocument(writer);
                                                        foreach (byte[] pdfBytes in epoBytes)
                                                        {
                                                            // Create a PdfReader
                                                            PdfReader reader = new PdfReader(new MemoryStream(pdfBytes));
                                                            // Initialize source PDF document
                                                            PdfDocument sourcePdf = new PdfDocument(reader);
                                                            // Copy pages from source PDF to the destination PDF
                                                            sourcePdf.CopyPagesTo(1, sourcePdf.GetNumberOfPages(), pdf);
                                                            // Close the source PDF
                                                            sourcePdf.Close();
                                                        }
                                                        // Close the destination PDF
                                                        pdf.Close();

                                                        combinedPdf = ms.ToArray();
                                                    }                                                                                             
                                                     
                                                    if (combinedPdf != null && combinedPdf.Length > 0)
                                                    {
                                                        //Add timeStamp to file name to avoid duplicates
                                                        var fileExtension = Path.GetExtension(mapping.FileName) ?? ".pdf";
                                                        var fileName = (mapping.FileName ?? "").Replace(fileExtension ?? "", "") + "_(" + DateTime.Now.ToString("dd-MMM-yyyy_hh-mm-ss-tt") + ")" + fileExtension ?? "";

                                                        var ms = new MemoryStream(combinedPdf);
                                                        //Save physical file using SharePoint
                                                        if (settings.IsSharePointIntegrationOn)
                                                            await SaveToSharePoint(ms, fileName, Convert.ToInt32(item.AppId), userName, userEmail);
                                                        //Save physical file to storage (Azure/FileSystem)
                                                        else
                                                            await SaveToStorage(ms, fileName, item.AppId, userName, userEmail);

                                                        ms.Dispose();

                                                        var newDocId = await _docService.DocDocuments.Where(d => d.DocFile != null && d.DocFile.UserFileName == fileName).Select(d => d.DocId).FirstOrDefaultAsync();
                                                        if (newDocId > 0) newLog.DocId += "|" + newDocId.ToString();
                                                    }  
                                                }
                                            }
                                        }
                                    }
                                }

                                foreach (var document in comm.Documents)
                                {   
                                    if (document.Data == null) continue;

                                    //Add timeStamp to file name to avoid duplicates
                                    var fileExtension = Path.GetExtension(document.FileName) ?? ".pdf";
                                    var fileName = (document.FileName ?? "").Replace(fileExtension ?? "", "") + "_(" + DateTime.Now.ToString("dd-MMM-yyyy_hh-mm-ss-tt") + ")" + fileExtension ?? "";

                                    var ms = new MemoryStream(document.Data);
                                    //Save physical file using SharePoint
                                    if (settings.IsSharePointIntegrationOn) 
                                        await SaveToSharePoint(ms, fileName, Convert.ToInt32(item.AppId), userName, userEmail);
                                    //Save physical file to storage (Azure/FileSystem)
                                    else
                                        await SaveToStorage(ms, fileName, item.AppId, userName, userEmail);

                                    ms.Dispose();

                                    var newDocId = await _docService.DocDocuments.Where(d => d.DocFile != null && d.DocFile.UserFileName == fileName).Select(d => d.DocId).FirstOrDefaultAsync();
                                    if (newDocId > 0) newLog.DocId += "|" + newDocId.ToString();
                                }
                                newLogs.Add(newLog);
                            }
                        }
                        //Logging
                        if (newLogs != null && newLogs.Count > 0) await _epoMailLogService.Add(newLogs.Where(d => !string.IsNullOrEmpty(d.CommunicationId) && !string.IsNullOrEmpty(d.DocId)).ToList());

                        resultCount = result.Count;
                    }
                }
            }

            return resultCount;
        }

        private async Task SaveToStorage(MemoryStream stream, string fileName, int appId, string userName, string userEmail)
        {
            var viewModel = new DocDocumentViewModel
            {
                DocFileName = fileName,
                CreatedBy = userName,
                UpdatedBy = userName,
                DateCreated = DateTime.Now,
                LastUpdate = DateTime.Now,
                SystemType = SystemTypeCode.Patent,
                ScreenCode = ScreenCode.Application,
                ParentId = appId,
                DataKey = "AppId",
                Source = DocumentSourceType.Manual,
            };
            await _docViewModelService.SaveDocumentFromStream(viewModel, stream, false);
        }

        private async Task SaveToSharePoint(MemoryStream stream, string fileName, int appId, string userName, string userEmail)
        {
            var ctryApp = await _applicationService.GetById(appId);
            if (ctryApp != null)
            {
                var graphClient = _sharePointService.GetGraphClientByClientCredentials();
                var recKey = SharePointViewModelService.BuildRecKey(ctryApp.CaseNumber, ctryApp.Country, ctryApp.SubCase);
                var folders = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.Application, recKey);
                if (_graphSettings.Site != null)
                {
                    var result = await graphClient.UploadSiteFile(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, folders, stream, fileName);
                    if (result != null)
                    {
                        var driveItem = await graphClient.Drives[result.DriveId].Items[result.DriveItemId].Request().Expand("listItem").GetAsync();

                        var sync = new SharePointSyncToDocViewModel
                        {
                            DocLibrary = SharePointDocLibrary.Patent,
                            DocLibraryFolder = SharePointDocLibraryFolder.Application,
                            DriveItemId = driveItem.Id,
                            ParentId = appId,
                            FileName = fileName,
                            CreatedBy = "EPO",
                            Remarks = "",
                            Tags = "",
                            IsImage = driveItem.Image != null,
                            IsPrivate = false,
                            IsDefault = false,
                            IsPrintOnReport = false,
                            IsVerified = false,
                            IncludeInWorkflow = false,
                            IsActRequired = false,
                            CheckAct = false,
                            Source = DocumentSourceType.Manual,
                            Author = "EPO"
                        };
                        await _sharePointViewModelService.SyncToDocumentTables(sync);
                    }
                }
            }
        }

        private async Task<string> GetAccessToken()
        {
            using (HttpClient httpClient = new HttpClient())
            {
                var content = new FormUrlEncodedContent(new[]
                {
                        new KeyValuePair<string, string>("grant_type", _epoMailboxSettings.GrantType ?? ""),
                        new KeyValuePair<string, string>("client_id", _epoMailboxSettings.ClientId ?? ""),
                        new KeyValuePair<string, string>("client_secret", _epoMailboxSettings.ClientSecret ?? ""),
                        new KeyValuePair<string, string>("scope", _epoMailboxSettings.Scope ?? "")
                    });

                HttpResponseMessage response = await httpClient.PostAsync(_epoMailboxSettings.TokenUrl, content);
                response.EnsureSuccessStatusCode();

                string responseBody = await response.Content.ReadAsStringAsync();
                var json = JObject.Parse(responseBody);
                var token = json["access_token"]?.ToString();
                return token ?? string.Empty;
            }
        }
    }
}
