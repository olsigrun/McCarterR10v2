using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Documents;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Shared;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Services.DocumentStorage;
using R10.Web.ViewComponents;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Security.Claims;
using System.Text.RegularExpressions;
using System.Threading.Tasks;

namespace R10.Web.Areas.Shared.Services
{
    public class DocumentsViewModelService : IDocumentsViewModelService
    {
        private readonly IDocumentService _docService;
        private ISystemSettings<DefaultSetting> _settings;
        private ISystemSettings<PatSetting> _patSettings;
        private ISystemSettings<TmkSetting> _tmkSettings;
        private ISystemSettings<GMSetting> _gmSettings;
        private readonly ICountryApplicationService _applicationService;
        private readonly IActionDueService<PatActionDue, PatDueDate> _patActionDueService;
        private readonly IActionDueService<TmkActionDue, TmkDueDate> _tmkActionDueService;
        private readonly IActionDueService<GMActionDue, GMDueDate> _gmActionDueService;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IGMMatterService _gmMatterService;
        private readonly IDocumentHelper _documentHelper;
        private readonly IMapper _mapper;
        private readonly IWorkflowViewModelService _workflowViewModelService;
        private readonly ClaimsPrincipal _user;
        private readonly ICPiUserGroupManager _groupManager;
        private readonly UserManager<CPiUser> _userManager;
        private readonly IDocumentsAIViewModelService _documentsAIViewModelService;
        

        private const string defaultDocTypeName = "Image";

        //add for deduplicate doc name --Yin
        private const string docNameSeparator = "--";


        public DocumentsViewModelService(
                    IDocumentService docService,
                    ISystemSettings<DefaultSetting> settings,
                    ISystemSettings<PatSetting> patSettings,
                    ISystemSettings<TmkSetting> tmkSettings,
                    ISystemSettings<GMSetting> gmSettings,
                    ICountryApplicationService applicationService,
                    IActionDueService<PatActionDue, PatDueDate> patActionDueService,
                    IActionDueService<TmkActionDue, TmkDueDate> tmkActionDueService,
                    IActionDueService<GMActionDue, GMDueDate> gmActionDueService,
                    ITmkTrademarkService trademarkService,
                    IGMMatterService gmMatterService,
                    IDocumentHelper documentHelper,
                    IMapper mapper, 
                    IWorkflowViewModelService workflowViewModelService,
                    ClaimsPrincipal user,
                    ICPiUserGroupManager groupManager,
                    UserManager<CPiUser> userManager, IDocumentsAIViewModelService documentsAIViewModelService)
                    
        {
            _docService = docService;
            _settings = settings;
            _patSettings = patSettings;
            _tmkSettings = tmkSettings;
            _gmSettings = gmSettings;
            _patActionDueService = patActionDueService;
            _tmkActionDueService = tmkActionDueService;
            _gmActionDueService = gmActionDueService;
            _applicationService = applicationService;
            _trademarkService = trademarkService;
            _gmMatterService = gmMatterService;

            _documentHelper = documentHelper;
            _mapper = mapper;
            _workflowViewModelService = workflowViewModelService;

            _user = user;
            _groupManager = groupManager;
            _userManager = userManager;
            _documentsAIViewModelService = documentsAIViewModelService;
        }

        public async Task<DocDocumentViewModel> CreateDocumentEditorViewModel(string documentLink, int folderId, int docId)
        {
            var model = new DocDocumentViewModel();
            if (docId > 0)
            {
                model = await _docService.DocDocuments.ProjectTo<DocDocumentViewModel>().FirstOrDefaultAsync(d => d.DocId == docId);
                if (model !=null) {
                    if (!string.IsNullOrEmpty(model.DocFileName))
                    {
                        var settings = await _settings.GetSetting();
                        var viewableExts = settings.ViewableDocs.Split("|");
                        model.IsDocViewable = viewableExts.Any(x => model.DocFileName.ToLower().EndsWith(x));
                    }
                    if (model.ThumbFileName == null && !string.IsNullOrEmpty(model.DocUrl))
                        model.ThumbFileName = "logo_url.png";

                    model.IsDocLinkable = !string.IsNullOrEmpty(model.DocUrl);

                    //build documentLink from the retrieved data
                    if (model.DocFolder != null)
                    {
                        documentLink = $"{model.DocFolder.SystemType}|{model.DocFolder.ScreenCode}|{model.DocFolder.DataKey}|{model.DocFolder.DataKeyValue}";
                    }

                    model.DefaultResponsibles = await _docService.GetDocResponsibleList(model.DocId);
                }
            }
            else
            {
                folderId = (await GetOrAddDefaultFolder(documentLink)).FolderId;

                var defaultDocType = await _docService.DocTypes.Where(d => d.DocTypeName == defaultDocTypeName).FirstOrDefaultAsync();
                if (defaultDocType != null)
                {
                    model.DocTypeId = defaultDocType.DocTypeId;
                    model.DocTypeName = defaultDocType.DocTypeName;
                }
                model.FolderId = folderId;
            }
            model.HasDefault = HasDefault(documentLink);
            model.ParentId = GetDataKeyValue(documentLink);
            return model;
        }

        public async Task<DefaultImageViewModel> GetDefaultImage(string system, string screenCode, string systemType, string dataKey, int dataKeyValue)
        {
            //folderId is needed when uploading new default image
            var docFolder = await _docService.DocFolders.FirstOrDefaultAsync(f => f.SystemType == systemType && f.DataKey == dataKey && f.DataKeyValue == dataKeyValue);
            if (docFolder == null)
                return new DefaultImageViewModel();

            //isImage checking is done in the view using ImageHelper.IsImageFile()
            var defaultImage = await _docService.DocDocuments.Where(d => d.FolderId == docFolder.FolderId && d.IsDefault)
                   .Select(d => new DefaultImageViewModel()
                   {
                       ImageId = d.DocId,
                       ImageFile = d.DocFile == null ? null : d.DocFile.DocFileName,
                       ImageTitle = d.DocName ?? "",
                       ImageTypeName = d.DocType != null ? d.DocType.DocTypeName : "",
                       ThumbnailFile = d.DocFile == null ? null : d.DocFile.ThumbFileName,
                       IsPublic = !d.IsPrivate,
                       System = system,
                       ScreenCode = screenCode,
                       Key = dataKeyValue,
                       FolderId = d.FolderId,
                       DriveItemId = d.DocFile == null ? null : d.DocFile.DriveItemId,
                       RootContainerId = d.DocFolder == null ? null : d.DocFolder.StorageRootContainerId,
                       DefaultFolderId = d.DocFolder == null ? null : d.DocFolder.StorageDefaultFolderId
                   }).FirstOrDefaultAsync();

            //return folder info if default image is not found
            return defaultImage ?? new DefaultImageViewModel()
            {
                System = system,
                ScreenCode = screenCode,
                Key = dataKeyValue,
                FolderId = docFolder.FolderId,
                RootContainerId = docFolder.StorageRootContainerId,
                DefaultFolderId = docFolder.StorageDefaultFolderId,
                IsPublic = true
            };
        }

