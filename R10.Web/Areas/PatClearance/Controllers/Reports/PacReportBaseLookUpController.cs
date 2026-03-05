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
using R10.Core.Entities.PatClearance;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Web.Helpers;
using R10.Web.Security;

namespace R10.Web.Areas.PatClearance.Controllers.Reports
{
    [Area("PatClearance"), Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
    public class PacReportBaseLookUpController : Microsoft.AspNetCore.Mvc.Controller
    {
        protected readonly IAttorneyService _attorneyService;
        protected readonly IClientService _clientService;
        protected readonly IPacClearanceService _clearanceService;       
        protected readonly  IEntityService<PacClearanceStatus> _statusService;
        protected readonly IChildEntityService<PacClearance, PacKeyword> _keywordService;
        //private readonly IEntityService<PatInventor> _inventorService;
        private readonly IPatInventorService _inventorService;
        private readonly IPacInventorService _pacInventorService;


        protected IQueryable<PacClearance> PacClearances;

        public PacReportBaseLookUpController(
                IAttorneyService attorneyRepository,
                IClientService clientService,
                IPacClearanceService clearanceService,                
                IEntityService<PacClearanceStatus> statusService,
                IChildEntityService<PacClearance, PacKeyword> keywordService,
                //IEntityService<PatInventor> inventorService,
                IPatInventorService inventorService,
                IPacInventorService pacInventorService

            )
        {
            _attorneyService = attorneyRepository;
            _clientService = clientService;
            _clearanceService = clearanceService;
            _statusService = statusService;
            _keywordService = keywordService;
            _inventorService = inventorService;
            _pacInventorService = pacInventorService;

            PacClearances = clearanceService.QueryableList;
        }

        public async Task<IActionResult> GetClientList(string property, string text, FilterType filterType)
        {
            var clients = _clientService.QueryableList;
            clients = clients.Where(c => PacClearances.Any(t => t.ClientID == c.ClientID));
            if (property.Equals("ClientCode"))
                return Json(await clients.Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientCode).ToListAsync());
            else
                return Json(await clients.Select(c => new { ClientID = c.ClientID, ClientCode = c.ClientCode, ClientName = c.ClientName }).OrderBy(c => c.ClientName).ToListAsync());
        }

        public async Task<IActionResult> GetAttorneyList(string property, string text, FilterType filterType)
        {
            var attorneys = _attorneyService.QueryableList;
            attorneys = attorneys.Where(a => PacClearances.Any(t => t.AttorneyID == a.AttorneyID));

            //attorneys = QueryHelper.BuildCriteria(attorneys, property, text, filterType);
            if (property.Equals("AttorneyCode"))
                return Json(await attorneys.Select(c => new { AttorneyID = c.AttorneyID, AttorneyCode = c.AttorneyCode, AttorneyName = c.AttorneyName }).OrderBy(c => c.AttorneyCode).ToListAsync());
            else
                return Json(await attorneys.Select(c => new { AttorneyID = c.AttorneyID, AttorneyCode = c.AttorneyCode, AttorneyName = c.AttorneyName }).OrderBy(c => c.AttorneyName).ToListAsync());
        }
                
        public async Task<IActionResult> GetCaseNumberList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var result = PacClearances.Where(c => !string.IsNullOrEmpty(c.CaseNumber) && c.CaseNumber.StartsWith(text == null ? "" : text)).Select(c => new { CaseNumber = c.CaseNumber }).OrderBy(c => c.CaseNumber).Distinct();

            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetPacStatusList(string property, string text, FilterType filterType, string activeSwitch = "2")
        {
            var statuses = _statusService.QueryableList.Where(s => PacClearances.Any(t => t.ClearanceStatus == s.ClearanceStatus));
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

        public async Task<IActionResult> GetKeywordList(string property, string text, FilterType filterType)
        {
            var keywords = _keywordService.QueryableList.Where(c => PacClearances.Any(t => c.PacId == t.PacId));

            return Json(await keywords.Select(c => new { Keyword = c.Keyword }).OrderBy(c => c.Keyword).Distinct().ToListAsync());
        }

        public async Task<IActionResult> GetRequestorNameList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var result = _inventorService.QueryableList.Where(a=> _pacInventorService.QueryableList.Any(b=> a.InventorID == b.InventorID && PacClearances.Any(c=> c.PacId==b.PacId)))
                .Where(c => !string.IsNullOrEmpty(c.Inventor) && c.Inventor.StartsWith(text == null ? "" : text)).Select(c => new { RequestorName = c.Inventor }).OrderBy(c => c.RequestorName).Distinct();
            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }
    }
}
