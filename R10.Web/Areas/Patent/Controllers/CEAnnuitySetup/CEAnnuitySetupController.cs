using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Kendo.Mvc.Extensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Security;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using AutoMapper.QueryableExtensions;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Core.Helpers;
using ActiveQueryBuilder.Core;
using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Mvc.Rendering;
using Newtonsoft.Json;
using R10.Core.Services;
using AutoMapper;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostEstimator)]
    public class CEAnnuitySetupController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<PatCEAnnuitySetup> _ceAnnuitySetupViewModelService;
        private readonly IPatCEAnnuitySetupService _ceAnnuitySetupService;        
        private readonly IParentEntityService<PatCountry, PatAreaCountry> _patCountryService;
        private readonly IStringLocalizer<CostEstimatorResource> _localizer;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IReportService _reportService;
        private readonly IEntityService<PatCostType> _costTypeService;
        private readonly IMapper _mapper;
        private readonly IChildEntityService<PatCEAnnuitySetup, PatCEAnnuityCost> _ceAnnuityCostService;

        private readonly string _dataContainer = "ceAnnuitySetupDetailsView";

        public CEAnnuitySetupController(
            IAuthorizationService authService,
            IPatCEAnnuitySetupService ceAnnuitySetupService,            
            IViewModelService<PatCEAnnuitySetup> ceAnnuitySetupViewModelService,
            IParentEntityService<PatCountry, PatAreaCountry> patCountryService,
            IStringLocalizer<CostEstimatorResource> localizer,
            IReportService reportService,
            ISystemSettings<PatSetting> settings,
            IEntityService<PatCostType> costTypeService,
            IMapper mapper,
            IChildEntityService<PatCEAnnuitySetup, PatCEAnnuityCost> ceAnnuityCostService
            )
        {
            _authService = authService;
            _ceAnnuitySetupService = ceAnnuitySetupService;
            _ceAnnuitySetupViewModelService = ceAnnuitySetupViewModelService;            
            _patCountryService = patCountryService;
            _localizer = localizer;
            _settings = settings;
            _reportService = reportService;
            _costTypeService = costTypeService;
            _mapper = mapper;
            _ceAnnuityCostService = ceAnnuityCostService;
        }

        protected IQueryable<PatCEAnnuitySetup> PatCEAnnuitySetups => _ceAnnuitySetupService.PatCEAnnuitySetups;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "ceAnnuitySetupSearch",
                Title = _localizer["Annuity Cost Setup Search"].ToString(),
                CanAddRecord = await CanAddRecord()
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {

            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "ceAnnuitySetupSearchResults",
                Title = _localizer["Annuity Cost Setup Search Results"].ToString(),
                CanAddRecord = await CanAddRecord()
            };

            return PartialView("Index", model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                var ceAnnuitySetups = this.PatCEAnnuitySetups;
                if (mainSearchFilters.Count > 0)
                {
                    ceAnnuitySetups = AddRelatedDataCriteria(ceAnnuitySetups, mainSearchFilters);
                    ceAnnuitySetups = _ceAnnuitySetupViewModelService.AddCriteria(ceAnnuitySetups, mainSearchFilters);
                }
                 var result = await CreateViewModelForGrid(request, ceAnnuitySetups);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }

        [HttpGet()]
        public IActionResult DetailLink(int? id)
        {
            if (id > 0)
            {
                return RedirectToAction(nameof(Detail), new { id = id, singleRecord = true, fromSearch = true });
            }
            else
            {
                return RedirectToAction(nameof(Add), new { fromSearch = true });
            }
        }
                
        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                return RedirectToAction("Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer["Annuity Cost Setup Detail"].ToString(),
                RecordId = detail.CEAnnuityId,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail
            };

            if (Request.IsAjax())
            {
                if (!singleRecord && !fromSearch)
                    model.Page = PageType.DetailContent;

                return PartialView("Index", model);
            }

            return View("Index", model);
        }

        //[HttpGet]
        //public IActionResult Print()
        //{
        //    ViewBag.Url = Url.Action("Print");
        //    ViewBag.DownloadName = "Annuity Cost Setup Print Screen";
        //    return View();
        //}

        //[HttpPost]
        //public IActionResult Print([FromBody] PrintViewModel viewModel)
        //{
        //    if (ModelState.IsValid)
        //    {
        //        return _reportService.GetReport(viewModel, ReportType.PatCEAnnuityCostSetupPrintScreen).Result;
        //    }

        //    return BadRequest("Unhandled error.");
        //}

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> Add(bool fromSearch = false)
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            var page = await PrepareAddScreen();
            if (page.Detail == null)
                return RedirectToAction("Index");

            if (TempData["CopyOptions"] != null)
            {                
                await ExtractCopyParams(page);
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer[$"New Annuity Cost Setup"].ToString(),
                RecordId = detail.CEAnnuityId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        private async Task<DetailPageViewModel<PatCEAnnuitySetupDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<PatCEAnnuitySetupDetailViewModel>
            {
                Detail = new PatCEAnnuitySetupDetailViewModel()
            };

            viewModel.AddPatentCostEstimatorSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorCanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var ceAnnuitySetup = _ceAnnuitySetupService.PatCEAnnuitySetups.FirstOrDefault(c => c.CEAnnuityId == id && c.tStamp == Convert.FromBase64String(tStamp));
            if (ceAnnuitySetup != null)
            {
                await _ceAnnuitySetupService.DeleteAnnuitySetup(ceAnnuitySetup);
                return Ok();
            }
            else
                return BadRequest(_localizer["Unable to perform operation because the record is no longer on file or has been modified by another user."]);
            
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] PatCEAnnuitySetup ceAnnuitySetup)
        {
            var caseType = "";
            if (ceAnnuitySetup.CaseTypeList != null && ceAnnuitySetup.CaseTypeList.Length > 0)
                caseType = "|" + String.Join('|', ceAnnuitySetup.CaseTypeList) + "|";            

            if (ModelState.IsValid)
            {
                ceAnnuitySetup.CaseType = caseType;
                var dupCaseTypes = await _ceAnnuitySetupService.CheckExistingAnnuitySetup(ceAnnuitySetup);
                if (dupCaseTypes != null)
                {
                    dupCaseTypes = dupCaseTypes == "" ? _localizer["Empty Case Type"] : dupCaseTypes;
                    ModelState.Clear();
                    ModelState.AddModelError("CaseType", string.Format(_localizer["Unable to save record as this will create duplicate entries in the database. Country: {0} - Entity Status: {1} - Case Type: {2}"], ceAnnuitySetup.Country, ceAnnuitySetup.EntityStatus, dupCaseTypes));
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                }
                
                UpdateEntityStamps(ceAnnuitySetup, ceAnnuitySetup.CEAnnuityId);

                if (ceAnnuitySetup.CEAnnuityId > 0)
                {
                    await _ceAnnuitySetupService.UpdateAnnuitySetup(ceAnnuitySetup);
                }                    
                else
                {
                    await _ceAnnuitySetupService.AddAnnuitySetup(ceAnnuitySetup);
                    if (!string.IsNullOrEmpty(ceAnnuitySetup.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<PatCEAnnuitySetupCopyViewModel>(ceAnnuitySetup.CopyOptions);
                        var userName = User.GetUserName();
                        await _ceAnnuitySetupService.CopyAnnuitySetup(copyOptions.CopyCEAnnuityId, ceAnnuitySetup.CEAnnuityId, userName,
                            copyOptions.CopyCosts);
                    }
                }                    

                return Json(ceAnnuitySetup.CEAnnuityId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var ceAnnuitySetup = await GetById(id);
            if (ceAnnuitySetup == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = ceAnnuitySetup.CreatedBy, dateCreated = ceAnnuitySetup.DateCreated, updatedBy = ceAnnuitySetup.UpdatedBy, lastUpdate = ceAnnuitySetup.LastUpdate, tStamp = ceAnnuitySetup.tStamp });
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_ceAnnuitySetupService.PatCEAnnuitySetups, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetCountryList(string property, string text, FilterType filterType)
        {
            var countries = _patCountryService.QueryableList;
            countries = countries.Where(c => c.PatCEAnnuitySetups.Any());
            countries = QueryHelper.BuildCriteria(countries, property, text, filterType);
            var list = await countries.Select(c => new { Country = c.Country, CountryName = c.CountryName }).OrderBy(c => c.Country).ToListAsync();
            return Json(list);
        }

        private async Task<DetailPageViewModel<PatCEAnnuitySetupDetailViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<PatCEAnnuitySetupDetailViewModel>
            {
                Detail = await GetById(id)
            };

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentCostEstimatorSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide email buttons
                viewModel.CanEmail = false;
                viewModel.CanPrintRecord = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
                viewModel.EditScreenUrl = Url.Action("Detail", new { id = id });
                viewModel.SearchScreenUrl = Url.Action("Index");

                var hasCPICost = await _ceAnnuitySetupService.PatCEAnnuityCosts.AnyAsync(d => d.CEAnnuityId == id && d.CPICost);
                var isCPIAdmin = User.IsSuper();

                viewModel.CanDeleteRecord = viewModel.CanDeleteRecord && (!hasCPICost || isCPIAdmin);
                viewModel.Detail.HasCPICost = hasCPICost;
            }
            return viewModel;
        }

        private async Task<PatCEAnnuitySetupDetailViewModel> GetById(int id)
        {
            var detail = await _ceAnnuitySetupService.PatCEAnnuitySetups.ProjectTo<PatCEAnnuitySetupDetailViewModel>().FirstOrDefaultAsync(c => c.CEAnnuityId == id);            
            return detail;
        }

        private async Task<bool> CanAddRecord()
        {
            return (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CostEstimatorModify)).Succeeded;
        }

        private IQueryable<PatCEAnnuitySetup> AddRelatedDataCriteria(IQueryable<PatCEAnnuitySetup> ceAnnuitySetups, List<QueryFilterViewModel> mainSearchFilters)
        {
            var countryName = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryName");
            if (countryName != null)
            {
                ceAnnuitySetups = ceAnnuitySetups.Where(c => EF.Functions.Like(c.PatCountry.CountryName, countryName.Value));
                mainSearchFilters.Remove(countryName);
            }            

            return ceAnnuitySetups;
        }

        private async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<PatCEAnnuitySetup> ceAnnuitySetups)
        {
            var model = ceAnnuitySetups.ProjectTo<PatCEAnnuitySetupSearchViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(c => c.CountryName).ThenBy(c => c.EntityStatus).ThenBy(c => c.CaseTypes);

            var ids = await model.Select(c => c.CEAnnuityId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        [HttpGet()]
        public async Task<IActionResult> Copy(int id)
        {
            var settings = await _settings.GetSetting();
            var annuitySetup = await GetById(id);

            var viewModel = new PatCEAnnuitySetupCopyViewModel
                            {
                                CopyCEAnnuityId = id,
                                Country = annuitySetup.Country,    
                                EntityStatus = annuitySetup.EntityStatus,
                                CurrencyType = annuitySetup.CurrencyType,
                                CopyCosts = true,
                                CopyCaseTypes = true
                            };

            return PartialView("_Copy", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditCopied([FromBody] PatCEAnnuitySetupCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var countrySetup = await GetById(copy.CopyCEAnnuityId); //make sure that user has permission to this record
            if (countrySetup == null)
                return BadRequest();

            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");

        }

        private async Task ExtractCopyParams(DetailPageViewModel<PatCEAnnuitySetupDetailViewModel> page)
        {
            var settings = await _settings.GetSetting();
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<PatCEAnnuitySetupCopyViewModel>(copyOptionsString);

            var source = await GetById(copyOptions.CopyCEAnnuityId);

            page.Detail = new PatCEAnnuitySetupDetailViewModel();
            page.Detail.CEAnnuityId = 0;
            page.Detail.Country = copyOptions.Country;    
            page.Detail.EntityStatus = copyOptions.EntityStatus;
            page.Detail.CurrencyType = copyOptions.CurrencyType;

            if (copyOptions.CopyCaseTypes)
            {
                page.Detail.CaseType = source.CaseType;
            }
        }

        #region Annuity Costs
        public async Task<IActionResult> AnnuityCostRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var annuityCostList = await _ceAnnuitySetupService.PatCEAnnuityCosts
                .Where(t => t.CEAnnuityId == parentId)
                .OrderBy(t => t.CostType)
                .ToListAsync();

            return Json(annuityCostList.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> AnnuityCostUpdate([DataSourceRequest] DataSourceRequest request, PatCEAnnuityCost annuityCost, bool isUpdate, int parentId)
        {
            if (parentId != 0)
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                IEnumerable<PatCEAnnuityCost> added = Enumerable.Empty<PatCEAnnuityCost>();
                IEnumerable<PatCEAnnuityCost> updated = Enumerable.Empty<PatCEAnnuityCost>();
                IEnumerable<PatCEAnnuityCost> deleted = Enumerable.Empty<PatCEAnnuityCost>();

                UpdateEntityStamps(annuityCost, annuityCost.CostId);
                if (isUpdate)
                {
                    updated = new List<PatCEAnnuityCost>() { annuityCost };
                }
                else
                {
                    added = new List<PatCEAnnuityCost>() { annuityCost };
                }

                await _ceAnnuityCostService.Update(parentId, User.GetUserName(),
                    _mapper.Map<List<PatCEAnnuityCost>>(updated),
                    _mapper.Map<List<PatCEAnnuityCost>>(added),
                    _mapper.Map<List<PatCEAnnuityCost>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Cost has been saved successfully."].ToString() :
                    _localizer["Costs have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorCanDelete)]
        public async Task<IActionResult> AnnuityCostDelete([Bind(Prefix = "deleted")] PatCEAnnuityCost deleted)
        {
            if (deleted.CostId > 0)
            {
                await _ceAnnuityCostService.Update(deleted.CEAnnuityId, User.GetUserName(), new List<PatCEAnnuityCost>(), new List<PatCEAnnuityCost>(), new List<PatCEAnnuityCost>() { deleted });
                return Ok(new { success = _localizer["Cost has been deleted successfully."].ToString() });
            }
            return Ok();
        }
        #endregion

        public async Task<IActionResult> GetCostTypeList()
        {
            var settings = await _settings.GetSetting();

            var ceAnnuityCostTypes = settings.CEAnnuityCostType.Split("|").Select(d => new { CostType = d }).ToList();

            return Json(ceAnnuityCostTypes);
        }

        public IActionResult GetEntityStatusList()
        {
            var entityStatusList = new List<SelectListItem>
            {
                new SelectListItem()
                {
                    Text = "",
                    Value =""
                },
                new SelectListItem()
                {
                    Text = "LE",
                    Value ="LE"
                },
                new SelectListItem()
                {
                    Text = "SE",
                    Value ="SE"
                },
                new SelectListItem()
                {
                    Text = "ME",
                    Value ="ME"
                }
            };
            return Json(entityStatusList);
        }
    }
}