using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.DTOs;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.Services;
using Microsoft.VisualBasic;
using System.Runtime.CompilerServices;
using static Microsoft.EntityFrameworkCore.DbLoggerCategory;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Services.Shared;
using R10.Web.Services;
using R10.Web.Services.DocumentStorage;
using Microsoft.AspNetCore.StaticFiles;
using DocuSign.eSign.Model;
using R10.Web.Services.SharePoint;
using Microsoft.Extensions.Options;
using R10.Web.Areas.Shared.ViewModels.SharePoint;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class ActionDueDateInvController : BaseController
    {
        private readonly IDueDateService<PatActionDueInv, PatDueDateInv> _dueDateService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IActionDueService<PatActionDueInv, PatDueDateInv> _actionDueService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IInventionService _inventionService;
        private readonly IEntityService<PatDueDateInvDelegation> _dueDateDelegationEntityService;
        private readonly IPatActionDueInvViewModelService _actionDueViewModelService;
        private readonly IDocumentService _docService;
        private readonly IDocumentStorage _documentStorage;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;

        public ActionDueDateInvController(
            IDueDateService<PatActionDueInv, PatDueDateInv> dueDateService, 
            IMapper mapper, 
            IStringLocalizer<SharedResource> localizer,
            IActionDueService<PatActionDueInv, PatDueDateInv> actionDueService,
            ISystemSettings<PatSetting> settings,
            IInventionService inventionService,
            IEntityService<PatDueDateInvDelegation> dueDateDelegationEntityService,
            IPatActionDueInvViewModelService actionDueViewModelService,
            IDocumentService docService, IDocumentStorage documentStorage, ISharePointService sharePointService, IOptions<GraphSettings> graphSettings)
        {
            _dueDateService = dueDateService;
            _mapper = mapper;
            _localizer = localizer;
            _actionDueService = actionDueService;
            _settings = settings;
            _inventionService = inventionService;
            _dueDateDelegationEntityService = dueDateDelegationEntityService;
            _actionDueViewModelService = actionDueViewModelService;
            _docService = docService;
            _documentStorage = documentStorage;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _dueDateService.QueryableList
                                   .Where(d => d.ActId == parentId)
                                   .ProjectTo<ActionDueViewModel>()
                                   .ToListAsync();

            var delegations = _dueDateDelegationEntityService.QueryableList;
            result.ForEach(c => {
                c.HasDelegations = delegations.Any(d => d.DDId == c.DDId);
                if (c.FileId > 0)
                {
                    var docFile = _docService.DocFiles.FirstOrDefault(f => f.FileId == (int)c.FileId);
                    if (docFile != null)
                    {
                        c.CurrentDocFile = docFile.UserFileName;
                    }
                }
                else {
                    c.CurrentDocFile = c.DocFile;
                }
            });
            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int parentId,
            [Bind(Prefix = "updated")]IList<ActionDueViewModel> updated,
            [Bind(Prefix = "new")]IList<ActionDueViewModel> added,
            [Bind(Prefix = "deleted")]IList<ActionDueViewModel> deleted)
        {

            if (updated.Any() || added.Any() || deleted.Any())
            {
                //use viewmodel for validation
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var openDelegatedDdIds = new List<LookupIntDTO>();
                var emailWorkflows = new List<WorkflowEmailViewModel>();
                var modifiedDueDatesDdIds = new List<LookupIntDTO>();
                var settings = await _settings.GetSetting();

                //if (settings.IsWorkflowOn) {
                //    int[] ids = updated.Where(u => u.DateTaken != null).Select(u => u.DDId).ToArray();
                //    if (ids.Any())
                //    {
                //        openDelegatedDdIds = await _inventionService.GetDelegatedDdIds(1, ids);
                //    }
                //    if (updated.Any())
                //    {
                //        var updatedParam = updated.Select(u => new PatDueDateInv { DDId = u.DDId, DueDate = (DateTime)u.DueDate }).ToList();
                //        modifiedDueDatesDdIds = await _inventionService.GetDuedateChangedDelegationIds(4, updatedParam);
                //    }
                //}

                await _dueDateService.Update(parentId, User.GetUserName(), _mapper.Map<List<PatDueDateInv>>(updated), _mapper.Map<List<PatDueDateInv>>(added), _mapper.Map<List<PatDueDateInv>>(deleted));
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Action Due has been saved successfully."].ToString() :
                    _localizer["Actions have been saved successfully"].ToString();

                if (openDelegatedDdIds.Any()) {
                    var emailUrl = Url.Action("EmailDueDateInvDelegation", "ActionDueInv");
                    //emailWorkflows = await _actionDueViewModelService.CompletedDelegatedTaskWorkflow(parentId, emailUrl,openDelegatedDdIds);
                }
                if (modifiedDueDatesDdIds.Any())
                {
                    var emailUrl = Url.Action("EmailDueDateInvDelegation", "ActionDueInv");
                    //var modifiedEmailWorkflows = await _actionDueViewModelService.DuedateChangedDelegatedTaskWorkflow(parentId, emailUrl, modifiedDueDatesDdIds);
                    //emailWorkflows.AddRange(modifiedEmailWorkflows);
                }
                //if (emailWorkflows.Any())
                //{
                //    return Ok(new { success = success, id = 0, sendEmail = true, emailUrl = "", emailWorkflows });
                //}
                return Ok(new { success = success});

            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.RemarksOnlyModify)]
        public async Task<IActionResult> GridUpdateRemarksOnly(int parentId,
            [Bind(Prefix = "updated")]IList<ActionDueViewModel> updated)
        {

            if (updated.Any())
            {
                //use viewmodel for validation
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var dueDates = await _dueDateService.QueryableList.Where(d => d.ActId==parentId).ToListAsync();
                dueDates = dueDates.Where(a => updated.Any(u => u.DDId == a.DDId)).ToList();

                foreach (var dd in dueDates)
                {
                    var updatedActionDue = updated.FirstOrDefault(u => u.DDId == dd.DDId);
                    dd.Remarks = updatedActionDue.Remarks;
                    dd.UpdatedBy = User.GetUserName();
                    dd.LastUpdate = DateTime.Now;
                    dd.tStamp = updatedActionDue.tStamp;
                }

                await _dueDateService.Update(parentId, User.GetUserName(), dueDates, new List<PatDueDateInv>(), new List<PatDueDateInv>());

                var success = updated.Count() == 1 ?
                    _localizer["Action Due has been saved successfully."].ToString() :
                    _localizer["Actions have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        public async Task<IActionResult> GridUpdateDeDocketOnly([Bind(Prefix = "updated")]IList<ActionDueViewModel> updated)
        {
            if (updated.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                if (updated.Any(u => string.IsNullOrEmpty(u.Instruction)))
                    return BadRequest(_localizer["Instruction is required."].ToString());

                if (updated.Any()) {
                    foreach (var item in updated) {
                        var docRequired = await _inventionService.DeDocketInstructions.Where(i => i.Instruction == item.Instruction && i.DocumentRequired).FirstOrDefaultAsync();
                        if (docRequired !=null) {
                            var docFile = await _dueDateService.DueDateDeDockets.Where(ddd => ddd.DeDocketId == item.DeDocketId).Select(ddd=> ddd.DocFile).FirstOrDefaultAsync();
                            if (string.IsNullOrEmpty(docFile))
                              return BadRequest(_localizer["Please upload a document first for instruction:"].ToString() + " " + item.Instruction);
                        }
                    }
                }

                var canModify = false;
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
                if (hasRespOfficeFilter)
                {
                    var respOffice = await _dueDateService.ActionsDue.Where(ad => ad.ActId == updated.FirstOrDefault().ActId).Select(ad => ad.Invention.RespOffice).FirstOrDefaultAsync();
                    canModify = User.IsDeDocketer(SystemType.Patent, respOffice);
                }
                else
                    canModify = User.IsDeDocketer(SystemType.Patent, "");

                if (!canModify) throw new NoRecordPermissionException();

                var dueDates = _mapper.Map<List<PatDueDateInv>>(updated);
                await _dueDateService.UpdateDeDocket(User.GetUserName(), dueDates);

                foreach (var dd in dueDates) {
                    if (dd.DeDocketOutstanding !=null) {
                        updated.Each(u => {
                            if (u.DDId == dd.DDId)
                                u.DeDocketId = dd.DeDocketOutstanding.DeDocketId;
                        });
                    }
                }

                var success = updated.Count() == 1 ?
                    _localizer["Action Due has been saved successfully."].ToString() :
                    _localizer["Actions have been saved successfully"].ToString();

                var settings = await _settings.GetSetting();
                //if (settings.IsWorkflowOn)
                //{
                //    var emailUrl = Url.Action("EmailDueDateInvDedocket", "ActionDueInv");
                //    var emailWorkflows = await _actionDueViewModelService.NewDedocketInstructionWorkflow(updated, emailUrl);
                //    return Json(new { id = 0, sendEmail = true, emailUrl, emailWorkflows});
                //}
                return Ok(new { success = success });
            }
            return Ok();
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> DeDocketFileUpload()
        {
            var deDocketId = Request.Form["DeDocketId"].ToString();
            if (string.IsNullOrEmpty(deDocketId))
                deDocketId = "0";

            var parentId = Request.Form["ParentId"];
            var ddId = Request.Form["DDId"];

            if (Request.Form.Files.Count > 0)
            {
                var formFile = Request.Form.Files[0];
                var origFileName = formFile.FileName.Split("\\").Last();
                var fileExtension = formFile.FileName.Split(".").Last();
                var fileName = "";
                var fileId = 0;
                var driveItem = new SharePointGraphDriveItemKeyViewModel();

                var settings = await _settings.GetSetting();

                if (settings.IsSharePointIntegrationOn)
                {
                    var existing = await _dueDateService.DueDateDeDockets.AnyAsync(ddd => ddd.DDId == Convert.ToInt32(ddId) && ddd.DocFile == formFile.FileName);
                    if (existing)
                    {
                        return BadRequest(_localizer["File is already existing for this due date record, please use a different file name."].Value);
                    }

                    var dueDate = await _dueDateService.QueryableList.Where(dd => dd.DDId == Convert.ToInt32(ddId)).Include(dd => dd.PatActionDueInv).FirstOrDefaultAsync();
                    if (dueDate != null)
                    {
                        var recKey = SharePointViewModelService.BuildActionDueDateRecKey(dueDate.PatActionDueInv.CaseNumber, "", "", dueDate.PatActionDueInv.ActionType, dueDate.PatActionDueInv.BaseDate, dueDate.ActionDue);
                        var folders = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.DeDocket, recKey);
                        using (var stream = new MemoryStream())
                        {
                            formFile.CopyTo(stream);
                            stream.Position = 0;
                            var graphClient = _sharePointService.GetGraphClient();
                            driveItem = await graphClient.UploadSiteFile(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, folders, stream, formFile.FileName);
                            fileName = formFile.FileName;
                        }
                    }
                }
                else
                {
                    fileId = await _docService.AddFileToFileHandler(formFile.FileName, User.GetUserName());
                    fileName = fileId + "." + fileExtension;
                    await SaveUploadedDocument(formFile, fileName, Convert.ToInt32(parentId));
                }
                var deDocket = await _dueDateService.UpdateDeDocketFileInfo(Convert.ToInt32(ddId), Convert.ToInt32(deDocketId), fileName, fileId,User.GetUserName(), driveItem.DriveItemId);

                return Json(new { fileId, fileName, origFileName, deDocket.DeDocketId });
            }
            return BadRequest();
        }

        
        [HttpPost]
        public async Task<IActionResult> DeDocketFileDelete(int ddId, int actId, int deDocketId,string fileName)
        {
            var canModify = false;
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Patent);
            if (hasRespOfficeFilter)
            {
                var respOffice = await _dueDateService.ActionsDue.Where(ad => ad.ActId == actId).Select(ad => ad.Invention.RespOffice).FirstOrDefaultAsync();
                canModify = User.IsDeDocketer(SystemType.Patent, respOffice);
            }
            else
                canModify = User.IsDeDocketer(SystemType.Patent, "");

            if (!canModify) return Unauthorized();

            await _dueDateService.UpdateDeDocketFileInfo(ddId, deDocketId, "", 0, User.GetUserName(),"");
            var settings = await _settings.GetSetting();

            if (settings.IsSharePointIntegrationOn)
            {
                var dueDate = await _dueDateService.QueryableList.Where(dd => dd.DDId == ddId).Include(dd => dd.PatActionDueInv).FirstOrDefaultAsync();
                if (dueDate != null)
                {
                    var recKey = SharePointViewModelService.BuildActionDueDateRecKey(dueDate.PatActionDueInv.CaseNumber, "", "", dueDate.PatActionDueInv.ActionType, dueDate.PatActionDueInv.BaseDate, dueDate.ActionDue);
                    var folders = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.DeDocket, recKey);

                    var graphClient = _sharePointService.GetGraphClient();
                    await graphClient.DeleteSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, folders, fileName);
                }
            }
            else
            {
                await DeleteUploadedDocument(fileName);
            }

            return Ok();
        }

        public async Task<IActionResult> DownloadDeDocketSharePointFile(int ddId, string fileName)
        {
            var dueDate = await _dueDateService.QueryableList.Where(dd => dd.DDId == ddId).Include(dd => dd.PatActionDueInv).FirstOrDefaultAsync();
            if (dueDate != null)
            {
                var recKey = SharePointViewModelService.BuildActionDueDateRecKey(dueDate.PatActionDueInv.CaseNumber, "", "", dueDate.PatActionDueInv.ActionType, dueDate.PatActionDueInv.BaseDate, dueDate.ActionDue);
                var folders = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.DeDocket, recKey);

                var graphClient = _sharePointService.GetGraphClient();
                var path = string.Join("/", folders);
                var stream = await graphClient.DownloadSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, path, fileName);
                if (stream != null)
                {
                    var mimeType = GetMimeTypeForFileExtension(fileName);
                    return new FileStreamResult(stream, mimeType) { FileDownloadName = fileName };
                }
            }
            return BadRequest();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] PatDueDateInv deleted)
        {
            if (deleted.DDId >= 0 && await _dueDateService.ActionsDue.AnyAsync(ad => ad.ActId == deleted.ActId))
            {
                var deletedIds = new List<LookupIntDTO>();
                var emails = new List<DelegationEmailDTO>();
                var settings = await _settings.GetSetting();

                //if (settings.IsWorkflowOn)
                //{
                //    deletedIds = await _inventionService.GetDelegatedDdIds(5, new int[] { deleted.DDId });
                //    foreach (var ddd in deletedIds)
                //    {
                //        emails.AddRange(await _inventionService.GetDelegationEmails(ddd.Value));
                //    }
                //}
                    await _dueDateService.Update(deleted.ActId, User.GetUserName(), new List<PatDueDateInv>(), new List<PatDueDateInv>(), new List<PatDueDateInv>() { deleted });
                var success = _localizer["Action Due has been deleted successfully."].ToString();

                if (deletedIds.Any())
                {
                    var emailUrl = Url.Action("EmailDeletedDelegation", "ActionDueInv");
                    //var emailWorkflows = await _actionDueViewModelService.DeletedDelegatedTaskWorkflow(deleted.ActId, emailUrl, emails);
                    //if (emailWorkflows.Any())
                    //{
                    //    return Ok(new { success = success, id = 0, sendEmail = true, emailUrl = "", emailWorkflows });
                    //}
                }
                return Ok(new { success = success });
            }
            return Ok();
        }

        [HttpPost]
        public async Task<IActionResult> ExtendDueDate([FromBody] ExtendDueDateViewModel model)
        {
            var setting = _mapper.Map<PatDueDateInvExtension>(model);

            if (model.NewDueDate.HasValue)
            {
                var dueDate = await _dueDateService.QueryableList.FirstOrDefaultAsync(dd => dd.DDId == model.DDId);
                if (dueDate != null)
                {
                    dueDate.DueDate = model.NewDueDate.Value;
                    await _dueDateService.Update(dueDate.ActId, User.GetUserName(), new List<PatDueDateInv> { dueDate }, new List<PatDueDateInv>(), new List<PatDueDateInv>());
                }
                setting.LastDueDate = model.CurrentDueDate;
                setting.NewDueDate = model.NewDueDate.Value;
                setting.OccurenceCount = setting.OccurenceCount + 1;
            }
            
            UpdateEntityStamps(setting, setting.ExtensionId);
            await _dueDateService.UpdateExtensionSetting(setting);

            if (model.NewDueDate.HasValue)
                return Json(new { dueDate = model.NewDueDate,nextRunDate = setting.NextRunDate, message = _localizer["Next run date is: "] + setting.NextRunDate.FormatToDisplay() });
            else
                return Json(new { nextRunDate = setting.NextRunDate, message = _localizer["Next run date is: "] + setting.NextRunDate.FormatToDisplay() });
        }

        public async Task<IActionResult> GetDueDateExtensionSetting(int ddId, int parentId)
        {
            var setting = await _dueDateService.GetExtensionSetting(ddId,parentId);
            return Json(setting);
        }

        [HttpPost]
        public async Task<IActionResult> UpdateDateTaken(int ddId, DateTime dateTaken)
        {
            var dueDate = await _dueDateService.QueryableList.FirstOrDefaultAsync(dd => dd.DDId == ddId);
            if (dueDate != null)
            {
                dueDate.DateTaken = dateTaken;
                await _dueDateService.Update(dueDate.ActId, User.GetUserName(), new List<PatDueDateInv> { dueDate}, new List<PatDueDateInv>(), new List<PatDueDateInv>());
                return Json(new { dueDate });
            }
            return BadRequest();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", string caseNumber = "", string country = "")
        {
            return await GetPicklistData(_dueDateService.QueryableList, request, property, text, filterType, requiredRelation, true);
        }

        public async Task<IActionResult> GetDueDateAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueDateService.QueryableList.Select(s => new AttorneyListViewModel { AttorneyCode= s.DueDateInvAttorney.AttorneyCode, AttorneyName = s.DueDateInvAttorney.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetDeDocketPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", string caseNumber = "", string country = "")
        {
            var list = _dueDateService.QueryableList.Select(dd => dd.DeDocketOutstanding);
            return await GetPicklistData(list, request, property, text, filterType, requiredRelation, true);
        }

        public IActionResult DeDocketHistory(int ddId)
        {
            var options = new GridOptions { ParentId = ddId, Controller = "ActionDueDate" };
            return ViewComponent("GridActionDeDocketHistory", options);
        }

        public async Task<IActionResult> DeDocketHistoryRead([DataSourceRequest] DataSourceRequest request, int ddId)
        {
            var history = await _dueDateService.QueryableList.Where(dd => dd.DDId == ddId).SelectMany(dd => dd.DueDateDeDockets).ToListAsync();
            return Json(history.ToDataSourceResult(request));

        }

        public async Task<IActionResult> Letter(int actId, int ddId)
        {
            // todo: (fsn) - add check permission
            var actdue = await _dueDateService.ActionsDue.Where(ad => ad.ActId == actId).FirstOrDefaultAsync();   //make sure that user has permission to this record
            var duedate = await _dueDateService.QueryableList.Where(dd => dd.DDId == ddId).FirstOrDefaultAsync();         
            var recordInfo = $"{actdue.CaseNumber} - {actdue.ActionType}/{duedate.ActionDue} {duedate.DueDate.ToString("dd-MMM-yyyy")}";
            return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "P", screenCode = "DueInv-Letter", recordInfo = recordInfo, recordKey = "DDInvId", recordId = ddId });
        }

        protected async Task SaveUploadedDocument(IFormFile formFile, string fileName, int parentId)
        {
            var systemType = QuickEmailHelper.GetSystem(SystemTypeCode.Patent);
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.DeDocket);
            await _documentStorage.SaveFile(formFile, fullPath, new DocumentStorageHeader
            {
                SystemType = SystemTypeCode.Patent,                 // global search consistency
                ScreenCode = ScreenCode.ActionInv,
                ParentId = parentId.ToString(),
                DocumentType = DocumentLogType.ImageDoc
            });
        }

        protected async Task DeleteUploadedDocument(string fileName)
        {
            var systemType = QuickEmailHelper.GetSystem(SystemTypeCode.Patent);
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.DeDocket);
            await _documentStorage.DeleteFile(fullPath);
        }

        protected string GetMimeTypeForFileExtension(string filePath)
        {
            const string DefaultContentType = "invention/octet-stream";

            var provider = new FileExtensionContentTypeProvider();
            if (!provider.TryGetContentType(filePath, out string contentType))
            {
                contentType = DefaultContentType;
            }
            return contentType;
        }

    }
}