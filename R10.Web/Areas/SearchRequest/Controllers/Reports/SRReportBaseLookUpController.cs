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
using R10.Core.Entities.Clearance;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.Clearance.Controllers.Reports
{
    [Area("SearchRequest"), Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
    public class SRReportBaseLookUpController : Microsoft.AspNetCore.Mvc.Controller
    {
        protected readonly IAttorneyService _attorneyService;
        protected readonly IClientService _clientService;
        protected readonly ITmcClearanceService _clearanceService;
        protected readonly IChildEntityService<TmcClearance, TmcKeyword> _keywordService;
        protected readonly  IEntityService<TmcClearanceStatus> _statusService;

        protected IQueryable<TmcClearance> TmcClearances;

        public SRReportBaseLookUpController(
                IAttorneyService attorneyRepository,
                IClientService clientService,
                ITmcClearanceService clearanceService,
                IChildEntityService<TmcClearance, TmcKeyword> keywordService,
                IEntityService<TmcClearanceStatus> statusService

            )
        {
            _attorneyService = attorneyRepository;
            _clientService = clientService;
            _clearanceService = clearanceService;
            _keywordService = keywordService;
            _statusService = statusService;

            TmcClearances = clearanceService.QueryableList;
        }

        public async Task<IActionResult> GetClientList(string property, string text, FilterType filterType)
        {
            var clients = _clientService.QueryableList;
            clients = clients.Where(c => TmcClearances.Any(t => t.ClientID == c.ClientID));
            if (property.Equals("ClientCode"))
                return Json(await clients.Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientCode).ToListAsync());
            else
                return Json(await clients.Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientName).ToListAsync());
        }

        public async Task<IActionResult> GetAttorneyList(string property, string text, FilterType filterType)
        {
            var attorneys = _attorneyService.QueryableList;
            attorneys = attorneys.Where(a => TmcClearances.Any(t => t.AttorneyID == a.AttorneyID));

            //attorneys = QueryHelper.BuildCriteria(attorneys, property, text, filterType);
            if (property.Equals("AttorneyCode"))
                return Json(await attorneys.Select(c => new { AttorneyID = c.AttorneyID, AttorneyCode = c.AttorneyCode, AttorneyName = c.AttorneyName }).OrderBy(c => c.AttorneyCode).ToListAsync());
            else
                return Json(await attorneys.Select(c => new { AttorneyID = c.AttorneyID, AttorneyCode = c.AttorneyCode, AttorneyName = c.AttorneyName }).OrderBy(c => c.AttorneyName).ToListAsync());
        }

        public async Task<IActionResult> GetRequestorNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var result = TmcClearances.Where(c => !string.IsNullOrEmpty(c.Requestor) && c.Requestor.StartsWith(text == null ? "" : text)).Select(c => new { RequestorName = c.Requestor }).OrderBy(c => c.RequestorName).Distinct();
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
            var result = TmcClearances.Where(c => !string.IsNullOrEmpty(c.CaseNumber) && c.CaseNumber.StartsWith(text == null ? "" : text)).Select(c => new { CaseNumber = c.CaseNumber }).OrderBy(c => c.CaseNumber).Distinct();

            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetSRStatusList(string property, string text, FilterType filterType, string activeSwitch = "2")
        {
            var statuses = _statusService.QueryableList.Where(s => TmcClearances.Any(t => t.ClearanceStatus == s.ClearanceStatus));
            if (activeSwitch == "1")
            {
                statuses = statuses.Where(s => s.ActiveSwitch == true);
            }
            else if (activeSwitch == "0")
            {
                statuses = statuses.Where(s => s.ActiveSwitch == false);
            }
            return Json(await statuses.Select(c => new { Status = c.ClearanceStatus }).OrderBy(c => c.Status).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetMarkNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var result = TmcClearances.Where(c => !string.IsNullOrEmpty(c.MarkName) && c.MarkName.StartsWith(text == null ? "" : text)).Select(c => new { MarkName = c.MarkName }).OrderBy(c => c.MarkName).Distinct();
            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetKeywordList(string property, string text, FilterType filterType)
        {
            var keywords = _keywordService.QueryableList.Where(c => TmcClearances.Any(t => c.TmcId == t.TmcId));

            return Json(await keywords.Select(c => new { Keyword = c.Keyword }).OrderBy(c => c.Keyword).Distinct().ToListAsync());
        }
    }
}
