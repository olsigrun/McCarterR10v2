using Kendo.Mvc.Extensions;
using Kendo.Mvc.TagHelpers.Grid;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Microsoft.Graph;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Services.DocumentStorage;
using R10.Web.ViewComponents;
using static Microsoft.EntityFrameworkCore.DbLoggerCategory;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatAssignmentController : BaseController
    {

        private readonly ICountryApplicationService _countryApplicationService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IDocumentService _docService;
        private readonly IDocumentStorage _documentStorage;

        public PatAssignmentController(ICountryApplicationService countryApplicationService,
                                       IStringLocalizer<SharedResource> localizer,
                                       ISystemSettings<PatSetting> settings,
                                       IDocumentService docService,
                                       IDocumentStorage documentStorage)
        {
            _countryApplicationService = countryApplicationService;
            _localizer = localizer;
            _settings = settings;
            _docService = docService;
            _documentStorage = documentStorage;
        }

        public async Task<IActionResult> AssignmentsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _countryApplicationService.QueryableChildList<PatAssignmentHistory>().Where(a => a.AppId == parentId).ToListAsync();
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


        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> AssignmentsUpdate(int parentId,
            [Bind(Prefix = "updated")] IList<PatAssignmentHistory> updated,
            [Bind(Prefix = "new")] IList<PatAssignmentHistory> added,
            [Bind(Prefix = "deleted")] IList<PatAssignmentHistory> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid) {
                    if (updated.Any()) {
                        foreach (var item in ModelState.Keys)
                        {
                            if (item.Contains("MultiAssignmentFrom"))
                            {
                                ModelState[item].Errors.Clear();
                            }
                        }
                    }
                    
                    var allErrors = ModelState.Values.SelectMany(v => v.Errors);
                    if (allErrors.Any()) {
                        return new JsonBadRequest(new { errors = ModelState.Errors() });
                    }
                }

                added.Each(a => a.AppId = parentId);
                await _countryApplicationService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Assignment has been saved successfully."].ToString() :
                    _localizer["Assignments have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.RemarksOnlyModify)]
        public async Task<IActionResult> AssignmentsUpdateRemarksOnly(int parentId, [Bind(Prefix = "updated")] IList<PatAssignmentHistory> updated)
        {
            if (updated.Any())
            {
                //if (!ModelState.IsValid)
                //    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _countryApplicationService.UpdateChild(parentId, User.GetUserName(), updated, new List<PatAssignmentHistory>(), new List<PatAssignmentHistory>());
                var success = updated.Count() == 1 ?
                    _localizer["Assignment has been saved successfully."].ToString() :
                    _localizer["Assignments have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> AssignmentDelete([Bind(Prefix = "deleted")] PatAssignmentHistory deleted)
        {
            if (deleted.HistoryId >= 0)
            {
                await _countryApplicationService.UpdateChild(deleted.AppId, User.GetUserName(), new List<PatAssignmentHistory>(), new List<PatAssignmentHistory>(), new List<PatAssignmentHistory>() { deleted });
                return Ok(new { success = _localizer["Assignment has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_countryApplicationService.QueryableChildList<PatAssignmentHistory>(), request, property, text, filterType, requiredRelation);
        }

        public IActionResult GetInventorTransferScreen(int appId)
        {
            ViewBag.AppId = appId;
            return PartialView("_InventorTransfer");
        }

        [HttpPost]
        public async Task<IActionResult> InventorTransferSave([FromBody] PatAssignmentHistory model)
        {
            if (ModelState.IsValid)
            {
                var userName = User.GetUserName();

                var inventors = await _countryApplicationService.QueryableChildList<PatInventorApp>().Include(i => i.InventorAppInventor).Where(i => i.AppId == model.AppId).ToListAsync();
                if (model.MultiAssignmentFrom != null && model.MultiAssignmentFrom.Count > 0)
                    inventors = inventors.Where(i => model.MultiAssignmentFrom.Contains(i.InventorID)).ToList();

                if (inventors.Count > 0)
                {
                    var assignments = await _countryApplicationService.QueryableChildList<PatAssignmentHistory>().Where(i => i.AppId == model.AppId).ToListAsync();
                    var assignmentFromInventors = inventors.Where(i => !assignments.Any(a => a.AssignmentFrom == i.InventorAppInventor.Inventor && a.AssignmentTo == model.AssignmentTo && a.AssignmentDate == model.AssignmentDate && a.Reel == model.Reel && a.Frame == model.Frame))
                                                  .Select(i => new PatAssignmentHistory
                                                  {
                                                      AppId = model.AppId,
                                                      AssignmentFrom = i.InventorAppInventor.Inventor,
                                                      AssignmentTo = model.AssignmentTo,
                                                      AssignmentDate = model.AssignmentDate,
                                                      Reel = model.Reel,
                                                      Frame = model.Frame,
                                                      AssignmentStatus = model.AssignmentStatus,
                                                      Remarks = model.Remarks,
                                                      CreatedBy = userName,
                                                      DateCreated = DateTime.Now,
                                                      UpdatedBy = userName,
                                                      LastUpdate = DateTime.Now
                                                  });
                    if (assignmentFromInventors.Count() > 0)
                    {
                        await _countryApplicationService.UpdateChild(model.AppId, userName, new List<PatAssignmentHistory>(), assignmentFromInventors, new List<PatAssignmentHistory>());
                        var success = assignmentFromInventors.Count() == 1 ?
                            _localizer["Assignment has been saved successfully"].ToString() :
                            _localizer["Assignments have been saved successfully"].ToString();
                        return Ok(new { success = success });
                    }
                    else
                        return Ok(new { success = _localizer["No assignment record added"].ToString() });
                }
                return Ok();
            }
            return BadRequest(ModelState);
        }

        public async Task<IActionResult> GetAssignmentCopyScreen(int appId)
        {
            var model = new AssignmentCopyOptions
            {
                ParentId = appId,
                Controller = "PatAssignment",
                Area = "Patent",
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
            var list = await _countryApplicationService.CountryApplications.Where(c => c.AppId != excludeId && (c.AssignmentsHistory.Any())).Select(c => new LookupDTO { Text = c.CaseNumber }).Distinct().ToListAsync();
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyCountryList(int excludeId)
        {
            var list = await _countryApplicationService.CountryApplications.Where(c => c.AppId != excludeId && (c.AssignmentsHistory.Any())).Select(c => new LookupDTO { Text = c.Country }).Distinct().ToListAsync();
            return list;
        }

        public async Task<List<LookupDTO>> GetCopySubCaseList(int excludeId)
        {
            var list = await _countryApplicationService.CountryApplications.Where(c => c.AppId != excludeId && (c.AssignmentsHistory.Any())).Select(c => new LookupDTO { Text = c.SubCase }).Distinct().ToListAsync();
            return list;
        }

        public async Task<List<LookupDTO>> GetCopyAppNumberList(int excludeId)
        {
            var list = await _countryApplicationService.CountryApplications.Where(c => c.AppId != excludeId && (c.AssignmentsHistory.Any())).Select(c => new LookupDTO { Text = c.AppNumber }).Distinct().ToListAsync();
            return list;
        }

        [HttpPost]
        //[Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> CopyAssignments(int parentId, int[] from)
        {
            var source = await _countryApplicationService.QueryableChildList<PatAssignmentHistory>()
                          .Where(a => from.Any(s => s == a.HistoryId) && !_countryApplicationService.PatAssignmentsHistory
                          .Any(e => e.AppId == parentId && e.AssignmentFrom == a.AssignmentFrom && e.AssignmentTo == a.AssignmentTo
                               && e.AssignmentDate == a.AssignmentDate && e.Reel == a.Reel && e.Frame == a.Frame)).ToListAsync();
            //handle dupes
            var newAssignments = source.GroupBy(u => new { u.AssignmentFrom, u.AssignmentTo, u.AssignmentDate, u.Reel, u.Frame })
                            .Select(a => new PatAssignmentHistory
                            {
                                AppId = parentId,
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
                await _countryApplicationService.UpdateChild(parentId, User.GetUserName(), new List<PatAssignmentHistory>(), newAssignments, new List<PatAssignmentHistory>());
                var success = newAssignments.Count() == 1 ?
                    _localizer["Assignment has been saved successfully"].ToString() :
                    _localizer["Assignments have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            else
                return Ok(new { success = _localizer["No assignment record added"].ToString() });
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CanUploadDocuments)]
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> AssignmentFileUpload()
        {
            var historyId = Convert.ToInt32(Request.Form["ChildId"]);
            var appId = Convert.ToInt32(Request.Form["AppId"]);

            if (historyId > 0 && Request.Form.Files.Count > 0)
            {
                var formFile = Request.Form.Files[0];
                var origFileName = formFile.FileName.Split("\\").Last();
                var fileId = await _docService.AddFileToFileHandler(formFile.FileName, User.GetUserName());
                var fileExtension = formFile.FileName.Split(".").Last();
                string fileName = fileId + "." + fileExtension;
                await SaveUploadedDocument(formFile, fileName, Convert.ToInt32(appId));

                var assignment = await _countryApplicationService.QueryableChildList<PatAssignmentHistory>().Where(a => a.HistoryId == historyId).FirstOrDefaultAsync();
                if (assignment != null)
                {
                    assignment.FileId = fileId;
                    assignment.DocFilePath = fileName;
                    UpdateEntityStamps(assignment, assignment.HistoryId);
                    var updated = new List<PatAssignmentHistory>() { assignment };
                    await _countryApplicationService.UpdateChild(appId, User.GetUserName(), updated, new List<PatAssignmentHistory>(), new List<PatAssignmentHistory>());
                }
                return Json(new { fileId, fileName, origFileName });
            }
            return BadRequest();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        [HttpPost]
        public async Task<IActionResult> AssignmentFileDelete(int childId)
        {
            var assignment = await _countryApplicationService.QueryableChildList<PatAssignmentHistory>().Where(a => a.HistoryId == childId).FirstOrDefaultAsync();
            if (assignment != null) {
                string fileName = assignment.DocFilePath;
                var fileId = assignment.FileId;

                assignment.FileId = null;
                assignment.DocFilePath = null;
                UpdateEntityStamps(assignment, assignment.HistoryId);
                var updated = new List<PatAssignmentHistory>() { assignment };
                await _countryApplicationService.UpdateChild(assignment.AppId, User.GetUserName(), updated, new List<PatAssignmentHistory>(), new List<PatAssignmentHistory>());

                var otherRec = await _countryApplicationService.QueryableChildList<PatAssignmentHistory>().Where(a => a.HistoryId != childId && a.FileId == fileId).FirstOrDefaultAsync();
                if (otherRec == null)
                {
                    await DeleteUploadedDocument(fileName);
                }
            }

            return Ok();
        }

        private IQueryable<PatAssignmentHistory> GetAssignmentSources(AssignmentCopyOptions options)
        {
            var assignments = _countryApplicationService.QueryableChildList<PatAssignmentHistory>();

            if (!string.IsNullOrEmpty(options.CaseNumber))
                assignments = assignments.Where(a => a.CountryApplication.CaseNumber == options.CaseNumber);

            if (!string.IsNullOrEmpty(options.Country))
                assignments = assignments.Where(a => a.CountryApplication.Country == options.Country);

            if (!string.IsNullOrEmpty(options.SubCase))
                assignments = assignments.Where(a => a.CountryApplication.SubCase == options.SubCase);

            if (!string.IsNullOrEmpty(options.AppNumber))
                assignments = assignments.Where(a => a.CountryApplication.AppNumber == options.AppNumber);

            if (!string.IsNullOrEmpty(options.AssignmentFrom))
                assignments = assignments.Where(a => a.AssignmentFrom == options.AssignmentFrom);

            if (!string.IsNullOrEmpty(options.AssignmentTo))
                assignments = assignments.Where(a => a.AssignmentTo == options.AssignmentTo);

            if (!string.IsNullOrEmpty(options.Reel))
                assignments = assignments.Where(a => a.Reel == options.Reel);

            if (!string.IsNullOrEmpty(options.Frame))
                assignments = assignments.Where(a => a.Frame == options.Frame);

            assignments = assignments.Where(a => a.CountryApplication.AppId != options.ParentId);

            var unique = assignments.GroupBy(a => new { a.AssignmentFrom, a.AssignmentTo, a.AssignmentStatus, a.AssignmentDate, a.Reel, a.Frame })
                                    .Select(g => new PatAssignmentHistory
                                    {
                                        AssignmentFrom = g.Key.AssignmentFrom,
                                        AssignmentTo = g.Key.AssignmentTo,
                                        AssignmentStatus = g.Key.AssignmentStatus,
                                        AssignmentDate = g.Key.AssignmentDate,
                                        Reel = g.Key.Reel,
                                        Frame = g.Key.Frame,
                                        HistoryId = g.Min(f => f.HistoryId)
                                    });
            return unique.AsNoTracking();
        }

        protected async Task SaveUploadedDocument(IFormFile formFile, string fileName, int appId)
        {
            var systemType = SystemType.Patent;
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.Assignment);
            await _documentStorage.SaveFile(formFile, fullPath, new DocumentStorageHeader
            {
                SystemType = SystemTypeCode.Patent,      
                ScreenCode = ScreenCode.Assignment,
                ParentId = appId.ToString(),
                DocumentType = DocumentLogType.ImageDoc
            });
        }

        protected async Task DeleteUploadedDocument(string fileName)
        {
            var systemType = SystemType.Patent;
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.Assignment);
            await _documentStorage.DeleteFile(fullPath);
        }
    }
}