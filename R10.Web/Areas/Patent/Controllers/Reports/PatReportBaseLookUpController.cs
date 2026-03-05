using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatReportBaseLookUpController : Microsoft.AspNetCore.Mvc.Controller
    {
        protected readonly ICountryApplicationService _applicationService;
        protected readonly IInventionService _inventionService;
        protected readonly IMultipleEntityService<Invention, PatInventorInv> _patInventorInvService;
        protected readonly IMultipleEntityService<PatInventorApp> _patInventorAppService;
        protected readonly IMultipleEntityService<Invention, PatOwnerInv> _patOwnerInvService;
        protected readonly IMultipleEntityService<PatOwnerApp> _patOwnerAppService;
        protected readonly IPatInventorService _inventorService;
        protected readonly IChildEntityService<Invention, PatKeyword> _keywordService;
        protected readonly IParentEntityService<PatArea, PatAreaCountry> _patAreaService;
        private readonly ISystemSettings<PatSetting> _settings;
        protected readonly IEntityService<PatDisclosureStatus> _disclosureStatusService;
        protected readonly IEntityService<PatApplicationStatus> _applicationStatusService;
        private readonly IProductService _productService;

        protected IQueryable<Invention> Inventions;
        protected IQueryable<CountryApplication> CountryApplications;

        public PatReportBaseLookUpController(
            IMultipleEntityService<Invention, PatInventorInv> patInventorInvService,
            IMultipleEntityService<PatInventorApp> patInventorAppService,
            IMultipleEntityService<Invention, PatOwnerInv> patOwnerInvService,
            IMultipleEntityService<PatOwnerApp> patOwnerAppService,
            IPatInventorService inventorService,
            IChildEntityService<Invention, PatKeyword> keywordService,
            IParentEntityService<PatArea, PatAreaCountry> patAreaService,
            IInventionService inventionService, 
            ICountryApplicationService applicationService,
            ISystemSettings<PatSetting> settings,
            IEntityService<PatDisclosureStatus> disclosureStatusService,
            IEntityService<PatApplicationStatus> applicationStatusService,
            IProductService productService)
        {
            _patInventorInvService = patInventorInvService;
            _patInventorAppService = patInventorAppService;
            _patOwnerInvService = patOwnerInvService;
            _patOwnerAppService = patOwnerAppService;
            _inventorService = inventorService;
            _keywordService = keywordService;
            _patAreaService = patAreaService;
            _inventionService = inventionService;
            _applicationService = applicationService;
            _settings = settings;
            _disclosureStatusService = disclosureStatusService;
            _applicationStatusService = applicationStatusService;
            _productService = productService;

            Inventions = inventionService.QueryableList;
            CountryApplications = applicationService.CountryApplications;
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var clients = _applicationService.Clients.Where(c=>Inventions.Any(i=>i.ClientID==c.ClientID));
            if (property.Equals("ClientCode"))
            {
                var result = clients.Where(c => c.ClientCode.StartsWith(text == null ? "" : text)).Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientCode).Distinct();
                if (request.PageSize > 0)
                {
                    request.Filters.Clear();
                    return Json(await result.ToDataSourceResultAsync(request));
                }

                var list = await result.ToListAsync();
                return Json(list);
            }
            else
            {
                var result = clients.Where(c => c.ClientName.StartsWith(text == null ? "" : text)).Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientName).Distinct();
                if (request.PageSize > 0)
                {
                    request.Filters.Clear();
                    return Json(await result.ToDataSourceResultAsync(request));
                }

                var list = await result.ToListAsync();
                return Json(list);
            }
            //if (property.Equals("ClientCode"))
            //    return Json(await clients.Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientCode).ToListAsync());
            //else
            //    return Json(await clients.Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientName).ToListAsync());
        }

        public async Task<IActionResult> GetAttorneyList(string property, string text, FilterType filterType)
        {
            //var attorneys = _applicationService.Attorneys.Where(a => Inventions.Any(i => a.AttorneyID == i.Attorney1ID || a.AttorneyID == i.Attorney2ID || a.AttorneyID == i.Attorney3ID));
            var attorneys = _applicationService.Attorneys.Where(a => Inventions.Any(i => a.AttorneyID == i.Attorney1ID))
                .Union(_applicationService.Attorneys.Where(a => Inventions.Any(i => a.AttorneyID == i.Attorney2ID)))
                .Union(_applicationService.Attorneys.Where(a => Inventions.Any(i => a.AttorneyID == i.Attorney3ID)))
                .Union(_applicationService.Attorneys.Where(a => Inventions.Any(i => a.AttorneyID == i.Attorney4ID)))
                .Union(_applicationService.Attorneys.Where(a => Inventions.Any(i => a.AttorneyID == i.Attorney5ID))).Distinct();
            var inventions = _inventionService.QueryableList;
            //attorneys = attorneys.Where(c => inventions.Any(a => (a.Attorney1ID == c.AttorneyID || a.Attorney2ID == c.AttorneyID || a.Attorney3ID == c.AttorneyID)));

            if (property.Equals("AttorneyCode"))
                return Json(await attorneys.Select(c => new { AttorneyID = c.AttorneyID, AttorneyCode = c.AttorneyCode, AttorneyName = c.AttorneyName }).OrderBy(c => c.AttorneyCode).ToListAsync());
            else
                return Json(await attorneys.Select(c => new { AttorneyID = c.AttorneyID, AttorneyCode = c.AttorneyCode, AttorneyName = c.AttorneyName }).OrderBy(c => c.AttorneyName).ToListAsync());
        }

        public async Task<IActionResult> GetAgentList(string property, string text, FilterType filterType)
        {
            var agents = _applicationService.Agents.Where(c => CountryApplications.Any(a => a.AgentID == c.AgentID));

            if (property.Equals("AgentCode"))
                return Json(await agents.Select(c => new { AgentID = c.AgentID, AgentCode = c.AgentCode, AgentName = c.AgentName }).OrderBy(c => c.AgentCode).ToListAsync());
            else
                return Json(await agents.Select(c => new { AgentID = c.AgentID, AgentCode = c.AgentCode, AgentName = c.AgentName }).OrderBy(c => c.AgentName).ToListAsync());
        }

        public async Task<IActionResult> GetOwnerList(string property, string text, FilterType filterType)
        {
            var owners = _applicationService.Owners;
            if (!(await _settings.GetSetting()).IsPatCtryAppOwnerOn)
            {
                var ownerInvs = _patOwnerInvService.QueryableList;
                owners = owners.Where(c => ownerInvs.Any(a => Inventions.Any(i=> a.OwnerID == c.OwnerID&&i.InvId==a.InvId)));
            }
            else
            {
                var ownerApps = _patOwnerAppService.QueryableListWithEntityFilter;
                owners = owners.Where(c => ownerApps.Any(a => CountryApplications.Any(ca=> a.OwnerID == c.OwnerID&&ca.AppId==a.AppId)));
            }

            if (property.Equals("OwnerCode"))
                return Json(await owners.Select(c => new { OwnerID = c.OwnerID, OwnerCode = c.OwnerCode, OwnerName = c.OwnerName }).OrderBy(c => c.OwnerCode).ToListAsync());
            else
                return Json(await owners.Select(c => new { OwnerID = c.OwnerID, OwnerCode = c.OwnerCode, OwnerName = c.OwnerName }).OrderBy(c => c.OwnerName).ToListAsync());
        }

        public virtual async Task<IActionResult> GetInventorList(string property, string text, FilterType filterType)
        {
            var inventors = _inventorService.QueryableList;
            if (!(await _settings.GetSetting()).IsPatCtryAppInventorON)
            {
                var inventorInvs = _patInventorInvService.QueryableList;
                inventors = inventors.Where(c => inventorInvs.Any(a => Inventions.Any(i => a.InventorID == c.InventorID && i.InvId == a.InvId)));
            }
            else
            {
                var inventorApps = _patInventorAppService.QueryableListWithEntityFilter;
                inventors = inventors.Where(c => inventorApps.Any(a => CountryApplications.Any(ca => a.InventorID == c.InventorID && ca.AppId == a.AppId)));
            }
            
            return Json(await inventors.Select(c => new { InventorID = c.InventorID, Inventor = c.Inventor }).OrderBy(c => c.Inventor).ToListAsync());
        }

        public async Task<IActionResult> GetRespOfficeList(string property, string text, FilterType filterType)
        {
            var inventions = Inventions.Where(c => c.RespOffice != null);
            var applications = CountryApplications.Where(c => c.RespOffice != null);

            return Json(await inventions.Select(c => new { RespOffice = c.RespOffice }).Union(applications.Select(c => new { RespOffice = c.RespOffice })).Distinct().OrderBy(c => c.RespOffice).ToListAsync());
        }

        public async Task<IActionResult> GetFamilyNumberList(string property, string text, FilterType filterType)
        {
            var inventions = Inventions.Where(c => c.FamilyNumber != null);

            return Json(await inventions.Select(c => new { FamilyNumber = c.FamilyNumber }).OrderBy(c => c.FamilyNumber).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetKeywordList(string property, string text, FilterType filterType)
        {
            var keywords = _keywordService.QueryableList.Where(k=> Inventions.Any(i=>k.InvId==i.InvId));

            return Json(await keywords.Select(c => new { Keyword = c.Keyword }).OrderBy(c => c.Keyword).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetDisStatusList(string property, string text, FilterType filterType)
        {
            //var inventions = _inventionService.QueryableList;
            var disclosureStatus = Inventions;

            return Json(await disclosureStatus.Select(c => new { Status = c.DisclosureStatus }).OrderBy(c => c.Status).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetCountryList(string property, string text, FilterType filterType)
        {
            var countries = _applicationService.PatCountries.Where(c => CountryApplications.Any(a => a.Country == c.Country));

            return Json(await countries.Select(c => new { Country = c.Country, CountryName = c.CountryName }).OrderBy(c => c.Country).ToListAsync());
        }

        public async Task<IActionResult> GetAreaList(string property, string text, FilterType filterType)
        {
            var areas = _patAreaService.QueryableList;

            return Json(await areas.Select(c => new { Area = c.Area }).OrderBy(c => c.Area).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetCaseNumberList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var inventions = Inventions;
            var result = inventions.Where(c=> c.CaseNumber.StartsWith(text==null?"":text)).Select(c => new { CaseNumber = c.CaseNumber }).OrderBy(c => c.CaseNumber).Distinct();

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
            //var inventions = _inventionService.QueryableList;
            //var result = await inventions.Where(a=>a.CaseNumber==value).Select(c => new { Id = c.InvId, CaseNumber = c.CaseNumber }).OrderBy(c => c.CaseNumber).Distinct().ToListAsync();
            //return Json(result);

            var inventions = _inventionService.QueryableList;
            var result = await inventions.Where(a => a.CaseNumber == value).Select(c => new { CaseNumber = c.CaseNumber }).OrderBy(c => c.CaseNumber).Distinct().ToListAsync();
            return Json(result);
        }

        public async Task<IActionResult> GetAppStatusList(string property, string text, FilterType filterType, string activeSwitch = "2")
        {
            //var applications = _applicationService.CountryApplications;
            var statuses = _applicationStatusService.QueryableList.Where(s=> CountryApplications.Any(ca=>ca.ApplicationStatus==s.ApplicationStatus));
            if (activeSwitch == "1")
            {
                statuses = statuses.Where(s => s.ActiveSwitch == true);
            }
            else if (activeSwitch == "0")
            {
                statuses = statuses.Where(s => s.ActiveSwitch == false);
            }

            return Json(await statuses.Select(c => new { Status = c.ApplicationStatus }).OrderBy(c => c.Status).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetSubCaseList(string property, string text, FilterType filterType)
        {
            var applications = CountryApplications;

            return Json(await applications.Select(c => new { SubCase = c.SubCase }).OrderBy(c => c.SubCase).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetCaseTypeList(string property, string text, FilterType filterType)
        {
            var applications = CountryApplications;

            return Json(await applications.Select(c => new { CaseType = c.CaseType }).OrderBy(c => c.CaseType).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetProductList(string property, string text, FilterType filterType)
        {
            var products = _productService.QueryableList.Where(c=> _applicationService.QueryableChildList<PatProduct>().Any(p => CountryApplications.Any(ca => ca.AppId == p.AppId) && p.ProductId == c.ProductId));

            return Json(await products.Select(c => new { ProductCode = c.ProductCode, Product = c.ProductName }).OrderBy(c => c.Product).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetSubjectMatterList(string property, string text, FilterType filterType)
        {
            var subjectMatters = _applicationService.QueryableChildList<PatSubjectMatter>().Where(p => CountryApplications.Any(ca => ca.AppId == p.AppId));

            return Json(await subjectMatters.Select(c => new { SubjectMatter = c.SubjectMatter }).OrderBy(c => c.SubjectMatter).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetAppTitleList(string property, string text, FilterType filterType)
        {
            return Json(await CountryApplications.Select(c => new { Title = c.AppTitle }).OrderBy(c => c.Title).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetInvTitleList(string property, string text, FilterType filterType)
        {
            return Json(await Inventions.Where(c=>c.InvTitle != null).Select(c => new { Title = c.InvTitle }).OrderBy(c => c.Title).Distinct().ToListAsync());
        }
    }
}