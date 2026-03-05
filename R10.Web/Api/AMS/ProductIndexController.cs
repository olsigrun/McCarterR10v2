using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Security.Claims;
using System.Threading;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Cors;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.DTOs;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Filters;
using R10.Web.Helpers;
using R10.Web.Security;
using static R10.Web.Areas.AMS.Helpers.Delegates;
using OpenIddict.Validation.AspNetCore;

namespace R10.Web.Api.AMS
{
    [Route("api/ams/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = AMSAuthorizationPolicy.RegularUser)]
    //TODO: ENABLE CORS?
    //[EnableCors("CorsPolicy")]
    public class ProductIndexController : Controller
    {
        private readonly IChildEntityService<AMSMain, AMSProduct> _amsProductService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly ClaimsPrincipal _user;

        public ProductIndexController(IChildEntityService<AMSMain, AMSProduct> amsProductService, ISystemSettings<AMSSetting> amsSettings, ClaimsPrincipal user)
        {
            _amsProductService = amsProductService;
            _amsSettings = amsSettings;
            _user = user;
        }

        [HttpGet]
        //TODO: USE List<QueryFilterViewModel> FOR CRITERIA TO REUSE AMSDueModelService.AddCriteria ?
        public async Task<IActionResult> Get(AMSProductIndexReportCriteriaViewModel criteria) //USE VIEWMODEL AS PARAMETER
        {
            var amsSettings = await _amsSettings.GetSetting();

            //SAMPLE DATE FILTER
            var products = _amsProductService.QueryableList;

            //SOME FIELDS ARE PULLED FROM INVENTION OR COUNTRY APPLICATION TABLES IF AMS IS INTEGRATED WITH PATENT
            //SOME FIELDS LIKE CLIENTREF ARE BASED ON TBLPUBOPTIONS SETTINGS
            //CHECK AutoMapperAMSProfileConfig AND AutoMapperAMSWithPatentProfileConfig FOR REFERENCE
            if (!string.IsNullOrEmpty(criteria.Product))
                products = products.Where(d => EF.Functions.Like(d.Product.ProductName, criteria.Product));
            if (!string.IsNullOrEmpty(criteria.Products))
                products = products.Where(d => EF.Functions.Like(criteria.Products, "%|" + d.Product.ProductName + "|%"));

            if (!string.IsNullOrEmpty(criteria.RespOffice))
                products = products.Where(d => EF.Functions.Like(d.AMSMain.CPIClientCode, criteria.RespOffice));
            if (!string.IsNullOrEmpty(criteria.RespOffices))
                products = products.Where(d => EF.Functions.Like(criteria.RespOffices, "%|" + d.AMSMain.CPIClientCode + "|%"));

            if (!string.IsNullOrEmpty(criteria.Client))
                products = products.Where(d => EF.Functions.Like(d.AMSMain.CPIClient, criteria.Client));
            if (!string.IsNullOrEmpty(criteria.Clients))
                products = products.Where(d => EF.Functions.Like(criteria.Clients, "%|" + d.AMSMain.CPIClient + "|%"));
            if (!string.IsNullOrEmpty(criteria.ClientName))
                products = products.Where(d => d.AMSMain.Client != null && EF.Functions.Like(d.AMSMain.Client.ClientName, criteria.ClientName));
            if (!string.IsNullOrEmpty(criteria.ClientNames))
                products = products.Where(d => d.AMSMain.Client != null && EF.Functions.Like(criteria.ClientNames, "%|" + d.AMSMain.Client.ClientName + "|%"));
            if (!string.IsNullOrEmpty(criteria.Attorney))
                products = products.Where(d => EF.Functions.Like(d.AMSMain.CPIAttorney, criteria.Attorney));
            if (!string.IsNullOrEmpty(criteria.Attorneys))
                products = products.Where(d => EF.Functions.Like(criteria.Attorneys, "%|" + d.AMSMain.CPIAttorney + "|%"));
            if (!string.IsNullOrEmpty(criteria.AttorneyName))
                products = products.Where(d => d.AMSMain.Attorney != null && EF.Functions.Like(d.AMSMain.Attorney.AttorneyName, criteria.Attorney));
            if (!string.IsNullOrEmpty(criteria.AttorneyNames))
                products = products.Where(d => d.AMSMain.Attorney != null && EF.Functions.Like(criteria.Attorneys, "%|" + d.AMSMain.Attorney.AttorneyName + "|%"));

            var data = await products.ProjectTo<AMSProductIndexReportViewModel>().ToListAsync();

            return Ok(data);
        }
    }
}
