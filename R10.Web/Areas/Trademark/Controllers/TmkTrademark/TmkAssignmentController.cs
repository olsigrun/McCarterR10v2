using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Services.DocumentStorage;
using R10.Web.ViewComponents;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkAssignmentController : BaseController
    {
        protected readonly ITmkTrademarkService _trademarkService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<TmkSetting> _settings;
        private readonly IDocumentService _docService;
        private readonly IDocumentStorage _documentStorage;

        public TmkAssignmentController(ITmkTrademarkService trademarkService,
                                       IStringLocalizer<SharedResource> localizer, ISystemSettings<TmkSetting> settings,
                                       IDocumentService docService, IDocumentStorage documentStorage)
        {
            _trademarkService = trademarkService;
            _localizer = localizer;
            _settings = settings;
            _docService = docService;
            _documentStorage = documentStorage;
        }

        public async Task<IActionResult> AssignmentsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _trademarkService.QueryableChildList<TmkAssignmentHistory>().Where(a => a.TmkId == parentId).ToListAsync();
            result.ForEach(a =>
            {
                if (a.FileId > 0)
                {
                    var docFile = _docService.DocFiles.FirstOrDefault(f => f.FileId == a.FileId);
                    if (docFile != null)
                    {
                        a.CurrentDocFile = docFile.UserFileName;
                    }
                }
            });
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> AssignmentsUpdate(int parentId, 
            [Bind(Prefix = "updated")]IList<TmkAssignmentHistory> updated,
            [Bind(Prefix = "new")]IList<TmkAssignmentHistory> added, 
            [Bind(Prefix = "deleted")]IList<TmkAssignmentHistory> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.TmkId = parentId);
                await _trademarkService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);

                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Assignment has been saved successfully."].ToString() :
                    _localizer["Assignments have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.RemarksOnlyModify)]
        public async Task<IActionResult> AssignmentsUpdateRemarksOnly(int parentId, [Bind(Prefix = "updated")] IList<TmkAssignmentHistory> updated)
        {
            if (updated.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _trademarkService.UpdateChild(parentId, User.GetUserName(), updated, new List<TmkAssignmentHistory>(), new List<TmkAssignmentHistory>());
                var success = updated.Count() == 1 ?
                    _localizer["Assignment has been saved successfully."].ToString() :
                    _localizer["Assignments have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> AssignmentDelete([Bind(Prefix = "deleted")] TmkAssignmentHistory deleted)
        {
            if (deleted.HistoryId >= 0)
            {
                await _trademarkService.UpdateChild(deleted.TmkId, User.GetUserName(), new List<TmkAssignmentHistory>(), new List<TmkAssignmentHistory>(), new List<TmkAssignmentHistory>() { deleted });
                return Ok(new { success = _localizer["Assignment has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_trademarkService.QueryableChildList<TmkAssignmentHistory>(), request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetAssignmentCopyScreen(int appId)
        {
            var model = new AssignmentCopyOptions
            {
                ParentId = appId,
                Controller = "TmkAssignment",
                Area = "Trademark",
                CaseNumberLabel = (await _settings.GetSetting()).LabelCaseNumber
            };
            return ViewComponent("AssignmentCopy", model);
        }

        
        public async Task<IActionResult> CopyAssignmentRead([DataSourceRequest] DataSourceRequest request, AssignmentCopyOptions options)
        {
            if (ModelState.IsValid)
            {
                var assignments = await GetAssignmentSources(options).ToDataSourceResultAsync(request);
                return Json(assignments);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        public async Task<List<LookupDTO>> GetCopyCaseNumberList(int excludeId)
        {
            var list = await _trademarkService.TmkTrademarks.Where(c => c.TmkId != excludeId && (c.AssignmentsHistory.Any())).Select(c => new LookupDTO { Text = c.CaseNumber }).Distinct().ToListAsync();
            return list;
        }

       
        public async Task<List<LookupDTO>> GetCopyCountryList(int excludeId)
        {
            var list = await _trademarkService.TmkTrademarks.Where(c => c.TmkId != excludeId && (c.AssignmentsHistory.Any())).Select(c => new LookupDTO { Text = c.Country }).Distinct().ToListAsync();
            return list;
        }

        public async Task<List<LookupDTO>> GetCopySubCaseList(int excludeId)
        {
            var list = await _trademarkService.TmkTrademarks.Where(c => c.TmkId != excludeId && (c.AssignmentsHistory.Any())).Select(c => new LookupDTO { Text = c.SubCase }).Distinct().ToListAsync();
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyAppNumberList(int excludeId)
        {
            var list = await _trademarkService.TmkTrademarks.Where(c => c.TmkId != excludeId && (c.AssignmentsHistory.Any())).Select(c => new LookupDTO { Text = c.AppNumber }).Distinct().ToListAsync();
            return list;
        }

        [HttpPost]
        //[Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> CopyAssignments(int parentId, int[] from)
        {
            var source = await _trademarkService.QueryableChildList<TmkAssignmentHistory>()
                          .Where(a => from.Any(s => s == a.HistoryId) && !_trademarkService.TmkAssignmentsHistory
                          .Any(e => e.TmkId == parentId && e.AssignmentFrom == a.AssignmentFrom && e.AssignmentTo == a.AssignmentTo
                               && e.AssignmentDate == a.AssignmentDate && e.Reel == a.Reel && e.Frame == a.Frame)).ToListAsync();
            //handle dupes
            var newAssignments = source.GroupBy(u => new { u.AssignmentFrom, u.AssignmentTo, u.AssignmentDate, u.Reel, u.Frame })
                            .Select(a => new TmkAssignmentHistory
                            {
                                TmkId = parentId,
                                AssignmentFrom = a.Key.AssignmentFrom,
                                AssignmentTo = a.Key.AssignmentTo,
                                AssignmentDate = a.Key.AssignmentDate,
                                Reel = a.Key.Reel,
                                Frame = a.Key.Frame,
                                AssignmentStatus = a.Select(f => f.AssignmentStatus).FirstOrDefault(),
                                Remarks = a.Select(f => f.Remarks).FirstOrDefault()
                            });

            if (newAssignments.Count() > 0)
            {
                await _trademarkService.UpdateChild(parentId, User.GetUserName(), new List<TmkAssignmentHistory>(), newAssignments, new List<TmkAssignmentHistory>());
                var success = newAssignments.Count() == 1 ?
                    _localizer["Assignment has been saved successfully"].ToString() :
                    _localizer["Assignments have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            else
                return Ok(new { success = _localizer["No assignment record added"].ToString() });
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CanUploadDocuments)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> AssignmentFileUpload()
        {
            var historyId = Convert.ToInt32(Request.Form["ChildId"]);
            var tmkId = Convert.ToInt32(Request.Form["TmkId"]);

            if (historyId > 0 && Request.Form.Files.Count > 0)
            {
                var formFile = Request.Form.Files[0];
                var origFileName = formFile.FileName.Split("\\").Last();
                var fileId = await _docService.AddFileToFileHandler(formFile.FileName, User.GetUserName());
                var fileExtension = formFile.FileName.Split(".").Last();
                string fileName = fileId + "." + fileExtension;
                await SaveUploadedDocument(formFile, fileName, Convert.ToInt32(tmkId));

                var assignment = await _trademarkService.QueryableChildList<TmkAssignmentHistory>().Where(a => a.HistoryId == historyId).FirstOrDefaultAsync();
                if (assignment != null)
                {
                    assignment.FileId = fileId;
                    assignment.DocFilePath = fileName;
                    UpdateEntityStamps(assignment, assignment.HistoryId);
                    var updated = new List<TmkAssignmentHistory>() { assignment };
                    await _trademarkService.UpdateChild(tmkId, User.GetUserName(), updated, new List<TmkAssignmentHistory>(), new List<TmkAssignmentHistory>());
                }
                return Json(new { fileId, fileName, origFileName });
            }
            return BadRequest();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        [HttpPost]
        public async Task<IActionResult> AssignmentFileDelete(int childId)
        {
            var assignment = await _trademarkService.QueryableChildList<TmkAssignmentHistory>().Where(a => a.HistoryId == childId).FirstOrDefaultAsync();
            if (assignment != null)
            {
                string fileName = assignment.DocFilePath;
                var fileId = assignment.FileId;

                assignment.FileId = null;
                assignment.DocFilePath = null;
                UpdateEntityStamps(assignment, assignment.HistoryId);
                var updated = new List<TmkAssignmentHistory>() { assignment };
                await _trademarkService.UpdateChild(assignment.TmkId, User.GetUserName(), updated, new List<TmkAssignmentHistory>(), new List<TmkAssignmentHistory>());

                var otherRec = await _trademarkService.QueryableChildList<TmkAssignmentHistory>().Where(a => a.HistoryId != childId && a.FileId == fileId).FirstOrDefaultAsync();
                if (otherRec == null)
                {
                    await DeleteUploadedDocument(fileName);
                }
            }
            return Ok();
        }

        private IQueryable<TmkAssignmentHistory> GetAssignmentSources(AssignmentCopyOptions options)
        {
            var assignments = _trademarkService.QueryableChildList<TmkAssignmentHistory>();

            if (!string.IsNullOrEmpty(options.CaseNumber))
                assignments = assignments.Where(a => a.TmkTrademark.CaseNumber == options.CaseNumber);

            if (!string.IsNullOrEmpty(options.Country))
                assignments = assignments.Where(a => a.TmkTrademark.Country == options.Country);

            if (!string.IsNullOrEmpty(options.SubCase))
                assignments = assignments.Where(a => a.TmkTrademark.SubCase == options.SubCase);

            if (!string.IsNullOrEmpty(options.AppNumber))
                assignments = assignments.Where(a => a.TmkTrademark.AppNumber == options.AppNumber);

            if (!string.IsNullOrEmpty(options.AssignmentFrom))
                assignments = assignments.Where(a => a.AssignmentFrom == options.AssignmentFrom);

            if (!string.IsNullOrEmpty(options.AssignmentTo))
                assignments = assignments.Where(a => a.AssignmentTo == options.AssignmentTo);

            if (!string.IsNullOrEmpty(options.Reel))
                assignments = assignments.Where(a => a.Reel == options.Reel);

            if (!string.IsNullOrEmpty(options.Frame))
                assignments = assignments.Where(a => a.Frame == options.Frame);

            assignments = assignments.Where(a => a.TmkTrademark.TmkId != options.ParentId);

            var unique = assignments.GroupBy(a => new { a.AssignmentFrom, a.AssignmentTo, a.AssignmentStatus, a.AssignmentDate, a.Reel, a.Frame })
                                     .Select(g => new TmkAssignmentHistory { 
                                         AssignmentFrom = g.Key.AssignmentFrom,
                                         AssignmentTo = g.Key.AssignmentTo,
                                         AssignmentStatus= g.Key.AssignmentStatus,
                                         AssignmentDate = g.Key.AssignmentDate,
                                         Reel=g.Key.Reel,
                                         Frame=g.Key.Frame,
                                         HistoryId = g.Min(f => f.HistoryId)
                                     });
            return unique.AsNoTracking();
        }

        protected async Task SaveUploadedDocument(IFormFile formFile, string fileName, int appId)
        {
            var systemType = SystemType.Trademark;
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.Assignment);
            await _documentStorage.SaveFile(formFile, fullPath, new DocumentStorageHeader
            {
                SystemType = SystemTypeCode.Trademark,
                ScreenCode = ScreenCode.Assignment,
                ParentId = appId.ToString(),
                DocumentType = DocumentLogType.ImageDoc
            });
        }

        protected async Task DeleteUploadedDocument(string fileName)
        {
            var systemType = SystemType.Trademark;
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.Assignment);
            await _documentStorage.DeleteFile(fullPath);
        }

    }
}
