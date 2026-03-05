using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Core.Entities.DMS;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Models.PageViewModels;
using R10.Web.Extensions;
using R10.Web.Areas.Shared.ViewModels;
using Kendo.Mvc.UI;
using R10.Web.Extensions.ActionResults;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Web.Areas.DMS.ViewModels;
using Microsoft.EntityFrameworkCore;
using R10.Core;
using R10.Core.Exceptions;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using R10.Core.DTOs;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using R10.Web.Helpers;
using Microsoft.AspNetCore.Mvc.Rendering;
using Newtonsoft.Json;

namespace R10.Web.Areas.DMS.Controllers.Review
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
    public class ValuationMatrixController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IViewModelService<DMSValuationMatrix> _valuationMatrixViewModelService;
        private readonly IDMSValuationMatrixService _valuationMatrixService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IReportService _reportService;
        private readonly IAsyncRepository<DMSValuation> _dmsValuationRepository;

        private readonly string _dataContainer = "valuationMatrixDetail";

        public ValuationMatrixController(
            IAuthorizationService authService,
            IDMSValuationMatrixService valuationMatrixService,
            IViewModelService<DMSValuationMatrix> valuationMatrixViewModelService,
            IReportService reportService,
            IStringLocalizer<SharedResource> localizer,
            IAsyncRepository<DMSValuation> dmsValuationRepository
            )
        {
            _authService = authService;
            _valuationMatrixService = valuationMatrixService;
            _valuationMatrixViewModelService = valuationMatrixViewModelService;
            _localizer = localizer;
            _reportService = reportService;
            _dmsValuationRepository = dmsValuationRepository;
        }

        protected IQueryable<DMSValuationMatrix> DMSValuationMatrices => _valuationMatrixService.DMSValuationMatrices;

        public async Task<IActionResult> Index()
        {
            var model = new PageViewModel()
            {
                Page = PageType.Search,
                PageId = "valuationMatrixSearch",
                Title = _localizer["Valuation Matrix Search"].ToString(),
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
                PageId = "valuationMatrixSearchResults",
                Title = _localizer["Valuation Matrix Search Results"].ToString(),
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
                var valuationMatrices = this.DMSValuationMatrices;
                if (mainSearchFilters.Count > 0)
                {
                    valuationMatrices = AddRelatedDataCriteria(valuationMatrices, mainSearchFilters);
                    valuationMatrices = _valuationMatrixViewModelService.AddCriteria(valuationMatrices, mainSearchFilters);
                }

                var result = await CreateViewModelForGrid(request, valuationMatrices);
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
                Title = _localizer["Valuation Matrix Detail"].ToString(),
                RecordId = detail.ValId,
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

        private async Task<DetailPageViewModel<DMSValuationMatrix>> PrepareEditScreen(int id)
        {
            var viewModel = new DetailPageViewModel<DMSValuationMatrix>
            {
                Detail = await GetById(id)
            };

            if (viewModel.Detail != null)
            {
                viewModel.AddDMSSecurityPolicies();
                await viewModel.ApplyDetailPagePermission(User, _authService);

                //hide print and email buttons
                viewModel.CanEmail = false;
                viewModel.CanPrintRecord = false;

                this.AddDefaultNavigationUrls(viewModel);

                viewModel.Container = _dataContainer;

                viewModel.CopyScreenUrl = $"{viewModel.CopyScreenUrl}/{id}";
                viewModel.EditScreenUrl = Url.Action("Detail", new { id = id });
                viewModel.SearchScreenUrl = Url.Action("Index");

                viewModel.Detail.CanEditRatingSystem = !(await _dmsValuationRepository.QueryableList.AsNoTracking().AnyAsync(d => d.ValId == id));
            }
            return viewModel;
        }

        //[HttpGet]
        //public IActionResult Print()
        //{
        //    ViewBag.Url = Url.Action("Print");
        //    ViewBag.DownloadName = "Clearance ValuationMatrix Print Screen";
        //    return View();
        //}

        //[HttpPost]
        //public IActionResult Print([FromBody] TmcCountryLawPrintViewModel TmcCountryLawPrintModel)
        //{
        //    if (ModelState.IsValid)
        //    {
        //        return _reportService.GetReport(TmcCountryLawPrintModel, ReportType.TmcCountryLawPrintScreen).Result;
        //    }

        //    return BadRequest("Unhandled error.");
        //}

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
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
                Title = _localizer[$"New Valuation Matrix"].ToString(),
                RecordId = detail.ValId,
                PagePermission = page,
                Data = detail,
                FromSearch = fromSearch
            };

            return PartialView("Index", model);
        }

        private async Task<DetailPageViewModel<DMSValuationMatrix>> PrepareAddScreen()
        {
            var viewModel = new DetailPageViewModel<DMSValuationMatrix>
            {
                Detail = new DMSValuationMatrix()
            };

            viewModel.AddDMSSecurityPolicies();
            await viewModel.ApplyDetailPagePermission(User, _authService);

            this.AddDefaultNavigationUrls(viewModel);
            viewModel.Container = _dataContainer;

            viewModel.Detail.RatingSystem = "Null";
            viewModel.Detail.CanEditRatingSystem = true;

            return viewModel;
        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.CanDelete)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Delete(int id, string tStamp)
        {
            var valuationMatrix = _valuationMatrixService.DMSValuationMatrices.FirstOrDefault(c => c.ValId == id && c.tStamp == Convert.FromBase64String(tStamp));
            if (valuationMatrix != null)
            {
                await _valuationMatrixService.DeleteValuationMatrix(valuationMatrix);
                return Ok();
            }
            else
                return BadRequest(_localizer["Unable to perform operation because the record is no longer on file or has been modified by another user."]);

        }

        [HttpPost, Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save([FromBody] DMSValuationMatrix valuationMatrix)
        {
            if (ModelState.IsValid)
            {
                UpdateEntityStamps(valuationMatrix, valuationMatrix.ValId);

                if (valuationMatrix.ValId > 0)
                {
                    await _valuationMatrixService.UpdateValuationMatrix(valuationMatrix);
                }                    
                else
                {
                    await _valuationMatrixService.AddValuationMatrix(valuationMatrix);
                    if (!string.IsNullOrEmpty(valuationMatrix.CopyOptions))
                    {
                        var copyOptions = JsonConvert.DeserializeObject<DMSValuationMatrixCopyViewModel>(valuationMatrix.CopyOptions);
                        var userName = User.GetUserName();
                        await _valuationMatrixService.CopyValuationMatrix(copyOptions.CopyValId, valuationMatrix.ValId, userName,
                            copyOptions.CopyRating);
                    }
                }
                    

                return Json(valuationMatrix.ValId);
            }
            else
            {
                return new JsonBadRequest(new { errors = ModelState.Errors() });
            }
        }

        [HttpGet()]
        public async Task<IActionResult> Copy(int id)
        {
            var valuationMatrix = await GetById(id);

            var viewModel = new DMSValuationMatrixCopyViewModel
            {
                CopyValId = id,
                CopyCategory = valuationMatrix.Category,
                CopyRatingSystem = valuationMatrix.RatingSystem,
                CopyRating = true
            };

            return PartialView("_Copy", viewModel);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> EditCopied([FromBody] DMSValuationMatrixCopyViewModel copy)
        {
            if (!ModelState.IsValid) return new JsonBadRequest(new { errors = ModelState.Errors() });

            var valuationMatrix = await GetById(copy.CopyValId); //make sure that user has permission to this record
            if (valuationMatrix == null)
                return BadRequest();

            TempData["CopyOptions"] = JsonConvert.SerializeObject(copy);
            return RedirectToAction("Add");

        }

        private async Task ExtractCopyParams(DetailPageViewModel<DMSValuationMatrix> page)
        {
            var copyOptionsString = TempData["CopyOptions"].ToString();
            ViewBag.CopyOptions = copyOptionsString;
            var copyOptions = JsonConvert.DeserializeObject<DMSValuationMatrixCopyViewModel>(copyOptionsString);

            var source = await GetById(copyOptions.CopyValId);

            page.Detail = new DMSValuationMatrix();
            page.Detail.ValId = 0;
            page.Detail.Category = copyOptions.CopyCategory;
            page.Detail.RatingSystem = copyOptions.CopyRatingSystem;

            page.Detail.CanEditRatingSystem = true;
        }

        private async Task<DMSValuationMatrix> GetById(int id)
        {
            var detail = await _valuationMatrixService.DMSValuationMatrices.FirstOrDefaultAsync(c => c.ValId == id);
            return detail;
        }

        public async Task<IActionResult> GetRecordStamps(int id)
        {
            var valuationMatrix = await GetById(id);
            if (valuationMatrix == null)
                return new NoRecordFoundResult();

            return ViewComponent("RecordStamps", new { createdBy = valuationMatrix.CreatedBy, dateCreated = valuationMatrix.DateCreated, updatedBy = valuationMatrix.UpdatedBy, lastUpdate = valuationMatrix.LastUpdate, tStamp = valuationMatrix.tStamp });
        }

        private async Task<bool> CanAddRecord()
        {
            return (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded;
        }

        private IQueryable<DMSValuationMatrix> AddRelatedDataCriteria(IQueryable<DMSValuationMatrix> valuationMatrices, List<QueryFilterViewModel> mainSearchFilters)
        {
            var rating = mainSearchFilters.FirstOrDefault(f => f.Property == "Rating");
            if (rating != null)
            {
                valuationMatrices = valuationMatrices.Where(m => m.DMSValuationMatrixRates.Any(r => r.Rating == rating.Value));
                mainSearchFilters.Remove(rating);
            }

            //var weight = mainSearchFilters.FirstOrDefault(f => f.Property == "Weight");
            //if (weight != null)
            //{
            //    valuationMatrices = valuationMatrices.Where(m => m.DMSValuationMatrixRates.Any(r => r.Weight == weight.Value));
            //    mainSearchFilters.Remove(weight);
            //}

            return valuationMatrices;
        }

        private async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<DMSValuationMatrix> valuationMatrixs)
        {            
            if (request.Sorts != null && request.Sorts.Any())
                valuationMatrixs = valuationMatrixs.ApplySorting(request.Sorts);
            else
                valuationMatrixs = valuationMatrixs.OrderBy(c => c.Category);

            var ids = valuationMatrixs.Select(c => c.ValId).ToArray();

            return new CPiDataSourceResult()
            {
                Data = await valuationMatrixs.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }       

        public async Task<IActionResult> UpdateRecordStamps(int id)
        {
            var valuationMatrix = await GetById(id);
            if (valuationMatrix != null)
            {
                valuationMatrix.UpdatedBy = User.GetUserName();
                valuationMatrix.LastUpdate = DateTime.Now;
                await _valuationMatrixService.UpdateValuationMatrix(valuationMatrix);
            }

            return Ok();
        }


        #region ValuationMatrixRate

        public async Task<IActionResult> RateRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var rateList = await _valuationMatrixService.DMSValuationMatrixRates.Where(t => t.ValId == parentId).OrderBy(t => t.OrderOfEntry).ToListAsync();        
            var ratingSystem = await _valuationMatrixService.DMSValuationMatrixRates.Where(t => t.ValId == parentId).Select(t => t.DMSValuationMatrix.RatingSystem).FirstOrDefaultAsync();

            var usedRateIds = _dmsValuationRepository.QueryableList.AsNoTracking()
                                                .Select(d => new { d.RateId, d.Weight })
                                                .AsEnumerable()
                                                .Where(d => rateList.Any(r => r.RateId == d.RateId))
                                                .Select(d => new { d.RateId, d.Weight }).ToList();

            foreach (var item in rateList)
            {
                item.RatingSystem = ratingSystem;
                item.CanEditWeight = !(usedRateIds.Any(d => d.RateId == item.RateId && !string.IsNullOrEmpty(d.Weight)));
                item.CanDelete = !(usedRateIds.Any(d => d.RateId == item.RateId));
            }

            return Json(rateList.ToDataSourceResult(request));
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RateUpdate([DataSourceRequest] DataSourceRequest request, int parentId,
            [Bind(Prefix = "updated")] IList<DMSValuationMatrixRate> updated,
            [Bind(Prefix = "new")] IList<DMSValuationMatrixRate> added,
            [Bind(Prefix = "deleted")] IList<DMSValuationMatrixRate> deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            foreach (var item in updated)
            {
                UpdateEntityStamps(item, item.RateId);
                //item.Weight = item.Weight ?? "";
                if (!string.IsNullOrEmpty(item.WeightMin)) item.WeightMin = item.WeightMin.ToUpper();
                if (!string.IsNullOrEmpty(item.WeightMax)) item.WeightMax = item.WeightMax.ToUpper();
            }
            foreach (var item in added)
            {
                UpdateEntityStamps(item, item.RateId);
                //item.Weight = item.Weight ?? "";
                if (!string.IsNullOrEmpty(item.WeightMin)) item.WeightMin = item.WeightMin.ToUpper();
                if (!string.IsNullOrEmpty(item.WeightMax)) item.WeightMax = item.WeightMax.ToUpper();
            }

            added.Each(a => a.ValId = parentId);

            await _valuationMatrixService.UpdateChild(parentId, User.GetUserName(), updated, added, deleted);
            return Ok();
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RateDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] DMSValuationMatrixRate deleted)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            if (deleted.RateId > 0)
            {
                UpdateEntityStamps(deleted, deleted.RateId);
                await _valuationMatrixService.DeleteValuationMatrixRate(deleted.ValId, User.GetUserName(), new List<DMSValuationMatrixRate>() { deleted });
            }
            return Ok();
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RateReorder(int id, int newIndex)
        {
            await _valuationMatrixService.ReorderValuationMatrixRate(id, User.GetUserName(), newIndex);

            return Ok(new { success = _localizer["Valuation Matrix Rate has been updated successfully."].ToString() });
        }
        #endregion

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_valuationMatrixService.DMSValuationMatrices, request, property, text, filterType, requiredRelation);
        }

        public async Task<IActionResult> GetValuationMatrixRates(string property, string text, FilterType filterType)
        {            
            var result = await QueryHelper.GetPicklistDataAsync(_valuationMatrixService.DMSValuationMatrixRates, property, text, filterType);
            return Json(result);
        }

        public IActionResult GetRatingSystemData()
        {
            var ratingSystems = new List<SelectListItem>
            {
                new SelectListItem
                {
                    Text = "",
                    Value = null
                },
                new SelectListItem
                {
                    Text = "Letters",
                    Value = "Letters"
                },
                new SelectListItem
                {
                    Text = "Numeric",
                    Value = "Numeric"
                },
                new SelectListItem
                {
                    Text = "Numeric Range",
                    Value = "Numeric Range"
                }
                //"Letters",
                //"Null",
                //"Numeric",
                //"Numeric Range"
            };
            return Json(ratingSystems);
        }
    }
}