using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Api.Models;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using R10.Web.Security;
using OpenIddict.Validation.AspNetCore;
using R10.Core.DTOs;
using Sustainsys.Saml2.Metadata;
using R10.Core;
using R10.Core.Exceptions;
using Newtonsoft.Json;
using System.Text;
using R10.Web.Services.DocumentStorage;
using System.Runtime.Serialization.Formatters.Binary;
using System.IO.Compression;
using R10.Web.Services;
using Microsoft.Extensions.Options;
using System.Net;
using R10.Core.Entities.Shared;
using R10.Web.Services.SharePoint;
using ActiveQueryBuilder.Web.Server.Models;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using Microsoft.Graph;
using R10.Core.Identity;

namespace R10.Web.Api.Patent
{
    [Route("api/patent/[controller]")]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = IDSAuthorizationPolicy.CanAccessSystem)]
    [ApiController]
    public class PatIDSController : WebApiControllerBase
    {
        private readonly ICountryApplicationService _applicationService;
        private readonly ICountryApplicationViewModelService _applicationViewModelService;
        private readonly IPatIDSService _idsService;

        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly ISystemSettings<DefaultSetting> _defaultSettings;

        private readonly IDocumentService _docService;
        private readonly IDocumentStorage _documentStorage;
        private readonly GraphSettings _graphSettings;
        private readonly ISharePointService _sharePointService;

        private readonly IEntityService<PatIDSDownloadWebSvc> _idsLogService;

        private readonly ServiceAccount _serviceAccount;

        public PatIDSController(
            ICountryApplicationService applicationService,
            ICountryApplicationViewModelService applicationViewModelService,
            IPatIDSService idsService,
            ISystemSettings<PatSetting> patSettings,
            ISystemSettings<DefaultSetting> defaultSettings,
            IDocumentService docService,
            IDocumentStorage documentStorage,
            ISharePointService sharePointService,
            IOptions<GraphSettings> graphSettings,
            IEntityService<PatIDSDownloadWebSvc> idsLogService,
            IEntityService<WebServiceLog> logService,
            IOptions<ServiceAccount> serviceAccount
            ) : base(logService)
        {
            _applicationService = applicationService;
            _applicationViewModelService = applicationViewModelService;
            _idsService = idsService;

            _patSettings = patSettings;
            _defaultSettings = defaultSettings;

            _docService = docService;
            _documentStorage = documentStorage;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;

            _idsLogService = idsLogService;

            _serviceAccount = serviceAccount.Value;
        }

        /// <summary>
        /// Download IDS Documents    
        /// POST api/patent/patids/idsdownload/
        /// </summary>
        /// <param name="patIDSSearchApi"></param>
        /// <returns></returns>
        [HttpPost("IDSDownload")]        
        public async Task<IActionResult> IDSDownload([FromBody] PatIDSSearchApi? patIDSSearchApi = null)
        {
            //Only allow scheduler or cpiAdmin users
            var userName = User.GetUserName();
            if (userName != _serviceAccount.UserName && !(User.IsSuper())) return Unauthorized();

            var defaultSettings = await _defaultSettings.GetSetting();

            DateTime runDate = DateTime.Now;           
            var logId = await InitWebService("IDSDownload", runDate, null, runDate);
            try
            {
                var searchInput = new List<PatIDSSearchInputDTO>();

                if (patIDSSearchApi == null) patIDSSearchApi = new PatIDSSearchApi();

                var appIds = string.Empty; 
                if (patIDSSearchApi != null && patIDSSearchApi.AppIds != null &&patIDSSearchApi.AppIds.Count > 0)
                    appIds = string.Join(",", patIDSSearchApi.AppIds);

                if (patIDSSearchApi != null)
                    searchInput = await _idsService.GetIDSDownloadList(patIDSSearchApi.MaxAttempts, appIds);

                if (searchInput.Any())
                {
                    searchInput = searchInput.Take(patIDSSearchApi!.MaxToSearch > 25 ? 25 : patIDSSearchApi.MaxToSearch).ToList();

                    var settings = await _patSettings.GetSetting();
                    string serviceUrl = settings.IDSDownloadURL ?? ""; 
                    string searchUrl = $"{serviceUrl}/IDSScrapeDownload";  
                    //Passing data to api for getting pdf files in byte array
                    using (var client = new HttpClient())
                    {
                        if (patIDSSearchApi != null && patIDSSearchApi.TimeOut == 0)
                            client.Timeout = Timeout.InfiniteTimeSpan;
                        else
                            client.Timeout = TimeSpan.FromMinutes(patIDSSearchApi != null ? patIDSSearchApi.TimeOut : 5);

                        using (var request = new HttpRequestMessage())
                        {
                            //Prepare and send request for processing - START
                            request.RequestUri = new Uri(searchUrl);
                            request.Method = HttpMethod.Post;

                            var searchParam = searchInput.DistinctBy(d => new { d.SearchStr, d.KindCode }).ToList();
                            //Re-use download links if exists
                            var downloadedList = new List<PatIDSSearchOutDTO>();
                            if (patIDSSearchApi != null && patIDSSearchApi.CheckPreviousDownload)
                            {
                                downloadedList = await CheckPreviousDownload(searchParam.Select(d => d.SearchStr ?? "").Where(d => !string.IsNullOrEmpty(d)).ToList());
                                if (downloadedList.Count > 0) searchParam.RemoveAll(d => downloadedList.Any(s => s.SearchStr == d.SearchStr));
                            }                            

                            var jsonData = JsonConvert.SerializeObject(new PatIDSSearchParam
                            {
                                Criteria = searchParam,
                                DiffTolerance = patIDSSearchApi != null ? patIDSSearchApi.DiffTolerance : 1
                            });

                            var postData = new StringContent(jsonData, Encoding.UTF8, "application/json");
                            request.Content = postData;

                            HttpResponseMessage response = await client.SendAsync(request);
                            if (response.StatusCode != System.Net.HttpStatusCode.OK)
                            {
                                var responseMsg = response.Content.ReadAsStringAsync().Result;
                                throw new Exception("Error within API: " + responseMsg);
                            };

                            var stringResponse = await response.Content.ReadAsStringAsync();
                            var result = JsonConvert.DeserializeObject<List<PatIDSSearchOutDTO>>(stringResponse);
                            //Prepare and send request for processing - END
                            //Got processed data                                                        
                                                        
                            //Keep log and download attempt
                            var newLogs = searchInput.Select(d => new PatIDSDownloadWebSvc()
                            {
                                LogId = logId,
                                AppId = d.AppId,
                                RelatedCasesId = d.RelatedCasesId,
                                SearchStr = d.SearchStr,
                                FileId = 0,
                                Attempts = 1,
                                DocFilePath = null,
                                DownloadLink = null

                            }).ToList();                            
                            var existingLogs = _idsLogService.QueryableList.AsEnumerable()
                                                .Where(d => searchInput.Any(s => s.AppId == d.AppId && s.RelatedCasesId == d.RelatedCasesId))
                                                .GroupBy(grp => new { grp.AppId, grp.RelatedCasesId })
                                                .Select(d => new
                                                {
                                                    AppId = d.Key.AppId,
                                                    RelatedCasesId = d.Key.RelatedCasesId,
                                                    Attempts = d.Select(s => s.Attempts).Max()
                                                })
                                                .ToList();                            
                            foreach( var existingLog in existingLogs)
                            {
                                var newLog = newLogs.Where(d => d.AppId == existingLog.AppId && d.RelatedCasesId == existingLog.RelatedCasesId).FirstOrDefault();
                                if (newLog != null)
                                {
                                    newLog.Attempts = existingLog.Attempts + 1;
                                }
                            }

                            //Save files if found
                            if (result != null && result.Count() > 0)
                            {
                                if (patIDSSearchApi != null && patIDSSearchApi.CheckPreviousDownload && downloadedList.Count > 0) result.AddRange(downloadedList);

                                var idsRelatedCases = new List<PatIDSRelatedCase>();

                                //Download document and save
                                foreach (var item in result)
                                {
                                    var fileId = 0;
                                    var fileName = "";
                                    var fileExtension = "pdf";

                                    //Download document 
                                    byte[] fileData = null;

                                    using (var wc = new HttpClient())
                                    {
                                        try
                                        {
                                            if (!string.IsNullOrEmpty(item.FileUrl))
                                                fileData = await wc.GetByteArrayAsync(new Uri(item.FileUrl));
                                        }
                                        catch (Exception ex)
                                        {
                                            //Avoid missing files/getting blocked by google
                                            var errorMsg = ex.Message;
                                            continue;
                                        }                                        
                                    }
                                    if (fileData != null && fileData.Length > 0)
                                    {
                                        fileName = (item.FileUrl ?? "").Split("/").Last();
                                        fileExtension = fileName.Split(".").Last();
                                    }
                                    else
                                        continue;

                                    //Save physical file                                    
                                    foreach (var foundItem in searchInput.Where(d => d.SearchStr == item.SearchStr))
                                    {
                                        
                                        var ms = new MemoryStream(fileData);
                                        IFormFile formFile = new FormFile(ms, 0, fileData.Length, foundItem.SearchStr ?? "", fileName);
                                        //Save physical file using SharePoint
                                        if (defaultSettings.IsSharePointIntegrationOn)
                                        {
                                            var existing = await _idsService.IDSRelatedCases.Where(r => r.AppId == Convert.ToInt32(foundItem.AppId) && r.DocFilePath == fileName && r.RelatedCasesId != foundItem.RelatedCasesId).AnyAsync();
                                            if (existing)
                                            {
                                                fileName = "CPI_" + fileName;
                                            }
                                            await SaveToSharePoint(formFile, Convert.ToInt32(foundItem.AppId));
                                        }
                                        //Save physical file to storage (Azure/FileSystem)
                                        else
                                        {
                                            fileId = await _docService.AddFileToFileHandler(fileName, userName);
                                            fileName = fileId + "." + fileExtension;
                                            await SaveToStorage(formFile, fileName, Convert.ToInt32(foundItem.AppId));
                                        }
                                        ms.Dispose();

                                        var logDocFilePath = string.Empty;
                                        //Update tblPatRelatedCase record 
                                        var idsRelatedCase = await _idsService.IDSRelatedCases.AsNoTracking().Where(r => r.RelatedCasesId == foundItem.RelatedCasesId).FirstOrDefaultAsync();
                                        if (idsRelatedCase != null)
                                        {
                                            logDocFilePath = fileName;
                                            idsRelatedCase.FileId = fileId;
                                            idsRelatedCase.DocFilePath = fileName;
                                            idsRelatedCase.UpdatedBy = userName;
                                            idsRelatedCase.LastUpdate = runDate;

                                            idsRelatedCases.Add(idsRelatedCase);
                                        }

                                        //Keep log
                                        var addLog = newLogs.FirstOrDefault(d => d.AppId == foundItem.AppId && d.RelatedCasesId == foundItem.RelatedCasesId);
                                        if (addLog != null)
                                        {
                                            addLog.FileId = fileId;
                                            addLog.DocFilePath = logDocFilePath;
                                            addLog.DownloadLink = item.FileUrl;
                                        }                                                                                                                      
                                    }
                                }

                                if (idsRelatedCases.Any()) await _idsService.SaveIDSRelatedCaseDocs(idsRelatedCases);

                                if (newLogs.Any()) await _idsLogService.Add(newLogs);
                                
                                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, newLogs.Count + existingLogs.Count, DateTime.Now);
                                return Ok();
                            }
                            else
                            {
                                if (newLogs.Any()) await _idsLogService.Add(newLogs);
                                
                                await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, 0, DateTime.Now);
                                return Ok();
                            }
                        }
                    }
                }
                else
                {
                    await UpdateWebServiceLog(logId, CPiWebApiStatus.Success, 0, DateTime.Now);
                    return Ok();
                }
            }
            catch (Exception ex)
            {
                await UpdateWebServiceLog(logId, CPiWebApiStatus.Failed);
                var error = ex.Message + "|StackTrace: " + ex.StackTrace;
                if (ex.InnerException != null)
                {
                    error += "|Inner Exception: " + ex.InnerException.Message != null ? ex.InnerException.Message.ToString() : ex.InnerException.ToString();
                    error += "|InnerStackTrace: " + ex.InnerException.StackTrace;
                }                    
                return BadRequest(error);
            }
        }

        protected async Task SaveToStorage(IFormFile formFile, string fileName, int appId)
        {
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

        protected async Task SaveToSharePoint(IFormFile formFile, int appId)
        {            
            const string idsRefSharePointFolder = "References";
            var ctryApp = await _applicationService.GetById(appId);
            if (ctryApp != null)
            {
                var graphClient = _sharePointService.GetGraphClientByClientCredentials();                
                var recKey = SharePointViewModelService.BuildRecKey(ctryApp.CaseNumber, ctryApp.Country, ctryApp.SubCase);                
                var folders = SharePointViewModelService.GetDocumentFolders(idsRefSharePointFolder, recKey);
                                
                using (var stream = new MemoryStream())
                {
                    formFile.CopyTo(stream);
                    stream.Position = 0;
                    await graphClient.UploadSiteFile(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.IDS, folders, stream, formFile.FileName);
                }
            }
        }

        protected async Task<List<PatIDSSearchOutDTO>> CheckPreviousDownload(List<string> searchList)
        {
            var data = await _idsLogService.QueryableList.Where(d => !string.IsNullOrEmpty(d.DownloadLink) && searchList.Contains(d.SearchStr ?? ""))
                                            .GroupBy(grp => new { grp.SearchStr })
                                            .Select(d => new PatIDSSearchOutDTO()
                                            {
                                                SearchStr = d.Key.SearchStr,                                                
                                                FileUrl = d.First().DownloadLink ?? ""
                                            })
                                            .ToListAsync();

            return data.Where(d => !string.IsNullOrEmpty(d.SearchStr) && !string.IsNullOrEmpty(d.FileUrl)).ToList();
        }
    }
}
