using R10.Core.Entities.RMS;
using R10.Web.Areas.RMS.ViewModels;

namespace R10.Web.Interfaces.RMS
{
    public interface IRMSDocViewModelService
    {
        Task<List<RMSDueDocViewModel>> GetDueDocs(int ddId, bool requiredOnly = false);
        Task<List<DefaultRequiredDocViewModel>> GetDefaultRequiredDocs();
        Task<byte[]?> SaveDocument(int dueId, int docId, int act, bool val, string userName, byte[] tStamp);
        Task<List<RMSDueDocUploadLogViewModel>> GetDueDocUploadLogs(int ddId);
    }
}
