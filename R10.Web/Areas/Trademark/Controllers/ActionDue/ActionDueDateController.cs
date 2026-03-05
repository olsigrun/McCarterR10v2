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
using R10.Core.Entities.Trademark;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.DTOs;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Interfaces;
using R10.Core.Interfaces.RMS;
using R10.Core.Entities.Patent;
using R10.Core.Services.Shared;
using R10.Web.Services.DocumentStorage;
using Microsoft.AspNetCore.StaticFiles;
using R10.Web.Services.SharePoint;
using R10.Web.Services;
using Microsoft.Extensions.Options;
using Microsoft.Graph;
using R10.Web.Areas.Shared.ViewModels.SharePoint;

namespace R10.Web.Areas.Trademark.Controllers.ActionDue
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class ActionDueDateController : BaseController
    {
        private readonly IDueDateService<TmkActionDue, TmkDueDate> _dueDateService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IActionDueService<TmkActionDue, TmkDueDate> _actionDueService;
        private readonly ISystemSettings<TmkSetting> _settings;
        private readonly IEntityService<DeDocketInstruction> _auxService;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IEntityService<TmkDueDateDelegation> _dueDateDelegationEntityService;
        private readonly ITmkActionDueViewModelService _actionDueViewModelService;
        private readonly IRMSDueService _rmsDueService;
        private readonly IAuthorizationService _authService;
        private readonly IDocumentService _docService;
        private readonly IDocumentStorage _documentStorage;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;

        public ActionDueDateController(IDueDateService<TmkActionDue, TmkDueDate> dueDateService, 
            IMapper mapper, 
            IStringLocalizer<SharedResource> localizer,
            IActionDueService<TmkActionDue, TmkDueDate> actionDueService,
            ISystemSettings<TmkSetting> settings,
            IEntityService<DeDocketInstruction> auxService,
            ITmkTrademarkService trademarkService,
            IEntityService<TmkDueDateDelegation> dueDateDelegationEntityService,
            ITmkActionDueViewModelService actionDueViewModelService,
            IRMSDueService rmsDueService,
            IAuthorizationService authService,
            IDocumentService docService, IDocumentStorage documentStorage, ISharePointService sharePointService, IOptions<GraphSettings> graphSettings)
        {
            _dueDateService = dueDateService;
            _mapper = mapper;
            _localizer = localizer;
            _actionDueService = actionDueService;
            _settings = settings;
            _auxService = auxService;
            _trademarkService = trademarkService;
            _dueDateDelegationEntityService = dueDateDelegationEntityService;
            _actionDueViewModelService = actionDueViewModelService;
            _rmsDueService = rmsDueService;
            _authService = authService;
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

            //rms
            if ((await _authService.AuthorizeAsync(User, RMSAuthorizationPolicy.FullModify)).Succeeded)
            {
                var dueIds = result.Select(d => d.DDId).ToList();
                var rmsInstructables = await _rmsDueService.InstructableList
                                                .Where(i => dueIds.Contains(i.DDId))
                                                .Select(i => i.DDId)
                                                .ToListAsync();

                result.ForEach(d => d.IsRMSInstructable = rmsInstructables.Contains(d.DDId));
            }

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
                else
                {
                    c.CurrentDocFile = c.DocFile;
                }

            });

            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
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

                if (settings.IsWorkflowOn) {
                    int[] ids = updated.Where(u => u.DateTaken != null).Select(u => u.DDId).ToArray();
                    if (ids.Any())
                    {
                        openDelegatedDdIds = await _trademarkService.GetDelegatedDdIds(1, ids);
                    }
                    if (updated.Any())
                    {
                        var updatedParam = updated.Select(u => new TmkDueDate { DDId = u.DDId, DueDate = (DateTime)u.DueDate }).ToList();
                        modifiedDueDatesDdIds = await _trademarkService.GetDuedateChangedDelegationIds(4, updatedParam);
                    }
                }

                var newDueDates = _mapper.Map<List<TmkDueDate>>(added);
                var updatedDueDates = _mapper.Map<List<TmkDueDate>>(updated);
                if (settings.IsWorkflowOn)
                {
                    var indicatorWorkflowEnabled = await _trademarkService.HasWorkflowEnabled(TmkWorkflowTriggerType.Indicator);
                    if (indicatorWorkflowEnabled)
                    {
                        var dueDatesToCheck = new List<TmkDueDate>();
                        if (newDueDates.Any())
                        {
                            dueDatesToCheck.AddRange(newDueDates);
                        }
                        if (updatedDueDates.Any())
                        {
                            var updatedDueDateForWf = await _trademarkService.GetUpdatedDueDateIndicator(parentId, updatedDueDates);
                            if (updatedDueDateForWf != null && updatedDueDateForWf.Any())
                            {
                                dueDatesToCheck.AddRange(updatedDueDateForWf);
                            }
                        }
                        if (dueDatesToCheck.Any())
                        {
                            var actionDue = new TmkActionDue { ActId = parentId };
                            var dueDatesFromWorkflow = await _trademarkService.GenerateDueDateFromActionParameterWorkflow(actionDue, dueDatesToCheck, TmkWorkflowTriggerType.Indicator);
                            if (dueDatesFromWorkflow != null && dueDatesFromWorkflow.Any())
                            {
                                newDueDates.AddRange(dueDatesFromWorkflow);
                            }
                        }
                    }
                }

                await _dueDateService.Update(parentId, User.GetUserName(), updatedDueDates, newDueDates, new List<TmkDueDate> { });

                var success = updated.Count() + added.Count() == 1 ?
                    _localizer["Action Due has been saved successfully."].ToString() :
                    _localizer["Actions have been saved successfully"].ToString();

                if (openDelegatedDdIds.Any())
                {
                    var emailUrl = Url.Action("EmailDueDateDelegation", "ActionDue");
                    emailWorkflows = await _actionDueViewModelService.CompletedDelegatedTaskWorkflow(parentId, emailUrl, openDelegatedDdIds);
                }
                if (modifiedDueDatesDdIds.Any())
                {
                    var emailUrl = Url.Action("EmailDueDateDelegation", "ActionDue");
                    var modifiedEmailWorkflows = await _actionDueViewModelService.DuedateChangedDelegatedTaskWorkflow(parentId, emailUrl, modifiedDueDatesDdIds);
                    emailWorkflows.AddRange(modifiedEmailWorkflows);
                }
                if (emailWorkflows.Any())
                {
                    return Ok(new { success = success, id = 0, sendEmail = true, emailUrl = "", emailWorkflows });
                }
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.RemarksOnlyModify)]
        public async Task<IActionResult> GridUpdateRemarksOnly(int parentId,
            [Bind(Prefix = "updated")]IList<ActionDueViewModel> updated)
        {

            if (updated.Any())
            {
                //use viewmodel for validation
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var dueDates = await _dueDateService.QueryableList.Where(d => d.ActId == parentId).ToListAsync();
                dueDates = dueDates.Where(a => updated.Any(u => u.DDId == a.DDId)).ToList();

                foreach (var dd in dueDates)
                {
                    var updatedActionDue = updated.FirstOrDefault(u => u.DDId == dd.DDId);
                    dd.Remarks = updatedActionDue.Remarks;
                    dd.UpdatedBy = User.GetUserName();
                    dd.LastUpdate = DateTime.Now;
                    dd.tStamp = updatedActionDue.tStamp;
                }
                await _dueDateService.Update(parentId, User.GetUserName(), dueDates, new List<TmkDueDate>(), new List<TmkDueDate>());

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

                if (updated.Any())
                {
                    foreach (var item in updated)
                    {
                        var docRequired = await _trademarkService.DeDocketInstructions.Where(i => i.Instruction == item.Instruction && i.DocumentRequired).FirstOrDefaultAsync();
                        if (docRequired != null)
                        {
                            var docFile = await _dueDateService.DueDateDeDockets.Where(ddd => ddd.DeDocketId == item.DeDocketId).Select(ddd => ddd.DocFile).FirstOrDefaultAsync();
                            if (string.IsNullOrEmpty(docFile))
                                return BadRequest(_localizer["Please upload a document first for instruction:"].ToString() + " " + item.Instruction);
                        }
                    }
                }

                var canModify = false;
                var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
                if (hasRespOfficeFilter) {
                    var respOffice = await _dueDateService.ActionsDue.Where(ad => ad.ActId == updated.FirstOrDefault().ActId).Select(ad => ad.TmkTrademark.RespOffice).FirstOrDefaultAsync();
                    canModify = User.IsDeDocketer(SystemType.Trademark, respOffice);
                }
                else
                    canModify = User.IsDeDocketer(SystemType.Trademark, "");

                if (!canModify) throw new NoRecordPermissionException();

                var dueDates = _mapper.Map<List<TmkDueDate>>(updated);
                await _dueDateService.UpdateDeDocket(User.GetUserName(), dueDates);

                foreach (var dd in dueDates)
                {
                    if (dd.DeDocketOutstanding != null)
                    {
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
                if (settings.IsWorkflowOn)
                {
                    var emailUrl = Url.Action("EmailDueDateDedocket", "ActionDue");
                    var emailWorkflows = await _actionDueViewModelService.NewDedocketInstructionWorkflow(updated, emailUrl);
                    return Json(new { id = 0, sendEmail = true, emailUrl, emailWorkflows });
                }
                
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] TmkDueDate deleted)
        {
            if (deleted.DDId >= 0 && await _dueDateService.ActionsDue.AnyAsync(ad => ad.ActId == deleted.ActId))
            {
                var deletedIds = new List<LookupIntDTO>();
                var emails = new List<DelegationEmailDTO>();
                var settings = await _settings.GetSetting();

                if (settings.IsWorkflowOn)
                {
                    deletedIds = await _trademarkService.GetDelegatedDdIds(5, new int[] { deleted.DDId });
                    foreach (var ddd in deletedIds)
                    {
                        emails.AddRange(await _trademarkService.GetDelegationEmails(ddd.Value));
                    }
                }

                await _dueDateService.Update(deleted.ActId, User.GetUserName(), new List<TmkDueDate>(), new List<TmkDueDate>(), new List<TmkDueDate>() { deleted });
                var success = _localizer["Action Due has been deleted successfully."].ToString();
                if (deletedIds.Any())
                {
                    var emailUrl = Url.Action("EmailDeletedDelegation", "ActionDue");
                    var emailWorkflows = await _actionDueViewModelService.DeletedDelegatedTaskWorkflow(deleted.ActId, emailUrl, emails);
                    if (emailWorkflows.Any())
                    {
                        return Ok(new { success = success, id = 0, sendEmail = true, emailUrl = "", emailWorkflows });
                    }
                }
                return Ok(new { success = success });
                
            }
            return Ok();
        }

        [HttpPost]
        public async Task<IActionResult> UpdateDateTaken(int ddId, DateTime dateTaken)
        {
            var dueDate = await _dueDateService.QueryableList.FirstOrDefaultAsync(dd => dd.DDId == ddId);
            if (dueDate != null)
            {
                dueDate.DateTaken = dateTaken;
                await _dueDateService.Update(dueDate.ActId, User.GetUserName(), new List<TmkDueDate> { dueDate }, new List<TmkDueDate>(), new List<TmkDueDate>());
                return Json(new { dueDate });
            }
            return BadRequest();
        }

        [HttpPost]
        public async Task<IActionResult> ExtendDueDate([FromBody] ExtendDueDateViewModel model)
        {
            var setting = _mapper.Map<TmkDueDateExtension>(model);

            if (model.NewDueDate.HasValue)
            {
                var dueDate = await _dueDateService.QueryableList.FirstOrDefaultAsync(dd => dd.DDId == model.DDId);
                if (dueDate != null)
                {
                    dueDate.DueDate = model.NewDueDate.Value;
                    await _dueDateService.Update(dueDate.ActId, User.GetUserName(), new List<TmkDueDate> { dueDate }, new List<TmkDueDate>(), new List<TmkDueDate>());
                }
                setting.LastDueDate = model.CurrentDueDate;
                setting.NewDueDate = model.NewDueDate.Value;
                setting.OccurenceCount = setting.OccurenceCount + 1;
            }

            UpdateEntityStamps(setting, setting.ExtensionId);
            await _dueDateService.UpdateExtensionSetting(setting);

            if (model.NewDueDate.HasValue)
                return Json(new { dueDate = model.NewDueDate, nextRunDate = setting.NextRunDate, message = _localizer["Next run date is: "] + setting.NextRunDate.FormatToDisplay() });
            else
                return Json(new { nextRunDate = setting.NextRunDate, message = _localizer["Next run date is: "] + setting.NextRunDate.FormatToDisplay() });
        }

        public async Task<IActionResult> GetDueDateExtensionSetting(int ddId, int parentId)
        {
            var setting = await _dueDateService.GetExtensionSetting(ddId, parentId);
            return Json(setting);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", string caseNumber = "", string country = "")
        {
            return await GetPicklistData(_dueDateService.QueryableList, request, property, text, filterType, requiredRelation, true);
        }

        public async Task<IActionResult> GetDueDateAttorneyList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dueDateService.QueryableList.Select(s => new AttorneyListViewModel { AttorneyCode = s.DueDateAttorney.AttorneyCode, AttorneyName = s.DueDateAttorney.AttorneyName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetDeDocketPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", string caseNumber = "", string country = "")
        {
            //var list = _dueDateService.QueryableList.Select(dd => dd.DeDocketOutstanding);
            var list = _dueDateService.QueryableList.SelectMany(dd => dd.DueDateDeDockets);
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
            var recordInfo = $"{actdue.CaseNumber} {actdue.Country} {actdue.SubCase} - {actdue.ActionType}/{duedate.ActionDue} {duedate.DueDate.ToString("dd-MMM-yyyy")}";
            return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "T", screenCode = "Due-Letter", recordInfo = recordInfo, recordKey = "DDId", recordId = ddId });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> DeDocketFileUpload()
        {
            var deDocketId = Request.Form["DeDocketId"];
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

                    var dueDate = await _dueDateService.QueryableList.Where(dd => dd.DDId == Convert.ToInt32(ddId)).Include(dd => dd.TmkActionDue).FirstOrDefaultAsync();
                    if (dueDate != null)
                    {
                        var recKey = SharePointViewModelService.BuildActionDueDateRecKey(dueDate.TmkActionDue.CaseNumber, dueDate.TmkActionDue.Country, dueDate.TmkActionDue.SubCase, dueDate.TmkActionDue.ActionType, dueDate.TmkActionDue.BaseDate, dueDate.ActionDue);
                        var folders = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.DeDocket, recKey);
                        using (var stream = new MemoryStream())
                        {
                            formFile.CopyTo(stream);
                            stream.Position = 0;
                            var graphClient = _sharePointService.GetGraphClient();
                            driveItem = await graphClient.UploadSiteFile(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, folders, stream, formFile.FileName);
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

                var deDocket = await _dueDateService.UpdateDeDocketFileInfo(Convert.ToInt32(ddId), Convert.ToInt32(deDocketId), fileName, fileId, User.GetUserName(), driveItem.DriveItemId);
                return Json(new { fileId, fileName, origFileName, deDocket.DeDocketId });
            }
            return BadRequest();
        }


        [HttpPost]
        public async Task<IActionResult> DeDocketFileDelete(int ddId, int actId, int deDocketId, string fileName)
        {
            var canModify = false;
            var hasRespOfficeFilter = User.HasRespOfficeFilter(SystemType.Trademark);
            if (hasRespOfficeFilter)
            {
                var respOffice = await _dueDateService.ActionsDue.Where(ad => ad.ActId == actId).Select(ad => ad.TmkTrademark.RespOffice).FirstOrDefaultAsync();
                canModify = User.IsDeDocketer(SystemType.Trademark, respOffice);
            }
            else
                canModify = User.IsDeDocketer(SystemType.Trademark, "");

            if (!canModify) return Unauthorized();

            await _dueDateService.UpdateDeDocketFileInfo(ddId, deDocketId, "", 0, User.GetUserName(),"");
            var settings = await _settings.GetSetting();

            if (settings.IsSharePointIntegrationOn)
            {
                var dueDate = await _dueDateService.QueryableList.Where(dd => dd.DDId == ddId).Include(dd => dd.TmkActionDue).FirstOrDefaultAsync();
                if (dueDate != null)
                {
                    var recKey = SharePointViewModelService.BuildActionDueDateRecKey(dueDate.TmkActionDue.CaseNumber, dueDate.TmkActionDue.Country, dueDate.TmkActionDue.SubCase, dueDate.TmkActionDue.ActionType, dueDate.TmkActionDue.BaseDate, dueDate.ActionDue);
                    var folders = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.DeDocket, recKey);

                    var graphClient = _sharePointService.GetGraphClient();
                    await graphClient.DeleteSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, folders, fileName);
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
            var dueDate = await _dueDateService.QueryableList.Where(dd => dd.DDId == ddId).Include(dd => dd.TmkActionDue).FirstOrDefaultAsync();
            if (dueDate != null)
            {
                var recKey = SharePointViewModelService.BuildActionDueDateRecKey(dueDate.TmkActionDue.CaseNumber, dueDate.TmkActionDue.Country, dueDate.TmkActionDue.SubCase, dueDate.TmkActionDue.ActionType, dueDate.TmkActionDue.BaseDate, dueDate.ActionDue);
                var folders = SharePointViewModelService.GetDocumentFolders(SharePointDocLibraryFolder.DeDocket, recKey);

                var graphClient = _sharePointService.GetGraphClient();
                var path = string.Join("/", folders);
                var stream = await graphClient.DownloadSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Trademark, path, fileName);
                if (stream != null)
                {
                    var mimeType = GetMimeTypeForFileExtension(fileName);
                    return new FileStreamResult(stream, mimeType) { FileDownloadName = fileName };
                }
            }
            return BadRequest();
        }

        protected async Task SaveUploadedDocument(IFormFile formFile, string fileName, int parentId)
        {
            var systemType = QuickEmailHelper.GetSystem(SystemTypeCode.Trademark);
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.DeDocket);
            await _documentStorage.SaveFile(formFile, fullPath, new DocumentStorageHeader
            {
                SystemType = SystemTypeCode.Trademark,                 // global search consistency
                ScreenCode = ScreenCode.Action,
                ParentId = parentId.ToString(),
                DocumentType = DocumentLogType.ImageDoc
            });
        }

        protected async Task DeleteUploadedDocument(string fileName)
        {
            var systemType = QuickEmailHelper.GetSystem(SystemTypeCode.Trademark);
            var fullPath = _documentStorage.GetFilePath(systemType, fileName, ImageHelper.CPiSavedFileType.DeDocket);
            await _documentStorage.DeleteFile(fullPath);
        }

        protected string GetMimeTypeForFileExtension(string filePath)
        {
            const string DefaultContentType = "application/octet-stream";

            var provider = new FileExtensionContentTypeProvider();
            if (!provider.TryGetContentType(filePath, out string contentType))
            {
                contentType = DefaultContentType;
            }
            return contentType;
        }
    }
}