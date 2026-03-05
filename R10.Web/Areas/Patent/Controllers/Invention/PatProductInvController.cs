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
using R10.Web.Areas.Patent.ViewModels;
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
    public class PatProductInvController : BaseController
    {

        private readonly IAuthorizationService _authService;
        protected readonly ICountryApplicationService _countryApplicationService;
        protected readonly IInventionService _inventionService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IMapper _mapper;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IApplicationDbContext _repository;
        private readonly IWorkflowViewModelService _workflowViewModelService;
        private readonly IChildEntityService<Invention, PatProductInv> _patProductInvService;

        public PatProductInvController(
            IAuthorizationService authService,
            ICountryApplicationService countryApplicationService, 
            IInventionService inventionService, 
            IStringLocalizer<SharedResource> localizer, 
            IMapper mapper, 
            ISystemSettings<PatSetting> settings, 
            IApplicationDbContext repository, 
            IWorkflowViewModelService workflowViewModelService,
            IChildEntityService<Invention, PatProductInv> patProductInvService)
        {
            _authService = authService;
            _countryApplicationService = countryApplicationService;
            _inventionService = inventionService;
            _localizer = localizer;
            _mapper = mapper;
            _settings = settings;
            _repository = repository;
            _workflowViewModelService = workflowViewModelService;
            _patProductInvService = patProductInvService;   
        }

        public async Task<IActionResult> ProductsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _patProductInvService.QueryableList.Where(i => i.InvId == parentId)
                 .ProjectTo<ProductViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }


        [Authorize(Policy = PatentAuthorizationPolicy.ProductsModify)]
        public async Task<IActionResult> ProductsUpdate(int parentId,
            [Bind(Prefix = "updated")] IList<PatProductInv> updated,
            [Bind(Prefix = "new")] IList<PatProductInv> added,
            [Bind(Prefix = "deleted")] IList<PatProductInv> deleted)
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

                var hasProductBeforeUpdate = await _inventionService.HasProducts(parentId);

                added.Each(a => a.InvId = parentId);
                updated.Each(a => a.InvId = parentId);
                await _patProductInvService.Update(parentId, User.GetUserName(),
                    _mapper.Map<List<PatProductInv>>(updated),
                    _mapper.Map<List<PatProductInv>>(added),
                    _mapper.Map<List<PatProductInv>>(deleted)
                    );

                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Product has been saved successfully."].ToString() :
                    _localizer["Products have been saved successfully"].ToString();

                //if (setting.IsInventorRemunerationOn && added.Any() && !hasProductBeforeUpdate)
                //{
                //    var application = await _countryApplicationService.CountryApplications.Where(c => c.InvId == parentId).Include(c => c.Invention).FirstOrDefaultAsync();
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

                if (emailWorkflows.Any())
                    return Json(new { success = success, sendEmail = true, emailWorkflows });

                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.ProductsCanDelete)]
        public async Task<IActionResult> ProductDelete([Bind(Prefix = "deleted")] ProductViewModel deleted)
        {
            if (deleted.Id > 0)
            {
                var product = _mapper.Map<PatProductInv>(deleted);
                await _patProductInvService.Update(deleted.ParentId, User.GetUserName(), new List<PatProductInv>(), new List<PatProductInv>(), new List<PatProductInv>() { _mapper.Map<PatProductInv>(deleted) });
                return Ok(new { success = _localizer["Product has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            //var source = _inventionService.QueryableChildList<PatProductInv>();

            //if (requiredRelation == "CountryApplication.AMSMain")
            //    return await GetPicklistData(source.Where(p => p.Application.AMSMain.AnnID != null).Select(p => new { ProductId = p.ProductId, ProductName = p.Product.ProductName }), request, property, text, filterType, "", false);

            return await GetPicklistData(_patProductInvService.QueryableList, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetProductList(string property, string text, FilterType filterType)
        {
            var products = _countryApplicationService.Products;
            products = products.Where(p => _inventionService.QueryableList.Any(c => c.Products.Any(cp => cp.ProductId == p.ProductId)));
            products = products.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Product>(property);
            var list = await products.OrderBy(orderBy).Select(p => new { ProductId = p.ProductId, ProductName = p.ProductName, ProductCategory = p.ProductCategory }).ToListAsync();
            return Json(list);
        }
    }
}