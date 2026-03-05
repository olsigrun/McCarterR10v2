using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Interfaces;
using R10.Web.Security;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.Controllers
{

    [Area("ForeignFiling"), Authorize(Policy = ForeignFilingAuthorizationPolicy.CanAccessSystem)]
    public class PatentController : Microsoft.AspNetCore.Mvc.Controller
    {
        protected readonly ICountryApplicationService _countryApplicationService;
        private readonly ICountryApplicationViewModelService _applicationViewModelService;

        public PatentController(
            ICountryApplicationService countryApplicationService,
            ICountryApplicationViewModelService appViewModelService)
        {
            _countryApplicationService = countryApplicationService;
            _applicationViewModelService = appViewModelService;
        }

        public async Task<IActionResult> ProductsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _countryApplicationService.QueryableChildList<PatProduct>().Where(a => a.AppId == parentId).ProjectTo<ProductLatestTopSaleViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> LicenseesRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = await _countryApplicationService.QueryableChildList<PatLicensee>().Where(a => a.AppId == parentId).ProjectTo<LicenseeViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GetPatentScore(int parentId)
        {
            var viewModel = new PatentScoreViewModel();
            var patScores = await _applicationViewModelService.GetPatentScores(parentId);
            viewModel.PatScores = patScores;
            viewModel.AverageRating = patScores.Average(s => s.Score);
            return PartialView("_PatentScore", viewModel);
        }
    }
}
