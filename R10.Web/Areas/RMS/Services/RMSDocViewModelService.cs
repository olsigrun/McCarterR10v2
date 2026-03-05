using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.RMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.RMS;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Helpers;
using R10.Web.Interfaces.RMS;

namespace R10.Web.Areas.RMS.Services
{
    public class RMSDocViewModelService : IRMSDocViewModelService
    {
        private readonly IRMSDueDocService _dueDocService;
        private readonly IBaseService<RMSDoc> _docService;
        private readonly IRMSDueService _rmsDueService;
        private readonly IBaseService<RMSReminderSetupDoc> _reminderSetupDocService;

        public RMSDocViewModelService(
            IRMSDueDocService dueDocService, 
            IBaseService<RMSDoc> docService,
            IRMSDueService rmsDueService,
            IBaseService<RMSReminderSetupDoc> reminderSetupDocService)
        {
            _dueDocService = dueDocService;
            _docService = docService;
            _rmsDueService = rmsDueService;
            _reminderSetupDocService = reminderSetupDocService;
        }

        public async Task<List<DefaultRequiredDocViewModel>> GetDefaultRequiredDocs()
        {
            return await _reminderSetupDocService.QueryableList.Where(s => s.RMSDoc.IsEnabled)
                                                                     .ProjectTo<DefaultRequiredDocViewModel>()
                                                                     .ToListAsync();
        }

        public async Task<List<RMSDueDocViewModel>> GetDueDocs(int ddId, bool requiredOnly = false)
        {
            var due = await _rmsDueService.InstructableList
                                        .Where(d => d.DDId == ddId)
                                        .Select(d => new DefaultRequiredDocViewModel()
                                        {
                                            Country = d.TmkActionDue.Country,
                                            CaseType = d.TmkActionDue.TmkTrademark.CaseType,
                                            ActionType = d.TmkActionDue.ActionType,
                                            ActionDue = d.ActionDue
                                        })
                                        .FirstOrDefaultAsync();

            if (due == null)
                throw new Exception("Record not found.");

            var requiredDocs = await _reminderSetupDocService.QueryableList
                                        .Where(s => s.RMSDoc.IsEnabled &&
                                                        (string.IsNullOrEmpty(s.RMSReminderSetup.Country) || s.RMSReminderSetup.Country == due.Country) &&
                                                        (string.IsNullOrEmpty(s.RMSReminderSetup.CaseType) || s.RMSReminderSetup.CaseType == due.CaseType) &&
                                                        s.RMSReminderSetup.ActionType.ToLower() == due.ActionType.ToLower() &&
                                                        (string.IsNullOrEmpty(s.RMSReminderSetup.ActionDue) || s.RMSReminderSetup.ActionDue == due.ActionDue))
                                        .Select(s => s.DocId)
                                        .ToListAsync();

            var dueDocs = await _dueDocService.QueryableList
                                        .Where(doc => doc.DDId == ddId && doc.RMSDoc.IsEnabled)
                                        .Select(doc => new RMSDueDocViewModel()
                                        {
                                            DueDocId = doc.DueDocId,
                                            DDId = doc.DDId,
                                            DocId = doc.DocId,
                                            IsRequired = doc.IsRequired,
                                            IsUploaded = doc.IsUploaded,
                                            DateUploaded = doc.DateUploaded,
                                            DateCreated = doc.DateCreated,
                                            CreatedBy = doc.CreatedBy,
                                            LastUpdate = doc.LastUpdate,
                                            UpdatedBy = doc.UpdatedBy,
                                            tStamp = doc.tStamp,
                                            DocName = doc.RMSDoc.Name,
                                            DocDescription = doc.RMSDoc.Description
                                        })
                                        .ToListAsync();

            var defaultDocs = await _docService.QueryableList
                                        .Where(doc => doc.IsEnabled && !dueDocs.Select(due => due.DocId).Contains(doc.DocId))
                                        .Select(doc => new RMSDueDocViewModel()
                                        {
                                            DDId = ddId,
                                            DocId = doc.DocId,
                                            IsRequired = requiredDocs.Contains(doc.DocId),
                                            DocName = doc.Name,
                                            DocDescription = doc.Description
                                        })
                                        .ToListAsync();

            dueDocs = dueDocs.Where(doc => (!requiredOnly || (doc.IsRequired && !doc.IsUploaded))).ToList();

            if (defaultDocs.Any())
                dueDocs.AddRange(defaultDocs.Where(doc => !requiredOnly || doc.IsRequired).ToList());

            return dueDocs;
        }

        public async Task<List<RMSDueDocUploadLogViewModel>> GetDueDocUploadLogs(int ddId)
        {
            return await _dueDocService.UploadLogList
                            .Where(l => l.RMSDueDoc.DDId == ddId)
                            .ProjectTo<RMSDueDocUploadLogViewModel>()
                            .OrderByDescending(l => l.DateCreated)
                            .ToListAsync();
        }

        public async Task<byte[]?> SaveDocument(int dueId, int docId, int act, bool val, string userName, byte[] tStamp)
        {
            if (act == 1)
                return await _dueDocService.SaveRequired(dueId, docId, userName, val, tStamp);

            if (act == 2)
                return await _dueDocService.SaveUploaded(dueId, docId, userName, val, 0, "", tStamp, $"Uploaded switch was turned {(val ? "on" : "off")}");

            throw new Exception("Unable to save the record.");
        }
    }
}
