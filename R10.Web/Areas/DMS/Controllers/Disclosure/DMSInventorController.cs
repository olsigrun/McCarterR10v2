using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Web.Areas.Shared.ViewModels;
using Microsoft.Extensions.Options;
using DocuSign.eSign.Client;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSInventorController : BaseController
    {
        private readonly IDMSInventorService _dmsInventorService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;
        private readonly IPatInventorAppAwardUpdateService _appAwardService;
        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly ISystemSettings<DMSSetting> _dmsSettings;
        private readonly IDisclosureService _disclosureService;
        private readonly IAuthorizationService _authService;
        private readonly IEntityService<DMSDisclosureStatus> _dmsStatusService;
        private readonly IDocuSignService _docuSignService;
        private readonly DocuSignSettings _docuSignSettings;
        private readonly Microsoft.AspNetCore.Hosting.IHostingEnvironment _hostingEnvironment;
        private readonly IDocumentService _docService;

        private static readonly string DocuSignFolder = @"Resources\DocuSign";

        public DMSInventorController(
                IDMSInventorService dmsInventorService,
                IStringLocalizer<SharedResource> localizer,
                IMapper mapper,
                IPatInventorAppAwardUpdateService appAwardService,
                ISystemSettings<PatSetting> patSettings,
                ISystemSettings<DMSSetting> dmsSettings,
                IDisclosureService disclosureService,
                IAuthorizationService authService,
                IEntityService<DMSDisclosureStatus> dmsStatusService,
                IDocuSignService docuSignService,
                IOptions<DocuSignSettings> docuSignSettings,
                Microsoft.AspNetCore.Hosting.IHostingEnvironment hostingEnvironment,
                IDocumentService docService
                )
        {
            _dmsInventorService = dmsInventorService;
            _localizer = localizer;
            _mapper = mapper;
            _appAwardService = appAwardService;
            _patSettings = patSettings;
            _dmsSettings = dmsSettings;
            _disclosureService = disclosureService;
            _authService = authService;
            _dmsStatusService = dmsStatusService;
            _docuSignService = docuSignService;
            _docuSignSettings = docuSignSettings.Value;
            _hostingEnvironment = hostingEnvironment;
            _docService = docService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _dmsInventorService.QueryableListWithEntityFilter.Where(d => d.DMSId == parentId).OrderBy(o => o.OrderOfEntry)
                                    .ProjectTo<DisclosureInventorViewModel>().ToListAsync();

            if (parentId > 0)
            {
                var userInventorId = await _disclosureService.GetUserInventorId();
                var isUserDefaultInventor = await _disclosureService.IsUserDefaultInventor(parentId);                
                var isModifyUser = ((await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded);                
                var disclosure = await _disclosureService.QueryableList.AsNoTracking().Where(d => d.DMSId == parentId)
                                        .Select(d => new { d.DMSId, d.SignatureFileId, d.DisclosureStatus, d.DMSDisclosureStatus.LockRecord })
                                        .FirstOrDefaultAsync();
                var statusCanEdit = !disclosure.LockRecord;

                //ONLY DEFAULT INVENTOR OR MODIFY USERS CAN UPDATE INVENTOR NAME            
                result.ForEach(vm => vm.CanModifyName = !vm.IsDefaultInventor && (isUserDefaultInventor || isModifyUser) && statusCanEdit);            
                result.ForEach(vm => vm.CanModifyInitials = vm.CanModifyReview = (vm.InventorID == userInventorId || isModifyUser) && statusCanEdit && !vm.IsNonEmployee); 
            
                var settings = await _dmsSettings.GetSetting();                

                if (settings.IsESignatureOn)
                {
                    var defaultStatus = await _disclosureService.GetDraftStatus();
                    //Show Signature icon only if every NOT non-employee has reviewed
                    //Or show Signature icon if IsDefaultInventorInitialOn is on and the default inventor has reviewed
                    if (!result.Any(d => !d.IsReviewed && !d.IsNonEmployee) || (settings.IsDefaultInventorInitialOn && result.Any(d => d.IsDefaultInventor && d.IsReviewed)))
                    {                        
                        var defaultInventor = result.Where(d => d.IsDefaultInventor).FirstOrDefault();
                        if (defaultInventor != null)
                            defaultInventor.CanSendSignature = (isUserDefaultInventor || isModifyUser) && (disclosure.DisclosureStatus.ToLower() == defaultStatus.ToLower());
                    }

                    var envelopeId = string.Empty;
                    if (settings.IsSharePointIntegrationOn)
                    {
                        envelopeId = await _docService.SharePointFileSignatures.AsNoTracking().Where(d => d.SignatureFileId == disclosure.SignatureFileId)
                                                        .Select(d => d.EnvelopeId).FirstOrDefaultAsync();
                    }
                    else
                    {
                        envelopeId = await _docService.DocFileSignatures.AsNoTracking().Where(d => d.SignatureFileId == disclosure.SignatureFileId)
                                                        .Select(d => d.EnvelopeId).FirstOrDefaultAsync();
                    }

                    var recipients = await _docService.DocFileSignatureRecipients.AsNoTracking().Where(d => d.EnvelopeId == envelopeId && !string.IsNullOrEmpty(d.RecipientType) && d.RecipientType.ToLower() == "signer").ToListAsync();
                    if (recipients != null && recipients.Count > 0)
                    {
                        foreach (var recipient in recipients)
                        {
                            var vmTemp = result.Where(d => d.InventorDetail != null && !string.IsNullOrEmpty(d.InventorDetail.Email) && !string.IsNullOrEmpty(recipient.Email) && d.InventorDetail.Email.ToLower() == recipient.Email.ToLower()).FirstOrDefault();
                            if (vmTemp != null)
                            {
                                DocuSignRecipientStatus recipientStatus;
                                if (Enum.TryParse(recipient.Status, out recipientStatus))
                                {
                                    if (Enum.IsDefined(typeof(DocuSignRecipientStatus), recipientStatus))
                                    {
                                        var statusAttribute = recipientStatus.GetStatusAttributes();
                                        if (statusAttribute != null)
                                        {
                                            vmTemp.DocuSignStatus = statusAttribute.Text;
                                            vmTemp.DocuSignStatusDesc = statusAttribute.Description;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }    

            return Json(result.ToDataSourceResult(request));
        }
                
        public async Task<IActionResult> GridUpdate(int parentId,
            [Bind(Prefix = "updated")]IEnumerable<DisclosureInventorViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<DisclosureInventorViewModel> added,
            [Bind(Prefix = "deleted")]IEnumerable<DisclosureInventorViewModel> deleted)
        {

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var settings = await _dmsSettings.GetSetting();

                /// To check if all inventors have reviewed (IsReviewed) or enter initial/date
                /// 1. Get current IsReviewed or initial/date of all current inventors first. If all current inventors have reviewed or initial/date, no need to check further since workflow has already triggered before.
                /// 2. If there is one from current inventors that hasn't reviewed or initial/date yet, check IsReviewed or initial/date for all inventors after UPDATING.
                /// 3. new added inventors ALWAYS have IsReviewed = false and Initial/Date blank, so no need to check on new added.

                bool readyForESignature = false;
                bool all_current_reviewed = false;
                bool readyForSubmission = false;
                bool all_current_initialed = false;
                bool inventorChanged = false;

                if (settings.IsWorkflowOn)
                {
                    inventorChanged = added.Any() ? true : updated.Any(d => d.InventorDetail.InventorID != d.OldInventorID) ? true : deleted.Any() ? true : false;
                    
                    if (settings.IsESignatureOn)
                        all_current_reviewed = !(await _dmsInventorService.QueryableList.AsNoTracking().AnyAsync(d => d.DMSId == parentId && d.IsReviewed == false));

                    if (settings.IsInventorInitialOn && !settings.IsESignatureOn)
                        all_current_initialed = !(await _dmsInventorService.QueryableList.AsNoTracking().AnyAsync(d => d.DMSId == parentId && (string.IsNullOrEmpty(d.Initial) || d.InitialDate == null)));
                }
                
                                
                if (deleted.Count() > 0 && (await _patSettings.GetSetting()).IsInventorAwardOn)
                {
                    await _appAwardService.DeleteInventorDMSAwards(_mapper.Map<List<DMSInventor>>(deleted), User.GetUserName());
                }

                if (updated.Any())
                {
                    foreach (var item in updated)
                    {
                        //CLEAR INITIALS AND DATE WHEN INVENTION NAME IS CHANGED
                        if (item.InventorDetail.InventorID != item.OldInventorID)
                        {
                            item.Initial = string.Empty;
                            item.InitialDate = null;
                            item.IsReviewed = false;
                        }
                    }
                }
                
                await _dmsInventorService.Update(parentId, User.GetUserName(),
                    _mapper.Map<List<DMSInventor>>(updated),
                    _mapper.Map<List<DMSInventor>>(added),
                    _mapper.Map<List<DMSInventor>>(deleted)
                    );

                if ((added.Count() > 0 || updated.Count() > 0) && (await _patSettings.GetSetting()).IsInventorAwardOn)
                {
                    await _appAwardService.UpdateInventorDMSAwards(parentId, true, User.GetUserName());
                }
                                
                if (settings.IsESignatureOn)
                {
                    if (!all_current_reviewed)
                    {
                        //Check if all have reviewed after updating
                        var all_reviewed = !(await _dmsInventorService.QueryableList.AsNoTracking().AnyAsync(d => d.DMSId == parentId && d.IsReviewed == false));
                        if (all_reviewed) readyForESignature = true;
                    }
                }
                if (settings.IsInventorInitialOn && !settings.IsESignatureOn)
                {
                    if (!all_current_initialed)
                    {
                        //Check if all have initial/date after updating
                        var all_initial_date = !(await _dmsInventorService.QueryableList.AsNoTracking().AnyAsync(d => d.DMSId == parentId && (string.IsNullOrEmpty(d.Initial) || d.InitialDate == null)));
                        if (all_initial_date) readyForSubmission = true;
                    }
                }

                var workflowTypes = new List<string>();
                if (inventorChanged)
                    workflowTypes.Add(WorkflowTriggerType.InventorChanged.ToString().ToLower());
                if (readyForESignature)
                    workflowTypes.Add(WorkflowTriggerType.ReadyForESignature.ToString().ToLower());
                if (readyForSubmission)
                    workflowTypes.Add(WorkflowTriggerType.ReadyForSubmission.ToString().ToLower());

                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Inventor has been saved successfully."].ToString() :
                    _localizer["Inventors have been saved successfully."].ToString();
                return Ok(new { success = success, workflows = string.Join("|", workflowTypes) });
            }
            return Ok();
        }
                
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] DisclosureInventorViewModel deleted)
        {
            if (deleted.InventorID > 0)
            {
                await _dmsInventorService.Update(deleted.DMSId, User.GetUserName(), new List<DMSInventor>(), new List<DMSInventor>(), 
                                                            new List<DMSInventor>() { _mapper.Map<DMSInventor>(deleted) });
                return Ok(new { success = _localizer["Inventor has been deleted successfully."].ToString(), workflows = WorkflowTriggerType.InventorChanged.ToString().ToLower() });
            }
            return Ok();
        }
                
        public async Task<IActionResult> GridReorder(int id, int newIndex)
        {
            await _dmsInventorService.Reorder(id, User.GetUserName(), newIndex);

            if ((await _patSettings.GetSetting()).IsInventorAwardOn)
            {
                await _appAwardService.UpdateInventorDMSAwardsByDMSInventorId(id, User.GetUserName());
            }

            return Ok(new { success = _localizer["Inventor has been updated successfully."].ToString() });
        }

        private IQueryable<PatInventorListViewModel> Inventors => _dmsInventorService.QueryableListWithEntityFilter
                                                                    .Select(s => new PatInventorListViewModel
                                                                    {
                                                                        InventorID = s.PatInventor.InventorID,
                                                                        Inventor = s.PatInventor.Inventor,
                                                                        FirstName = s.PatInventor.FirstName,
                                                                        LastName = s.PatInventor.LastName,
                                                                        MiddleInitial = s.PatInventor.MiddleInitial
                                                                    });

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventors, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetFilteredInventorList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventors.Distinct(), request, property, text, filterType, new string[] { "InventorID", "Inventor" }, requiredRelation);
        }

        //UNFILTERED PAT INVENTORS LIST
        public async Task<IActionResult> GetInventorList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_dmsInventorService.PatInventors.ProjectTo<PatInventorListViewModel>(), request, property, text, filterType, requiredRelation, false);
        }
               
    }
}