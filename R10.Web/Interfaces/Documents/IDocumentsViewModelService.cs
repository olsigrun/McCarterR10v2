using Microsoft.AspNetCore.Http;
using R10.Core.DTOs;
using R10.Core.Entities.Documents;
using R10.Web.Areas.Shared.ViewModels;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IDocumentsViewModelService
    {

        Task<DocDocumentViewModel> CreateDocumentEditorViewModel(string documentLink, int folderId, int docId);
        Task<DefaultImageViewModel> GetDefaultImage(string system, string screenCode, string systemType, string dataKey, int dataKeyValue);
        Task<DocFile> AddDocFile(DocDocumentViewModel viewModel, string fileName, int fileSize, bool isImage);
        Task<DocFile?> GetDocFileByDocFileName(string docFileName);
        Task DeleteDocumentsByDriveItemId(string? driveItemId);
        Task DeleteDocumentsByFolderId(int folderId);
        Task<DocDocument> SaveDocument(DocDocumentViewModel viewModel);
        Task<(bool IsNew, bool IsReassigned)> SaveResponsible(DocDocumentViewModel viewModel, string userName);
        Task UpdateDocResponsible(List<string> responsibleList, string userName, int docId);
        Task<bool> SaveDocumentPopup(DocDocumentViewModel viewModel, string rootPath);
        Task<bool> SaveUploadedDocuments(List<DocDocumentViewModel> viewModels);
        Task<bool> SaveDocumentFromStream(DocDocumentViewModel viewModel, MemoryStream stream, bool updateParentStamp = true);
        Task<DocFolder> GetOrAddDefaultFolder(string documentLink);

        Task<string> GenerateFolderName(string documentLink);
        Task<string> GetRootDocumentLink(string documentLink);

        /// <summary>
        /// Get DocFolder or parent record's DocFolder
        /// </summary>
        /// <param name="documentLink"></param>
        /// <returns></returns>
        Task<DocFolder?> GetDefaultFolderByDocumentLink(string documentLink);
        Task<DocFolder?> GetFolderByDocumentLink(string documentLink);
        Task<DocDocument?> GetDocumentByDriveItemId(string documentId);
        Task<int> GetDocTypeIdFromFileName(string fileName);
        Task SaveFolderStorageSetting(DocFolder folder);
        Task<List<string>> GetDocResponsibleList(int docId);
        string GetDocumentBasePath();
        Task<List<DocDocumentListViewModel>> ApplyCriteria(List<DocDocumentListViewModel> documents, List<QueryFilterViewModel> criteria);
        Task<List<WorkflowViewModel>> GeneratePatentActionWorkflow(List<WorkflowEmailAttachmentViewModel> attachments, int parentId);
        Task<List<WorkflowViewModel>> GenerateTrademarkActionWorkflow(List<WorkflowEmailAttachmentViewModel> attachments, int parentId);
        Task<List<WorkflowViewModel>> GenerateGMActionWorkflow(List<WorkflowEmailAttachmentViewModel> attachments, int parentId);
        Task<List<WorkflowViewModel>> GenerateCountryAppWorkflow(List<WorkflowEmailAttachmentViewModel> attachments, int parentId, bool isNewFileUpload = false, bool isNewResponsible = false, bool isResponsibleReassigned = false, string newRespUrl = "", string reassignedRespUrl = "");
        Task<List<WorkflowViewModel>> GenerateTrademarkWorkflow(List<WorkflowEmailAttachmentViewModel> attachments, int parentId, bool isNewFileUpload = false, bool isNewResponsible = false, bool isResponsibleReassigned = false, string newRespUrl = "", string reassignedRespUrl = "");
        Task<List<WorkflowViewModel>> GenerateGMWorkflow(List<WorkflowEmailAttachmentViewModel> attachments, int parentId, bool isNewFileUpload = false, bool isNewResponsible = false, bool isResponsibleReassigned = false, string newRespUrl = "", string reassignedRespUrl = "");

        Task MarkForSignature(int fileId, string documentLink, int qeSetupId, string roleLink, bool isDMSInventorSignature = false);
    }
}
