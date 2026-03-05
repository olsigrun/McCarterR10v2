using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R9.Core.Entities;
using R9.Core.Interfaces;
using R9.Web.Areas.Shared.ViewModels;
using R9.Web.Extensions;
using R9.Web.Extensions.ActionResults;
using R9.Web.Interfaces;
using R9.Web.Security;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace R9.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class MatterQuickEmailSetupController : QuickEmailSetupController
    {
        private readonly IAuthorizationService _authService;
        private readonly string _systemType = "G";

        public MatterQuickEmailSetupController(IAuthorizationService authService, IOuickEmailSetupViewModelService quickEmailSetupViewModelService,
            IQuickEmailSetupService quickEmailSetupService, IMapper mapper) : base(quickEmailSetupViewModelService, quickEmailSetupService, mapper)
        {
            _authService = authService;
        }

        public async Task<IActionResult> Index()
        {
            var viewModel = new DetailPageViewModel<QuickEmailSetupDetailViewModel>();
            viewModel.AddGeneralMatterSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);
            viewModel.Detail = new QuickEmailSetupDetailViewModel { SystemType = _systemType }; 
            ViewBag.PermissionViewModel = viewModel;
            return View($"Views/QuickEmailSetup/QuickEmailSetup.cshtml", viewModel.Detail);
        }

        public async Task<IActionResult> Detail(int id)
        {
            return await GetSetupDetailsById(id);
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public IActionResult PreCopy([DataSourceRequest] DataSourceRequest request, int id)
        {
            if (id == 0)
            {
                return NotFound();
            }

            var model = new QuickEmailCopyViewModel { QESetupID = id };
            return PartialView($"Views/QuickEmailSetup/_QESetupCopy.cshtml", model);
        }

        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Copy([FromBody]  QuickEmailCopyViewModel viewModel)
        {
            return await CopyQuickEmail(viewModel);
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.CanDelete)]
        public async Task<IActionResult> Delete(int id, string rowVersion)
        {
            if (ModelState.IsValid)
            {
                var qeMain = new QEMain { QESetupID = id, tStamp = System.Convert.FromBase64String(rowVersion) };
                await DeleteQuickEmail(qeMain);
                return Json(new { id = qeMain.QESetupID });
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }
        
        [HttpPost, Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] QuickEmailSetupDetailViewModel viewModel)
        {
            if (ModelState.IsValid && ValidateRequiredFields(viewModel))
            {
                var quickEmail = _mapper.Map<QEMain>(viewModel);
                UpdateEntityStamps(quickEmail, quickEmail.QESetupID);

                if (quickEmail.QESetupID > 0)
                    await UpdateQuickEmail(quickEmail);
                else
                    await AddQuickEmail(quickEmail);

                if (viewModel.CopyRecipients && viewModel.OldQESetupID > 0)
                {
                    await CopyRecipients(viewModel.OldQESetupID, quickEmail.QESetupID);
                }

                //todo: add handling of default. Only one default template per module
                return Json(quickEmail.QESetupID);
            }
            else
            {
                return BadRequest(ModelState);
            }
        }

        public async Task<IActionResult> RecipientRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = (await GetSetupRecipients(id)).ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RecipientDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] QuickEmailSetupRecipientViewModel deletedQuickEmailSetupRecipient)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            return await QESetupRecipientDelete(request, deletedQuickEmailSetupRecipient);
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RecipientsUpdate([DataSourceRequest] DataSourceRequest request, int qeSetupID, [Bind(Prefix = "updated")]IEnumerable<QuickEmailSetupRecipientViewModel> updatedRecipient,
            [Bind(Prefix = "new")]IEnumerable<QuickEmailSetupRecipientViewModel> newRecipient, [Bind(Prefix = "deleted")]IEnumerable<QuickEmailSetupRecipientViewModel> deletedRecipient)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            return await QESetupRecipientsUpdate(request, qeSetupID, updatedRecipient, newRecipient, deletedRecipient);
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            return await GetRecordStampsEntity(id);
        }

        public async Task<IActionResult> GetTemplateNamesList(string textProperty, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetTemplateNamesListBySystem(textProperty, text, filterType, _systemType, requiredRelation);
        }

        public async Task<IActionResult> GetSystemScreensList(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetSystemScreensListBySystem(property, text, filterType, _systemType, requiredRelation);
        }

        public async Task<IActionResult> GetModulesList(string textProperty, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetModulesListBySystem(textProperty, text, filterType, _systemType, requiredRelation);
        }

        public async Task<IActionResult> GetDataSourcesList(string textProperty, string text, FilterType filterType,string requiredRelation = "")
        {
            return await GetDataSourceListBySystem(textProperty, text, filterType, _systemType, requiredRelation);
        }

        public async Task<IActionResult> GetLanguageList(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetLanguageList(property, text, filterType, _systemType, requiredRelation);
        }

        public async Task<IActionResult> GetDataFieldsList([DataSourceRequest] DataSourceRequest request, int dataSourceId)
        {
            if (dataSourceId == 0)
                return new NoRecordFoundResult(); 
                
            return await GetDataSourceFieldsList(request, dataSourceId);
        }

        public IActionResult GetSendAsData()
        {
            return GetSendAsList();
        }

        //[HttpGet()]
        //public async Task<IActionResult> DetailLink(string value)
        //{
        //    var dataSource = await GetDataSource(_systemType, value);
        //    if (dataSource?.DataSourceID == null)
        //        return RedirectToAction("Add", "QEDataSource", new { area = "Shared", fromSearch = true });
        //    else
        //    {
        //        return RedirectToAction("Detail", "QEDataSource", new { area = "Shared", id = dataSource.DataSourceID, singleRecord = true, fromSearch = false });
        //    }
        //}

        [HttpGet()]
        public IActionResult DetailLink(int? id)
        {
            if (id > 0)
            {
                return RedirectToAction("Detail", "QEDataSource", new { area= "Shared", id = id, singleRecord = true, fromSearch = false });
            }
            else
            {
                return RedirectToAction("Add", "QEDataSource", new { fromSearch = true });
            }
        }
        
    }
}