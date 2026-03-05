using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Core.DTOs;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using R10.Web.Security;
using Kendo.Mvc.Extensions;
using R10.Core.Helpers;
using R10.Core;
using R10.Core.Exceptions;
using R10.Core.Entities.Patent;
using R10.Core.Entities.Trademark;
using R10.Web.Models.DashboardViewModels;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.AMS;
using R10.Core.Interfaces.AMS;
using ExpressionHelper = R10.Web.Helpers.ExpressionHelper;
using R10.Web.Areas.Patent.ViewModels;
using AutoMapper.QueryableExtensions;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Areas.GeneralMatter.ViewModels;

namespace R10.Web.Areas.Shared.Controllers
{
    [Area("Shared"), Authorize(Policy = SharedAuthorizationPolicy.CanAccessSystem)]
    public class ProductController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IProductService _productService;
        private readonly IProductSaleService _saleService;
        private readonly IProductViewModelService _productViewModelService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;

        private readonly IAMSMainService _amsMainService;
        private readonly IChildEntityService<AMSMain, AMSProduct> _amsProductService;
        private readonly ICountryApplicationService _applicationService;
        private readonly IParentEntityService<PatArea, PatAreaCountry> _patAreaService;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IParentEntityService<TmkArea, TmkAreaCountry> _tmkAreaService;
        private readonly IGMMatterService _gmMatterService;
        private readonly ICostTrackingService<GMCostTrack> _gmCostTrackingService;
        private readonly IChildEntityService<GMMatter, GMProduct> _gmProductService;
        private readonly IGMMatterCountryService _gmCountryService;       
        private readonly IParentEntityService<GMArea, GMAreaCountry> _gmAreaService;
        private readonly IEntityService<CurrencyType> _currencyTypeService;
        private readonly ISystemSettings<PatSetting> _patSettings;
        private readonly IChildEntityService<PatIRRemuneration, PatIRProductSale> _patIRProductSaleService;
        private readonly IPatInventorRemunerationService _patInventorRemunerationService;

        private readonly string _dataContainer = "productDetail";

