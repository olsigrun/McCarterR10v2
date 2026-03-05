using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using OpenIddict.Validation.AspNetCore;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Services;
using R10.Core.Services.Shared;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.TL.Controllers
{
    //[Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessTrademarkLinks)]
    [Area("Trademark"), Authorize(AuthenticationSchemes = AuthSchemes, Policy = TrademarkAuthorizationPolicy.CanAccessSystem)] //allow Limited
    public class TLInfoController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly ITLInfoService _tlInfoService;
        private readonly IApplicationDbContext _repository;
        private readonly ITmkActionDueViewModelService _actionDueViewModelService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        private const string AuthSchemes = "Identity.Application" + "," + OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme;

        public TLInfoController(ITmkTrademarkService trademarkService, ITLInfoService tlInfoService,
                                 IAuthorizationService authService, IStringLocalizer<SharedResource> localizer, IApplicationDbContext repository,
                                 ITmkActionDueViewModelService actionDueViewModelService)
        {
            _trademarkService = trademarkService;
            _tlInfoService = tlInfoService;
            _authService = authService;
            _localizer = localizer;
            _repository = repository;
            _actionDueViewModelService = actionDueViewModelService;
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetPublicDataInfo(int tmkId, int tlTmkId, string tlMenuChoice)
        {
            if (User.HasRespOfficeFilter(SystemType.Trademark) || User.HasEntityFilter())
            {
                Guard.Against.NoRecordPermission(await _tlInfoService.Trademarks.AnyAsync(c => c.TmkId == tmkId));
                tlTmkId = await GetTLTmkId(tmkId); //make sure 
            }

            switch (tlMenuChoice.ToLower())
            {

                case "tlassignments":
                    return await GetAssignments(tlTmkId);
                
                case "tlgoods":
                    return await GetGoods(tlTmkId);

                case "tlaction":
                    return GetActions(tlTmkId);

                case "tldocuments":
                    return await GetDocuments(tlTmkId);

                case "tlttab":
                    return await GetTTABs(tlTmkId);

                case "tlbiblioupdhist":
                    return RedirectToAction("GetUndoScreen", "TLUpdate", new { tmkId = tmkId, menuChoice = TLUpdateType.Biblio });

                case "tlactionupdhist":
                    return RedirectToAction("GetUndoScreen", "TLUpdate", new { tmkId = tmkId, menuChoice = TLUpdateType.Action });

                case "tltrademarknameupdhist":
                    return RedirectToAction("GetUndoScreen", "TLUpdate", new { tmkId = tmkId, menuChoice = TLUpdateType.TrademarkName });

                case "tlgoodsupdhist":
                    return RedirectToAction("GetUndoScreen", "TLUpdate", new { tmkId = tmkId, menuChoice = TLUpdateType.Goods });

                default:
                    return CaseInfo(tlTmkId);

            }

        }

        public async Task<IActionResult> GetFileHistory([DataSourceRequest] DataSourceRequest request, int id)
        {
            var tlTmkId = await GetTLTmkId(id);
            var model = (await _tlInfoService.GetDocuments(tlTmkId)).Where(i => !string.IsNullOrEmpty(i.Filename))
                         .Select(f => new FileHistoryInfoViewModel
                         {
                             RecId = f.TLTmkId,
                             Description = f.Description,
                             MailRoomDate = f.MailDate,
                             Filename = $@"Images\Trademark\{f.Filename}",
                             DocName = f.DocName,
                             CaseNumber = f.CaseNumber,
                             Country = f.Country,
                             SubCase = f.SubCase,
                         }).ToList();
            var result = model.ToDataSourceResult(request);
            return Json(result);
        }

        private IActionResult CaseInfo(int tlTmkId)
        {
            var model = _tlInfoService.GetCaseInfo(tlTmkId) ?? new TLSearchBiblioDTO { TLTmkId = tlTmkId };
            var image = _tlInfoService.GetImage(tlTmkId);
            ViewBag.ImageFile = image != null ? image.FileId : 0;
            return PartialView("_TLCaseInfo", model);
        }

        private async Task<IActionResult> GetAssignments(int tlTmkId)
        {
            var assignments = await _tlInfoService.GetAssignments(tlTmkId);
            return PartialView("_TLAssignments", assignments);
        }

        private async Task<IActionResult> GetGoods(int tlTmkId)
        {
            var goods = await _tlInfoService.GetGoods(tlTmkId);
            return PartialView("_TLGoods", goods);
        }

        private IActionResult GetActions(int tlTmkId)
        {
            //ViewBag.TLTmkId = tlTmkId;
            //return PartialView("_TLActions");
            return ViewComponent("GridTLAction", new GridOptions { ParentId = tlTmkId, ParentScreen = "Tmk" });
        }

        public async Task<IActionResult> GetActionsAsDownloadedData([DataSourceRequest] DataSourceRequest request, int tlTmkId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var agents = (await _tlInfoService.GetActionsAsDownloaded(tlTmkId)).ToDataSourceResult(request);
            return Json(agents);
        }

        public async Task<IActionResult> GetActionsAsMatchedData([DataSourceRequest] DataSourceRequest request, int tlTmkId)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });
            var agents = (await _tlInfoService.GetActionsAsMatched(tlTmkId)).ToDataSourceResult(request);
            return Json(agents);
        }

        [HttpPost]
        public async Task<IActionResult> PublicDataMenu(string country, int tmkId, string activeTab)
        {
            var menu = await _tlInfoService.GetMenu(country);
            var tlTmkId = await GetTLTmkId(tmkId);
            return PartialView("_TLPublicDataMenu", new TLPublicDataMenuViewModel { TmkId = tmkId, TLTmkId = tlTmkId, ActiveTab= activeTab, InfoMenu = menu });
        }

        [HttpPost]
        public async Task<IActionResult> ClearPTOData(int tlTmkId)
        {
            await _tlInfoService.ClearPTOData(tlTmkId);
            return CaseInfo(tlTmkId);
        }

        private async Task<IActionResult> GetDocuments(int tlTmkId)
        {
            var model = await _tlInfoService.GetDocuments(tlTmkId);
            return PartialView("_TLDocs", model);
        }

        private async Task<IActionResult> GetTTABs(int tlTmkId)
        {
            var model = await _tlInfoService.GetTTABs(tlTmkId);
            return PartialView("_TLTTABs", model);
        }

        private async Task<int> GetTLTmkId(int tmkId)
        {
            var tlSearch = await _tlInfoService.TLSearchRecords.FirstOrDefaultAsync(s => s.TMSTmkId == tmkId);
            return (tlSearch?.TLTmkId) ?? 0;
        }


        #region Workflow
        //[HttpPost]
        public async Task<IActionResult> ProcessTLAutoDocketActionWorkflow()
        {
            var newActions = await _repository.TmkActionDues.Include(ad => ad.TmkTrademark).Include(ad => ad.DueDates).Where(ad => (bool)ad.IsElectronic && ad.AutoDocketWorkflowStatus == "1").AsNoTracking().ToListAsync();
            var completedActions = await _repository.TmkActionDues.Include(ad => ad.TmkTrademark).Where(ad => (bool)ad.IsElectronic && ad.AutoDocketWorkflowStatus == "3").AsNoTracking().ToListAsync();
            var emailUrl = Url.Action("EmailSaveWorkflow");
            var emailWorkflows = new List<TLAutoDocketActionWorkflowViewModel>();

            if (newActions.Any())
            {
                foreach (var actionDue in newActions)
                {
                    //indicator workflow (already handled in stored procs that adds pto mapped actions)
                    //var dueDatesFromWorkflow = await _trademarkService.GenerateDueDateFromActionParameterWorkflow(actionDue, actionDue.DueDates, TmkWorkflowTriggerType.Indicator);
                    //if (dueDatesFromWorkflow != null && dueDatesFromWorkflow.Any())
                    //{
                    //    dueDatesFromWorkflow.Each(dd => { dd.DateCreated = DateTime.Now; dd.LastUpdate = DateTime.Now; });
                    //    actionDue.DueDates.AddRange(dueDatesFromWorkflow);
                    //    await _repository.SaveChangesAsync();
                    //}

                    //new action workflow
                    var wfs = await _actionDueViewModelService.NewOrCompletedActionWorkflow(actionDue, emailUrl, true);
                    if (wfs != null && wfs.Any())
                    {
                        var list = wfs.Select(w => new TLAutoDocketActionWorkflowViewModel
                        {
                            TmkId = actionDue.TmkTrademark.TmkId,
                            ActId = actionDue.ActId,
                            QESetupId = w.qeSetupId,
                            AutoAttachImages = w.autoAttachImages
                        }).ToList();
                        emailWorkflows.AddRange(list);
                    }
                }
            }

            if (completedActions.Any())
            {
                foreach (var actionDue in completedActions)
                {
                    var wfs = await _actionDueViewModelService.NewOrCompletedActionWorkflow(actionDue, emailUrl, false);
                    if (wfs != null && wfs.Any())
                    {
                        var list = wfs.Select(w => new TLAutoDocketActionWorkflowViewModel
                        {
                            TmkId = actionDue.TmkTrademark.TmkId,
                            ActId = actionDue.ActId,
                            QESetupId = w.qeSetupId,
                            AutoAttachImages = w.autoAttachImages
                        }).ToList();
                        emailWorkflows.AddRange(list);
                    }
                }
            }
            return Json(emailWorkflows);
        }

        [HttpPost]
        public IActionResult StampTLAutoDocketActionWorkflow([FromBody] List<TLAutoDocketActionWorkflowViewModel> updates)
        {
            foreach (var item in updates)
            {
                _tlInfoService.MarkTLAutoDocketActionWorkflowAsGenerated(item.ActId);
            }
            return Ok();
        }


        #endregion

    }
}