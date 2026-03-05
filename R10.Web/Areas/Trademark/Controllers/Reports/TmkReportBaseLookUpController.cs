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
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.Trademark.Controllers.Reports
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkReportBaseLookUpController : Microsoft.AspNetCore.Mvc.Controller
    {
        protected readonly IParentEntityService<TmkCountry, TmkAreaCountry> _tmkCountryService;
        protected readonly IAttorneyService _attorneyService;
        protected readonly IClientService _clientService;
        protected readonly IAgentService _agentService;
        protected readonly IOwnerService _ownerService;
        protected readonly IEntityService<TmkOwner> _tmkOwnerService;
        protected readonly ITmkTrademarkService _trademarkService;
        protected readonly IParentEntityService<TmkArea, TmkAreaCountry> _tmkAreaService;
        protected readonly ITmkConflictService _conflictService;
        protected readonly IChildEntityService<TmkTrademark, TmkKeyword> _keywordService;
        protected readonly IEntityService<TmkStandardGood> _tmkStandardGoodService;
        protected readonly IEntityService<TmkTrademarkStatus> _trademarkStatusService;
        protected readonly IEntityService<TmkConflictStatus> _conflictStatusService;
        private readonly IProductService _productService;

        protected IQueryable<TmkTrademark> TmkTrademarks;

        public TmkReportBaseLookUpController(
                ITmkTrademarkService trademarkService,
                IParentEntityService<TmkArea, TmkAreaCountry> tmkAreaService,
                IParentEntityService<TmkCountry, TmkAreaCountry> tmkCountryService,
                IAttorneyService attorneyRepository,
                IClientService clientService,
                IAgentService agentService,
                IOwnerService ownerService,
                IEntityService<TmkOwner> tmkOwnerService,
                ITmkConflictService conflictService,
                IChildEntityService<TmkTrademark, TmkKeyword> keywordService,
                IEntityService<TmkStandardGood> tmkStandardGoodService,
                IEntityService<TmkTrademarkStatus> trademarkStatusService,
                IEntityService<TmkConflictStatus> conflictStatusService,
                IProductService productService
            )
        {
            _trademarkService = trademarkService;
            _tmkAreaService = tmkAreaService;
            _tmkCountryService = tmkCountryService;
            _attorneyService = attorneyRepository;
            _clientService = clientService;
            _agentService = agentService;
            _ownerService = ownerService;
            _tmkOwnerService = tmkOwnerService;
            _conflictService = conflictService;
            _keywordService = keywordService;
            _tmkStandardGoodService = tmkStandardGoodService;
            _trademarkStatusService = trademarkStatusService;
            _conflictStatusService = conflictStatusService;
            _productService = productService;
            TmkTrademarks = _trademarkService.TmkTrademarks;
        }

        public async Task<IActionResult> GetClientList(string property, string text, FilterType filterType)
        {
            var clients = _clientService.QueryableList;
            clients = clients.Where(c => TmkTrademarks.Any(t => t.ClientID == c.ClientID));
            if (property.Equals("ClientCode"))
                return Json(await clients.Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientCode).ToListAsync());
            else
                return Json(await clients.Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientName).ToListAsync());
        }

        //public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        //{
        //    var clients = _clientService.QueryableList;
        //    clients = clients.Where(c => TmkTrademarks.Any(t => t.ClientID == c.ClientID));

        //    if (property.Equals("ClientName"))
        //    {
        //        var result = _clientService.QueryableList.Where(c => !string.IsNullOrEmpty(c.ClientName) && c.ClientName.StartsWith(text == null ? "" : text)).Select(c => new { ClientName = c.ClientName }).OrderBy(c => c.ClientName).Distinct();
        //        if (request.PageSize > 0)
        //        {
        //            request.Filters.Clear();
        //            return Json(await result.ToDataSourceResultAsync(request));
        //        }

        //        var list = await result.ToListAsync();
        //        return Json(list);
        //    }
        //    else
        //    {
        //        var result = _clientService.QueryableList.Where(c => !string.IsNullOrEmpty(c.ClientCode) && c.ClientCode.StartsWith(text == null ? "" : text)).Select(c => new { ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientCode).Distinct();
        //        if (request.PageSize > 0)
        //        {
        //            request.Filters.Clear();
        //            return Json(await result.ToDataSourceResultAsync(request));
        //        }

        //        var list = await result.ToListAsync();
        //        return Json(list);
        //    } 
        //}

        public virtual async Task<IActionResult> GetAgentList(string property, string text, FilterType filterType)
        {
            var agents = _agentService.QueryableList;
            agents = agents.Where(a => TmkTrademarks.Any(t => t.AgentID == a.AgentID));

            //agents = QueryHelper.BuildCriteria(agents, property, text, filterType);
            if (property.Equals("AgentCode"))
                return Json(await agents.Select(a => new { AgentID = a.AgentID, AgentCode = a.AgentCode, AgentName = a.AgentName }).OrderBy(a => a.AgentCode).ToListAsync());
            else
                return Json(await agents.Select(a => new { AgentID = a.AgentID, AgentCode = a.AgentCode, AgentName = a.AgentName }).OrderBy(a => a.AgentName).ToListAsync());
        }

        public async Task<IActionResult> GetOwnerList(string property, string text, FilterType filterType)
        {
            var owners = _ownerService.QueryableList;
            owners = owners.Where(o => _tmkOwnerService.QueryableList.Any(t => t.OwnerID == o.OwnerID && TmkTrademarks.Any(c=>c.TmkId==t.TmkID)));

            //owners = QueryHelper.BuildCriteria(owners, property, text, filterType);
            if (property.Equals("OwnerCode"))
                return Json(await owners.Select(c => new { OwnerID = c.OwnerID, OwnerCode = c.OwnerCode, OwnerName = c.OwnerName }).OrderBy(c => c.OwnerCode).ToListAsync());
            else
                return Json(await owners.Select(c => new { OwnerID = c.OwnerID, OwnerCode = c.OwnerCode, OwnerName = c.OwnerName }).OrderBy(c => c.OwnerName).ToListAsync());
        }

        public async Task<IActionResult> GetAttorneyList(string property, string text, FilterType filterType)
        {
            var attorneys = _attorneyService.QueryableList;
            attorneys = attorneys.Where(a => TmkTrademarks.Any(t => t.Attorney1ID == a.AttorneyID || t.Attorney2ID == a.AttorneyID || t.Attorney3ID == a.AttorneyID || t.Attorney4ID == a.AttorneyID || t.Attorney5ID == a.AttorneyID));

            //attorneys = QueryHelper.BuildCriteria(attorneys, property, text, filterType);
            if (property.Equals("AttorneyCode"))
                return Json(await attorneys.Select(c => new { AttorneyID = c.AttorneyID, AttorneyCode = c.AttorneyCode, AttorneyName = c.AttorneyName }).OrderBy(c => c.AttorneyCode).ToListAsync());
            else
                return Json(await attorneys.Select(c => new { AttorneyID = c.AttorneyID, AttorneyCode = c.AttorneyCode, AttorneyName = c.AttorneyName }).OrderBy(c => c.AttorneyName).ToListAsync());
        }

        public async Task<IActionResult> GetTrademarkNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var result = TmkTrademarks.Where(c => !string.IsNullOrEmpty(c.TrademarkName) && c.TrademarkName.StartsWith(text == null ? "" : text)).Select(c => new { TrademarkName = c.TrademarkName }).OrderBy(c => c.TrademarkName).Distinct();
            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetCaseNumberList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var result = TmkTrademarks.Where(c => !string.IsNullOrEmpty(c.CaseNumber) && c.CaseNumber.StartsWith(text == null ? "" : text)).Select(c => new { CaseNumber = c.CaseNumber }).OrderBy(c => c.CaseNumber).Distinct();

            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetSubCaseList(string property, string text, FilterType filterType)
        {
            return Json(await TmkTrademarks.Select(c => new { SubCase = c.SubCase }).OrderBy(c => c.SubCase).Where(c => c.SubCase != null).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetCaseTypeList(string property, string text, FilterType filterType)
        {
            return Json(await TmkTrademarks.Select(c => new { CaseType = c.CaseType }).OrderBy(c => c.CaseType).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetCountryList(string property, string text, FilterType filterType)
        {
            var countries = _tmkCountryService.QueryableList.Where(c => TmkTrademarks.Any(a => a.Country == c.Country));

            if (property.Equals("Country"))
                return Json(await countries.Select(c => new { Country = c.Country, CountryName = c.CountryName }).OrderBy(c => c.Country).ToListAsync());
            else
                return Json(await countries.Select(c => new { Country = c.Country, CountryName = c.CountryName }).OrderBy(c => c.CountryName).ToListAsync());
        }

        public async Task<IActionResult> GetAreaList(string property, string text, FilterType filterType)
        {
            return Json(await _tmkAreaService.QueryableList.Select(c => new { Area = c.Area }).OrderBy(c => c.Area).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetMarkTypeList(string property, string text, FilterType filterType)
        {
            return Json(await TmkTrademarks.Select(c => new { MarkType = c.MarkType }).Where(c=>c.MarkType!=null).OrderBy(c => c.MarkType).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetRespOfficeList(string property, string text, FilterType filterType)
        {
            return Json(await TmkTrademarks.Select(c => new { RespOffice = c.RespOffice }).Where(c => c.RespOffice != null).OrderBy(c => c.RespOffice).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetTmkStatusList(string property, string text, FilterType filterType, string activeSwitch = "2")
        {
            var statuses = _trademarkStatusService.QueryableList.Where(s=>TmkTrademarks.Any(t=> t.TrademarkStatus == s.TrademarkStatus));
            if (activeSwitch == "1")
            {
                statuses = statuses.Where(s => s.ActiveSwitch == true);
            }
            else if (activeSwitch == "0")
            {
                statuses = statuses.Where(s => s.ActiveSwitch == false);
            }
            return Json(await statuses.Select(c => new { Status = c.TrademarkStatus }).OrderBy(c => c.Status).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetOtherPartyList(string property, string text, FilterType filterType)
        {
            return Json(await _conflictService.TmkConflicts.Select(c => new { OtherParty = c.OtherParty }).Where(c=> c.OtherParty != null).OrderBy(c => c.OtherParty).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetOtherPartyMarkList(string property, string text, FilterType filterType)
        {
            return Json(await _conflictService.TmkConflicts.Select(c => new { OtherPartyMark = c.OtherPartyMark }).Where(c => c.OtherPartyMark != null).OrderBy(c => c.OtherPartyMark).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetDirectionList(string property, string text, FilterType filterType)
        {
            return Json(await _conflictService.TmkConflicts.Select(c => new { Direction = c.Direction }).Where(c => c.Direction != null).OrderBy(c => c.Direction).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetTmkConflictStatusList(string property, string text, FilterType filterType, string activeSwitch = "2")
        {
            var statuses = _conflictStatusService.QueryableList;
            if (activeSwitch == "1")
            {
                statuses = statuses.Where(s => s.ActiveSwitch == true);
            }
            else if (activeSwitch == "0")
            {
                statuses = statuses.Where(s => s.ActiveSwitch == false);
            }
            return Json(await statuses.Select(c => new { Status = c.ConflictStatus }).OrderBy(c => c.Status).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetClassList(string property, string text, FilterType filterType)
        {
            return Json(await _tmkStandardGoodService.QueryableList.Select(c => new { ClassAndType = c.Class+" "+c.ClassType }).OrderBy(c => c.ClassAndType).ToListAsync());
        }

        public async Task<IActionResult> GetProductList(string property, string text, FilterType filterType)
        {
            var products = _productService.QueryableList.Where(p => _trademarkService.QueryableChildList<TmkProduct>().Any(c => TmkTrademarks.Any(t => c.TmkId == t.TmkId) && p.ProductId == c.ProductId));

            return Json(await products.Select(c => new { ProductCode = c.ProductCode, Product = c.ProductName }).OrderBy(c => c.Product).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetKeywordList(string property, string text, FilterType filterType)
        {
            var keywords = _keywordService.QueryableList.Where(c => TmkTrademarks.Any(t => c.TmkId == t.TmkId));

            return Json(await keywords.Select(c => new { Keyword = c.Keyword }).OrderBy(c => c.Keyword).Distinct().ToListAsync());
        }
    }
}