        public ProductController(
            IAuthorizationService authService,
            IProductService productService,
            IProductSaleService productSaleService,
            IProductViewModelService viewModelService,
            IReportService reportService,
            IStringLocalizer<SharedResource> localizer,
            IAMSMainService amsMainService,
            IChildEntityService<AMSMain, AMSProduct> amsProductService,
            ICountryApplicationService applicationService,
            IParentEntityService<PatArea, PatAreaCountry> patAreaService,
            ITmkTrademarkService trademarkService,
            IParentEntityService<TmkArea, TmkAreaCountry> tmkAreaService,
            IGMMatterService gmMatterService,
            IChildEntityService<GMMatter, GMProduct> gmProductService,
            IGMMatterCountryService gmCountryService,
            ICostTrackingService<GMCostTrack> gmCostTrackingService,
            IParentEntityService<GMArea, GMAreaCountry> gmAreaService,
            IEntityService<CurrencyType> currencyTypeService,
            ISystemSettings<PatSetting> patSettings,
            IChildEntityService<PatIRRemuneration, PatIRProductSale> patIRProductSaleService,
            IPatInventorRemunerationService patInventorRemunerationService)
        {
            _authService = authService;
            _productService = productService;
            _saleService = productSaleService;
            _productViewModelService = viewModelService;
            _reportService = reportService;
            _localizer = localizer;

            _amsMainService = amsMainService;
            _amsProductService = amsProductService;

            _applicationService = applicationService;
            _patAreaService = patAreaService;

            _trademarkService = trademarkService;
            _tmkAreaService = tmkAreaService;

            _gmMatterService = gmMatterService;
            _gmCostTrackingService = gmCostTrackingService;
            _gmProductService = gmProductService;
            _gmCountryService = gmCountryService;
            _gmAreaService = gmAreaService;

            _currencyTypeService = currencyTypeService;
            _patSettings = patSettings;
            _patIRProductSaleService = patIRProductSaleService;
            _patInventorRemunerationService = patInventorRemunerationService;
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CanAccessProducts)]
        public async Task<IActionResult> Patent()
        {
            return await Index(SystemTypeCode.Patent);
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessProducts)]
        public async Task<IActionResult> Trademark()
        {
            return await Index(SystemTypeCode.Trademark);
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessProducts)]
        public async Task<IActionResult> GeneralMatter()
        {
            return await Index(SystemTypeCode.GeneralMatter);
        }

        [Authorize(Policy = AMSAuthorizationPolicy.CanAccessProducts)]
        public async Task<IActionResult> AMS()
        {
            return await Index(SystemTypeCode.AMS);
        }


        public async Task<IActionResult> Index(string systemType = SystemTypeCode.Patent)
        {

            var authorized = false;

            if (systemType == SystemTypeCode.Trademark)
                authorized = (await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.CanAccessProducts)).Succeeded;
            else if (systemType == SystemTypeCode.GeneralMatter)
                authorized = (await _authService.AuthorizeAsync(User, GeneralMatterAuthorizationPolicy.CanAccessProducts)).Succeeded;
            else if (systemType == SystemTypeCode.AMS)
                authorized = (await _authService.AuthorizeAsync(User, AMSAuthorizationPolicy.CanAccessProducts)).Succeeded;
            else
                authorized = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CanAccessProducts)).Succeeded;

            if (!authorized)
                return Forbid();

            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "productSearch",
                Title = _localizer[$"Product Search"].ToString(),
                CanAddRecord = await CanAddRecord(),                
                SystemType = systemType
            };

            if (Request.IsAjax())
                return PartialView("Index", model);

            return View("Index", model);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Search([FromBody] List<QueryFilterViewModel> mainSearchFilters)
        {
            var model = new PageViewModel()
            {
                Page = PageType.SearchResults,
                PageId = "productSearchResults",
                Title = _localizer[$"Product Search Results"].ToString(),
                CanAddRecord = await CanAddRecord(),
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
                var products = _productViewModelService.AddCriteria(this.Products, mainSearchFilters);
                var result = await _productViewModelService.CreateViewModelForGrid(request, products);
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
        public async Task<IActionResult> DetailLink(int? id, string code, string name)
        {
            if (id == null && !string.IsNullOrEmpty(code))
                id = await Products.Where(p => p.ProductCode == code).Select(p => p.ProductId).FirstOrDefaultAsync();
            
            else if (id == null && !string.IsNullOrEmpty(name))
                id = await Products.Where(p => p.ProductName == name).Select(p => p.ProductId).FirstOrDefaultAsync();

            if (id > 0)
                return RedirectToAction(nameof(Detail), new { id = id, singleRecord = true, fromSearch = true });
            else if ((await _authService.AuthorizeAsync(User, SharedAuthorizationPolicy.FullModify)).Succeeded)
                return RedirectToAction(nameof(Add), new { fromSearch = true, code = code });
            else
                return new RecordDoesNotExistResult();
        }

        public async Task<IActionResult> Detail(int id, bool singleRecord = false, bool fromSearch = false, string tab = "")
        {
            var page = await PrepareEditScreen(this.Products, id);
            if (page.Detail == null)
            {
                Guard.Against.NoRecordPermission(!Request.IsAjax());
                return RedirectToAction("Index");
            }

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = PageType.Detail,
                PageId = page.Container,
                Title = _localizer[$"Product Detail"].ToString(),
                RecordId = detail.ProductId,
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

        [HttpGet]
        public IActionResult Print()
        {
            ViewBag.Url = Url.Action("Print");
            ViewBag.DownloadName = "Product Print Screen";
            return View();
        }

        [HttpPost]
        public IActionResult Print([FromBody] ProductPrintViewModel productPrintModel)
        {
            if (ModelState.IsValid)
            {
                return _reportService.GetReport(productPrintModel, ReportType.SharedProductPrintScreen).Result;
            }

            return BadRequest("Unhandled error.");
        }

        [Authorize(Policy = SharedAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> Add(bool fromSearch = false, string code = "")
        {
            if (!Request.IsAjax())
                return RedirectToAction("Index");

            Guard.Against.UnAuthorizedAccess(await CanAddRecord());

            var page = await PrepareAddScreen();
            if (page.Detail == null)
                return RedirectToAction("Index");
            else if (!string.IsNullOrEmpty(code))
                page.Detail.ProductCode = code;

            var detail = page.Detail;
            PageViewModel model = new PageViewModel()
            {
                Page = fromSearch ? PageType.Detail : PageType.DetailContent,
                PageId = page.Container,
                Title = _localizer[$"New Product"].ToString(),
                RecordId = detail.ProductId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        [HttpPost, Authorize(Policy = SharedAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var product = await _productService.GetByIdAsync(id); 
            product.tStamp = Convert.FromBase64String(tStamp);
            await _productService.Delete(product);
            return Ok();
        }

        [HttpPost, Authorize(Policy = SharedAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] Product product)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(product, product.ProductId);

                if (product.ProductId > 0)
                    await _productService.Update(product);
                else
                    await _productService.Add(product);

                return Json(product.ProductId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpPost, Authorize(Policy = SharedAuthorizationPolicy.RemarksOnlyModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> SaveRemarks([FromBody] Product product)
        {
            UpdateEntityStamps(product, product.ProductId);
            await _productService.UpdateRemarks(product);
            return Json(product.ProductId);
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var product = await _productService.GetByIdAsync(id);
            if (product == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = product.CreatedBy, dateCreated = product.DateCreated, updatedBy = product.UpdatedBy, lastUpdate = product.LastUpdate, tStamp = product.tStamp });
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> ValueMapper(string value)
        {
            var product = await this.Products.FirstOrDefaultAsync(p => p.ProductCode == value);
            return Json(product);
        }

        private IQueryable<Product> Products => _productService.QueryableList;

        private async Task<DetailPageViewModel<ProductDetailViewModel>> PrepareEditScreen(IQueryable<Product> products, int id)
        {
            var viewModel = new DetailPageViewModel<ProductDetailViewModel>();
            viewModel.Detail = await _productViewModelService.CreateViewModelForDetailScreen(id);

            if (viewModel.Detail != null)
            {
                viewModel.AddSharedSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                viewModel.CanAddRecord = await CanAddRecord();

                //hide copy and email buttons
                viewModel.CanCopyRecord = false;
                viewModel.CanEmail = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.EditScreenUrl = $"{viewModel.EditScreenUrl}/{id}";
                viewModel.SearchScreenUrl = this.Url.Action("Index");
                viewModel.Container = _dataContainer;

                //Get active patent and trademark counts
                if (User.IsInSystem(SystemType.Patent))
                {
                    viewModel.Detail.ActivePatents = await _applicationService.QueryableChildList<PatProduct>()
                                                            .Where(p => p.ProductId == id && p.Application.PatApplicationStatus.ActiveSwitch)
                                                            .Select(p => p.AppId).Distinct().CountAsync();
                }
                else if (!User.IsSystemEnabled(SystemType.Patent) && User.IsSystemEnabled(SystemType.AMS))
                {
                    viewModel.Detail.ActivePatents = await _amsProductService.QueryableList
                                                            .Where(p => p.ProductId == id && p.AMSMain.PatApplicationStatus.ActiveSwitch)
                                                            .Select(p => p.AnnID).Distinct().CountAsync();
                }
                    
                if (User.IsInSystem(SystemType.Trademark))
                {
                    viewModel.Detail.ActiveTrademarks = await _trademarkService.QueryableChildList<TmkProduct>()
                                                            .Where(p => p.ProductId == id && p.Trademark.TmkTrademarkStatus.ActiveSwitch)
                                                            .Select(p => p.TmkId).Distinct().CountAsync();
                }
                if (User.IsInSystem(SystemType.GeneralMatter))
                {
                    viewModel.Detail.ActiveGeneralMatters = await _gmProductService.QueryableList
                                                            .Where(p => p.ProductId == id && p.Matter.GMMatterStatus.ActiveSwitch)
                                                            .Select(p => p.MatId).Distinct().CountAsync();
                }                    

                ////Get top 5 countries from active patent/trademark
                //var patTmkCountries = await _applicationService.CountryApplications
                //                                            .Where(rp => rp.Products.Any(p => p.ProductId == id))
                //                                            .GroupBy(grp => new { grp.Country, grp.PatCountry.CountryName })
                //                                            .Select(c => new { Country = c.Key.Country, CountryName = c.Key.CountryName, Count = c.Count() })
                //                                            .ToListAsync();
                //patTmkCountries.AddRange(await _trademarkService.TmkTrademarks
                //                                            .Where(rp => rp.TmkProducts.Any(p => p.ProductId == id))
                //                                            .GroupBy(grp => new { grp.Country, grp.TmkCountry.CountryName })
                //                                            .Select(c => new { Country = c.Key.Country, CountryName = c.Key.CountryName, Count = c.Count() })
                //                                            .ToListAsync());
                //var topCountries = new List<ChartDTO>();
                //foreach(var item in patTmkCountries)
                //{
                //    var country = topCountries.Where(t => t.Category == item.Country).FirstOrDefault();
                //    if (country == null)
                //    {
                //        topCountries.Add(new ChartDTO() { Category = item.Country, Group = item.CountryName, Value = item.Count });
                //    }
                //    else
                //    {
                //        country.Value += item.Count;
                //    }
                //}
                //topCountries = topCountries.OrderByDescending(o => o.Value).Take(5).ToList();
                //foreach (var item in topCountries)
                //{
                //    item.Value = Math.Round(Convert.ToDecimal((double)item.Value * 100.00) / Convert.ToDecimal(topCountries.Count()), 2);
                //}

                //viewModel.Detail.TopCountries = topCountries;                
            }
            return viewModel;
        }

        private async Task<DetailPageViewModel<ProductDetailViewModel>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<ProductDetailViewModel>();
            viewModel.Detail = new ProductDetailViewModel();

            viewModel.AddSharedSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;
            return viewModel;
        }

        private async Task<bool> CanAddRecord()
        {
            return (await _authService.AuthorizeAsync(User, SharedAuthorizationPolicy.FullModify)).Succeeded;
        }

        public async Task<IActionResult> GetProductsList(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var products = this.Products;

            products = QueryHelper.BuildCriteria(products, property, text, filterType, requiredRelation).OrderBy(property);
            var list = await products.Select(p => new { ProductID = p.ProductId, ProductCode = p.ProductCode, ProductName = p.ProductName }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Products, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetProductList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(Products, request, property, text, filterType, new string[] { "ProductId", "ProductCode", "ProductName"}, requiredRelation);
        }

        public async Task<IActionResult> GetProductListForIRProductSale(int invId)
        {
            return Json(await Products.Where(p=> _applicationService.CountryApplications.Any(c=>c.InvId==invId && c.Products.Any(d=>d.ProductId==p.ProductId))).Select(c => new { Product = c.ProductName, ProductId = c.ProductId }).OrderBy(c => c.Product).ToListAsync());
        }

        public async Task<IActionResult> GetCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "", string caseNumber = "")

        {
            var sharedCountries = _productService.SharedCountries;
            //return Json(sharedCountries);
            return await GetPicklistData(sharedCountries, request, property, text, filterType, requiredRelation, false);

        }

        public async Task<IActionResult> GetDistinctSaleYearList(string property, string text, FilterType filterType)
        {
            var dataList = await _saleService.QueryableList
                                    .Select(s => new { Year = s.Yr.ToString() }).Distinct().ToListAsync();

            if (!dataList.Any(d => d.Year == DateTime.Now.Year.ToString()))
                dataList.Add(new { Year = DateTime.Now.Year.ToString() });

            return Json(dataList);
        }

        public async Task<IActionResult> GetDistinctSaleRegionList(string property, string text, FilterType filterType)
        {
            var patRegions = _patAreaService.QueryableList.Select(r => new { Area = r.Area });
            var tmkRegions = _tmkAreaService.QueryableList.Select(r => new { Area = r.Area });
            var gmRegions = _gmAreaService.QueryableList.Select(r => new { Area = r.Area });
            var regions = await patRegions.Union(tmkRegions).Union(gmRegions).Distinct().OrderBy(r => r.Area).ToListAsync();
            return Json(regions);
        }

        #region Related Product

        public async Task<IActionResult> RelatedProdcutsRead([DataSourceRequest] DataSourceRequest request, int productId)
        {
            var relatedProducts = (await _productService.GetRelatedProducts(productId));
            var result = relatedProducts.ToDataSourceResult(request);
            return Json(result);
        }

        public async Task<IActionResult> RelatedProductsUpdate([DataSourceRequest] DataSourceRequest request, int parentId, [Bind(Prefix = "updated")] IList<RelatedProduct> updated,
            [Bind(Prefix = "new")] IList<RelatedProduct> added, [Bind(Prefix = "deleted")] IList<RelatedProduct> deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            added.Each(item => item.RelProductId = parentId);
            await _productService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
            var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                  _localizer["Related product has been saved successfully."].ToString() :
                  _localizer["Related product have been saved successfully"].ToString();
            return  Ok(new { success = success });

        }

        public async Task<IActionResult> RelatedProductsDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] RelatedProduct deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deleted.RelatedId >= 0)
            {
                await _productService.UpdateChild((int)deleted.ProductId, User.GetUserName(), new List<RelatedProduct>(), new List<RelatedProduct>(), new List<RelatedProduct>() { deleted });
                return Ok(new { success = _localizer["Related case has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        #endregion

        #region Product Sale Grid
        public async Task<IActionResult> ProductSalesRead([DataSourceRequest] DataSourceRequest request, int productId)
        {
            var result = await _saleService.QueryableList.Where(ps => ps.ProductId == productId).ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> ProductSalesUpdate(int productId,
            [Bind(Prefix = "updated")] IList<ProductSale> updated,
            [Bind(Prefix = "new")] IList<ProductSale> added,
            [Bind(Prefix = "deleted")] IList<ProductSale> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var SaleIds = updated.Select(c => c.SaleId).ToArray(); 
                var oldUpdated = _saleService.QueryableList.Where(c=> SaleIds.Contains(c.SaleId)).ToList();

                await _saleService.Update(productId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Sale has been saved successfully."].ToString() :
                    _localizer["Sales have been saved successfully"].ToString();

                var patSettings = await _patSettings.GetSetting();
                if (patSettings.IsInventorRemunerationOn && (patSettings.InventorRemunerationPayOption.ToLower() == "both" || patSettings.InventorRemunerationPayOption.ToLower() == "yearly") && patSettings.IsInventorRemunerationUsingProductSalesOn)
                {
                    foreach (var update in updated)
                    {
                        update.ProductSaleBeforeUpdate = oldUpdated.First(c => c.SaleId == update.SaleId);
                    }
                    if(updated.Count()>0)
                        await _patInventorRemunerationService.SharedProductSalesUpdate((List<ProductSale>)updated, User.GetUserName());

                    if(added.Count()>0)
                        await _patInventorRemunerationService.SharedProductSalesAdd((List<ProductSale>) added, User.GetUserName());
                    foreach (var delete in deleted)
                    {
                        await _patInventorRemunerationService.SharedProductSalesDelete(delete);
                    }
                }

                return Ok(new { success = success });
            }
            return Ok();
        }

        public async Task<IActionResult> ProductSalesDelete([Bind(Prefix = "deleted")] ProductSale deleted)
        {
            if (deleted.SaleId >= 0)
            {
                await _saleService.Update(deleted.ProductId, User.GetUserName(), new List<ProductSale>(), new List<ProductSale>(), new List<ProductSale>() { deleted });
                var patSettings = await _patSettings.GetSetting();
                if ((patSettings.InventorRemunerationPayOption.ToLower() == "both" || patSettings.InventorRemunerationPayOption.ToLower() == "yearly") && patSettings.IsInventorRemunerationUsingProductSalesOn)
                {
                    await _patInventorRemunerationService.SharedProductSalesDelete(deleted);
                }
                return Ok(new { success = _localizer["Sale has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        #endregion

        #region Patent, Trademark, and General Matter tab
        public async Task<IActionResult> RelatedPatentsRead([DataSourceRequest] DataSourceRequest request, string product)
        {

            var relatedPatents = await _applicationService.CountryApplications
                                 .Where(rp => rp.Products.Any(p => p.Product.ProductCode == product))
                                 .Select(rp => new ProductPatentViewModel
                                 {
                                     AppId = rp.AppId,
                                     RelatedPatCaseNumber = rp.CaseNumber,
                                     RelatedPatCountry = rp.Country,
                                     RelatedPatSubCase = rp.SubCase ?? "",
                                     RelatedPatCaseType = rp.CaseType,
                                     RelatedPatStatus = rp.ApplicationStatus,
                                     AppTitle = rp.AppTitle ?? "",
                                     RelatedPatAppNumber = rp.AppNumber ?? "",
                                     PatNumber = rp.PatNumber ?? "",                                     
                                     ExpDate = rp.ExpDate                                                                     
                                 }).ToListAsync();           
            return Json(relatedPatents.ToDataSourceResult(request));
        }

        public async Task<IActionResult> RelatedTrademarksRead([DataSourceRequest] DataSourceRequest request, string product)
        {
            var relatedTrademarks = await _trademarkService.TmkTrademarks
                                 .Where(rt => rt.TmkProducts.Any(p => p.Product.ProductCode == product))
                                 .Select(rt => new ProductTrademarkViewModel
                                 {
                                     TmkId = rt.TmkId,
                                     RelatedTmkCaseNumber = rt.CaseNumber,
                                     RelatedTmkCountry = rt.Country,
                                     RelatedTmkSubCase = rt.SubCase ?? "",
                                     RelatedTmkCaseType = rt.CaseType,
                                     RelatedTmkStatus = rt.TrademarkStatus,
                                     TrademarkName = rt.TrademarkName,
                                     RelatedTmkAppNumber = rt.AppNumber ?? "",
                                     RegNumber = rt.RegNumber ?? "",
                                     NextRenewalDate = rt.NextRenewalDate                                     
                                 }).ToListAsync();  
            return Json(relatedTrademarks.ToDataSourceResult(request));
        }

        public async Task<IActionResult> RelatedGeneralMattersRead([DataSourceRequest] DataSourceRequest request, string product)
        {

            var relatedGeneralMatters = await _gmMatterService.QueryableList
                                 .Where(rp => rp.GMProducts.Any(p => p.Product.ProductCode == product))
                                 .Select(rp => new ProductGeneralMatterViewModel
                                 {
                                     MatId = rp.MatId,
                                     RelatedGMCaseNumber = rp.CaseNumber,
                                     RelatedGMCountry = string.Join(", ", rp.Countries.Select(ctry => ctry.Country)),
                                     RelatedGMSubCase = rp.SubCase ?? "",
                                     MatterType = rp.MatterType,
                                     RelatedGMStatus = rp.MatterStatus,
                                     MatterTitle = rp.MatterTitle ?? "",
                                     EffectiveOpenDate = rp.EffectiveOpenDate,
                                     TerminationEndDate = rp.TerminationEndDate                                                                        
                                 }).ToListAsync();      
            return Json(relatedGeneralMatters.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GetRelatedSearchData(string property, string text, FilterType filterType, string systemType, string productCode, string requiredRelation = "")
        {
            if (systemType == SystemType.Patent)
            {
                var relatedPatList = await _applicationService.CountryApplications
                                                .Where(rp => rp.Products.Any(p => p.Product.ProductCode == productCode))
                                                .ProjectTo<CountryApplicationSearchResultViewModel>().ToListAsync();
                var list = QueryHelper.BuildCriteria(relatedPatList.AsQueryable(), property, text, filterType, requiredRelation);
                var propertyExpression = ExpressionHelper.GetStringPropertyExpression<CountryApplicationSearchResultViewModel>(property);
                var result = list.GroupBy(propertyExpression).Select(x => x.First()).OrderBy(property).ToList(); //distinct not working
                return Json(result);
            }
            else if (systemType == SystemType.Trademark)
            {
                var relatedTmkList = await _trademarkService.TmkTrademarks
                                                .Where(rp => rp.TmkProducts.Any(p => p.Product.ProductCode == productCode))
                                                .ProjectTo<TmkTrademarkSearchResultViewModel>().ToListAsync();
                var list = QueryHelper.BuildCriteria(relatedTmkList.AsQueryable(), property, text, filterType, requiredRelation);
                var propertyExpression = ExpressionHelper.GetStringPropertyExpression<TmkTrademarkSearchResultViewModel>(property);
                var result = list.GroupBy(propertyExpression).Select(x => x.First()).OrderBy(property).ToList(); //distinct not working
                return Json(result);
            }
            else if (systemType == SystemType.GeneralMatter)
            {
                var relatedTmkList = await _gmMatterService.QueryableList
                                                .Where(rp => rp.GMProducts.Any(p => p.Product.ProductCode == productCode))
                                                .ProjectTo<GMMatterSearchResultViewModel>().ToListAsync();
                var list = QueryHelper.BuildCriteria(relatedTmkList.AsQueryable(), property, text, filterType, requiredRelation);
                var propertyExpression = ExpressionHelper.GetStringPropertyExpression<GMMatterSearchResultViewModel>(property);
                var result = list.GroupBy(propertyExpression).Select(x => x.First()).OrderBy(property).ToList(); //distinct not working
                return Json(result);
            }
            return null;
        }
        #endregion

        #region Widgets
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> GetSaleChart(int productId)
        {
            //Get trend of product sales for the past year(s)
            var SalesChart = _saleService.QueryableList
                                                        .Where(ps => ps.ProductId == productId)
                                                        .Select(d => new
                                                        {
                                                            d.Yr,
                                                            d.CurrencyType,
                                                            d.Q1,
                                                            d.Q2,
                                                            d.Q3,
                                                            d.Q4
                                                        })
                                                        .AsEnumerable()
                                                        .SelectMany(s => new List<ChartDTO>()
                                                        {
                                                                new ChartDTO()
                                                                {
                                                                    Category = _localizer["Q1"],
                                                                    Value = s.Q1,
                                                                    Group = string.Format("{0}-{1}",s.Yr.ToString(), s.CurrencyType)
                                                                },
                                                                new ChartDTO()
                                                                {
                                                                    Category = _localizer["Q2"],
                                                                    Value = s.Q2,
                                                                    Group = string.Format("{0}-{1}",s.Yr.ToString(), s.CurrencyType)
                                                                },
                                                                new ChartDTO()
                                                                {
                                                                    Category = _localizer["Q3"],
                                                                    Value = s.Q3,
                                                                    Group = string.Format("{0}-{1}",s.Yr.ToString(), s.CurrencyType)
                                                                },
                                                                new ChartDTO()
                                                                {
                                                                    Category = _localizer["Q4"],
                                                                    Value = s.Q4,
                                                                    Group = string.Format("{0}-{1}",s.Yr.ToString(), s.CurrencyType)
                                                                }
                                                        })
                                                        .GroupBy(grp => new { Year = grp.Group, Quarter = grp.Category })
                                                        .Select(s => new ChartDTO()
                                                        {
                                                            Category = s.Key.Quarter,
                                                            Value = s.Sum(sale => sale.Value),
                                                            Group = s.Key.Year
                                                        })
                                                        .ToList();
            return Json(SalesChart);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> GetTopCountriesMap(int productId)
        {
            //Get top 5 countries from active ams standalone OR patent/trademark/generalmatter
            var countries = new List<WorldwideCoverageViewModel>();

            if (User.IsInSystem(SystemType.Patent))
            {
                countries.AddRange(await _applicationService.CountryApplications
                                                        .Where(rp => rp.Products.Any(p => p.ProductId == productId) && rp.PatApplicationStatus.ActiveSwitch)
                                                        .GroupBy(grp => new {
                                                            Longitude = (double?)grp.PatCountry.Longitude,
                                                            Latitude = (double?)grp.PatCountry.Latitude,
                                                            grp.Country,
                                                            grp.PatCountry.CountryName
                                                        })
                                                        .Select(c => new WorldwideCoverageViewModel()
                                                        {
                                                            Longitude = (double)(c.Key.Longitude == null ? 0 : c.Key.Longitude),
                                                            Latitude = (double)(c.Key.Latitude == null ? 0 : c.Key.Latitude),
                                                            Country = c.Key.Country,
                                                            CountryName = c.Key.CountryName,
                                                            Value = c.Count()
                                                        }).ToListAsync());
            }
            else if (!User.IsSystemEnabled(SystemType.Patent) && User.IsSystemEnabled(SystemType.AMS))
            {
                countries.AddRange(await _amsMainService.QueryableList
                                                        .Where(rp => rp.AMSProducts.Any(p => p.ProductId == productId) && rp.PatApplicationStatus.ActiveSwitch)
                                                        .GroupBy(grp => new {
                                                            Longitude = (double?)grp.PatCountry.Longitude,
                                                            Latitude = (double?)grp.PatCountry.Latitude,
                                                            grp.Country,
                                                            grp.PatCountry.CountryName
                                                        })
                                                        .Select(c => new WorldwideCoverageViewModel()
                                                        {
                                                            Longitude = (double)(c.Key.Longitude == null ? 0 : c.Key.Longitude),
                                                            Latitude = (double)(c.Key.Latitude == null ? 0 : c.Key.Latitude),
                                                            Country = c.Key.Country,
                                                            CountryName = c.Key.CountryName,
                                                            Value = c.Count()
                                                        }).ToListAsync());
            }
            //var countries = await _applicationService.CountryApplications
            //                                            .Where(rp => rp.Products.Any(p => p.ProductId == productId) && rp.PatApplicationStatus.ActiveSwitch)
            //                                            .GroupBy(grp => new { 
            //                                                Longitude = (double?)grp.PatCountry.Longitude, 
            //                                                Latitude = (double?)grp.PatCountry.Latitude, 
            //                                                grp.Country, 
            //                                                grp.PatCountry.CountryName })
            //                                            .Select(c => new WorldwideCoverageViewModel() 
            //                                            {
            //                                                Longitude = (double)(c.Key.Longitude == null ? 0 : c.Key.Longitude),
            //                                                Latitude = (double)(c.Key.Latitude == null ? 0 : c.Key.Latitude),
            //                                                Country = c.Key.Country, 
            //                                                CountryName = c.Key.CountryName, 
            //                                                Value = c.Count() 
            //                                            }).ToListAsync();

            if (User.IsInSystem(SystemType.Trademark))
            {
                countries.AddRange(await _trademarkService.TmkTrademarks
                                                        .Where(rp => rp.TmkProducts.Any(p => p.ProductId == productId) && rp.TmkTrademarkStatus.ActiveSwitch)
                                                        .GroupBy(grp => new {
                                                            Longitude = (double?)grp.TmkCountry.Longitude,
                                                            Latitude = (double?)grp.TmkCountry.Latitude,
                                                            grp.Country,
                                                            grp.TmkCountry.CountryName
                                                        })
                                                        .Select(c => new WorldwideCoverageViewModel()
                                                        {
                                                            Longitude = (double)(c.Key.Longitude == null ? 0 : c.Key.Longitude),
                                                            Latitude = (double)(c.Key.Latitude == null ? 0 : c.Key.Latitude),
                                                            Country = c.Key.Country,
                                                            CountryName = c.Key.CountryName,
                                                            Value = c.Count()
                                                        }).ToListAsync());
            }

            if (User.IsInSystem(SystemType.GeneralMatter))
            {
                var matIds = await _gmMatterService.QueryableList
                                                        .Where(rp => rp.GMProducts.Any(p => p.ProductId == productId) && rp.GMMatterStatus.ActiveSwitch)
                                                        .Select(gm => gm.MatId)
                                                        .ToListAsync();
                if (matIds.Count > 0)
                {
                    countries.AddRange(await _gmCountryService.QueryableList
                                                            .Where(gm => matIds.Contains(gm.MatId))
                                                            .GroupBy(grp => new {
                                                                Longitude = (double?)grp.GMCountry.Longitude,
                                                                Latitude = (double?)grp.GMCountry.Latitude,
                                                                grp.Country,
                                                                grp.GMCountry.CountryName
                                                            })
                                                            .Select(c => new WorldwideCoverageViewModel()
                                                            {
                                                                Longitude = (double)(c.Key.Longitude == null ? 0 : c.Key.Longitude),
                                                                Latitude = (double)(c.Key.Latitude == null ? 0 : c.Key.Latitude),
                                                                Country = c.Key.Country,
                                                                CountryName = c.Key.CountryName,
                                                                Value = c.Count()
                                                            }).ToListAsync());
                }
            }
                   

            var topCountries = new List<WorldwideCoverageViewModel>();
            foreach (var item in countries)
            {
                var country = topCountries.Where(t => t.Country == item.Country).FirstOrDefault();
                if (country == null)
                {
                    topCountries.Add(new WorldwideCoverageViewModel() 
                    { 
                        Longitude = item.Longitude, 
                        Latitude = item.Latitude, 
                        Country = item.Country, 
                        CountryName = item.CountryName, 
                        Value = item.Value,
                        Location = new decimal[] { (decimal)item.Latitude, (decimal)item.Longitude }
                    });
                }
                else
                {
                    country.Value += item.Value;
                }
            }
            //topCountries = topCountries.OrderByDescending(o => o.Value).Take(5).ToList();
                        
            return Json(topCountries);
        }
        #endregion

    }
}