        public async Task DeleteDocumentsByDriveItemId(string? driveItemId)
        {
            await _docService.DeleteDocumentsByDriveItemId(driveItemId);
        }

        public async Task DeleteDocumentsByFolderId(int folderId)
        {
            await _docService.DeleteDocumentsByFolderId(folderId);
        }

        public async Task<DocFile> AddDocFile(DocDocumentViewModel viewModel, string fileName, int fileSize, bool isImage)
        {
            var docFile = new DocFile
            {
                FileExt = Path.GetExtension(fileName).Replace(".", ""),
                UserFileName = fileName, //original casing
                FileSize = fileSize,
                IsImage = isImage,
                CreatedBy = viewModel.UpdatedBy,
                DateCreated = viewModel.LastUpdate,
                UpdatedBy = viewModel.UpdatedBy,
                LastUpdate = viewModel.LastUpdate,
                ForSignature = viewModel.ForSignature,
                SignedDoc = viewModel.SignedDoc,
                DriveItemId = viewModel.DriveItemId
            };

            await _docService.AddDocFile(docFile);
            viewModel.FileId = docFile.FileId;
            return docFile;
        }

        public async Task<DocFile?> GetDocFileByDocFileName(string docFileName)
        {
            return await _docService.DocFiles.AsNoTracking().Where(f => f.DocFileName == docFileName).FirstOrDefaultAsync();
        }

        public async Task<DocDocument> SaveDocument(DocDocumentViewModel viewModel)
        {
            var patSettings = await _patSettings.GetSetting();
            var tmkSettings = await _tmkSettings.GetSetting();
            var gmSettings = await _gmSettings.GetSetting();

            // save/update document
            var document = _mapper.Map<DocDocumentViewModel, DocDocument>(viewModel);
            if (document.DocId > 0)
            {
                if (viewModel.ReleaseFileLock)
                {
                    document.LockedBy = "";
                }
                await _docService.UpdateDocuments(viewModel.UpdatedBy, new List<DocDocument>() { document }, new List<DocDocument>(), new List<DocDocument>());

                if (patSettings.IsDocumentVerificationOn || tmkSettings.IsDocumentVerificationOn || gmSettings.IsDocumentVerificationOn)
                {
                    var docVerifications = await _docService.DocVerifications.Where(d => d.DocId == document.DocId).ToListAsync();
                    if (docVerifications.Any() && document.IsActRequired == false)
                    {
                        await _docService.UpdateDocVerifications(document.DocId, viewModel.UpdatedBy, new List<DocVerification>(), new List<DocVerification>(), docVerifications);
                    }
                }
            }
            else
            {
                await _docService.UpdateDocuments(viewModel.CreatedBy, new List<DocDocument>(), new List<DocDocument>() { document }, new List<DocDocument>());
                viewModel.DocId = document.DocId;

                //verification
                if (viewModel.IsActRequired && viewModel.VerificationActionList != null && viewModel.VerificationActionList.Length > 0)
                {
                    var verifications = new List<DocVerification>();
                    foreach (var item in viewModel.VerificationActionList)
                    {
                        var keyIdArr = item.Split("|");
                        var dataKey = keyIdArr[0];
                        var dataKeyValue = keyIdArr[1];
                        var keyValue = 0;
                        var temp = int.TryParse(dataKeyValue, out keyValue);

                        var verification = new DocVerification
                        {
                            DocId = viewModel.DocId,
                            ActionTypeID = dataKey.ToLower() == "actiontypeid" ? keyValue : 0,
                            ActId = dataKey.ToLower() == "actid" ? keyValue : 0,
                            CreatedBy = viewModel.UpdatedBy,
                            UpdatedBy = viewModel.UpdatedBy,
                            DateCreated = viewModel.LastUpdate,
                            LastUpdate = viewModel.LastUpdate
                        };

                        verifications.Add(verification);
                    }
                    await _docService.AddDocVerifications(verifications);
                }
            }

            var settings = await _settings.GetSetting();
            if (settings.IsDocumentUploadAIOn && document.DocFolder.DataKey == DataKey.Application)
            {
                await _documentsAIViewModelService.ProcessUploadedDocuments(new List<DocDocument> { document });
            }

            return document;
        }

        public async Task UpdateDocResponsible(List<string> responsibleList, string userName, int docId)
        {
            await _docService.UpdateDocResponsible(responsibleList, userName, docId);
        }

        public async Task<(bool IsNew, bool IsReassigned)> SaveResponsible(DocDocumentViewModel viewModel, string userName)
        {
            var hasNewResponsible = false;
            var hasResponsibleReassigned = false;
            var currentResponsibles = viewModel.Responsibles?.ToList();
            var oldResponsibles = await _docService.GetDocResponsibleList(viewModel.DocId);

            //If already has responsible
            //Check if there are new responsibles
            //Check if there are responsibles removed
            if (oldResponsibles != null && oldResponsibles.Count > 0)
            {
                if (currentResponsibles != null && currentResponsibles.Count > 0)
                {
                    //New responsibles not in existing responsibles (added)
                    if (currentResponsibles.Any(c => !oldResponsibles.Contains(c)))
                        hasNewResponsible = true;
                    //Existing responsibles not in new responsibles (deleted/reassigned)
                    if (oldResponsibles.Any(c => !currentResponsibles.Contains(c)))
                        hasResponsibleReassigned = true;
                }
                //All responsibles got deleted
                else
                {
                    hasResponsibleReassigned = true;
                }
            }
            //Brand new responsibles
            else
            {
                if (currentResponsibles != null && currentResponsibles.Count > 0)
                    hasNewResponsible = true;
            }

            //Save responsibleS
            if (viewModel.Responsibles != null && viewModel.Responsibles.Length > 0)
            {
                await _docService.UpdateDocResponsible(viewModel.Responsibles.ToList(), userName, viewModel.DocId);
            }
            else
            {
                await _docService.DeleteDocResponsible(viewModel.DocId);
            }

            return (hasNewResponsible, hasResponsibleReassigned);
        }

