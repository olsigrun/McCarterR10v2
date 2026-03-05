using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Threading.Tasks;
using ActiveQueryBuilder.View.DatabaseSchemaView;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using ClosedXML.Excel;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Newtonsoft.Json;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Shared;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.Services;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessFrenchRemuneration)]
    public class PatInventorFRRemunerationController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IInventionService _inventionService;
        private readonly IStringLocalizer<InventionResource> _localizer; //for setting page titles
        private readonly ICPiUserSettingManager _userSettingManager;
        private readonly IReportService _reportService;

        private readonly string _dataContainer = "patInventorFRRemunerationDetail"; //detail and add page container

        private readonly IInventionViewModelService _inventionViewModelService;
        private readonly IChildEntityService<PatIRFRRemuneration, PatInventorInv> _patInventorInvService;
        //private readonly IEntityService<PatInventor> _patInventorService;
        private readonly IPatInventorService _patInventorService;
        //private readonly IEntityService<PatIRFREmployeePosition> _patInventorPositionService;
        private readonly IChildEntityService<PatIRFRRemuneration, PatIRFRProductSale> _patProductSaleService;
        private readonly IEntityService<PatIRFRDistribution> _patDistributionEntityService;
        private readonly IEntityService<PatIRFRValorizationRule> _patValorizationRuleEntityService;
        private readonly IEntityService<PatIRFRRemuneration> _patRemunerationEntityService;
        private readonly IPatInventorFRRemunerationService _patInventorRemunerationService;
        private readonly IParentEntityService<PatCountry, PatAreaCountry> _patCountryService;
        private readonly ICountryApplicationService _applicationService;
        private readonly IClientService _clientService;
        private readonly IProductService _productService;
        private readonly IProductSaleService _saleService;
        private readonly IEntityService<PatIREuroExchangeRate> _patEuroExchangeRateService;
        private readonly IChildEntityService<PatIREuroExchangeRate, PatIREuroExchangeRateYearly> _patEuroExchangeRateYearlyService;
        private readonly IMapper _mapper;

        public PatInventorFRRemunerationController(
            IAuthorizationService authService,
            ISystemSettings<PatSetting> settings,
            IInventionService inventionService,
            IStringLocalizer<InventionResource> localizer,
            IReportService reportService,
            ICPiUserSettingManager userSettingManager,

            IInventionViewModelService inventionViewModelService,

            IChildEntityService<PatIRFRRemuneration, PatInventorInv> patInventorInvService,
            //IEntityService<PatInventor> patInventorService,
            IPatInventorService patInventorService,
            //IEntityService<PatIRFREmployeePosition> patInventorPositionService,
            IChildEntityService<PatIRFRRemuneration, PatIRFRProductSale> patProductSaleService,
            IEntityService<PatIRFRDistribution> patDistributionEntityService,
            IPatInventorFRRemunerationService patInventorRemunerationService,
            IEntityService<PatIRFRValorizationRule> patValorizationRuleEntityService,
            IEntityService<PatIRFRRemuneration> patRemunerationEntityService,
            IParentEntityService<PatCountry, PatAreaCountry> patCountryService,

            ICountryApplicationService applicationService,
            
            IClientService clientService,
            IProductService productService,
            IProductSaleService saleService,
            IEntityService<PatIREuroExchangeRate> patEuroExchangeRateService,
            IChildEntityService<PatIREuroExchangeRate, PatIREuroExchangeRateYearly> patEuroExchangeRateYearlyService,
            IMapper mapper

            )
        {
            _authService = authService;
            _settings = settings;
            _inventionService = inventionService;
            _localizer = localizer;
            _reportService = reportService;
            _userSettingManager = userSettingManager;

            _inventionViewModelService = inventionViewModelService;
            _patInventorInvService = patInventorInvService;
            _patInventorService = patInventorService;
            //_patInventorPositionService = patInventorPositionService;
            _patProductSaleService = patProductSaleService;
            _patDistributionEntityService = patDistributionEntityService;
            _patInventorRemunerationService = patInventorRemunerationService;
            _patValorizationRuleEntityService = patValorizationRuleEntityService;
            _patRemunerationEntityService = patRemunerationEntityService;
            _patCountryService = patCountryService;
            _applicationService = applicationService;
            _clientService = clientService;
            _productService = productService;
            _patEuroExchangeRateService = patEuroExchangeRateService;
            _patEuroExchangeRateYearlyService = patEuroExchangeRateYearlyService;
            _saleService = saleService;
            _mapper = mapper;
        }

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "patInventorFRRemunerationSearch",  //container name
                Title = _localizer["Inventor Remuneration Search"].ToString(),
                //CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.RemunerationModify)).Succeeded,
                HasSavedCriteria = true
            };

            var settings = await _settings.GetSetting();

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View(model);
        }

        [HttpGet]
        public IActionResult Search()
        {
            return RedirectToAction("Index");
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "patInventorFRRemunerationResults",   //container name
                Title = _localizer["Inventor Remuneration Search Results"].ToString(),
                //CanAddRecord = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.RemunerationModify)).Succeeded,
                HasSavedCriteria = true
            };

            return PartialView("Index", model);
        }

        public async Task<IActionResult> PageRead([DataSourceRequest] DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (ModelState.IsValid)
            {
                //var remunerations = _inventionService.QueryableList.Where(c=> _patRemunerationEntityService.QueryableList.Any(d=>d.InvId==c.InvId));
                var inventions = _inventionViewModelService.AddCriteria(mainSearchFilters, Inventions);
                //inventions = inventions.Where(c => c.UseInventorRemuneration);
                var result = await _inventionViewModelService.CreateViewModelForGrid(request, inventions);
                return Json(result);
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        private IQueryable<Invention> Inventions => _inventionService.QueryableList.Where(c => c.UseInventorFRRemuneration && _patRemunerationEntityService.QueryableList.Any(d => d.InvId == c.InvId));

        [HttpPost()]
        public IActionResult ExcelExportSave(string contentType, string base64, string fileName)
        {
            var fileContents = Convert.FromBase64String(base64);
            return File(fileContents, contentType, fileName);
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(id);
            if (page.Detail == null)
            {
                Guard.Against.NoRecordPermission(!Request.IsAjax());
                return RedirectToAction("Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,    //container name
                Title = _localizer["Inventor Remuneration Detail"].ToString(),
                RecordId = detail.InvId,
                SingleRecord = singleRecord || !Request.IsAjax(),
                ActiveTab = tab,
                PagePermission = page,
                Data = detail
            };

            await InventorInvCheckUp(detail.InvId, detail.FRRemunerationId);

            if (Request.IsAjax())
            {
                if (!singleRecord && !fromSearch)
                    model.Page = PageType.DetailContent;

                return PartialView("Index", model);
            }

            return View("Index", model);
        }

        [HttpGet()]
        public async Task<IActionResult> DetailLink(int id)
        {

            if (id > 0)
            {
                var remuneration = await _patRemunerationEntityService.GetByIdAsync(id);
                if (remuneration == null)
                    return new RecordDoesNotExistResult();
                else
                    return RedirectToAction(nameof(Detail), new { id = remuneration.FRRemunerationId, singleRecord = true, fromSearch = true });
            }

            return new RecordDoesNotExistResult();
        }

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Inventor Remuneration Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] PatFRRemunerationPrintViewModel viewModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(viewModel, ReportType.PatIRFRRemunerationPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        public async Task<IActionResult> GetDetails(int id)
        {
            var remuneration = await _patRemunerationEntityService.GetByIdAsync(id);
            if (remuneration == null)
                return new NoRecordFoundResult();
            return Json(remuneration);
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var remuneration = _patRemunerationEntityService.QueryableList.FirstOrDefault(c => c.InvId == id);
            if (remuneration == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = remuneration.CreatedBy, dateCreated = remuneration.DateCreated, updatedBy = remuneration.UpdatedBy, lastUpdate = remuneration.LastUpdate, tStamp = remuneration.tStamp });
        }

        public async Task<IActionResult> UpdateRecordStamps(int id)
        {
            var remuneration = _patRemunerationEntityService.QueryableList.FirstOrDefault(c=>c.InvId==id);
            if (remuneration != null)
            {
                remuneration.UpdatedBy = User.GetUserName();
                remuneration.LastUpdate = DateTime.Now;
                await _patRemunerationEntityService.Update(remuneration);
            }

            return Ok();
        }

        private async Task<DetailPageViewModel<InventionInventorFRRemunerationViewModel>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<InventionInventorFRRemunerationViewModel>();
            var remuneration = _patRemunerationEntityService.QueryableList.FirstOrDefault(c => c.InvId == id);
            var invention = await _inventionService.GetByIdAsync(id);
            var client = _clientService.QueryableList.FirstOrDefault(c=>c.ClientID == invention.ClientID);

            if (remuneration == null)
                return viewModel;

            var remunerationId = remuneration.FRRemunerationId;
            viewModel.Detail = new InventionInventorFRRemunerationViewModel() {
                FRRemunerationId = remuneration.FRRemunerationId,
                InvId = remuneration.InvId,
                CaseNumber = invention.CaseNumber,
                ClientCode = client != null ? client.ClientCode : "",
                ClientName = client != null ? client.ClientName : "",
                Title = invention.InvTitle,
                ProductSalesUpdatedYears = remuneration.ProductSalesUpdatedYears,
                UpdatedBy = remuneration.UpdatedBy,
                CreatedBy = remuneration.CreatedBy,
                DateCreated = remuneration.DateCreated,
                LastUpdate = remuneration.LastUpdate,
                tStamp = remuneration.tStamp
            };

            remuneration.ProductSalesUpdatedYears = null;
            await _patRemunerationEntityService.Update(remuneration);

            if (viewModel.Detail != null)
            {
                viewModel.AddPatentFrenchRemunerationSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //check default image permission
                var userAccountSettings = await _userSettingManager.GetUserSetting<UserAccountSettings>(User.GetUserIdentifier());

                ////hide copy button
                //viewModel.CanCopyRecord = false;
                //viewModel.CanGenerateLetter = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessLetters)).Succeeded;
                viewModel.CanSearch = true;
                viewModel.CanAddRecord = false;
                viewModel.CanCopyRecord = false;
                viewModel.CanPrintRecord = true;
                viewModel.CanEmail = false;
                viewModel.CanGenerateLetter = false;
                viewModel.CanDeleteRecord = true;
                viewModel.CanViewMap = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{remunerationId}";
                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{remunerationId}";
                viewModel.LetterScreenUrl = $"{viewModel.LetterScreenUrl}/{remunerationId}";
                viewModel.EmailScreenUrl = $"{viewModel.EmailScreenUrl}/{remunerationId}";
                viewModel.Container = _dataContainer;

                //search screen and delete confirmation urls
                viewModel.SearchScreenUrl = Url.Action("Index");
                viewModel.DeleteConfirmationUrl = Url.DeleteConfirmWithCodeLink();
            }

            ViewBag.FormulaFactors = _patInventorRemunerationService.GetInventorRemunerationValuationMatrixViewModels(remunerationId);
            ViewBag.InvId = remuneration.InvId;

            return viewModel;
        }

        private async Task<DetailPageViewModel<InventionInventorFRRemunerationViewModel>> PrepareAddScreen(string caseNumber)
        {
            var viewModel = new DetailPageViewModel<InventionInventorFRRemunerationViewModel>();

            viewModel.Detail = new InventionInventorFRRemunerationViewModel();
            viewModel.Detail.CaseNumber = caseNumber;

            viewModel.AddPatentFrenchRemunerationSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            ViewBag.FormulaFactors = new List<PatIRFRRemunerationFormulaFactor>();
            ViewBag.InvId = 0;

            return viewModel;
        }

        [HttpPost, Authorize(Policy = PatentAuthorizationPolicy.FrenchRemunerationModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] InventionInventorFRRemunerationViewModel viewModel)
        {
            PatIRFRRemuneration remuneration = _patRemunerationEntityService.QueryableList.FirstOrDefault(c => c.FRRemunerationId == viewModel.FRRemunerationId);
            if (remuneration != null)
            {
                if (remuneration.FRRemunerationId > 0)
                {
                    await _patRemunerationEntityService.Update(remuneration);
                    await _patInventorRemunerationService.UpdateMatrixes(viewModel, User.GetUserName());
                    var settings = _settings.GetSetting().Result;
                    var noOfInvetorsToAward = settings.InventorFRRemunerationNoInventors;
                    if (noOfInvetorsToAward == 0)
                        noOfInvetorsToAward = int.MaxValue;

                    var inventorInvViewModels = await _patInventorInvService.QueryableList.Where(i => i.FRRemunerationId == viewModel.FRRemunerationId).OrderBy(ivtr => ivtr.OrderOfEntry)
                                    .ProjectTo<InventionInventorFRRemunerationInventorInfoViewModel>().ToListAsync();//COUNTRY FILTER REMOVED
                    List<InventionInventorFRRemunerationInventorInfoViewModel> updated = new List<InventionInventorFRRemunerationInventorInfoViewModel>();
                    //var inventors = _patInventorService.QueryableList;
                    int orderOfEntry = 1;

                    foreach (var u in inventorInvViewModels)
                    {
                        bool updateNeeded = false;
                        //if (u.PositionId == null)
                        //{
                        //    var inventor = inventors.FirstOrDefault(c => c.InventorID == u.InventorID);
                        //    if (inventor != null)
                        //    {
                        //        u.PositionId = inventor.PositionId;
                        //        var inventorPosition = _patInventorPositionService.QueryableList.FirstOrDefault(c => c.PositionId == inventor.PositionId);
                        //        u.PositionA = inventorPosition != null && u.PositionA == null ? inventorPosition.PositionA : u.PositionA;
                        //        u.PositionB = inventorPosition != null && u.PositionB == null ? inventorPosition.PositionB : u.PositionB;
                        //        u.PositionC = inventorPosition != null && u.PositionC == null ? inventorPosition.PositionC : u.PositionC;
                        //        updateNeeded = true;
                        //    }
                        //}

                        //if (u.PaidByLumpSum && u.LumpSumPaidDate == null)
                        //{
                        //    u.LumpSumAmount = _patInventorRemunerationService.GetLumpSumAmount(viewModel.FRRemunerationId, u);
                        //    updateNeeded = true;
                        //}
                        
                        if (u.FRFirstPaymentDate == null && orderOfEntry <= noOfInvetorsToAward)
                        {
                            u.FRFirstPayment = _patInventorRemunerationService.GetPaymentAmount(viewModel.FRRemunerationId, u, "Intial Award");
                            updateNeeded = true;
                        }

                        if (u.FRSecondPaymentDate == null && orderOfEntry <= noOfInvetorsToAward)
                        {
                            u.FRSecondPayment = _patInventorRemunerationService.GetPaymentAmount(viewModel.FRRemunerationId, u, "First Filing Award");
                            updateNeeded = true;
                        }

                        if (u.FRThirdPaymentDate == null && orderOfEntry <= noOfInvetorsToAward)
                        {
                            u.FRThirdPayment = _patInventorRemunerationService.GetPaymentAmount(viewModel.FRRemunerationId, u, "In Use Award");
                            updateNeeded = true;
                        }

                        orderOfEntry++;

                        if (updateNeeded)
                            updated.Add(u);
                    }

                    await _patInventorInvService.Update(viewModel.FRRemunerationId, User.GetUserName(),
                        _mapper.Map<List<PatInventorInv>>(updated),
                        new List<PatInventorInv>(),
                        new List<PatInventorInv>()
                        );

                    //await _patInventorRemunerationService.UpdateDistribution(viewModel.FRRemunerationId, _mapper.Map<List<PatInventorInv>>(inventorInvViewModels));
                }

                return Json(remuneration.InvId);
            }
            return BadRequest();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            await _patInventorRemunerationService.DeleteRemuneration(id);
            return Ok();
        }
        public async Task<IActionResult> InventorInfoGridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _patInventorInvService.QueryableList.Where(i => i.FRRemunerationId == parentId).OrderBy(o => o.OrderOfEntry)
                                    .ProjectTo<InventionInventorFRRemunerationInventorInfoViewModel>().ToListAsync();//COUNTRY FILTER REMOVED
            //result.ForEach(c =>
            //{
            //    c.InventorPosition = _patInventorRemunerationService.CalculateInventorPosition(c.SumABC??0);
            //});

            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FrenchRemunerationModify)]
        public async Task<IActionResult> InventorInfoGridUpdate(int parentId,
            [Bind(Prefix = "updated")] IEnumerable<InventionInventorFRRemunerationInventorInfoViewModel> updated,
            [Bind(Prefix = "new")] IEnumerable<InventionInventorFRRemunerationInventorInfoViewModel> added,
            [Bind(Prefix = "deleted")] IEnumerable<InventionInventorFRRemunerationInventorInfoViewModel> deleted)
         {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                //var inventors = _patInventorService.QueryableList;
                var settings = _settings.GetSetting().Result;
                var noOfInvetorsToAward = settings.InventorFRRemunerationNoInventors;
                if (noOfInvetorsToAward == 0)
                    noOfInvetorsToAward = int.MaxValue;
                var inventorInvID = await _patInventorInvService.QueryableList.Where(i => i.FRRemunerationId == parentId).OrderBy(ivtr => ivtr.OrderOfEntry)
                    .Take(noOfInvetorsToAward).Select(ivtr => ivtr.InventorInvID).ToListAsync();

                foreach (var u in updated)
                {
                    //if (!u.PaidByLumpSum)
                    //{
                    //    u.LumpSumAmount = null;
                    //    u.LumpSumPaidDate = null;
                    //}
                    //else
                    //{
                    //    if(u.LumpSumPaidDate == null)
                    //    {
                    //        u.LumpSumAmount = _patInventorRemunerationService.GetLumpSumAmount(parentId, u);
                    //    }
                    //}

                    if (u.FRFirstPaymentDate == null && inventorInvID.Contains(u.InventorInvID))
                    {
                        u.FRFirstPayment = _patInventorRemunerationService.GetPaymentAmount(parentId, u, "Intial Award");
                    }

                    if (u.FRSecondPaymentDate == null && inventorInvID.Contains(u.InventorInvID))
                    {
                        u.FRSecondPayment = _patInventorRemunerationService.GetPaymentAmount(parentId, u, "First Filing Award");
                    }

                    if (u.FRThirdPaymentDate == null && inventorInvID.Contains(u.InventorInvID))
                    {
                        u.FRThirdPayment = _patInventorRemunerationService.GetPaymentAmount(parentId, u, "In Use Award");
                    }
                    //if (u.PositionId == null)
                    //{
                    //    var inventor = inventors.FirstOrDefault(c => c.InventorID == u.InventorID);
                    //    if (inventor != null)
                    //    {
                    //        u.PositionId = inventor.PositionId;
                    //        var inventorPosition = _patInventorPositionService.QueryableList.FirstOrDefault(c => c.PositionId == inventor.PositionId);
                    //        u.PositionA = inventorPosition != null && u.PositionA == null ? inventorPosition.PositionA : u.PositionA;
                    //        u.PositionB = inventorPosition != null && u.PositionB == null ? inventorPosition.PositionB : u.PositionB;
                    //        u.PositionC = inventorPosition != null && u.PositionC == null ? inventorPosition.PositionC : u.PositionC;
                    //    }
                    //}
                }

                await _patInventorInvService.Update(parentId, User.GetUserName(),
                    _mapper.Map<List<PatInventorInv>>(updated),
                    _mapper.Map<List<PatInventorInv>>(added),
                    _mapper.Map<List<PatInventorInv>>(deleted)
                    );

                //await _patInventorRemunerationService.UpdateDistribution(parentId, _mapper.Map<List<PatInventorInv>>(updated));

                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Inventor Remuneration Info has been saved successfully."].ToString() :
                    _localizer["Inventors Remuneration Info have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        public async Task<IActionResult> ProductSaleInfoGridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _patProductSaleService.QueryableList.Where(i => i.FRRemunerationId == parentId).OrderByDescending(o => o.Year)
                                    .ProjectTo<InventionInventorFRRemunerationProductSaleInfoViewModel>().ToListAsync();
            result.ForEach(c =>
            {
                c.MissingCurrencyType = string.IsNullOrEmpty(c.CurrencyType) || c.CurrencyType == "EUR";
                c.MissingExchangeRate =  !_patEuroExchangeRateService.QueryableList.Any(d => d.CurrencyType == c.CurrencyType) || c.CurrencyType =="EUR";
            });

            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FrenchRemunerationModify)]
        public async Task<IActionResult> ProductSaleInfoGridUpdate(int parentId,
            [Bind(Prefix = "updated")] IEnumerable<InventionInventorFRRemunerationProductSaleInfoViewModel> updated,
            [Bind(Prefix = "new")] IEnumerable<InventionInventorFRRemunerationProductSaleInfoViewModel> added,
            [Bind(Prefix = "deleted")] IEnumerable<InventionInventorFRRemunerationProductSaleInfoViewModel> deleted)
        {
            if(added.Any() || updated.Any())
            {
                var settings = await _settings.GetSetting();
                bool useProductSales = settings.IsInventorRemunerationUsingProductSalesOn;
                foreach (var add in added)
                {
                    if (!add.UseOverrideRevenue)
                    {
                        if (!useProductSales)
                        {
                            add.Revenue = add.UnitPrice * add.Quantity;
                        }
                        else
                        {
                            var product = _productService.QueryableList.FirstOrDefault(c => (c.ProductName ?? "") == (add.Product ?? ""));
                            if (product != null)
                            {
                                var sale = _saleService.QueryableList.FirstOrDefault(c => c.Yr == add.Year &&
                                        (c.Country ?? "") == (add.Country ?? "") &&
                                        c.ProductId == product.ProductId &&
                                        (c.CurrencyType ?? "") == (add.CurrencyType ?? ""));
                                if (sale != null)
                                    add.Revenue = (double)sale.Net;
                            }
                        }
                    }
                }
                foreach (var update in updated)
                {

                    if (!useProductSales)
                    {
                        var productSaleBeforeUpdate = _patProductSaleService.QueryableList.First(c => c.ProductSaleId == update.ProductSaleId);
                        if (update.Revenue != productSaleBeforeUpdate.Revenue)
                            update.UseOverrideRevenue = true;
                        if (!update.UseOverrideRevenue)
                        {
                            update.Revenue = update.UnitPrice * update.Quantity;
                        }
                    }
                    else
                    {
                        var productSaleBeforeUpdate = _patProductSaleService.QueryableList.First(c => c.ProductSaleId == update.ProductSaleId);
                        if (update.Revenue != productSaleBeforeUpdate.Revenue)
                            update.UseOverrideRevenue = true;
                        if (!update.UseOverrideRevenue && productSaleBeforeUpdate.UseOverrideRevenue)
                        {
                            var product = _productService.QueryableList.FirstOrDefault(c => (c.ProductName??"") == (update.Product??""));
                            if (product != null)
                            {
                                var sale = _saleService.QueryableList.FirstOrDefault(c => c.Yr == update.Year &&
                                        (c.Country ?? "") == (update.Country ?? "") &&
                                        c.ProductId == product.ProductId &&
                                        (c.CurrencyType ?? "") == (update.CurrencyType ?? ""));
                                if (sale != null)
                                    update.Revenue = (double)sale.Net;
                            }
                        }
                    }
                }
            }

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                await _patProductSaleService.Update(parentId, User.GetUserName(),
                    _mapper.Map<List<PatIRFRProductSale>>(updated),
                    _mapper.Map<List<PatIRFRProductSale>>(added),
                    _mapper.Map<List<PatIRFRProductSale>>(deleted)
                    );

                await _patInventorRemunerationService.UpdateDistribution(parentId, _mapper.Map<List<PatIRFRProductSale>>(added), _mapper.Map<List<PatIRFRProductSale>>(updated));

                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Inventor Remuneration Sales Info has been saved successfully."].ToString() :
                    _localizer["Inventors Remuneration Sales Info have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FrenchRemunerationModify)]
        public async Task<IActionResult> ProductSaleInfoGridDelete([Bind(Prefix = "deleted")] PatIRFRProductSale deleted)
        {
            if (deleted.FRRemunerationId > 0)
            {
                await _patProductSaleService.Delete(deleted);

                await _patInventorRemunerationService.DeleteDistribution(deleted);
                return Ok(new { success = _localizer["Product Sale has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> DistributionInfoGridRead([DataSourceRequest] DataSourceRequest request, int inventorInvID)
        {
            var result = await _patDistributionEntityService.QueryableList.Where(c => c.InventorInvID == inventorInvID).OrderByDescending(o => o.Year).ToListAsync();

            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FrenchRemunerationModify)]
        public async Task<IActionResult> DistributionInfoGridUpdate(int parentId,
            [Bind(Prefix = "updated")] IEnumerable<PatIRFRDistribution> updated,
            [Bind(Prefix = "new")] IEnumerable<PatIRFRDistribution> added,
            [Bind(Prefix = "deleted")] IEnumerable<PatIRFRDistribution> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });
                //var updatedDistributions = _mapper.Map<List<PatIRFRDistribution>>(updated);

                foreach (var distribution in updated)
                {
                    distribution.InventorInv = null;
                    var distributionBeforeUpdate = _patDistributionEntityService.QueryableList.First(c => c.DistributionId == distribution.DistributionId);
                    if (distribution.Amount != distributionBeforeUpdate.Amount)
                        distribution.UseOverrideAmount = true;

                    if (distributionBeforeUpdate.UseOverrideAmount && !distribution.UseOverrideAmount)
                        distribution.Amount = await _patInventorRemunerationService.CalculateDistributionValue(distribution);
                    await _patDistributionEntityService.Update(distribution);
                }

                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Distribution Info has been saved successfully."].ToString() :
                    _localizer["Distribution Info have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        public async Task<IActionResult> CostGridRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var invention = _inventionService.QueryableList.FirstOrDefault(i => i.InvId == parentId);
            if (invention == null)
                return BadRequest();
            InventionInventorRemunerationTotalCostViewModel viewModel = new InventionInventorRemunerationTotalCostViewModel()
            {
                InvId = invention.InvId,
                CaseNumber = invention.CaseNumber,
                TotalCost = _patInventorRemunerationService.GetTotalCost(invention),
                YearlyCost = _patInventorRemunerationService.GetYearlyCost(invention),
                Module = "French"
            };
            var result = new List<InventionInventorRemunerationTotalCostViewModel>()
            {
                viewModel
            };

            return Json(result.ToDataSourceResult(request));
        }

        public InventionInventorRemunerationTotalCostViewModel GetInventorRemunerationTotalCost(int invId)
        {
            var invention = _inventionService.QueryableList.FirstOrDefault(i => i.InvId == invId);
            if (invention == null)
                return new InventionInventorRemunerationTotalCostViewModel();
            InventionInventorRemunerationTotalCostViewModel viewModel = new InventionInventorRemunerationTotalCostViewModel()
            {
                InvId = invention.InvId,
                CaseNumber = invention.CaseNumber,
                TotalCost = _patInventorRemunerationService.GetTotalCost(invention),
                YearlyCost = _patInventorRemunerationService.GetYearlyCost(invention),
                Module = "French"
            };

            return viewModel;
        }

        private async Task InventorInvCheckUp(int invId, int remunerationId)
        {
            var newInventorInvs = _patInventorInvService.QueryableList.Where(i => i.InvId == invId && i.FRRemunerationId == null);
            var existingInventorInvs = _patInventorInvService.QueryableList.Where(i => i.FRRemunerationId == remunerationId);
            var inventors = _patInventorService.QueryableList;

            IList<PatInventorInv> updated = new List<PatInventorInv>();

            foreach (var inventorInv in newInventorInvs)
            {
                inventorInv.FRRemunerationId = remunerationId;

                //if (inventorInv.PositionId == null)
                //{
                //    var inventor = inventors.FirstOrDefault(c => c.InventorID == inventorInv.InventorID);
                //    if (inventor != null && inventor.PositionId != null)
                //    {
                //        inventorInv.PositionId = inventor.PositionId;
                //        var inventorPosition = _patInventorPositionService.QueryableList.FirstOrDefault(c => c.PositionId == inventor.PositionId);
                //        inventorInv.PositionA = inventorPosition != null && inventorInv.PositionA == null ? inventorPosition.PositionA : inventorInv.PositionA;
                //        inventorInv.PositionB = inventorPosition != null && inventorInv.PositionB == null ? inventorPosition.PositionB : inventorInv.PositionB;
                //        inventorInv.PositionC = inventorPosition != null && inventorInv.PositionC == null ? inventorPosition.PositionC : inventorInv.PositionC;
                //    }
                //}
                
                updated.Add(inventorInv);
            }

            //foreach (var inventorInv in existingInventorInvs)
            //{
            //    if (inventorInv.PositionId == null)
            //    {
            //        var inventor = inventors.FirstOrDefault(c => c.InventorID == inventorInv.InventorID);
            //        if (inventor != null && inventor.PositionId != null)
            //        {
            //            inventorInv.PositionId = inventor.PositionId;
            //            var inventorPosition = _patInventorPositionService.QueryableList.FirstOrDefault(c => c.PositionId == inventor.PositionId);
            //            inventorInv.PositionA = inventorPosition != null && inventorInv.PositionA == null ? inventorPosition.PositionA : inventorInv.PositionA;
            //            inventorInv.PositionB = inventorPosition != null && inventorInv.PositionB == null ? inventorPosition.PositionB : inventorInv.PositionB;
            //            inventorInv.PositionC = inventorPosition != null && inventorInv.PositionC == null ? inventorPosition.PositionC : inventorInv.PositionC;
            //            updated.Add(inventorInv);
            //        }
            //    }
            //}

            if (updated.Count() > 0)
            {
                await _patInventorInvService.Update(updated);
            }
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventions, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Inventions.Select(s => new ClientListViewModel { ClientID = s.Client.ClientID, ClientCode = s.Client.ClientCode, ClientName = s.Client.ClientName }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetInventorList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            //return await GetPicklistData(Inventions.Select(s => new { Inventor = s.Inventors. }), request, property, text, filterType, requiredRelation, false);
            var inventorInvs = _patInventorInvService.QueryableList.Where(d => Inventions.Any(c=>c.InvId==d.InvId));
            return await GetPicklistData(_patInventorService.QueryableList.Where(c=> inventorInvs.Any(d=>d.InventorID==c.InventorID)).Select(s => new { Inventor = s.Inventor }), request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, int invId, string requiredRelation = "")
        {
            return await GetPicklistData(_patCountryService.QueryableList.Where(c=> _applicationService.CountryApplications.Any(d=>d.InvId==invId && d.Country==c.Country)), request, property, text, filterType, new string[] { "Country", "CountryName" }, requiredRelation);
            //requiredRelation won't work if already projected to viewmodel
            //return await GetPicklistData(_patCountryService.QueryableList.ProjectTo<CountryLookupViewModel>(), request, property, text, filterType, requiredRelation, false);
        }

        public IActionResult EmailInventor(int id)
        {
            var award = _patInventorInvService.QueryableList.FirstOrDefault(a => a.InventorInvID == id);
            if (award == null) return BadRequest("The Award does not exist in the system.");
            //if(award.PaidByLumpSum)
            //    return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "P", screenCode = "LumpSum-QEmail", parentScreenName = ScreenName.PatRemunerationLumpSumAward, parentKey = "InventorInvID", logParentKey = "InvID", parentId = award.InventorInvID, logParentId = award.InvId, parentTable = "PC", includeImages = false });
            //else
            //    return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "P", screenCode = "Yearly-QEmail", parentScreenName = ScreenName.PatRemunerationYearlyAward, parentKey = "InventorInvID", logParentKey = "InvID", parentId = award.InventorInvID, logParentId = award.InvId, parentTable = "PC", includeImages = false });
                return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "P", screenCode = "FRRmnrtn-QEmail", parentScreenName = ScreenName.PatIRFRRemuneration, parentKey = "InventorInvID", logParentKey = "InvID", parentId = award.InventorInvID, logParentId = award.InvId, parentTable = "PC", includeImages = false });

        }

        public IActionResult LetterInventor(int id)
        {
            var award = _patInventorInvService.QueryableList.FirstOrDefault(a => a.InventorInvID == id);
            if (award == null) return BadRequest("The Award does not exist in the system.");
            var invention = _inventionService.QueryableList.FirstOrDefault(a => a.InvId == award.InvId);

            var recordInfo = $"{invention?.CaseNumber}";
            //if (award.PaidByLumpSum)
            //    return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "P", screenCode = "LumpSum-Letter", recordInfo = recordInfo, recordKey = "InventorInvID", recordId = id });
            //else
            //    return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "P", screenCode = "Yearly-Letter", recordInfo = recordInfo, recordKey = "InventorInvID", recordId = id });
                return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "P", screenCode = "FRRmnrtn-Letter", recordInfo = recordInfo, recordKey = "InventorInvID", recordId = id });
        }

        public async Task<IActionResult> InventorRefresh(int id)
        {
            //var award = _patInventorInvService.QueryableList.FirstOrDefault(a => a.InventorInvID == id);
            //if (award == null) return BadRequest("The Award does not exist in the system.");

            var settings = _settings.GetSetting().Result;
            var noOfInvetorsToAward = settings.InventorFRRemunerationNoInventors;
            if (noOfInvetorsToAward == 0)
                noOfInvetorsToAward = int.MaxValue;

            var inventorInvViewModels = await _patInventorInvService.QueryableList.Where(i => i.FRRemunerationId == id).OrderBy(ivtr => ivtr.OrderOfEntry)
                            .ProjectTo<InventionInventorFRRemunerationInventorInfoViewModel>().ToListAsync();//COUNTRY FILTER REMOVED
            if (inventorInvViewModels == null) return BadRequest("The Award does not exist in the system.");

            List<InventionInventorFRRemunerationInventorInfoViewModel> updated = new List<InventionInventorFRRemunerationInventorInfoViewModel>();
            //var inventors = _patInventorService.QueryableList;
            int orderOfEntry = 1;

            foreach (var u in inventorInvViewModels)
            {
                bool updateNeeded = false;

                if (u.FRFirstPaymentDate == null && orderOfEntry <= noOfInvetorsToAward)
                {
                    u.FRFirstPayment = _patInventorRemunerationService.GetPaymentAmount(id, u, "Intial Award");
                    updateNeeded = true;
                }

                if (u.FRSecondPaymentDate == null && orderOfEntry <= noOfInvetorsToAward)
                {
                    u.FRSecondPayment = _patInventorRemunerationService.GetPaymentAmount(id, u, "First Filing Award");
                    updateNeeded = true;
                }

                if (u.FRThirdPaymentDate == null && orderOfEntry <= noOfInvetorsToAward)
                {
                    u.FRThirdPayment = _patInventorRemunerationService.GetPaymentAmount(id, u, "In Use Award");
                    updateNeeded = true;
                }

                orderOfEntry++;

                if (updateNeeded)
                    updated.Add(u);
            }

            await _patInventorInvService.Update(id, User.GetUserName(),
                _mapper.Map<List<PatInventorInv>>(updated),
                new List<PatInventorInv>(),
                new List<PatInventorInv>()
                );

            return Ok(new { success = _localizer["Awards have been successfully recalculated."].ToString() });
        }

        public async Task<IActionResult> LetterDistribution(int id)
        {
            var award = _patDistributionEntityService.QueryableList.FirstOrDefault(a => a.DistributionId == id);
            if (award == null) return BadRequest("The Award does not exist in the system.");
            var inventorInv = _patInventorInvService.QueryableList.FirstOrDefault(a => a.InventorInvID == award.InventorInvID);
            if (inventorInv == null) return BadRequest("The Award does not exist in the system.");
            var invention = _inventionService.QueryableList.FirstOrDefault(a => a.InvId == inventorInv.InvId);

            var recordInfo = $"{invention?.CaseNumber}";
            return RedirectToAction("OpenLetterPopup", "Letter", new { area = "Shared", systemType = "P", screenCode = "Distribution-Letter", recordInfo = recordInfo, recordKey = "DistributionId", recordId = id });
        }

        public IActionResult EmailDistribution(int id)
        {
            var award = _patDistributionEntityService.QueryableList.FirstOrDefault(a => a.DistributionId == id);
            if (award == null) return BadRequest("The Award does not exist in the system.");
            var inventorInv = _patInventorInvService.QueryableList.FirstOrDefault(c => c.InventorInvID == award.InventorInvID);
            if (inventorInv == null) return BadRequest("The Award does not exist in the system.");

            var qeParam = new QuickEmailScreenParameterViewModel
            {
                SystemType = SystemTypeCode.Patent,
                ScreenCode = "Distribution-QEmail",
                ParentScreenName = ScreenName.PatRemunerationDistributionAward,
                ParentKey = "DistributionId",
                LogParentKey = "InvID",
                ParentId = award.DistributionId,
                LogParentId = inventorInv.InvId,
                ParentTable = "PC",
                IncludeImages = false,
            };
            var jsonQEParam = JsonConvert.SerializeObject(qeParam);
            return RedirectToAction("Email", "QuickEmail", new { area = "Shared", jsonQEParam = jsonQEParam });
            //return RedirectToAction("Email", "QuickEmail", new { area = "Shared", systemType = "P", screenCode = "Distribution-QEmail", parentScreenName = ScreenName.PatRemunerationDistributionAward, parentKey = "DistributionId", logParentKey = "InvID", parentId = award.DistributionId, logParentId = inventorInv.InvId, parentTable = "PC", includeImages = false });
        }

        public IActionResult CheckStage(int id)
        {
            InventionInventorFRRemunerationProductSaleStageInfoViewModel model = _patInventorRemunerationService.GetStaggeredInfo(id);
            
            return View(model);
        }
        public IActionResult ExportStageToExcel(int id)
        {
            InventionInventorFRRemunerationProductSaleStageInfoViewModel model = _patInventorRemunerationService.GetStaggeredInfo(id);
            var wb = new XLWorkbook();
            var workSheetName = _localizer["Stage Info"].Value;
            var ws = wb.Worksheets.Add(workSheetName);
            int row = 1;
            ws.Cell(row, 1).Value = _localizer["Prev. revenues (accumulated) (€)"].Value;
            ws.Cell(row, 2).Value = model.PrevRevenuesAccumulatedEuro.FormatToDisplay("de-DE");
            ws.Cell(row, 3).Value = _localizer["Accumulated Revenues (€)"].Value;
            ws.Cell(row, 4).Value = model.CurrentRevenuesAccumulatedEuro.FormatToDisplay("de-DE");
            row++;
            ws.Cell(row, 1).Value = _localizer["Prev. revenues (accumulated) (DM)"].Value;
            ws.Cell(row, 2).Value = model.PrevRevenuesAccumulatedDM.FormatToDisplay("de-DE");
            ws.Cell(row, 3).Value = _localizer["Accumulated Revenues (DM)"].Value;
            ws.Cell(row, 4).Value = model.CurrentRevenuesAccumulatedDM.FormatToDisplay("de-DE");
            row++; row++;
            if (model.PrevStages != null && model.PrevStages.Count() > 0)
            {
                var prevRow = row;
                prevRow++;
                foreach(var stage in model.PrevStages)
                {
                    ws.Cell(prevRow, 1).Value = stage.Stage;
                    ws.Cell(prevRow, 2).Value = stage.Amount.FormatToDisplay("de-DE");
                    prevRow++;
                }
            }
            if (model.CurrentStages != null && model.CurrentStages.Count() > 0)
            {
                ws.Cell(row, 1).Value = _localizer["Stage"].Value;
                ws.Cell(row, 1).Style.Font.SetBold(true);
                ws.Cell(row, 2).Value = _localizer["Amount"].Value;
                ws.Cell(row, 2).Style.Font.SetBold(true);
                ws.Cell(row, 3).Value = _localizer["Stage"].Value;
                ws.Cell(row, 3).Style.Font.SetBold(true);
                ws.Cell(row, 4).Value = _localizer["Amount"].Value;
                ws.Cell(row, 4).Style.Font.SetBold(true);
                row++;
                foreach (var stage in model.CurrentStages)
                {
                    ws.Cell(row, 3).Value = stage.Stage;
                    ws.Cell(row, 4).Value = stage.Amount.FormatToDisplay("de-DE");
                    row++;
                }
            }
            ws.Cell(row, 1).Value = _localizer["Prev. Revenue staggered (DM)"].Value;
            ws.Cell(row, 2).Value = model.PrevRevenuesStaggeredDM.FormatToDisplay("de-DE");
            ws.Cell(row, 3).Value = _localizer["Sum staggered (DM)"].Value;
            ws.Cell(row, 4).Value = model.CurrentRevenuesStaggeredDM.FormatToDisplay("de-DE");
            row++; row++;
            ws.Cell(row, 3).Value = _localizer["Revenue for Remuneration (DM)"].Value;
            ws.Cell(row, 4).Value = model.RevenueForRemunerationDM.FormatToDisplay("de-DE");
            row++;
            ws.Cell(row, 3).Value = _localizer["Revenue for Remuneration (€)"].Value;
            ws.Cell(row, 4).Value = model.RevenueForRemunerationEuro.FormatToDisplay("de-DE");

            ws.Rows().AdjustToContents();
            ws.Columns().AdjustToContents();

            MemoryStream stream = new MemoryStream();
            wb.SaveAs(stream);

            return File(stream.ToArray(), ImageHelper.GetContentType(".xlsx"), workSheetName + ".xlsx");
        }
    }
}