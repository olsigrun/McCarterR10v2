using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using Microsoft.Extensions.Options;
using R10.Core;
using R10.Core.Entities.Documents;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using R10.Core.Entities.RMS;
using R10.Core.Entities.Shared;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.RMS;
using R10.Core.Services.Documents;
using R10.Web.Areas.Shared.Controllers;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.IManageModels;
using R10.Web.Security;
using R10.Web.Services;
using R10.Web.Services.iManage;
using R10.Web.Services.MailDownload;
using R10.Web.ViewComponents;
using System.Text.Json;

namespace R10.Web.Controllers
{
    [Authorize()]
    [iManageAuthorizationFilter()]
    [ServiceFilter(typeof(ExceptionFilter))]
    public class iManageWorkController : DocumentUploadController
    {
        private readonly IiManageClientFactory _iManageClientFactory;
        private readonly IiManageAuthProvider _authProvider;
        private readonly iManageSettings _iManageSettings;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;
        private readonly IRMSDueDocService _rmsDueDocService;

        public iManageWorkController(
            IiManageClientFactory iManageClientFactory,
            IiManageAuthProvider authProvider,
            IOptions<iManageSettings> iManageSettings,
            IStringLocalizer<SharedResource> localizer,
            IMailDownloadService mailDownloadService,
            IOptions<GraphSettings> graphSettings,
            IOptions<ServiceAccount> serviceAccount,
            ILogger<DocDocumentsController> logger,
            IAuthorizationService authService,
            ISystemSettings<DefaultSetting> settings,
            ISystemSettings<PatSetting> patSettings,
            ISystemSettings<TmkSetting> tmkSettings,
            ISystemSettings<GMSetting> gmSettings,
            IDocumentsViewModelService docViewModelService,
            IMapper mapper,
            IRMSDueDocService rmsDueDocService
            ) : base(mailDownloadService, docViewModelService, graphSettings, serviceAccount, logger, authService, settings, patSettings, tmkSettings, gmSettings)
        {
            _iManageClientFactory = iManageClientFactory;
            _authProvider = authProvider;
            _iManageSettings = iManageSettings.Value;
            _localizer = localizer;
            _mapper = mapper;
            _rmsDueDocService = rmsDueDocService;
        }

        [HttpGet]
        public async Task<IActionResult> Setup(string documentLink, string? token)
        {
            var permission = GetViewerPermission(token);
            if (!permission.CanSetupFolder)
                return Forbid();

            if (string.IsNullOrEmpty(documentLink))
                return BadRequest();            
            
            var model = new SetupViewModel() { Permission = permission };
            var folder = await _docViewModelService.GetFolderByDocumentLink(documentLink);
            if (folder != null)
            {
                model.DocDefaultFolderId = folder.StorageDefaultFolderId;

                if (!string.IsNullOrEmpty(folder.StorageRootContainerId))
                {
                    using (var client = await _iManageClientFactory.GetClient())
                    {
                        var container = await client.GetContainer(folder.StorageRootContainerId);
                        if (container == null || container.Id != folder.StorageRootContainerId)
                        {
                            //container is deleted or user has no permission
                            //todo: get user's permission to the container ??? (no api endoint for this)
                            //allow admin to edit
                            if (User.IsAdmin())
                                model.DocRootContainerId = folder.StorageRootContainerId;
                            else
                                return Forbid();
                        }
                        else
                        {
                            model.DocRootContainerId = container.Id;
                            model.DocRootContainerName = container.Name;
                        }

                    }
                }
            }

            return PartialView("_Setup", model);
            
        }

        [ValidateAntiForgeryToken]
        [HttpPost, ActionName("Setup")]
        public async Task<IActionResult> SaveSetUp(string documentLink, string? rootContainerId, string? defaultFolderId, string? token)
        {
            if (!(GetViewerPermission(token).CanSetupFolder))
                return Forbid();

            if (string.IsNullOrEmpty(documentLink))
                return BadRequest();

            await SaveFolderStorageSetting(documentLink, rootContainerId, defaultFolderId);

            return Ok();
        }

        public async Task<IActionResult> GetFolderTree(string? containerId, string pageId, string documentLink, string? token)
        {
            if (string.IsNullOrEmpty(documentLink))
                return BadRequest();

            using (var client = await _iManageClientFactory.GetClient())
            {
                var docFolder = await _docViewModelService.GetDefaultFolderByDocumentLink(documentLink);
                var rootContainerId = "";

                if (docFolder == null && _iManageSettings.AutoCreateWorkspace)
                {
                    var rootDocumentLink = await _docViewModelService.GetRootDocumentLink(documentLink);
                    var name = await _docViewModelService.GenerateFolderName(rootDocumentLink);

                    docFolder = await CreateWorkspace(rootDocumentLink, name);
                }

                if (docFolder != null)
                {
                    rootContainerId = docFolder.StorageRootContainerId;
                    if (string.IsNullOrEmpty(containerId))
                        containerId = docFolder.StorageDefaultFolderId;
                }

                var container = await client.GetContainer(rootContainerId);
                var folders = await client.GetFolderTree(rootContainerId);
                var permission = GetViewerPermission(token);

                return PartialView("_FolderTree", new FolderTreeViewModel()
                {
                    PageId = pageId,
                    ContainerId = containerId,
                    RootContainer = container,
                    Folders = folders,
                    Permission = permission
                });
            }
        }