        public async Task<bool> SaveDocumentPopup(DocDocumentViewModel viewModel, string rootPath)
        {
            var patSettings = await _patSettings.GetSetting();
            var tmkSettings = await _tmkSettings.GetSetting();
            var gmSettings = await _gmSettings.GetSetting();

            // save any uploaded file
            if (viewModel.UploadedFiles != null)
            {
                var uploadedFile = viewModel.UploadedFiles.First();
                var fileName = uploadedFile.FileName.ToLower();
                //viewModel.DocTypeId = await _docService.GetDocTypeIdFromFileName(fileName);       // this is entered on screen
                var newFile = await AddDocFile(viewModel, uploadedFile.FileName, (int)uploadedFile.Length, uploadedFile.ContentType.Contains("image"));

                // get folder header for systemtype, screencode, etc.
                var folderHeader = await _docService.GetFolderHeader(viewModel.FolderId);

                if (await _documentHelper.SaveDocumentFileUpload(uploadedFile, newFile.DocFileName, newFile.ThumbFileName, folderHeader))
                {
                    //save document info to db
                    viewModel.FileId = newFile.FileId;
                    viewModel.UserFileName = fileName;

                    //reset source since user manually upload doc
                    viewModel.Source = DocumentSourceType.Manual;                    
                }
            }

            // save/update document
            await SaveDocument(viewModel);

            return true;
        }

        public async Task<bool> SaveUploadedDocuments(List<DocDocumentViewModel> viewModels)
        {
            var folderHeader = new DocFolderHeader();
            var folder = new DocFolder();

            if (viewModels.Any())
            {
                var viewModel = viewModels.First();
                folder = viewModel.DocFolder;

                folderHeader = new DocFolderHeader { SystemType = folder.SystemType, ScreenCode = folder.ScreenCode, ParentId = folder.DataKeyValue };
            }

            foreach (DocDocumentViewModel viewModel in viewModels)
            {
                var uploadedFile = viewModel.UploadedFile;
                var fileName = uploadedFile.FileName.ToLower(); 
                var newFile = await AddDocFile(viewModel, uploadedFile.FileName, (int)uploadedFile.Length, uploadedFile.ContentType.Contains("image"));

                if (await _documentHelper.SaveDocumentFileUpload(uploadedFile, newFile.DocFileName, newFile.ThumbFileName, folderHeader))
                {
                    //save document info to db
                    viewModel.FileId = newFile.FileId;
                }
            }

            List<DocDocument> documents = new List<DocDocument>();
            Dictionary<string, int> docNameDict = await GetDocNameListByFolderId(viewModels[0].FolderId);
            foreach (DocDocumentViewModel viewModel in viewModels)
            {
                string tempDocName = Path.GetFileNameWithoutExtension(viewModel.UserFileName);
                viewModel.DocName = UpdateDictAndGetName(ref docNameDict, tempDocName);
                viewModel.DocTypeId = await _docService.GetDocTypeIdFromFileName(viewModel.UserFileName);
                var document = _mapper.Map<DocDocumentViewModel, DocDocument>(viewModel);
                documents.Add(document);
            }
            await _docService.UpdateDocuments(viewModels.First().CreatedBy, new List<DocDocument>(), documents, new List<DocDocument>(), folder);
            foreach (var doc in documents) {
                var vm = viewModels.FirstOrDefault(vm => vm.DocName == doc.DocName && vm.DocTypeId == doc.DocTypeId);
                if (vm != null)
                    vm.DocId = doc.DocId;
            }

            var settings = await _settings.GetSetting();
            if (settings.IsDocumentUploadAIOn && folder.DataKey !=null && folder.DataKey==DataKey.Application)
            {
                await _documentsAIViewModelService.ProcessUploadedDocuments(documents);
            }
            return true;

        }

        public string GetDocumentBasePath() {
            return _documentHelper.GetDocumentBasePath();
        }

        public async Task<DocFolder> GetOrAddDefaultFolder(string documentLink)
        {
            var documentLinkArray = documentLink.Split("|");
            var systemType = documentLinkArray[0];
            var screenCode = documentLinkArray[1];
            var dataKey = documentLinkArray[2];
            var dataKeyValue = Convert.ToInt32(documentLinkArray[3]);

            var folder = await _docService.GetFolder(systemType, dataKey, dataKeyValue, "Documents", 0);

            if (folder == null) //try without parent id to avoid adding duplicate record
                folder = await _docService.DocFolders.FirstOrDefaultAsync(f => f.SystemType == systemType && f.DataKey == dataKey && f.DataKeyValue == dataKeyValue && f.FolderName == "Documents");

            if (folder == null)
                return await _docService.AddFolder(systemType, dataKey, screenCode, dataKeyValue, "Documents", 0, true);

            return folder;
        }

        public async Task<string> GenerateFolderName(string documentLink)
        {
            return await _docService.GenerateFolderName(documentLink);
        }

        public async Task<string> GetRootDocumentLink(string documentLink)
        {
            var parentDocLink = await _docService.GetParentDocumentLink(documentLink);
            if (string.IsNullOrEmpty(parentDocLink))
                return documentLink;

            return await GetRootDocumentLink(parentDocLink);
        }

        /// <summary>
        /// Get DocFolder or parent record's DocFolder
        /// </summary>
        /// <param name="documentLink"></param>
        /// <returns></returns>
        public async Task<DocFolder?> GetDefaultFolderByDocumentLink(string documentLink)
        {
            var folder = await GetFolderByDocumentLink(documentLink);
            if (folder == null || string.IsNullOrEmpty(folder.StorageRootContainerId))
            {
                var parentDocLink = await _docService.GetParentDocumentLink(documentLink);
                if (!string.IsNullOrEmpty(parentDocLink))
                    return  await GetDefaultFolderByDocumentLink(parentDocLink);
            }

            return folder;
        }

