using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Controllers
{

    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.CanAccessSystem)]
    public class PatentController : Microsoft.AspNetCore.Mvc.Controller
    {
        protected readonly ICountryApplicationService _countryApplicationService;
        private readonly ICountryApplicationViewModelService _applicationViewModelService;
        protected readonly IChildEntityService<AMSMain, AMSProduct> _amsProductService;
        protected readonly IChildEntityService<AMSMain, AMSLicensee> _amsLicenseeService;

        public PatentController(
            ICountryApplicationService countryApplicationService,
            ICountryApplicationViewModelService appViewModelService,
            IChildEntityService<AMSMain, AMSProduct> amsProductService,
            IChildEntityService<AMSMain, AMSLicensee> amsLicenseeService)
        {
            _countryApplicationService = countryApplicationService;
            _applicationViewModelService = appViewModelService;
            _amsProductService = amsProductService;
            _amsLicenseeService = amsLicenseeService;
        }

        public async Task<IActionResult> ProductsRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = new List<ProductLatestTopSaleViewModel>();
            if (User.IsAMSIntegrated())
                result = await _countryApplicationService.QueryableChildList<PatProduct>().Where(a => a.AppId == parentId).ProjectTo<ProductLatestTopSaleViewModel>().ToListAsync();
            else
                result = await _amsProductService.QueryableList.Where(a => a.AnnID == parentId).ProjectTo<ProductLatestTopSaleViewModel>().ToListAsync();

            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> LicenseesRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var result = new List<LicenseeViewModel>();
            if (User.IsAMSIntegrated())
                result = await _countryApplicationService.QueryableChildList<PatLicensee>().Where(a => a.AppId == parentId).ProjectTo<LicenseeViewModel>().ToListAsync();
            else
                result = await _amsLicenseeService.QueryableList.Where(a => a.AnnID == parentId).ProjectTo<LicenseeViewModel>().ToListAsync();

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
