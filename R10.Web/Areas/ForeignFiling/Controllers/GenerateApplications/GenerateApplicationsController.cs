using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ViewEngines;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces.ForeignFiling;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces.ForeignFiling;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.Controllers.GenerateApplications
{
    [Area("ForeignFiling"), Authorize(Policy = ForeignFilingAuthorizationPolicy.FullModify)]
    public class GenerateApplicationsController : BaseController
    {
        private readonly IFFDueCountryService _dueCountryService;
        private readonly IFFGenAppViewModelService _viewModelService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private ICompositeViewEngine _viewEngine;

        public GenerateApplicationsController(
            IFFDueCountryService dueCountryService, 
            IFFGenAppViewModelService viewModelService, 
            IStringLocalizer<SharedResource> localizer,
            ICompositeViewEngine viewEngine)
        {
            _dueCountryService = dueCountryService;
            _viewModelService = viewModelService;
            _localizer = localizer;
            _viewEngine = viewEngine;
        }

        private IQueryable<FFDueCountry> GenAppList => _dueCountryService.GenAppList;

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public IActionResult Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "ffGenAppSearch",
                Title = _localizer["Generate Applications"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = false
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        [HttpGet()]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "ffGenAppSearchResults",
                Title = _localizer["Generate Applications"].ToString(),
                CanAddRecord = false,
                HasSavedCriteria = false
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var caseTypes = await _dueCountryService.CaseTypeList.ProjectTo<CaseTypeViewModel>().ToListAsync();
                var dueCountries = _viewModelService.AddCriteria(mainSearchFilters, GenAppList);
                var result = await _viewModelService.CreateViewModelForGrid(request, dueCountries, caseTypes);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveUpdateOption(int id, GenAppOption option, bool value, string tStamp)
        {
            var result = option == GenAppOption.GenApp ? 
                    await _dueCountryService.SaveGenApp(id, value, Convert.FromBase64String(tStamp), User.GetUserName()) :
                    await _dueCountryService.SaveExclude(id, value, Convert.FromBase64String(tStamp), User.GetUserName());

            return Json(new { tStamp = result, message = _localizer["Record has been saved successfully."].ToString() });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GenerateApplication(FFGenAppViewModel updated)
        {
            if (await GenApp(updated) > 0)
                return Json(new { message = _localizer["Record has been processed successfully."].Value });
            else
                return new JsonBadRequest(string.Format(_localizer["Record has been processed successfully but application {0} was not generated because it already exists."].Value, $"{updated.CaseNumber} {updated.Country} {updated.DesCaseType}"));
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> UpdateSelected(List<FFGenAppViewModel> updated)
        {
            var existingApps = new List<FFGenAppViewModel>();
            foreach (var dueCountry in updated)
            {
                if (await GenApp(dueCountry) == 0)
                    existingApps.Add(dueCountry);
            }

            var html = "";
            if (existingApps.Any())
                html = await _viewEngine.RenderPartialViewToString(this, "_GenerateApplicationsResult", existingApps);
            
            return Json(new { message = _localizer["Records have been processed successfully."].Value, html = html });
        }

        private async Task<int> GenApp(FFGenAppViewModel updated)
        {
            var id = 0;

            updated.UpdatedBy = User.GetUserName();
            updated.LastUpdate = DateTime.Now;

            if (!(updated.Exclude ?? false))
                id = await _dueCountryService.GenerateApplication(GetApplication(updated), updated);

            //Designate countries for EP/WO Foreign Filing
            if (id > 0 && updated.Source == "All" && (updated.Country == "EP" || updated.Country == "WO"))
            {
                var desCountries = await _dueCountryService.QueryableList.Where(c => c.DueId == updated.DueId && c.Source == updated.Country).ProjectTo<FFGenAppViewModel>().ToListAsync();
                var desCaseTypes = await _dueCountryService.DesCaseTypeList.Where(c => c.IntlCode == updated.Country && c.CaseType == updated.DesCaseType).ToListAsync();
                foreach (var desCtry in desCountries)
                {
                    desCtry.UpdatedBy = updated.UpdatedBy;
                    desCtry.LastUpdate = updated.LastUpdate;

                    var desCaseType = desCaseTypes.Where(c => c.DesCountry == desCtry.Country).Select(c => c.DesCaseType).FirstOrDefault();
                    var tempApp = GetApplication(desCtry);
                    tempApp.AppId = id; //Parent AppId
                    tempApp.CaseType = string.IsNullOrEmpty(desCaseType) ? "ORD" : desCaseType;
                    await _dueCountryService.GenerateApplication(tempApp, desCtry);
                }
            }

            return id;
        }

        private CountryApplication GetApplication(FFGenAppViewModel updated)
        {
            return new CountryApplication()
            {
                //Parent AppId
                AppId = updated.AppId,
                Country = updated.Country,
                SubCase = "",
                //Foreign Filing = ORD (todo: casetype for EP/WO foreign filing ??)
                //EP Validation = DesCaseType
                //WO Nationalization = DesCaseType
                CaseType = updated.DesCaseType,
                CreatedBy = updated.UpdatedBy,
                UpdatedBy = updated.UpdatedBy,
                DateCreated = updated.LastUpdate,
                LastUpdate = updated.LastUpdate,
                Remarks = "Generated by Foreign Filing module."
            };
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetGenerateApplicationsCount()
        {
            return Json(await _dueCountryService.GenAppList.CountAsync());
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            //return await GetPicklistData(GenAppList.ProjectTo<ClientListViewModel>().Distinct(), request, property, text, filterType, requiredRelation, false);
            return await GetPicklistData(GenAppList.Select(c => new ClientListViewModel()
            {
                ClientCode = c.FFDue.PatDueDate.PatActionDue.CountryApplication.Invention.Client.ClientCode,
                ClientName = c.FFDue.PatDueDate.PatActionDue.CountryApplication.Invention.Client.ClientName
            }).Distinct(), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetParentCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(GenAppList.Select(c => new {
                Country = c.FFDue.PatDueDate.PatActionDue.CountryApplication.Country,
                CountryName = c.FFDue.PatDueDate.PatActionDue.CountryApplication.PatCountry.CountryName
            }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            //return await GetPicklistData(GenAppList.ProjectTo<CountryLookupViewModel>(), request, property, text, filterType, requiredRelation, false);
            return await GetPicklistData(GenAppList.Select(c => new CountryLookupViewModel()
            {
                Country = c.Country,
                CountryName = c.DesCountry.CountryName
            }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCaseNumberList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(GenAppList.Select(c => new 
            { 
                CaseNumber = c.FFDue.PatDueDate.PatActionDue.CountryApplication.CaseNumber
            }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(GenAppList, request, property, text, filterType, requiredRelation);
        }
    }
}