        public async Task<DocFolder?> GetFolderByDocumentLink(string documentLink)
        {
            var documentLinkArray = documentLink.Split("|"); //"P|Inv|InvId|[id]}"
            var systemType = documentLinkArray[0];
            var key = documentLinkArray[2];
            var value = int.Parse(documentLinkArray[3] ?? "0");
            return await _docService.DocFolders.FirstOrDefaultAsync(f => f.SystemType == systemType && f.DataKey == key && f.DataKeyValue == value);
        }

        public async Task<DocDocument?> GetDocumentByDriveItemId(string documentId)
        {
            return await _docService.DocDocuments.Include(d => d.DocFolder).FirstOrDefaultAsync(d => d.DocFile != null && d.DocFile.DriveItemId == documentId);
        }

        public async Task<int> GetDocTypeIdFromFileName(string fileName)
        {
            return await _docService.GetDocTypeIdFromFileName(fileName);
        }

        public async Task SaveFolderStorageSetting(DocFolder folder)
        {
            await _docService.SaveFolderStorageSetting(folder);
        }

        public async Task<List<string>> GetDocResponsibleList(int docId)
        {
            return await _docService.GetDocResponsibleList(docId);
        }

        public async Task<List<DocDocumentListViewModel>> ApplyCriteria(List<DocDocumentListViewModel> documents, List<QueryFilterViewModel> criteria) {

            var folder = criteria.FirstOrDefault(c => c.Property == "FolderId");
            var document = criteria.FirstOrDefault(c => c.Property == "DocId");
            var docName = criteria.FirstOrDefault(c => c.Property == "DocName");
            var docFileName = criteria.FirstOrDefault(c => c.Property == "DocFileName");
            var tag = criteria.FirstOrDefault(c => c.Property == "Tag");

            if (docName != null)
            {
                documents = documents.Where(i => i.DocName.ToLower().Contains(docName.Value.ToLower().Replace("%", ""))).ToList();
                criteria.Remove(docName);
            }

            if (docFileName != null)
            {
                documents = documents.Where(i => i.DocFileName.ToLower().Contains(docFileName.Value.ToLower().Replace("%", ""))).ToList();
                criteria.Remove(docFileName);
            }

            if (tag != null)
            {
                documents = documents.Where(i => i.Tags.Any(t => t.ToLower().Contains(tag.Value.ToLower().Replace("%", "")))).ToList();
                criteria.Remove(tag);
            }

            if (document != null)
            {
                if (document.Value != "0")
                {
                    var docId = Convert.ToInt32(document.Value);
                    documents = documents.Where(i => i.DocId == docId).ToList();
                    if (folder != null)
                    {
                        criteria.Remove(folder);
                        folder = null;
                    }
                }
                criteria.Remove(document);
            }

            if (folder != null)
            {
                if (folder.Value != "0")
                {
                    var parentFolderId = Convert.ToInt32(folder.Value);
                    var folderIds = await _docService.GetFolderIds(parentFolderId);
                    if (folderIds.Any())
                        documents = documents.Where(i => folderIds.Any(f => f == i.FolderId)).ToList();
                }
                criteria.Remove(folder);
            }

            criteria.ForEach(c => {
                if (!(c.Property.StartsWith("DateCreated") || c.Property == "FolderId" || c.Property == "DocId" || c.Property == "ParentId"))
                {
                    c.Operator = "contains";
                    c.Value = c.Value.Replace("%", "");
                }
            });
            return documents;
        }


        public async Task<bool> SaveDocumentFromStream(DocDocumentViewModel viewModel, MemoryStream stream, bool updateParentStamp = true)
        {
            var fileName = viewModel.DocFileName ?? "";
            var newFile = await AddDocFile(viewModel, fileName, 0, ImageHelper.IsImageFile(fileName));

            var documentLink = $"{viewModel.SystemType}|{viewModel.ScreenCode}|{viewModel.DataKey}|{viewModel.ParentId}";
            var folder = await GetOrAddDefaultFolder(documentLink);
            var folderHeader = new DocFolderHeader { SystemType = viewModel.SystemType, ScreenCode = viewModel.ScreenCode, ParentId = viewModel.ParentId };

            if (await _documentHelper.SaveDocumentFromStream(stream, newFile.DocFileName, folderHeader))
            {
                viewModel.FileId = newFile.FileId;
                viewModel.FolderId = folder.FolderId;

                string tempDocName = Path.GetFileNameWithoutExtension(viewModel.DocFileName);
                viewModel.DocTypeId = await _docService.GetDocTypeIdFromFileName(viewModel.DocFileName);
                viewModel.Author = viewModel.UpdatedBy;
                viewModel.DocName = tempDocName;

                var document = _mapper.Map<DocDocumentViewModel, DocDocument>(viewModel);
                await _docService.UpdateDocuments(viewModel.CreatedBy, new List<DocDocument>(), new List<DocDocument>() { document }, new List<DocDocument>(), folder, updateParentStamp);
            }
            return true;
        }