        public IActionResult GetViewer(DocumentDisplayOption displayOption, string pageId, string? token)
        {
            var model = new DocumentViewerViewModel()
            {
                PageId = pageId,
                Permission = GetViewerPermission(token)
            };

            if (displayOption == DocumentDisplayOption.GalleryView)
                return PartialView("_DocumentGallery", model);

            return PartialView("_DocumentGrid", model);
        }

        public async Task<IActionResult> ViewerRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> criteria)
        {
            var model = new List<DocumentViewModel>();
            var containerId = criteria?.GetContainerId();

            if (!string.IsNullOrEmpty(containerId))
            {
                using (var client = await _iManageClientFactory.GetClient())
                {
                    var includeSubFolders = criteria?.Any(f => f.Property == "IncludeSubFolders") ?? false;
                    var documents = await client.GetDocuments(containerId, criteria);
                    var container = await client.GetContainer(containerId);
                    var folders = new Dictionary<string, string>();
                    var parentFolders = new Dictionary<int, string>();

                    if (includeSubFolders)
                    {
                        var library = client.GetLibrary(containerId);
                        parentFolders = (await client.GetParentFolders(containerId, documents.Select(d => d.DocumentNumber).ToArray()))
                                .ToDictionary(f => f.DocumentNumber, f => $"{library}!{f.FolderNumber}");
                        var foldersResponse = await client.GetFolders(containerId);
                        if (foldersResponse?.Data != null)
                            folders = foldersResponse.Data.ToDictionary(f => f.Id ?? "", f => f.Name ?? "");
                    }

                    model = documents.Select(d => new DocumentViewModel()
                    {
                        Id = d.Id,
                        Title = d.GetFileName(),
                        Author = d.Author,
                        Version = d.Version,
                        Size = d.Size,
                        ContainerId = includeSubFolders ? parentFolders.GetValueOrDefault(d.DocumentNumber) : containerId,
                        ContainerName = includeSubFolders ? folders.GetValueOrDefault(parentFolders.GetValueOrDefault(d.DocumentNumber) ?? "") : container.Name,
                        IconClass = d.GetIcon(),
                        Type = d.Type,
                        LastUser = d.LastUser,
                        EditDate = d.EditDate,
                        CreateDate = d.CreateDate,
                        IsImage = d.IsImage(),
                        ImageUrl = Url.Action("Download", "iManageWork", new { area = "", id = d.Id }),
                        WorkUrl = Url.Action("Open", "iManageWork", new { area = "", id = d.Id })
                    }).ToList();
                }
            }

            return Json(model.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GetContainer(string? containerId)
        {
            using (var client = await _iManageClientFactory.GetClient())
            {
                var container = await client.GetContainer(containerId);
                return Ok(container);
            }
        }

        public async Task<IActionResult> GetFolderList(string containerId)
        {
            using (var client = await _iManageClientFactory.GetClient())
            {
                var foldersResponse = await client.GetFolders(containerId);
                if (foldersResponse != null && foldersResponse.Data?.Count > 0)
                {
                    var folderList = foldersResponse.ToFolderList(containerId);
                    folderList.Insert(0, new FolderListItem());
                    return Ok(folderList);
                }

                return Ok(new List<FolderListItem>());
            }
        }

        public async Task<IActionResult> GetDocumentNames(string containerId)
        {
            using (var client = await _iManageClientFactory.GetClient())
            {
                var documents = await client.GetDocuments(containerId, true);
                return Ok(documents.Select(d => new { Name = d.Name }).Distinct().OrderBy(d => d.Name).ToList());
            }
        }

        public async Task<IActionResult> GetTypes([DataSourceRequest] DataSourceRequest request)
        {
            using (var client = await _iManageClientFactory.GetClient())
            {
                var types = await client.GetTypes();
                return Ok(types.Where(t => !((t.AppExtension ?? "").StartsWith("%"))).Select(t => new { Value = t.Id, Text = (t.AppExtension ?? "").ToUpper() }).OrderBy(t => t.Text).ToList());
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> MoveFolder(string folderId, string destinationFolderId, string? token)
        {
            if (!(GetViewerPermission(token).CanEdit))
                return Forbid();

            using (var client = await _iManageClientFactory.GetClient())
            {
                if (await client.MoveFolder(folderId, destinationFolderId))
                    return Ok();

                return BadRequest();
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CreateFolder(string id, string name, ContainerType parentContainerType, string? token)
        {
            if (!(GetViewerPermission(token).CanEdit))
                return Forbid();

            using (var client = await _iManageClientFactory.GetClient())
            {
                Folder? folder;
                if (parentContainerType == ContainerType.Workspace)
                    folder = await client.CreateRootFolder(id, name);
                else
                    folder = await client.CreateSubFolder(id, name);

                if (folder != null && !string.IsNullOrEmpty(folder.Id))
                    return Ok();

                return BadRequest();
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> RenameFolder(string id, string name, string? token)
        {
            if (!(GetViewerPermission(token).CanEdit))
                return Forbid();

            using (var client = await _iManageClientFactory.GetClient())
            {
                if (await client.RenameFolder(id, name))
                    return Ok();

                return BadRequest();
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> DeleteFolder(string id, string? token)
        {
            if (!(GetViewerPermission(token).CanDelete))
                return Forbid();

            using (var client = await _iManageClientFactory.GetClient())
            {
                if (await client.DeleteFolder(id))
                    return Ok();

                return BadRequest();
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SetDefaultFolder(string? documentLink, string? id, string? token)
        {
            if (!(GetViewerPermission(token).CanEdit))
                return Forbid();

            if (string.IsNullOrEmpty(documentLink) || string.IsNullOrEmpty(id))
                return BadRequest();

            var docFolder = await GetOrAddDefaultFolderByDocumentLink(documentLink);
            if (docFolder == null || string.IsNullOrEmpty(docFolder.StorageRootContainerId))
                return BadRequest();

            docFolder.StorageDefaultFolderId = id;
            docFolder.UpdatedBy = User.GetUserName();
            docFolder.LastUpdate = DateTime.Now;

            await _docViewModelService.SaveFolderStorageSetting(docFolder);

            return Ok();
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> DeleteDocument(string id, string token)
        {
            if (!(GetViewerPermission(token).CanDelete))
                return Forbid();

            using (var client = await _iManageClientFactory.GetClient())
            {
                if (await client.DeleteDocument(id))
                {
                    await _docViewModelService.DeleteDocumentsByDriveItemId(id);
                    return Ok();
                }

                return BadRequest();
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> DeleteDocuments(List<string> ids, string token)
        {
            if (ids.Count == 0) return BadRequest();

            if (!(GetViewerPermission(token).CanDelete))
                return Forbid();

            using (var client = await _iManageClientFactory.GetClient())
            {
                foreach (var id in ids)
                {
                    if ((await client.DeleteDocument(id)))
                        await _docViewModelService.DeleteDocumentsByDriveItemId(id);
                    else
                        return BadRequest();
                }

                return Ok();
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> MoveDocuments(List<ParentFolderViewModel> ids, string destinationFolderId, string token)
        {
            if (ids.Count == 0) return BadRequest();

            if (!(GetViewerPermission(token).CanEdit))
                return Forbid();

            using (var client = await _iManageClientFactory.GetClient())
            {
                foreach (var id in ids)
                {
                    if (!(await client.MoveDocument(id.DocumentId ?? "", id.FolderId ?? "", destinationFolderId)))
                        return BadRequest();
                }

                return Ok();
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> CopyDocuments(List<ParentFolderViewModel> ids, string destinationFolderId, string token)
        {
            if (ids.Count == 0) return BadRequest();

            if (!(GetViewerPermission(token).CanEdit))
                return Forbid();

            using (var client = await _iManageClientFactory.GetClient())
            {
                foreach (var id in ids)
                {
                    if (!(await client.CopyDocument(id.DocumentId ?? "", destinationFolderId)))
                        return BadRequest();
                }

                return Ok();
            }
        }

        [HttpGet]
        public async Task<IActionResult> UploadDocument(string iManageFolderId, string documentLink, string roleLink, string token)
        {
            if (!(GetViewerPermission(token).CanUpload))
                return Forbid();

            if (string.IsNullOrEmpty(iManageFolderId) || string.IsNullOrEmpty(documentLink))
                return BadRequest();

            //get docFolder, use parent docFolder if not found
            var docFolder = await GetOrAddDefaultFolderByDocumentLink(documentLink);
            if (docFolder == null)
                return BadRequest(_localizer["Folder not found."].Value);

            ViewData["FormAction"] = Url.Action("SaveDocument", new { iManageFolderId = iManageFolderId, documentLink = documentLink, roleLink = roleLink, token = token });
            return PartialView("_DocumentEditor", new DocumentViewModel() {  FolderId = docFolder.FolderId });
        }

        [HttpGet]
        public async Task<IActionResult> EditDocument(string iManageDocId, string iManageFolderId, string documentLink, string roleLink, string token)
        {
            if (!(GetViewerPermission(token).CanEdit))
                return Forbid();

            if (string.IsNullOrEmpty(iManageDocId) || string.IsNullOrEmpty(iManageFolderId) || string.IsNullOrEmpty(documentLink))
                return BadRequest();

            var model = new DocumentViewModel();
            var client = await _iManageClientFactory.GetClient();
            var document = await client.GetDocumentProfile(iManageDocId);
            if (string.IsNullOrEmpty(document.Id))
                return BadRequest();

            //get docDocument using iManageDocId (1:1)
            var docDocument = await _docViewModelService.GetDocumentByDriveItemId(iManageDocId);
            if (docDocument == null)
            {
                //get docFolder, use parent docFolder if not found
                var docFolder = await GetOrAddDefaultFolderByDocumentLink(documentLink);
                if (docFolder == null)
                    return BadRequest(_localizer["Folder not found."].Value);

                //get docDocumentModel for creating docFile and docDocument
                var docViewModel = await GetNewDocDocumentViewModel(document, docFolder.FolderId);

                //create docFile and update docViewModel.FileId
                var docFile = await _docViewModelService.AddDocFile(docViewModel, docViewModel.UserFileName ?? "", docViewModel.FileSize ?? 0, docViewModel.IsImage ?? false);

                //create docDocument
                docDocument = await _docViewModelService.SaveDocument(docViewModel);
            }
            else
            {
                if (docDocument.DocFolder != null)
                {
                    var documentLinkArray = documentLink.Split("|");
                    var systemType = documentLinkArray[0]?.ToUpper();
                    var screenCode = documentLinkArray[1];
                    var dataKey = documentLinkArray[2]?.ToLower();
                    var dataKeyValue = int.Parse(documentLinkArray[3] ?? "0");

                    ViewData["FromParent"] = (docDocument.DocFolder.SystemType?.ToUpper() != systemType || docDocument.DocFolder.DataKey?.ToLower() != dataKey || docDocument.DocFolder.DataKeyValue != dataKeyValue);
                }
            }

            //set CPI properties
            model = _mapper.Map<DocumentViewModel>(docDocument);

            //set responsible
            if (model.DocId > 0)
                model.DefaultResponsibles = await _docViewModelService.GetDocResponsibleList(model.DocId);

            //set iManage properties
            model.Id = document.Id;
            model.Name = document.Name;
            model.Type = document.Type;
            model.Extension = document.Extension;
            model.WorkName = document.Name;
            model.WorkType = document.Type;
            model.IsImage = document.IsImage();

            ViewData["DocumentLink"] = documentLink;
            ViewData["FormAction"] = Url.Action("SaveDocument", new { iManageFolderId =  iManageFolderId, documentLink = documentLink, roleLink = roleLink, token = token });
            return PartialView("_DocumentEditor", model);
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveDocument(DocumentViewModel model, string iManageFolderId, string documentLink, string roleLink) //, string token)
        {
            if (!await CanModifyDocument(documentLink))
                return Forbid();

            var client = await _iManageClientFactory.GetClient();
            var document = _mapper.Map<Document>(model);
            var docViewModel = _mapper.Map<DocDocumentViewModel>(model);

            //validate folder setup
            if (docViewModel.FolderId == 0)
                return BadRequest(_localizer["Folder not found."].Value);

            //update time stamps
            if (docViewModel.DocId == 0)
            {
                docViewModel.CreatedBy = User.GetUserName();
                docViewModel.DateCreated = DateTime.Now;
            }
            docViewModel.UpdatedBy = User.GetUserName();
            docViewModel.LastUpdate = DateTime.Now;

            //upload
            if (model.FormFile != null && model.FormFile.Length > 0 && !string.IsNullOrEmpty(iManageFolderId))
            {
                byte[] data;
                using (var br = new BinaryReader(model.FormFile.OpenReadStream()))
                    data = br.ReadBytes((int)model.FormFile.OpenReadStream().Length);
                var bytes = new ByteArrayContent(data);

                if (string.IsNullOrEmpty(model.Id))
                    document = await client.UploadDocument(iManageFolderId, bytes, model.FormFile.FileName);
                else
                    document = await client.CreateVersion(model.Id, bytes, model.FormFile.FileName);

                if (document != null)
                {
                    //docDocument
                    docViewModel.DocId = 0; //create new docDocument when uploading new version
                    docViewModel.Author = User.GetEmail();
                    docViewModel.Source = DocumentSourceType.Manual;

                    //docFile
                    docViewModel.UserFileName = model.FormFile.FileName;
                    docViewModel.FileSize = document.Size;
                    docViewModel.IsImage = document.IsImage();
                    docViewModel.DriveItemId = document.Id;

                    //create docFile and update docViewModel.FileId
                    var docFile = await _docViewModelService.AddDocFile(docViewModel, docViewModel.UserFileName ?? "", docViewModel.FileSize ?? 0, docViewModel.IsImage ?? false);
                }
            }
            else 
            {
                //update iManage name and type
                if (!string.IsNullOrEmpty(model.Id) && (model.Name != model.WorkName || model.Type != model.WorkType))
                {
                    document = await client.UpdateDocumentProfile(model.Id, new UpdatableDocumentProfile()
                    {
                        Name = model.Name,
                        Type = model.Type,
                    });
                }
            }

            if (document == null || string.IsNullOrEmpty(document.Id))
                return BadRequest();

            var successMessage = _localizer["Document has been uploaded successfully."].Value;

            //docDocument
            docViewModel.DocName = document.Name;
            docViewModel.DocTypeId = await _docViewModelService.GetDocTypeIdFromFileName(string.IsNullOrEmpty(docViewModel.UserFileName) ? document.GetFileName() : docViewModel.UserFileName);

            //save docDocument
            var docDocument = await _docViewModelService.SaveDocument(docViewModel);

            //save fileId for RMS upload
            model.FileId = docDocument.FileId;

            //save responsible
            var responsible = await _docViewModelService.SaveResponsible(docViewModel, User.GetUserName());

            //generate workflow
            //docViewModel.UserFileName is set when file was uploaded
            if (!string.IsNullOrEmpty(docViewModel.UserFileName) || responsible.IsNew || responsible.IsReassigned)
            {
                var parentId = int.Parse(documentLink.Split("|")[3] ?? "0");
                var attachments = new List<WorkflowEmailAttachmentViewModel>() {
                    new WorkflowEmailAttachmentViewModel
                    {
                        Id = document.Id,
                        DocId = docDocument.DocId,
                        FileId = docDocument.FileId,
                        OrigFileName = docViewModel.UserFileName,
                        FileName = document.Id, // $"{docDocument.FileId}{Path.GetExtension(docViewModel.UserFileName)}",
                        DocParent = parentId
                    }
                };

                //generate workflow
                var workflowHeader = await GenerateWorkflow(documentLink, attachments, isNewFileUpload: true, hasNewResponsible: responsible.IsNew, hasResponsibleReassigned: responsible.IsReassigned);

                //generate signature workflow
                var eSignatureWorkflows = await GenerateSignatureWorkflow(workflowHeader, documentLink, attachments, parentId, roleLink);

                //generate email workflow
                var emailWorkflows = GenerateEmailWorkflow(workflowHeader, attachments, parentId);

                //return workflows
                if (emailWorkflows.Any() || eSignatureWorkflows.Any())
                {
                    var emailUrl = "";
                    if (emailWorkflows != null && emailWorkflows.Any())
                        emailUrl = emailWorkflows.First().emailUrl;

                    return Json(new { success = successMessage, id = parentId, sendEmail = true, folderId = docViewModel.FolderId, emailUrl, emailWorkflows, eSignatureWorkflows });
                }
            }

            return Ok(new { success = successMessage });
        }
        
        /// <summary>
        /// Get default image for DefaultImage view component
        /// </summary>
        /// <param name="id">iManage document id</param>
        /// <returns></returns>
        public async Task<IActionResult> DefaultImage(string id)
        {
            using (var client = await _iManageClientFactory.GetClient())
            {
                var document = await client.GetDocumentProfile(id);
                if (document != null)
                    return PartialView("_DefaultImage", document);
            }

            return BadRequest();
        }

        /// <summary>
        /// Get default image for search results grid
        /// </summary>
        /// <param name="fileName">DocFile.DocFileName</param>
        /// <returns></returns>
        public async Task<IActionResult> DefaultGridImage(string fileName)
        {
            var docFile = await _docViewModelService.GetDocFileByDocFileName(fileName);
            if (docFile == null || string.IsNullOrEmpty(docFile.DriveItemId))
                return BadRequest();

            using (var client = await _iManageClientFactory.GetClient())
            {
                var document = await client.GetDocumentProfile(docFile.DriveItemId);
                if (document != null)
                    return PartialView("_DefaultGridImage", document);
            }

            return BadRequest();
        }

        /// <summary>
        /// Open iManage Work document editor
        /// </summary>
        /// <param name="id">Document Id with version number (ACTIVE_US!19453.1)</param>
        /// <returns></returns>
        public IActionResult Open(string id)
        {
            if (string.IsNullOrEmpty(id))
                return UnprocessableEntity("Document Id is required.");

            //redirect to imanage work only if using auth code or pkce flow
            //var authFlow = _authProvider.GetAuthenticationFlow();
            //if (authFlow.IsAuthCodeFlow())
            return Redirect($"{_iManageSettings.GetDocumentLinkUrl()}/{id}");

            //return BadRequest();
        }

        /// <summary>
        /// POST /Dowload/{DocId}
        /// Download XHR is using Fetch API with POST method. 
        /// Document Id is in request body
        /// </summary>
        /// <param name="id">Document Id with version number (ACTIVE_US!19453.1)</param>
        /// <returns></returns>
        [ValidateAntiForgeryToken]
        [HttpPost]
        public async Task<IActionResult> Download([FromBody] string id)
        {
            return await DownloadDocument(id);
        }

        /// <summary>
        /// GET /Dowload/{DocId}
        /// Image downloader for <img> tag in gallery view
        /// </summary>
        /// <param name="id">Document Id with version number (ACTIVE_US!19453.1)</param>
        /// <returns></returns>
        [HttpGet, ActionName("Download")]
        public async Task<IActionResult> GetImage(string id)
        {
            return await DownloadDocument(id);
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveDropped(IEnumerable<IFormFile> droppedFiles, string documentLink, string folderId, string? roleLink, string? token)
        {
            var permission = GetViewerPermission(token);
            if (!permission.CanUpload)
                return Forbid();

            return await SaveDroppedFiles(droppedFiles, documentLink, folderId, roleLink, false, null);
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveDroppedDefaultImage(IFormFile droppedFile, string documentLink, string? roleLink)
        {
            if (!ModelState.IsValid)
                return BadRequest(ModelState);

            if (ImageHelper.IsImageFile(droppedFile.FileName))
            {
                return await SaveDroppedFiles(new List<IFormFile> { droppedFile }, documentLink, "", roleLink, true, null);
            }
            else
            {
                return BadRequest(_localizer["Please upload an image file."].Value);
            }
        }

        [ValidateAntiForgeryToken]
        public override Task<IActionResult> SaveDroppedDocVerification(IEnumerable<IFormFile> droppedFiles)
        {
            throw new NotImplementedException();
        }

        private async Task<IActionResult> SaveDroppedFiles(IEnumerable<IFormFile> droppedFiles, string documentLink, string folderId, string? roleLink, bool isDefault, List<string>? responsibles, string? source = DocumentSourceType.Manual)
        {
            if (droppedFiles.Count() <= 0)
                return BadRequest(_localizer["No document to upload."].Value);

            if (!await CanModifyDocument(documentLink))
                return Forbid();

            //get or create docFolder
            var docFolder = await GetOrAddDefaultFolderByDocumentLink(documentLink);

            if (string.IsNullOrEmpty(folderId))
                folderId = GetDefaultDocumentFolder(docFolder);

            if (docFolder == null || string.IsNullOrEmpty(folderId))
                return BadRequest(_localizer["Folder not found."].Value);

            //for workflow generation
            var hasNewResponsible = (responsibles != null && responsibles.Any());
            var parentId = int.Parse(documentLink.Split("|")[3] ?? "0");
            var attachments = new List<WorkflowEmailAttachmentViewModel>();

            using (var client = await _iManageClientFactory.GetClient())
            {
                foreach (var file in droppedFiles)
                {
                    if (file != null && file.Length > 0)
                    {
                        byte[] data;
                        using (var br = new BinaryReader(file.OpenReadStream()))
                            data = br.ReadBytes((int)file.OpenReadStream().Length);

                        var bytes = new ByteArrayContent(data);
                        var document = await client.UploadDocument(folderId, bytes, file.FileName);

                        if (document != null)
                        {
                            //create docViewModel
                            var docViewModel = await GetNewDocDocumentViewModel(document, docFolder.FolderId, isDefault);

                            //create docFile and update docViewModel.FileId
                            var docFile = await _docViewModelService.AddDocFile(docViewModel, docViewModel.UserFileName ?? "", docViewModel.FileSize ?? 0, docViewModel.IsImage ?? false);

                            //create docDocument
                            var docDocument = await _docViewModelService.SaveDocument(docViewModel);

                            //create responsible
                            if (hasNewResponsible && responsibles != null)
                                await _docViewModelService.UpdateDocResponsible(responsibles, User.GetUserName(), docDocument.DocId);

                            //create workflow email attachments
                            attachments.Add(new WorkflowEmailAttachmentViewModel
                            {
                                Id = document.Id,
                                DocId = docDocument.DocId,
                                FileId = docDocument.FileId,
                                OrigFileName = docViewModel.UserFileName,
                                FileName = document.Id, //$"{docDocument.FileId}{Path.GetExtension(docViewModel.UserFileName)}",
                                DocParent = parentId
                            });
                        }
                    }
                }
            }

            //generate workflow
            var workflowHeader = await GenerateWorkflow(documentLink, attachments, isNewFileUpload: true, hasNewResponsible: hasNewResponsible);

            //generate signature workflow
            var eSignatureWorkflows = await GenerateSignatureWorkflow(workflowHeader, documentLink, attachments, parentId, roleLink);

            //generate email workflow
            var emailWorkflows = GenerateEmailWorkflow(workflowHeader, attachments, parentId);

            //return workflows
            if (emailWorkflows.Any() || eSignatureWorkflows.Any())
            {
                var emailUrl = "";
                if (emailWorkflows != null && emailWorkflows.Any())
                    emailUrl = emailWorkflows.First().emailUrl;

                return Json(new { id = parentId, sendEmail = true, folderId = docFolder.FolderId, emailUrl, emailWorkflows, eSignatureWorkflows });
            }

            return Ok();
        }

        protected override async Task<IActionResult> SaveDroppedEmails(IEnumerable<IFormFile> droppedFiles, string documentLink, string folderId, string? roleLink, List<string>? responsibles)
        {
            return await SaveDroppedFiles(droppedFiles, documentLink, folderId, roleLink, false, responsibles, DocumentSourceType.CPIMail);
        }

        [Authorize(Policy = RMSAuthorizationPolicy.DecisionMaker)]
        public async Task<IActionResult> ImageAddRMS(int tmkId, int actId, int dueId, int rmsDocId)
        {
            if (tmkId == 0 || actId == 0 || dueId == 0)
                return BadRequest();

            var documentLink = $"T|Act|ActId|{actId}";
            var roleLink = $"TM,{tmkId}|TMAct,{actId}";
            var docFolder = await GetOrAddDefaultFolderByDocumentLink(documentLink);
            var iManageFolderId = GetDefaultDocumentFolder(docFolder);

            if (docFolder == null || string.IsNullOrEmpty(iManageFolderId))
                return BadRequest(_localizer["Upload folder is undefined."].Value);

            ViewData["IsRMS"] = true;
            ViewData["DueId"] = dueId;
            ViewData["RMSDocId"] = rmsDocId;
            ViewData["FormAction"] = Url.Action("SaveDocumentRMS", new { iManageFolderId = iManageFolderId, documentLink = documentLink, roleLink = roleLink });
            return PartialView("_DocumentEditor", new DocumentViewModel() { FolderId = docFolder.FolderId });
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveDocumentRMS(DocumentViewModel model, string iManageFolderId, string documentLink, string roleLink)
        {
            if (model.DueId == 0 || model.RMSDocId == 0)
                return BadRequest("Missing parameters. Unable to upload document.");

            var result = await SaveDocument(model, iManageFolderId, documentLink, roleLink);
            if (((ObjectResult)result).StatusCode == 200)
            {
                //save RMSDueDoc, add RMSDueDocUploadLog
                var userFileName = model.FormFile == null ? model.FileId.ToString() : model.FormFile.FileName;
                await _rmsDueDocService.SaveUploaded(model.DueId, model.RMSDocId, User.GetUserName(), true, model.FileId ?? 0, userFileName ?? "", System.Convert.FromBase64String(""));
            }
            return result;
        }

        private DocumentViewerPermission GetViewerPermission(string? token)
        {
            try
            {
                return JsonSerializer.Deserialize<DocumentViewerPermission>((token ?? "").Decrypt(User.GetEncryptionKey())) ?? new DocumentViewerPermission();
            }
            catch
            {
                return new DocumentViewerPermission();
            }
        }

        private async Task<IActionResult> DownloadDocument(string id)
        {
            if (string.IsNullOrEmpty(id))
                return UnprocessableEntity("Document Id is required.");

            using (var client = await _iManageClientFactory.GetClient())
            {
                return await client.DownloadDocument(id);
            }
        }

        private string GetDefaultDocumentFolder(DocFolder? docFolder)
        {
            var folder = "";

            if (docFolder != null)
                folder = string.IsNullOrEmpty(docFolder.StorageDefaultFolderId) ? docFolder.StorageRootContainerId : docFolder.StorageDefaultFolderId;

            //create root container and default folder if not found?

            return (folder ?? "");
        }

        /// <summary>
        /// Update tblDocFolder
        /// </summary>
        /// <param name="documentLink"></param>
        /// <param name="rootContainerId"></param>
        /// <param name="defaultFolderId"></param>
        /// <returns></returns>
        private async Task<DocFolder> SaveFolderStorageSetting(string documentLink, string? rootContainerId, string? defaultFolderId)
        {
            var docFolder = await _docViewModelService.GetFolderByDocumentLink(documentLink);
            if (docFolder == null)
            {
                var documentLinkArray = documentLink.Split("|");

                docFolder = new DocFolder()
                {
                    SystemType = documentLinkArray[0],
                    ScreenCode = documentLinkArray[1],
                    DataKey = documentLinkArray[2],
                    DataKeyValue = int.Parse(documentLinkArray[3] ?? "0"),
                    FolderName = "iManage",
                    Author = User.GetEmail(),
                    CreatedBy = User.GetUserName(),
                    DateCreated = DateTime.Now
                };
            }
            else
            {
                //delete DocDocuments if StorageRootContainerId is updated
                if (docFolder.StorageRootContainerId != rootContainerId)
                    await _docViewModelService.DeleteDocumentsByFolderId(docFolder.FolderId);
            }

            docFolder.StorageRootContainerId = rootContainerId;
            docFolder.StorageDefaultFolderId = defaultFolderId;
            docFolder.UpdatedBy = User.GetUserName();
            docFolder.LastUpdate = DateTime.Now;

            await _docViewModelService.SaveFolderStorageSetting(docFolder);

            return docFolder;
        }

        public async Task<DocDocumentViewModel> GetNewDocDocumentViewModel(Document document, int folderId, bool isDefault = false)
        {
            var fileName = document.GetFileName();
            return new DocDocumentViewModel()
            {
                //docDocument
                FolderId = folderId,
                Author = User.GetEmail(),
                DocName = document.Name,
                DocTypeId = await _docViewModelService.GetDocTypeIdFromFileName(fileName),
                Source = DocumentSourceType.Manual,
                IsDefault = isDefault,

                //docFile
                FileId = 0,
                UserFileName = fileName,
                FileSize = document.Size,
                IsImage = document.IsImage(),
                DriveItemId = document.Id,

                CreatedBy = User.GetUserName(),
                DateCreated = DateTime.Now,
                UpdatedBy = User.GetUserName(),
                LastUpdate = DateTime.Now
            };
        }

        private async Task<DocFolder?> GetOrAddDefaultFolderByDocumentLink(string documentLink)
        {
            var documentLinkArray = documentLink.Split("|");
            var systemType = documentLinkArray[0]?.ToUpper();
            var screenCode = documentLinkArray[1];
            var dataKey = documentLinkArray[2]?.ToLower();
            var dataKeyValue = int.Parse(documentLinkArray[3] ?? "0");

            //get docFolder, use parent docFolder if not found
            var docFolder = await _docViewModelService.GetDefaultFolderByDocumentLink(documentLink);

            //create docFolder if not found but parent docFolder exists
            if (docFolder != null && (docFolder.SystemType?.ToLower() != systemType?.ToLower() || docFolder.DataKey?.ToLower() != dataKey?.ToLower() || docFolder.DataKeyValue != dataKeyValue))
                return await SaveFolderStorageSetting(documentLink, docFolder.StorageRootContainerId, docFolder.StorageDefaultFolderId);

            return docFolder;
        }

        private async Task<DocFolder?> CreateWorkspace(string documentLink, string name)
        {
            using (var client = await _iManageClientFactory.GetClient())
            {
                Workspace? workspace;

                //check if workspace name exists
                var workspaces = await client.GetWorkspacesByName(name);

                if ((workspaces?.Any() ?? false) && string.Equals(workspaces.First().Name, name, StringComparison.OrdinalIgnoreCase))
                    //use existing workspace
                    workspace = workspaces.First();
                else
                {
                    //create workspace
                    workspace = await client.CreateWorkspace(name);

                    //apply template
                    if (workspace != null && !string.IsNullOrEmpty(workspace.Id) && !string.IsNullOrEmpty(_iManageSettings.WorkspaceTemplateId))
                        await client.ApplyWorkspaceTemplate(workspace.Id, _iManageSettings.WorkspaceTemplateId);
                }

                if (workspace != null && !string.IsNullOrEmpty(workspace.Id))
                {
                    //get default folder
                    var defaultFolderId = "";
                    var folders = await client.GetFolders(workspace.Id);
                    if (folders?.Data?.Any() ?? false)
                    {
                        //find folder name from appsettings
                        if (!string.IsNullOrEmpty(_iManageSettings.DefaultFolderName))
                            defaultFolderId = folders.Data.Where(f => String.Equals(f.Name, _iManageSettings.DefaultFolderName, StringComparison.OrdinalIgnoreCase)).OrderBy(f => f.ParentId).First().Id;

                        //use first folder if default folder is not found
                        if (string.IsNullOrEmpty(defaultFolderId))
                            defaultFolderId = folders.Data.Where(f => f.ParentId == workspace.Id).OrderBy(f => f.Name).First().Id;
                    }

                    //create doc folder
                    return await SaveFolderStorageSetting(documentLink, workspace.Id, defaultFolderId);
                }
            }

            return new DocFolder();
        }
    }
}
