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
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Core.Services;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{

    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessProducts)]
    public class PatProductController : BaseController
    {

        private readonly IAuthorizationService _authService;
        protected readonly ICountryApplicationService _countryApplicationService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IApplicationDbContext _repository;
        private readonly IWorkflowViewModelService _workflowViewModelService;

        public PatProductController(
            IAuthorizationService authService, ICountryApplicationService countryApplicationService, IStringLocalizer<SharedResource> localizer, IMapper mapper, ISystemSettings<PatSetting> settings, IApplicationDbContext repository, IWorkflowViewModelService workflowViewModelService)
        {
            _authService = authService;
            _countryApplicationService = countryApplicationService;
            _localizer = localizer;
            _mapper = mapper;
            _settings = settings;
            _repository = repository;
            _workflowViewModelService = workflowViewModelService;
        }

        public async Task<IActionResult> ProductsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _countryApplicationService.QueryableChildList<PatProduct>().Where(a => a.AppId == parentId)
                 .ProjectTo<ProductViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }


        [Authorize(Policy = PatentAuthorizationPolicy.ProductsModify)]
        public async Task<IActionResult> ProductsUpdate(int parentId,
            [Bind(Prefix = "updated")] IList<PatProduct> updated,
            [Bind(Prefix = "new")] IList<PatProduct> added,
            [Bind(Prefix = "deleted")] IList<PatProduct> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                //no delete validation
                var canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.ProductsCanDelete)).Succeeded;
                if (deleted.Any() && !canDelete)
                    return Forbid("Not authorized.");

                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var setting = await _settings.GetSetting();
                var emailWorkflows = new List<WorkflowEmailViewModel>();

                //var hasProductBeforeUpdate = await _countryApplicationService.HasProducts(parentId);

                added.Each(a => a.AppId = parentId);
                updated.Each(a => a.AppId = parentId);
                await _countryApplicationService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);

                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Product has been saved successfully."].ToString() :
                    _localizer["Products have been saved successfully"].ToString();

                //if (setting.IsInventorRemunerationOn && added.Any() && !hasProductBeforeUpdate)
                //{
                //    var application = await _countryApplicationService.CountryApplications.Where(c => c.AppId == parentId).Include(c => c.Invention).FirstOrDefaultAsync();
                //    if (application != null && application.ApplicationStatus.ToLower() == "granted")
                //    {
                        
                //        var workflowActions = await _workflowViewModelService.GetCountryApplicationWorkflowActions(application, PatWorkflowTriggerType.InventorRemuneration, true);
                //        if (workflowActions.Any())
                //        {
                //            if (workflowActions.Any())
                //            {
                //                var emailUrl = Url.Action("EmailSaveWorkflow", "CountryApplication");
                //                foreach (var wf in workflowActions)
                //                {
                //                    //var recipients = await _repository.CPiUserSystemRoles.Where(u => CPiPermissions.RemunerationModify.Any(m => m == u.RoleId)).Include(u => u.CPiUser).ToListAsync();
                //                    //var emailString = "";
                //                    //foreach (var item in recipients)
                //                    //{
                //                    //    emailString = emailString + item.CPiUser.Email + ";";
                //                    //}
                //                    //if (!string.IsNullOrEmpty(emailString))
                //                    //{
                //                    //    emailWorkflows.Add(new WorkflowEmailViewModel
                //                    //    {
                //                    //        isAutoEmail = !wf.Preview,
                //                    //        qeSetupId = wf.ActionValueId,
                //                    //        autoAttachImages = wf.IncludeAttachments,
                //                    //        id = parentId,
                //                    //        fileNames = new string[] { },
                //                    //        emailUrl = emailUrl,
                //                    //        emailTo = emailString
                //                    //    });
                //                    //}
                //                    emailWorkflows.Add(new WorkflowEmailViewModel
                //                    {
                //                        isAutoEmail = !wf.Preview,
                //                        qeSetupId = wf.ActionValueId,
                //                        autoAttachImages = wf.IncludeAttachments,
                //                        id = parentId,
                //                        fileNames = new string[] { },
                //                        emailUrl = emailUrl
                //                    });
                //                }
                //            }
                //        }
                //    }
                //}

                //if (emailWorkflows.Any())
                //    return Json(new { success = success, sendEmail = true, emailWorkflows });

                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.ProductsCanDelete)]
        public async Task<IActionResult> ProductDelete([Bind(Prefix = "deleted")] ProductViewModel deleted)
        {
            if (deleted.Id > 0)
            {
                var product = _mapper.Map<PatProduct>(deleted);
                await _countryApplicationService.UpdateChild(product.AppId, User.GetUserName(), new List<PatProduct>(), new List<PatProduct>(), new List<PatProduct>() { product });
                return Ok(new { success = _localizer["Product has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var source = _countryApplicationService.QueryableChildList<PatProduct>();

            if (requiredRelation == "CountryApplication.AMSMain")
                return await GetPicklistData(source.Where(p => p.Application.AMSMain.AnnID != null).Select(p => new { ProductId = p.ProductId, ProductName = p.Product.ProductName }), request, property, text, filterType, "", false);

            return await GetPicklistData(source, request, property, text, filterType, requiredRelation);
        }
    }
}