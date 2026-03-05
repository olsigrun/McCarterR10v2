using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Security.Claims;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Cors;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Validation.AspNetCore;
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
using R10.Web.Security;
using static R10.Web.Areas.AMS.Helpers.Delegates;

namespace R10.Web.Api.AMS
{
    [Route("api/ams/[controller]")]
    [ServiceFilter(typeof(RequestHeaderFilter))]
    [Authorize(AuthenticationSchemes = OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme, Policy = AMSAuthorizationPolicy.RegularUser)]
    //TODO: ENABLE CORS?
    //[EnableCors("CorsPolicy")]
    public class PaymentConfirmationController : Microsoft.AspNetCore.Mvc.Controller
    {
        private readonly IAMSDueService _amsDueService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly ClaimsPrincipal _user;

        public PaymentConfirmationController(IAMSDueService amsDueService, ISystemSettings<AMSSetting> amsSettings, ClaimsPrincipal user)
        {
            _amsDueService = amsDueService;
            _amsSettings = amsSettings;
            _user = user;
        }

        [HttpGet]
        //TODO: USE List<QueryFilterViewModel> FOR CRITERIA TO REUSE AMSDueModelService.AddCriteria ?
        public async Task<IActionResult> Get(AMSPaymentConfirmationReportCriteriaViewModel criteria) //USE VIEWMODEL AS PARAMETER
        {
            var amsSettings = await _amsSettings.GetSetting();

            //VALIDATE ModelState
            //if (criteria.FromDate == null || criteria.ToDate == null)
            //    return BadRequest(); //RETURN ModelState.Errors()

            //SAMPLE DATE FILTER
            var annuities = _amsDueService.ProjectionList.Where(d => d.AnnuityDueDate >= criteria.FromDate && d.AnnuityDueDate <= criteria.ToDate);

            //SOME FIELDS ARE PULLED FROM INVENTION OR COUNTRY APPLICATION TABLES IF AMS IS INTEGRATED WITH PATENT
            //SOME FIELDS LIKE CLIENTREF ARE BASED ON TBLPUBOPTIONS SETTINGS
            //CHECK AutoMapperAMSProfileConfig AND AutoMapperAMSWithPatentProfileConfig FOR REFERENCE
            if (!string.IsNullOrEmpty(criteria.CaseNumber))
                annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CaseNumber, criteria.CaseNumber));
            if (!string.IsNullOrEmpty(criteria.CaseNumbers))
                annuities = annuities.Where(d => EF.Functions.Like(criteria.CaseNumbers, "%|" + d.AMSMain.CaseNumber + "|%"));
            if (!string.IsNullOrEmpty(criteria.Country))
            {
                if (string.IsNullOrEmpty(criteria.CountryOp) || criteria.CountryOp.Equals("eq"))
                    annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.Country, criteria.Country));
                else
                    annuities = annuities.Where(d => !EF.Functions.Like(d.AMSMain.Country, criteria.Country));
            }
            if (!string.IsNullOrEmpty(criteria.Countries))
            {
                if (string.IsNullOrEmpty(criteria.CountryOp) || criteria.CountryOp.Equals("eq"))
                    annuities = annuities.Where(d => EF.Functions.Like(criteria.Countries, "%|" + d.AMSMain.Country + "|%"));
                else
                    annuities = annuities.Where(d => !EF.Functions.Like(criteria.Countries, "%|" + d.AMSMain.Country + "|%"));
            }
            if (!string.IsNullOrEmpty(criteria.RespOffice))
                annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CPIClientCode, criteria.RespOffice));
            if (!string.IsNullOrEmpty(criteria.RespOffices))
                annuities = annuities.Where(d => EF.Functions.Like(criteria.RespOffices, "%|"+d.AMSMain.CPIClientCode+"|%"));

            if (_user.IsAMSIntegrated())
            {
                //SAMPLE CLIENT FILTER
                if (!string.IsNullOrEmpty(criteria.Client))
                    annuities = annuities.Where(d =>
                            d.AMSMain.CountryApplication == null ?
                                EF.Functions.Like(d.AMSMain.CPIClient, criteria.Client) :
                                EF.Functions.Like(d.AMSMain.CountryApplication.Invention.Client.ClientCode, criteria.Client));
                if (!string.IsNullOrEmpty(criteria.Owner))
                    annuities = annuities.Where(d =>
                            d.AMSMain.CountryApplication == null ?
                                EF.Functions.Like(d.AMSMain.CPIOwner, criteria.Owner) :
                                d.AMSMain.CountryApplication.Owners.Any(c=> EF.Functions.Like(c.Owner.OwnerName, criteria.Owner)));
                if (!string.IsNullOrEmpty(criteria.Attorney))
                    annuities = annuities.Where(d =>
                            d.AMSMain.CountryApplication == null ?
                                EF.Functions.Like(d.AMSMain.CPIAttorney, criteria.Attorney) :
                                EF.Functions.Like(d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode, criteria.Attorney) ||
                                EF.Functions.Like(d.AMSMain.CountryApplication.Invention.Attorney2.AttorneyCode, criteria.Attorney) ||
                                EF.Functions.Like(d.AMSMain.CountryApplication.Invention.Attorney3.AttorneyCode, criteria.Attorney));
                if (!string.IsNullOrEmpty(criteria.Clients))
                    annuities = annuities.Where(d =>
                            d.AMSMain.CountryApplication == null ?
                                EF.Functions.Like(criteria.Clients, "%|" + d.AMSMain.CPIClient + "|%") :
                                EF.Functions.Like(criteria.Clients, "%|" + d.AMSMain.CountryApplication.Invention.Client.ClientCode + "|%"));
                if (!string.IsNullOrEmpty(criteria.Owners))
                    annuities = annuities.Where(d =>
                            d.AMSMain.CountryApplication == null ?
                                EF.Functions.Like(criteria.Owners, "%|" + d.AMSMain.CPIOwner + "|%") :
                                    d.AMSMain.CountryApplication.Owners.Any(c => EF.Functions.Like(criteria.Owners, "%|" + c.Owner.OwnerName + "|%")));
                if (!string.IsNullOrEmpty(criteria.Attorneys))
                    annuities = annuities.Where(d =>
                            d.AMSMain.CountryApplication == null ?
                                EF.Functions.Like(criteria.Attorneys, "%|" + d.AMSMain.CPIAttorney + "|%") :
                                EF.Functions.Like(criteria.Attorneys, "%|" + d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode + "|%") ||
                                EF.Functions.Like(criteria.Attorneys, "%|" + d.AMSMain.CountryApplication.Invention.Attorney2.AttorneyCode + "|%") ||
                                EF.Functions.Like(criteria.Attorneys, "%|" + d.AMSMain.CountryApplication.Invention.Attorney3.AttorneyCode + "|%"));
            }
            else
            {
                //SAMPLE CLIENT FILTER
                if (!string.IsNullOrEmpty(criteria.Client))
                    annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CPIClient, criteria.Client));
                if (!string.IsNullOrEmpty(criteria.Owner))
                    annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CPIOwner, criteria.Owner));
                if (!string.IsNullOrEmpty(criteria.Attorney))
                    annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CPIAttorney, criteria.Attorney));
                if (!string.IsNullOrEmpty(criteria.Clients))
                    annuities = annuities.Where(d => EF.Functions.Like(criteria.Clients, "%|" + d.AMSMain.CPIClient + "|%"));
                if (!string.IsNullOrEmpty(criteria.Owners))
                    annuities = annuities.Where(d => EF.Functions.Like(criteria.Owners, "%|" + d.AMSMain.CPIOwner + "|%"));
                if (!string.IsNullOrEmpty(criteria.Attorneys))
                    annuities = annuities.Where(d => EF.Functions.Like(criteria.Attorneys, "%|" + d.AMSMain.CPIAttorney + "|%"));
            }

            if (!string.IsNullOrEmpty(criteria.ClientRef))
            {
                if (amsSettings.PortfolioHasClientRef && amsSettings.ClientRefTbl.Equals("tblpatinvention"))
                    annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CountryApplication.Invention.ClientRef, criteria.ClientRef));
                else if(amsSettings.PortfolioHasClientRef && amsSettings.ClientRefTbl.Equals("tblpatcountryapplication"))
                    annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CountryApplication.AppClientRef, criteria.ClientRef));
                else if(amsSettings.ClientRefFld.Equals("cpiclientref2"))
                    annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CPIClientRef2, criteria.ClientRef));
                else if (amsSettings.ClientRefFld.Equals("CPIInvClientRef"))
                    annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CPIInvClientRef, criteria.ClientRef));
                else
                    annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CPIClientRef1, criteria.ClientRef));
            }

            annuities = annuities.Where(d => d.CPIPaymentDate != null);
            annuities = annuities.Where(d => d.PaymentType.StartsWith("Ann") || d.PaymentType.Equals("Working"));
            
            var data = annuities.ProjectTo<AMSPaymentConfirmationReportViewModel>(
                amsSettings, 
                _amsDueService.GetAnnuityCost, 
                _user.GetAMSMapperConfig(),
                criteria.IncludeServiceFee,
                criteria.IncludeVAT);
            return Ok(await data.ToListAsync());
        }
    }
}
