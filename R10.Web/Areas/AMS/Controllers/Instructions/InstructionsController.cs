using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;

namespace R10.Web.Areas.AMS.Controllers
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.RegularUser)]
    public class InstructionsController : PortfolioReviewBaseController
    {
        private readonly IAuthorizationService _authService;

        public InstructionsController(
            IAuthorizationService authService, 
            IAMSDueService amsDueService,
            IAMSInstructionViewModelService amsInstructionViewModelService, 
            ISystemSettings<AMSSetting> amsSettings,
            IStringLocalizer<SharedResource> localizer, 
            ExportHelper exportHelper,
            IReportService reportService,
            IReportParameterService reportParametersService) : base(amsDueService, amsInstructionViewModelService, localizer, exportHelper, reportService, reportParametersService, amsSettings)
        {
            _authService = authService;
        }

        public async Task<IActionResult> Index()
        {
            var amsSettings = await _amsSettings.GetSetting();
            var model = new AMSInstructionPageViewModel()
            {
                Page = PageType.Search,
                PageId = "amsInstructionsSearch",
                Title = _localizer["Instructions"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = false,
                IsDecisionManagementUser = await _amsDueService.IsDecisionManagementUser()
            };                   

            if (Request.IsAjax())
                return PartialView("Index", model);
            
            if (TempData["DetailDueId"] != null)
            {
                var dueId = (int)TempData["DetailDueId"];
                if (dueId > 0)
                {
                    var tempData = await _amsDueService.InstructableList.Where(d => d.DueID == dueId)
                        .Select(d => new
                        {
                            CaseNumber = d.AMSMain.CaseNumber,
                            Country = d.AMSMain.Country,
                            InstructionType = d.ClientInstructionType,
                            InstructionDescription = d.ClientInstrxType.ClientDescription
                        }).FirstOrDefaultAsync();

                    ViewData["CaseNumber"] = tempData.CaseNumber;
                    ViewData["Country"] = tempData.Country;
                    ViewData["InstructionType"] = tempData.InstructionType;
                    ViewData["InstructionDescription"] = tempData.InstructionDescription;
                }
            }

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var model = new AMSInstructionPageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "amsInstructionsSearchResults",
                Title = _localizer["Instructions"].ToString(),
                CanAddRecord = false,
                CanSendInstruction = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.FullModify)).Succeeded,
                HasSavedCriteria = false,
                DefaultSort = GetDefaultSort(false), //Instructions screen sorting defaults to Due Date
                IsDecisionManagementUser = await _amsDueService.IsDecisionManagementUser()
            };

            return PartialView("Index", model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        public IActionResult DetailLink(int id)
        {            
            TempData["DetailDueId"] = id;

            return RedirectToAction("Index");
        }

        [HttpPost]
        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, AMSInstructionDataSourceRequest instructionRequest, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var amsSettings = await _amsSettings.GetSetting();
                var familyLayout = false; //todo: get value from settings? (portfolio is using amsSettings.PortfolioHasFamilyLayout)

                var page = request.Page;
                var pageSize = request.PageSize <= 0 ? 20 : request.PageSize;
                var sort = GetDefaultSort(familyLayout);
                var mapper = User.GetAMSMapperConfig(new AMSMapperOptions(amsSettings.HasDecisionMgt, await _amsDueService.IsDecisionManagementUser(), await _amsDueService.GetUserEntityId(), User.HasRespOfficeFilter(SystemType.AMS), await _amsDueService.IsPatentScoreOn()));

                if (request.Sorts.Any())
                    sort = request.Sorts.FirstOrDefault();

                //Can't use family layout if not sorted by CaseNumber
                if (sort.Member != "CaseNumber")
                    familyLayout = false;

                var total = instructionRequest.Total;
                var ids = new List<AMSInstructionIdentifier>();

                if (instructionRequest.Ids != null && instructionRequest.Ids.Any())
                    ids = instructionRequest.Ids.Select(i => new AMSInstructionIdentifier() { DueId = i[0], Instructable = (i[1] == 1) }).ToList();

                IEnumerable<AMSInstructionIdentifier> instructionIds = new List<AMSInstructionIdentifier>();

                //Service Fee option
                var includeServiceFee = mainSearchFilters.GetServiceFeeOption(amsSettings.HasServiceFee);

                //Moving between pages will use instructionRequest.Ids to get page data
                //Resorting will get new ids refreshing the search results
                if (!instructionRequest.IsPaging || !ids.Any() || total < ids.Count())
                {
                    var includeFamily = false; // familyLayout && false;  //todo: get value from settings? (portfolio is using amsSettings.PortfolioIncludeFamily)
                    var amsDue = await _amsInstructionViewModelService.AddCriteria(mainSearchFilters, _amsDueService.InstructableList, User.IsAMSIntegrated());

                    instructionIds = await _amsInstructionViewModelService.GetInstructionIds(amsDue, mapper, sort, includeFamily, includeServiceFee);
                    total = instructionIds.Count();
                    ids = instructionIds.Skip((page - 1) * pageSize).Take(pageSize).ToList();
                }

                var data = await _amsInstructionViewModelService.CreateViewModel<AMSInstructionViewModel>(ids, mapper, sort, includeServiceFee);

                var result = new //CPiDataSourceResult()
                {
                    Data = data,
                    Total = total,
                    Ids = instructionIds.Select(i => new int[] { i.DueId, i.Instructable ? 1 : 0 }).ToArray(),
                    FamilyLayout = familyLayout
                };

                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> GetSendToCPICount()
        {
            return Json(await _amsDueService.InstructionsToCPiList.CountAsync());
        }
    }
}