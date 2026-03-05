using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class CountryApplicationLookupController : CountryApplicationBaseController
    {
        
        private readonly IInventionViewModelService _inventionViewModelService;
        private readonly IActionDueService<PatActionDue, PatDueDate> _actionDueService;
        private readonly IDocumentService _docService;
        private readonly IParentEntityService<PatActionType, PatActionParameter> _actionTypeService;


        public CountryApplicationLookupController(ICountryApplicationService applicationService, 
                                                IInventionViewModelService inventionViewModelService, 
                                                IInventionService inventionService,
                                                IActionDueService<PatActionDue, PatDueDate> actionDueService,
                                                IParentEntityService<PatActionType, PatActionParameter> actionTypeService,
                                                IDocumentService docService) : base(inventionService, applicationService)
        {
            _inventionViewModelService = inventionViewModelService;
            _actionDueService = actionDueService;
            _actionTypeService = actionTypeService;
            _docService = docService;
        }

        public async Task<IActionResult> GetCaseNumberList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var inventions = this.InventionsWithCtryApp;
            var result = _inventionViewModelService.GetCaseNumbersList(inventions, request, property, text, filterType);
            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> CaseNumberSearchValueMapper(string value)
        {
            var inventions = this.InventionsWithCtryApp;
            var result = await _inventionViewModelService.CaseNumberSearchValueMapper(inventions, value);
            return Json(result);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var applications = this.CountryApplications;
            if (request.PageSize > 0)
            {
                if (string.IsNullOrEmpty(text))
                {
                    if (request.Filters.Any())
                    {
                        text = (string)((FilterDescriptor)request.Filters[0]).Value;
                    }
                }

                var list = QueryHelper.BuildQueryablePicklist(applications, property, text, filterType, requiredRelation);
                request.Filters.Clear();
                var result = await list.ToDataSourceResultAsync(request);
                result.Data = (result.Data as List<string>).Select(d => new Dictionary<string, string> { { property, d } });
                return Json(result);
            }
            else {

                var list = await QueryHelper.BuildQueryableStringPicklist(applications, property, text, filterType, requiredRelation).ToListAsync();
                var result = list.Select(d => new Dictionary<string, string> { { property, d } });
                return Json(result);
            }
            
        }

        public async Task<IActionResult> GetOtherPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(this.CountryApplications, request, property, text, filterType, requiredRelation);
        }

        protected async Task<IActionResult> GetOtherPicklistData<T>(IQueryable<T> source, DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", bool selectProperty = true)
        {
            if (selectProperty)
                return await GetPicklistData(source
                                .BuildCriteria(property, text, filterType, requiredRelation)
                                .OrderBy(property)
                                .Select<T>(property)
                                .Distinct(), request);
            else
                return await GetPicklistData(source
                                .Distinct()
                                .OrderBy(property)
                                .BuildCriteria(property, text, filterType, requiredRelation), request);
        }

        public async Task<IActionResult> GetTVApplicationList()
        {
            var ctryApps = this.CountryApplications;
            // to do: use valuemapper, remove top 100 clause
            var list = await ctryApps.Select(c => new { c.AppId, AppData = c.CaseNumber + "/" + c.Country + (string.IsNullOrEmpty(c.SubCase) ? "" : "-" + c.SubCase) + "/" + c.CaseType })
                        .OrderBy(c => c.AppData).Take(100).ToListAsync();
            return Json(list);
        }


        public async Task<IActionResult> GetCountryList(string property, string text, FilterType filterType)
        {
            var countries = _applicationService.PatCountries;
            countries = countries.Where(c => this.CountryApplications.Any(a => a.Country == c.Country));

            countries = countries.BuildCriteria(property, text, filterType);
            //var list = await countries.Select(c => new { Country = c.Country, CountryName = c.CountryName }).OrderBy(c => c.Country).ToListAsync();
            var orderBy = ExpressionHelper.GetPropertyExpression<PatCountry>(property);
            var list = await countries.OrderBy(orderBy).Select(c => new { Country = c.Country, CountryName = c.CountryName, CountryID = c.CountryID }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetAttorneyList(string property, string text, FilterType filterType)
        {
            var attorneys = _applicationService.Attorneys;
            var inventions = this.InventionsWithCtryApp;
            attorneys = attorneys.Where(a => inventions.Any(i => (i.Attorney1ID == a.AttorneyID && i.Attorney1ID != null) || (i.Attorney2ID == a.AttorneyID && i.Attorney2ID != null) || (i.Attorney3ID == a.AttorneyID && i.Attorney3ID != null) || (i.Attorney4ID == a.AttorneyID && i.Attorney4ID != null) || (i.Attorney5ID == a.AttorneyID && i.Attorney5ID != null)));

            attorneys = attorneys.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Attorney>(property);
            var list = await attorneys.OrderBy(orderBy).Select(a => new { AttorneyID = a.AttorneyID, AttorneyCode = a.AttorneyCode, AttorneyName = a.AttorneyName }).ToListAsync();
            return Json(list);
        }

        public IActionResult GetAttorney1List(string property, string text, FilterType filterType)
        {
            // for global update
            return GetNthAttorneyList(property, text, filterType, 1);
        }

        public IActionResult GetAttorney2List(string property, string text, FilterType filterType)
        {
            // for global update
            return GetNthAttorneyList(property, text, filterType, 2);
        }

        public IActionResult GetAttorney3List(string property, string text, FilterType filterType)
        {
            // for global update
            return GetNthAttorneyList(property, text, filterType, 3);
        }

        public IActionResult GetAttorney4List(string property, string text, FilterType filterType)
        {
            // for global update
            return GetNthAttorneyList(property, text, filterType, 4);
        }

        public IActionResult GetAttorney5List(string property, string text, FilterType filterType)
        {
            // for global update
            return GetNthAttorneyList(property, text, filterType, 5);
        }

        private IActionResult GetNthAttorneyList(string property, string text, FilterType filterType, int order)
        {
            // for global update
            var attorneys = _applicationService.Attorneys;
            var inventions = this.Inventions;
            if (order == 1)
                attorneys = attorneys.Where(a => inventions.Any(i => i.Attorney1ID == a.AttorneyID));
            else if (order == 2)
               attorneys = attorneys.Where(a => inventions.Any(i => i.Attorney2ID == a.AttorneyID));
            else if (order == 3)
                attorneys = attorneys.Where(a => inventions.Any(i => i.Attorney3ID == a.AttorneyID));
            else if (order == 4)
                attorneys = attorneys.Where(a => inventions.Any(i => i.Attorney4ID == a.AttorneyID));
            else if (order == 5)
                attorneys = attorneys.Where(a => inventions.Any(i => i.Attorney5ID == a.AttorneyID));

            attorneys = attorneys.BuildCriteria(property, text, filterType);
            var list = attorneys.OrderBy(property).Select(a => new { AttorneyID = a.AttorneyID, AttorneyCode = a.AttorneyCode, AttorneyName = a.AttorneyName }).ToList();
            return Json(list);

        }


        public async Task<IActionResult> GetClientList(string property, string text, FilterType filterType)
        {
            var clients = _applicationService.Clients;
            var inventions = this.InventionsWithCtryApp;
            clients = clients.Where(c => inventions.Any(i => i.ClientID == c.ClientID));

            clients = clients.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Client>(property);
            var list = await clients.OrderBy(orderBy).Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetAgentList(string property, string text, FilterType filterType)
        {
            var agents = _applicationService.Agents;
            agents = agents.Where(a => this.CountryApplications.Any(c => c.AgentID == a.AgentID));

            agents = agents.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Agent>(property);
            var list = await agents.OrderBy(orderBy).Select(a => new { AgentID = a.AgentID, AgentCode = a.AgentCode, AgentName = a.AgentName }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetTaxAgentList(string property, string text, FilterType filterType)
        {
            var agents = _applicationService.Agents;
            agents = agents.Where(a => this.CountryApplications.Any(c => c.TaxAgentID == a.AgentID));

            agents = agents.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Agent>(property);
            var list = await agents.OrderBy(orderBy).Select(a => new { AgentID = a.AgentID, AgentCode = a.AgentCode, AgentName = a.AgentName }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetLegalRepresentativeList(string property, string text, FilterType filterType)
        {
            var agents = _applicationService.Agents;
            agents = agents.Where(a => this.CountryApplications.Any(c => c.LegalRepresentativeID == a.AgentID));

            agents = agents.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Agent>(property);
            var list = await agents.OrderBy(orderBy).Select(a => new { AgentID = a.AgentID, AgentCode = a.AgentCode, AgentName = a.AgentName }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetOwnerList(string property, string text, FilterType filterType)
        {
            var owners = _applicationService.Owners;
            owners = owners.Where(o => this.CountryApplications.Any(c => c.Owners.Any(co => co.OwnerID == o.OwnerID)));
            owners = owners.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Owner>(property);
            var list = await owners.OrderBy(orderBy).Select(o =>  new { OwnerID = o.OwnerID, OwnerCode = o.OwnerCode, OwnerName = o.OwnerName }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetProductList(string property, string text, FilterType filterType)
        {
            var products = _applicationService.Products;
            products = products.Where(p => this.CountryApplications.Any(c => c.Products.Any(cp => cp.ProductId == p.ProductId)));
            products = products.BuildCriteria(property, text, filterType);
            var orderBy = ExpressionHelper.GetPropertyExpression<Product>(property);
            var list = await products.OrderBy(orderBy).Select(p => new {ProductId=p.ProductId,ProductName=p.ProductName,ProductCategory=p.ProductCategory } ).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetFamilyReferenceList(string property, string text, FilterType filterType)
        {
           var list = await _applicationService.ParentApplications.OrderBy(pc=> pc.ParentCase).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetTerminalDisclaimerParentsList(string property, string text, FilterType filterType)
        {
            var list = await _applicationService.TerminalDisclaimerParents.ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetInventionList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var inventions = this.InventionsWithCtryApp;
            if (request.PageSize > 0)
            {
                var list = QueryHelper.BuildQueryablePicklist(inventions, property, text, filterType, requiredRelation);
                request.Filters.Clear();
                var result = await list.ToDataSourceResultAsync(request);
                result.Data = (result.Data as List<string>).Select(d => new Dictionary<string, string> { { property, d } });
                return Json(result);
            }
            return Json(await QueryHelper.GetPicklistDataAsync(inventions, property, text, filterType, requiredRelation));
        }
    }
}