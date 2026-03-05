using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Interfaces;
using R10.Core.Interfaces.GeneralMatter;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class GMReportBaseLookUpController : Microsoft.AspNetCore.Mvc.Controller
    {
        protected readonly IParentEntityService<GMArea, GMAreaCountry> _gmAreaService;
        protected readonly IParentEntityService<GMCountry, GMAreaCountry> _gmCountryService;
        protected readonly IGMMatterCountryService _matterCountryService;
        protected readonly IMultipleEntityService<GMMatter, GMMatterAttorney> _matterAttorneyService;
        protected readonly IAttorneyService _attorneyService;
        protected readonly IClientService _clientService;
        protected readonly IAgentService _agentService;
        protected readonly IGMMatterService _gmMatterService;
        protected readonly IEntityService<GMMatterStatus> _matterStatusService;
        protected readonly IChildEntityService<GMMatter, GMMatterKeyword> _keywordService;
        private readonly IProductService _productService;
        protected readonly IChildEntityService<GMMatter, GMProduct> _matterProductService;

        protected IQueryable<GMMatter> GMMatters;

        public GMReportBaseLookUpController(
            IParentEntityService<GMArea, GMAreaCountry> gmAreaService,
            IParentEntityService<GMCountry, GMAreaCountry> gmCountryService,
            IGMMatterCountryService matterCountryService,
            IMultipleEntityService<GMMatter, GMMatterAttorney> matterAttorneyService,
            IAttorneyService attorneyRepository,
                IClientService clientService,
                IAgentService agentService,
            IGMMatterService gmMatterService,
            IEntityService<GMMatterStatus> matterStatusService,
            IChildEntityService<GMMatter, GMMatterKeyword> keywordService,
            IProductService productService,
            IChildEntityService<GMMatter, GMProduct> matterProductService
            )
        {
            _gmAreaService = gmAreaService;
            _gmCountryService = gmCountryService;
            _matterCountryService = matterCountryService;
            _matterAttorneyService = matterAttorneyService;
            _attorneyService = attorneyRepository;
            _clientService = clientService;
            _agentService = agentService;
            _gmMatterService = gmMatterService;
            _matterStatusService = matterStatusService;
            _keywordService = keywordService;
            _productService = productService;
            _matterProductService = matterProductService;

            GMMatters = _gmMatterService.QueryableList;
        }

        public async Task<IActionResult> GetClientList(string property, string text, FilterType filterType)
        {
            var clients = _clientService.QueryableList.Where(c => GMMatters.Any(t => t.ClientID == c.ClientID));

            if (property.Equals("ClientCode"))
                return Json(await clients.Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientCode).ToListAsync());
            else
                return Json(await clients.Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientName).ToListAsync());
        }

        public async Task<IActionResult> GetAgentList(string property, string text, FilterType filterType)
        {
            var agents = _agentService.QueryableList.Where(a => GMMatters.Any(t => t.AgentID == a.AgentID));

            //agents = QueryHelper.BuildCriteria(agents, property, text, filterType);
            if (property.Equals("AgentCode"))
                return Json(await agents.Select(a => new { AgentID = a.AgentID, AgentCode = a.AgentCode, AgentName = a.AgentName }).OrderBy(a => a.AgentCode).ToListAsync());
            else
                return Json(await agents.Select(a => new { AgentID = a.AgentID, AgentCode = a.AgentCode, AgentName = a.AgentName }).OrderBy(a => a.AgentName).ToListAsync());
        }

        public async Task<IActionResult> GetAttorneyList(string property, string text, FilterType filterType)
        {
            var attorneys = _attorneyService.QueryableList;
            attorneys = attorneys.Where(a => _matterAttorneyService.QueryableList.Any(t => GMMatters.Any(gm=> t.AttorneyID == a.AttorneyID && t.MatId==gm.MatId)));

            if (property.Equals("AttorneyCode"))
                return Json(await attorneys.Select(c => new { AttorneyID = c.AttorneyID, AttorneyCode = c.AttorneyCode, AttorneyName = c.AttorneyName }).OrderBy(c => c.AttorneyCode).ToListAsync());
            else
                return Json(await attorneys.Select(c => new { AttorneyID = c.AttorneyID, AttorneyCode = c.AttorneyCode, AttorneyName = c.AttorneyName }).OrderBy(c => c.AttorneyName).ToListAsync());
        }

        public async Task<IActionResult> GetTitleList(string property, string text, FilterType filterType)
        {
            return Json(await GMMatters.Where(c => c.MatterTitle != null).Select(a => new { MatterTitle = a.MatterTitle }).OrderBy(a => a.MatterTitle).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetCaseNumberList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var result = GMMatters.Where(c => c.CaseNumber.StartsWith(text == null ? "" : text)).Select(c => new { CaseNumber = c.CaseNumber }).OrderBy(c => c.CaseNumber).Distinct();

            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetMatStatusList(string property, string text, FilterType filterType, string activeSwitch = "2")
        {
            var statuses = _matterStatusService.QueryableList.Where(s=> GMMatters.Any(gm=>gm.MatterStatus==s.MatterStatus));
            if (activeSwitch == "1")
            {
                statuses = statuses.Where(s => s.ActiveSwitch == true);
            }
            else if (activeSwitch == "0")
            {
                statuses = statuses.Where(s => s.ActiveSwitch == false);
            }

            return Json(await statuses.Select(c => new { Status = c.MatterStatus }).OrderBy(c => c.Status).Distinct().ToListAsync());
            //return Json(await GMMatters.Where(c => c.MatterStatus != null).Select(a => new { Status = a.MatterStatus }).OrderBy(a => a.Status).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetMatterTypeList(string property, string text, FilterType filterType)
        {
            return Json(await GMMatters.Where(c => c.MatterType != null).Select(a => new { MatterType = a.MatterType }).OrderBy(a => a.MatterType).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetMatterTitleList(string property, string text, FilterType filterType)
        {
            return Json(await GMMatters.Where(c => c.MatterTitle != null).Select(a => new { MatterTitle = a.MatterTitle }).OrderBy(a => a.MatterTitle).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetCountryList(string property, string text, FilterType filterType)
        {
            var countries = _gmCountryService.QueryableList.Where(c => _matterCountryService.QueryableList.Any(a => GMMatters.Any( gm=> gm.MatId==a.MatId&&a.Country == c.Country)));

            if (property.Equals("Country"))
                return Json(await countries.Select(c => new { Country = c.Country, CountryName = c.CountryName }).OrderBy(c => c.Country).ToListAsync());
            else
                return Json(await countries.Select(c => new { Country = c.Country, CountryName = c.CountryName }).OrderBy(c => c.CountryName).ToListAsync());
        }

        public async Task<IActionResult> GetAreaList(string property, string text, FilterType filterType)
        {
            var areas = _gmAreaService.QueryableList;

            return Json(await areas.Select(c => new { Area = c.Area }).OrderBy(c => c.Area).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetRespOfficeList(string property, string text, FilterType filterType)
        {
            return Json(await GMMatters.Where(c => c.RespOffice != null).Select(c => new { RespOffice = c.RespOffice }).OrderBy(c => c.RespOffice).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetKeywordList(string property, string text, FilterType filterType)
        {
            var keywords = _keywordService.QueryableList.Where(k=> GMMatters.Any(gm=>gm.MatId==k.MatId));

            return Json(await keywords.Select(c => new { Keyword = c.Keyword }).OrderBy(c => c.Keyword).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetProductList(string property, string text, FilterType filterType)
        {
            var products = _productService.QueryableList.Where(c => _matterProductService.QueryableList.Any(p => GMMatters.Any(m => m.MatId == p.MatId) && p.ProductId == c.ProductId));

            return Json(await products.Select(c => new { ProductCode = c.ProductCode, Product = c.ProductName }).OrderBy(c => c.Product).Distinct().ToListAsync());
        }
    }
}