        public async Task<List<WorkflowViewModel>> GenerateCountryAppWorkflow(List<WorkflowEmailAttachmentViewModel> attachments, int parentId, bool isNewFileUpload = false, bool hasNewResponsible = false, bool hasResponsibleReassigned = false, string newRespUrl = "", string reassignedRespUrl = "")
        {
            var settings = await _settings.GetSetting();

            var workFlows = new List<WorkflowViewModel>();
            var application = await _applicationService.CountryApplications.Where(c => c.AppId == parentId).Include(c => c.Invention).FirstOrDefaultAsync();

            //var workflowActions = await _workflowViewModelService.GetCountryApplicationWorkflowActions(application, PatWorkflowTriggerType.NewFileUploaded, false);
            var workflowActions = new List<PatWorkflowAction>();

            if (isNewFileUpload)
                workflowActions.AddRange(await _workflowViewModelService.GetCountryApplicationWorkflowActions(application, PatWorkflowTriggerType.NewFileUploaded, false));

            if (hasNewResponsible)
                workflowActions.AddRange(await _workflowViewModelService.GetCountryApplicationWorkflowActions(application, PatWorkflowTriggerType.DocumentResponsibleAssigned, false));

            if (hasResponsibleReassigned)
                workflowActions.AddRange(await _workflowViewModelService.GetCountryApplicationWorkflowActions(application, PatWorkflowTriggerType.DocumentResponsibleReAssigned, false));

            workflowActions = workflowActions.Where(a => a.Workflow.SystemScreen == null || a.Workflow.SystemScreen.ScreenCode.ToLower() == "ca-workflow").ToList();
            workflowActions = _workflowViewModelService.ClearPatBaseWorkflowActions(workflowActions);

            if (workflowActions.Any())
            {
                //attachments.ForEach(a => a.FileName = a.FileName.ToLower());
                foreach (var item in workflowActions)
                {
                    var filteredAttachments = attachments;
                    if (!string.IsNullOrEmpty(item.Workflow.TriggerValueName))
                    {
                        filteredAttachments = attachments.Where(f => item.Workflow.TriggerValueName.ToLower().Replace("*", "").Split(',').Any(tv => f.FileName.ToLower().Contains(tv))).ToList();
                    }

                    if (filteredAttachments.Any())
                    {

                        var workFlow = new WorkflowViewModel
                        {
                            ActionTypeId = item.ActionTypeId,
                            ActionValueId = item.ActionValueId,
                            Preview = item.Preview,
                            AutoAttachImages = item.IncludeAttachments,
                            Attachments = filteredAttachments
                        };

                        if (item.Workflow.TriggerTypeId == (int)PatWorkflowTriggerType.DocumentResponsibleAssigned)
                        {
                            workFlow.EmailUrl = newRespUrl;
                            var addedResponsibleLog = new DocumentResponsibleDTO();

                            var docDocument = new DocDocument();
                            if (settings.IsSharePointIntegrationOn)
                            {
                                docDocument = await _docService.DocDocuments.AsNoTracking().SingleOrDefaultAsync(d => d.DocFile.DriveItemId == filteredAttachments.First().Id);
                            }
                            else
                            {
                                docDocument = await _docService.GetDocumentById(filteredAttachments.First().DocId);
                            }

                            if (docDocument != null)
                                addedResponsibleLog = await _docService.GetAddedDocResponsible(docDocument.DocId);

                            if (addedResponsibleLog != null) 
                                workFlow.EmailTo = await GetResponsibleEmail(addedResponsibleLog.GroupId, addedResponsibleLog.UserId);

                        }
                        else if (item.Workflow.TriggerTypeId == (int)PatWorkflowTriggerType.DocumentResponsibleReAssigned)
                        {                            
                            workFlow.EmailUrl = reassignedRespUrl;
                            var deletedResponsibleLog = new DocumentResponsibleDTO();

                            var docDocument = new DocDocument();
                            if (settings.IsSharePointIntegrationOn)
                            {
                                docDocument = await _docService.DocDocuments.AsNoTracking().SingleOrDefaultAsync(d => d.DocFile.DriveItemId == filteredAttachments.First().Id);
                            }
                            else
                            {
                                docDocument = await _docService.GetDocumentById(filteredAttachments.First().DocId);
                            }

                            if (docDocument != null)
                                deletedResponsibleLog = await _docService.GetDeletedDocResponsible(docDocument.DocId);                                                     

                            if (deletedResponsibleLog != null)
                                workFlow.EmailTo = await GetResponsibleEmail(deletedResponsibleLog.GroupId, deletedResponsibleLog.UserId);
                        }

                        workFlows.Add(workFlow);
                    }
                }

                var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.CreateAction).Distinct().ToList();
                foreach (var item in createActionWorkflows)
                {
                    await _applicationService.GenerateWorkflowAction(application.AppId, item.ActionValueId, DateTime.Now);
                }

                var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.CloseAction).Distinct().ToList();
                foreach (var item in closeActionWorkflows)
                {
                    await _applicationService.CloseWorkflowAction(application.AppId, item.ActionValueId);
                }

                return workFlows;
            }
            return null;
        }

        public async Task<List<WorkflowViewModel>> GenerateTrademarkWorkflow(List<WorkflowEmailAttachmentViewModel> attachments, int parentId, bool isNewFileUpload = false, bool hasNewResponsible = false, bool hasResponsibleReassigned = false, string newRespUrl = "", string reassignedRespUrl = "")
        {
            var settings = await _settings.GetSetting();

            var workFlows = new List<WorkflowViewModel>();
            var trademark = await _trademarkService.GetByIdAsync(parentId);

            //var workflowActions = await _workflowViewModelService.GetTrademarkWorkflowActions(trademark, TmkWorkflowTriggerType.NewFileUploaded, false);
            var workflowActions = new List<TmkWorkflowAction>();

            if (isNewFileUpload)
                workflowActions.AddRange(await _workflowViewModelService.GetTrademarkWorkflowActions(trademark, TmkWorkflowTriggerType.NewFileUploaded, false));

            if (hasNewResponsible)
                workflowActions.AddRange(await _workflowViewModelService.GetTrademarkWorkflowActions(trademark, TmkWorkflowTriggerType.DocumentResponsibleAssigned, false));

            if (hasResponsibleReassigned)
                workflowActions.AddRange(await _workflowViewModelService.GetTrademarkWorkflowActions(trademark, TmkWorkflowTriggerType.DocumentResponsibleReAssigned, false));

            workflowActions = workflowActions.Where(a => a.Workflow.SystemScreen == null || a.Workflow.SystemScreen.ScreenCode.ToLower() == "tmk-workflow").ToList();
            workflowActions = _workflowViewModelService.ClearTmkBaseWorkflowActions(workflowActions);
            if (workflowActions.Any())
            {
                //attachments.ForEach(a => a.FileName = a.FileName.ToLower());
                foreach (var item in workflowActions)
                {
                    var filteredAttachments = attachments;
                    if (!string.IsNullOrEmpty(item.Workflow.TriggerValueName))
                    {
                        filteredAttachments = attachments.Where(f => item.Workflow.TriggerValueName.ToLower().Replace("*", "").Split(',').Any(tv => f.FileName.ToLower().Contains(tv))).ToList();
                    }

                    if (filteredAttachments.Any())
                    {

                        var workFlow = new WorkflowViewModel
                        {
                            ActionTypeId = item.ActionTypeId,
                            ActionValueId = item.ActionValueId,
                            Preview = item.Preview,
                            AutoAttachImages = item.IncludeAttachments,
                            Attachments = filteredAttachments
                        };

                        if (item.Workflow.TriggerTypeId == (int)TmkWorkflowTriggerType.DocumentResponsibleAssigned)
                        {
                            workFlow.EmailUrl = newRespUrl;
                            var addedResponsibleLog = new DocumentResponsibleDTO();

                            var docDocument = new DocDocument();
                            if (settings.IsSharePointIntegrationOn)
                            {
                                docDocument = await _docService.DocDocuments.AsNoTracking().SingleOrDefaultAsync(d => d.DocFile.DriveItemId == filteredAttachments.First().Id);
                            }
                            else
                            {
                                docDocument = await _docService.GetDocumentById(filteredAttachments.First().DocId);
                            }

                            if (docDocument != null)
                                addedResponsibleLog = await _docService.GetAddedDocResponsible(docDocument.DocId);

                            if (addedResponsibleLog != null)
                                workFlow.EmailTo = await GetResponsibleEmail(addedResponsibleLog.GroupId, addedResponsibleLog.UserId);

                        }
                        else if (item.Workflow.TriggerTypeId == (int)TmkWorkflowTriggerType.DocumentResponsibleReAssigned)
                        {
                            workFlow.EmailUrl = reassignedRespUrl;
                            var deletedResponsibleLog = new DocumentResponsibleDTO();

                            var docDocument = new DocDocument();
                            if (settings.IsSharePointIntegrationOn)
                            {
                                docDocument = await _docService.DocDocuments.AsNoTracking().SingleOrDefaultAsync(d => d.DocFile.DriveItemId == filteredAttachments.First().Id);
                            }
                            else
                            {
                                docDocument = await _docService.GetDocumentById(filteredAttachments.First().DocId);
                            }

                            if (docDocument != null)
                                deletedResponsibleLog = await _docService.GetDeletedDocResponsible(docDocument.DocId);

                            if (deletedResponsibleLog != null)
                                workFlow.EmailTo = await GetResponsibleEmail(deletedResponsibleLog.GroupId, deletedResponsibleLog.UserId);
                        }

                        workFlows.Add(workFlow);
                    }
                }

                var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)TmkWorkflowActionType.CreateAction).Distinct().ToList();
                foreach (var item in createActionWorkflows)
                {
                    await _trademarkService.GenerateWorkflowAction(trademark.TmkId, item.ActionValueId);
                }

                var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)TmkWorkflowActionType.CloseAction).Distinct().ToList();
                foreach (var item in closeActionWorkflows)
                {
                    await _trademarkService.CloseWorkflowAction(trademark.TmkId, item.ActionValueId);
                }

                return workFlows;
            }
            return null;
        }

        public async Task<List<WorkflowViewModel>> GenerateGMWorkflow(List<WorkflowEmailAttachmentViewModel> attachments, int parentId, bool isNewFileUpload = false, bool hasNewResponsible = false, bool hasResponsibleReassigned = false, string newRespUrl = "", string reassignedRespUrl = "")
        {
            var settings = await _settings.GetSetting();

            var workFlows = new List<WorkflowViewModel>();
            var matter = await _gmMatterService.GetByIdAsync(parentId);

            //var workflowActions = await _workflowViewModelService.GetGeneralMatterWorkflowActions(matter, GMWorkflowTriggerType.NewFileUploaded, false);
            var workflowActions = new List<GMWorkflowAction>();

            if (isNewFileUpload)
                workflowActions.AddRange(await _workflowViewModelService.GetGeneralMatterWorkflowActions(matter, GMWorkflowTriggerType.NewFileUploaded, false));

            if (hasNewResponsible)
                workflowActions.AddRange(await _workflowViewModelService.GetGeneralMatterWorkflowActions(matter, GMWorkflowTriggerType.DocumentResponsibleAssigned, false));

            if (hasResponsibleReassigned)
                workflowActions.AddRange(await _workflowViewModelService.GetGeneralMatterWorkflowActions(matter, GMWorkflowTriggerType.DocumentResponsibleReAssigned, false));

            workflowActions = workflowActions.Where(a => a.Workflow.SystemScreen == null || a.Workflow.SystemScreen.ScreenCode.ToLower() == "gm-workflow").ToList();
            workflowActions = _workflowViewModelService.ClearGMBaseWorkflowActions(workflowActions);
            if (workflowActions.Any())
            {

                //attachments.ForEach(a => a.FileName = a.FileName.ToLower());
                foreach (var item in workflowActions)
                {
                    var filteredAttachments = attachments;
                    if (!string.IsNullOrEmpty(item.Workflow.TriggerValueName))
                    {
                        filteredAttachments = attachments.Where(f => item.Workflow.TriggerValueName.ToLower().Replace("*", "").Split(',').Any(tv => f.FileName.ToLower().Contains(tv))).ToList();
                    }

                    if (filteredAttachments.Any())
                    {

                        var workFlow = new WorkflowViewModel
                        {
                            ActionTypeId = item.ActionTypeId,
                            ActionValueId = item.ActionValueId,
                            Preview = item.Preview,
                            AutoAttachImages = item.IncludeAttachments,
                            Attachments = filteredAttachments
                        };

                        if (item.Workflow.TriggerTypeId == (int)GMWorkflowTriggerType.DocumentResponsibleAssigned)
                        {
                            workFlow.EmailUrl = newRespUrl;
                            var addedResponsibleLog = new DocumentResponsibleDTO();

                            var docDocument = new DocDocument();
                            if (settings.IsSharePointIntegrationOn)
                            {
                                docDocument = await _docService.DocDocuments.AsNoTracking().SingleOrDefaultAsync(d => d.DocFile.DriveItemId == filteredAttachments.First().Id);
                            }
                            else
                            {
                                docDocument = await _docService.GetDocumentById(filteredAttachments.First().DocId);
                            }

                            if (docDocument != null)
                                addedResponsibleLog = await _docService.GetAddedDocResponsible(docDocument.DocId);

                            if (addedResponsibleLog != null)
                                workFlow.EmailTo = await GetResponsibleEmail(addedResponsibleLog.GroupId, addedResponsibleLog.UserId);

                        }
                        else if (item.Workflow.TriggerTypeId == (int)GMWorkflowTriggerType.DocumentResponsibleReAssigned)
                        {
                            workFlow.EmailUrl = reassignedRespUrl;
                            var deletedResponsibleLog = new DocumentResponsibleDTO();

                            var docDocument = new DocDocument();
                            if (settings.IsSharePointIntegrationOn)
                            {
                                docDocument = await _docService.DocDocuments.AsNoTracking().SingleOrDefaultAsync(d => d.DocFile.DriveItemId == filteredAttachments.First().Id);
                            }
                            else
                            {
                                docDocument = await _docService.GetDocumentById(filteredAttachments.First().DocId);
                            }

                            if (docDocument != null)
                                deletedResponsibleLog = await _docService.GetDeletedDocResponsible(docDocument.DocId);

                            if (deletedResponsibleLog != null)
                                workFlow.EmailTo = await GetResponsibleEmail(deletedResponsibleLog.GroupId, deletedResponsibleLog.UserId);
                        }

                        workFlows.Add(workFlow);
                    }
                }

                var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CreateAction).Distinct().ToList();
                foreach (var item in createActionWorkflows)
                {
                    await _gmMatterService.GenerateWorkflowAction(parentId, item.ActionValueId);
                }

                var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CloseAction).Distinct().ToList();
                foreach (var item in closeActionWorkflows)
                {
                    await _gmMatterService.CloseWorkflowAction(parentId, item.ActionValueId);
                }

                return workFlows;
            }
            return null;
        }

        public async Task<List<WorkflowViewModel>> GeneratePatentActionWorkflow(List<WorkflowEmailAttachmentViewModel> attachments, int parentId)
        {
            var workFlows = new List<WorkflowViewModel>();
            var actionDue = await _patActionDueService.QueryableList.Where(a => a.ActId == parentId).Include(a => a.CountryApplication).ThenInclude(c => c.Invention).FirstOrDefaultAsync();
            var workflowActions = await _workflowViewModelService.GetPatActionDueWorkflowActions(actionDue, PatWorkflowTriggerType.NewFileUploaded, false);
            workflowActions = workflowActions.Where(a => a.Workflow.SystemScreen == null || a.Workflow.SystemScreen.ScreenCode.ToLower() == "act-workflow").ToList();
            workflowActions = _workflowViewModelService.ClearPatBaseWorkflowActions(workflowActions);

            if (workflowActions.Any())
            {
                attachments.ForEach(a => a.FileName = a.FileName.ToLower());
                foreach (var item in workflowActions)
                {
                    var filteredAttachments = attachments;
                    if (!string.IsNullOrEmpty(item.Workflow.TriggerValueName)) {
                        filteredAttachments = attachments.Where(f => item.Workflow.TriggerValueName.ToLower().Replace("*", "").Split(',').Any(tv => f.FileName.ToLower().Contains(tv))).ToList();
                    }

                    if (filteredAttachments.Any()) {

                        var workFlow = new WorkflowViewModel
                        {
                            ActionTypeId = item.ActionTypeId,
                            ActionValueId = item.ActionValueId,
                            Preview = item.Preview,
                            AutoAttachImages = item.IncludeAttachments,
                            Attachments = filteredAttachments
                        };
                        workFlows.Add(workFlow);
                    }
                }

                var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.CreateAction).Distinct().ToList();
                foreach (var item in createActionWorkflows)
                {
                    await _applicationService.GenerateWorkflowAction(parentId, item.ActionValueId, DateTime.Now);
                }

                var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.CloseAction).Distinct().ToList();
                foreach (var item in closeActionWorkflows)
                {
                    await _applicationService.CloseWorkflowAction(parentId, item.ActionValueId);
                }

                return workFlows;
            }
            return null;
        }

        public async Task<List<WorkflowViewModel>> GenerateTrademarkActionWorkflow(List<WorkflowEmailAttachmentViewModel> attachments, int parentId)
        {
            var workFlows = new List<WorkflowViewModel>();
            var actionDue = await _tmkActionDueService.QueryableList.Where(a => a.ActId == parentId).Include(t => t.TmkTrademark).FirstOrDefaultAsync();
            
            var workflowActions = await _workflowViewModelService.GetTmkActionDueWorkflowActions(actionDue, TmkWorkflowTriggerType.NewFileUploaded, false);
            workflowActions = workflowActions.Where(a => a.Workflow.SystemScreen == null || a.Workflow.SystemScreen.ScreenCode.ToLower() == "act-workflow").ToList();
            workflowActions = _workflowViewModelService.ClearTmkBaseWorkflowActions(workflowActions);
            if (workflowActions.Any())
            {
                attachments.ForEach(a => a.FileName = a.FileName.ToLower());
                foreach (var item in workflowActions)
                {
                    var filteredAttachments = attachments;
                    if (!string.IsNullOrEmpty(item.Workflow.TriggerValueName))
                    {
                        filteredAttachments = attachments.Where(f => item.Workflow.TriggerValueName.ToLower().Replace("*", "").Split(',').Any(tv => f.FileName.ToLower().Contains(tv))).ToList();
                    }

                    if (filteredAttachments.Any())
                    {
                        var workFlow = new WorkflowViewModel
                        {
                            ActionTypeId = item.ActionTypeId,
                            ActionValueId = item.ActionValueId,
                            Preview = item.Preview,
                            AutoAttachImages = item.IncludeAttachments,
                            Attachments = filteredAttachments
                        };
                        workFlows.Add(workFlow);
                    }
                }

                var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)TmkWorkflowActionType.CreateAction).Distinct().ToList();
                foreach (var item in createActionWorkflows)
                {
                    await _trademarkService.GenerateWorkflowAction(parentId, item.ActionValueId);
                }

                var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)TmkWorkflowActionType.CloseAction).Distinct().ToList();
                foreach (var item in closeActionWorkflows)
                {
                    await _trademarkService.CloseWorkflowAction(parentId, item.ActionValueId);
                }

                return workFlows;
            }
            return null;
        }

        public async Task<List<WorkflowViewModel>> GenerateGMActionWorkflow(List<WorkflowEmailAttachmentViewModel> attachments, int parentId)
        {
            var workFlows = new List<WorkflowViewModel>();
            var actionDue = await _gmActionDueService.QueryableList.Where(a => a.ActId == parentId).Include(g => g.GMMatter).FirstOrDefaultAsync();
            
            var workflowActions = await _workflowViewModelService.GetGMActionDueWorkflowActions(actionDue, GMWorkflowTriggerType.NewFileUploaded, false);
            workflowActions = workflowActions.Where(a => a.Workflow.SystemScreen == null || a.Workflow.SystemScreen.ScreenCode.ToLower() == "act-workflow").ToList();
            workflowActions = _workflowViewModelService.ClearGMBaseWorkflowActions(workflowActions);

            if (workflowActions.Any())
            {
                attachments.ForEach(a => a.FileName = a.FileName.ToLower());
                foreach (var item in workflowActions)
                {
                    var filteredAttachments = attachments;
                    if (!string.IsNullOrEmpty(item.Workflow.TriggerValueName))
                    {
                        filteredAttachments = attachments.Where(f => item.Workflow.TriggerValueName.ToLower().Replace("*", "").Split(',').Any(tv => f.FileName.ToLower().Contains(tv))).ToList();
                    }   

                    if (filteredAttachments.Any())
                    {
                        var workFlow = new WorkflowViewModel
                        {
                            ActionTypeId = item.ActionTypeId,
                            ActionValueId = item.ActionValueId,
                            Preview = item.Preview,
                            AutoAttachImages = item.IncludeAttachments,
                            Attachments = filteredAttachments
                        };
                        workFlows.Add(workFlow);
                    }
                }

                var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CreateAction).Distinct().ToList();
                foreach (var item in createActionWorkflows)
                {
                    await _gmMatterService.GenerateWorkflowAction(parentId, item.ActionValueId);
                }

                var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)GMWorkflowActionType.CloseAction).Distinct().ToList();
                foreach (var item in closeActionWorkflows)
                {
                    await _gmMatterService.CloseWorkflowAction(parentId, item.ActionValueId);
                }

                return workFlows;
            }
            return null;
        }

        protected bool HasDefault(string documentLink)
        {
            var documentLinkArray = documentLink.Split("|");
            var screenCode = documentLinkArray[1];
            bool hasDefault = screenCode == ScreenCode.Invention || screenCode == ScreenCode.Application || screenCode == ScreenCode.Trademark;
            return hasDefault;
        }

        protected int GetDataKeyValue(string documentLink)
        {
            var documentLinkArray = documentLink.Split("|");
            return Convert.ToInt32(documentLinkArray[3]);
        }

        //add for doc name deduplication --Yin
        protected async Task<Dictionary<string, int>> GetDocNameListByFolderId(int folderId)
        {
            var documents = await GetDocumentsByFolderId(folderId);
            Dictionary<string, int> docNameList = new Dictionary<string, int>();
            Regex regex = new Regex(docNameSeparator + @"(\d+)$");
            foreach (var doc in documents)
            {
                string docName = doc.DocName;
                int docNo = 0;
                if (regex.Match(docName).Success)
                {
                    int lastOccurrOfSeparator = docName.LastIndexOf(docNameSeparator);
                    string newdocName = docName.Substring(0, lastOccurrOfSeparator);
                    docNo = Int32.Parse(docName.Substring(lastOccurrOfSeparator + docNameSeparator.Length));
                    if (docNameList.ContainsKey(newdocName))
                    {
                        if (docNameList[newdocName] < docNo) docNameList[newdocName] = docNo;
                    }
                    else
                    {
                        docNameList[newdocName] = 0;
                    }
                }
                else
                {
                    docNameList[docName] = (docNameList.ContainsKey(docName)) ? docNameList[docName] + 1 : 0;
                }
            }
            return docNameList;
        }

        protected string UpdateDictAndGetName(ref Dictionary<string, int> dict, string docName)
        {
            if (dict.ContainsKey(docName))
            {
                int docNo = dict[docName] + 1;
                dict[docName] = docNo;
                docName = docName + docNameSeparator + docNo;
            }
            else
            {
                dict[docName] = 0;
            }
            return docName;
        }

        protected async Task<List<DocDocumentListViewModel>> GetDocumentsByFolderId(int folderId)
        {
            var model = await _docService.DocDocuments.Where(d => d.FolderId == folderId).ProjectTo<DocDocumentListViewModel>().ToListAsync();
            var defaultFileIcon = await _docService.DocIcons.Where(i => i.FileExt == "filedefault").Select(i => i.IconClass).FirstOrDefaultAsync();
            model.Where(r => string.IsNullOrEmpty(r.IconClass)).Each(r => r.IconClass = defaultFileIcon);

            // mark viewable/linkable files
            var settings = await _settings.GetSetting();
            var viewableExts = settings.ViewableDocs.Split("|");
            model.Where(r => !string.IsNullOrEmpty(r.DocFileName)).Each(r => r.IsDocViewable = viewableExts.Any(x => r.DocFileName.ToLower().EndsWith(x)));
            model.Where(r => !string.IsNullOrEmpty(r.DocUrl)).Each(r => r.IsDocLinkable = true);

            return model;
        }

        protected async Task<string> GetResponsibleEmail(string groupIds = "", string userIds = "")
        {
            var emailStr = "";
            var emailList = new List<string>();
            if (!string.IsNullOrEmpty(groupIds))
            {
                var groupIdList = groupIds.Split("|").Where(d => !string.IsNullOrEmpty(d))
                                            .Select(d =>
                                            {
                                                int intVal;
                                                bool isInt = int.TryParse(d, out intVal);
                                                return new { intVal, isInt };
                                            })
                                            .Where(d => d.isInt).Select(d => d.intVal).ToList();
                foreach (var id in groupIdList)
                {
                    var users = _groupManager.GetUsers(id);
                    if (users.Any())
                    {
                        emailList.AddRange(users.Where(d => !string.IsNullOrEmpty(d.Email)).Select(x => x.Email).ToList());
                    }
                }
                
            }
            
            if (!string.IsNullOrEmpty(userIds))
            {
                var userIdList = userIds.Split("|").Where(d => !string.IsNullOrEmpty(d)).ToList();
                foreach (var id in userIdList)
                {
                    var user = await _userManager.FindByIdAsync(id);
                    if (user != null)
                    {
                        emailList.Add(user.Email);
                    }
                }                
            }

            if (emailList.Count > 0) emailStr = string.Join(";", emailList.Distinct().ToList());
            
            return emailStr;
        }

        public async Task MarkForSignature(int fileId, string documentLink, int qeSetupId, string roleLink, bool isDMSInventorSignature = false)
        {
            await _docService.MarkForSignature(fileId, documentLink, qeSetupId, roleLink, isDMSInventorSignature);
        }
    }
}
