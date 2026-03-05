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
    public class CostProjectionController : Microsoft.AspNetCore.Mvc.Controller
    {
        private readonly IAMSDueService _amsDueService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly ClaimsPrincipal _user;

        public CostProjectionController(IAMSDueService amsDueService, ISystemSettings<AMSSetting> amsSettings, ClaimsPrincipal user)
        {
            _amsDueService = amsDueService;
            _amsSettings = amsSettings;
            _user = user;
        }

        [HttpGet]
        //TODO: USE List<QueryFilterViewModel> FOR CRITERIA TO REUSE AMSDueModelService.AddCriteria ?
        public async Task<IActionResult> Get(AMSCostProjectionReportCriteriaViewModel criteria) //USE VIEWMODEL AS PARAMETER
        {
            var amsSettings = await _amsSettings.GetSetting();

            //VALIDATE ModelState
            if (criteria.FromDate == null || criteria.ToDate == null)
                return BadRequest(); //RETURN ModelState.Errors()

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

            if (!string.IsNullOrEmpty(criteria.ActiveSwitch) && !criteria.ActiveSwitch.Equals("2"))
            {
                //status is active for selected year if annuity is already paid
                if (criteria.ActiveSwitch.Equals("1"))
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate != null || d.AMSMain.PatApplicationStatus.ActiveSwitch);
                else
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate == null && !d.AMSMain.PatApplicationStatus.ActiveSwitch);
            }

            if (!string.IsNullOrEmpty(criteria.ClientInstructions))
            {
                annuities = annuities.Where(d=> criteria.ClientInstructions.Contains("|" + d.AMSDue.ClientInstructionType + "|")||(criteria.ClientInstructions.Contains("N") && string.IsNullOrEmpty(d.AMSDue.ClientInstructionType)));
            }

            if (!string.IsNullOrEmpty(criteria.RespOffice))
                annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CPIClientCode, criteria.RespOffice));
            if (!string.IsNullOrEmpty(criteria.RespOffices))
                annuities = annuities.Where(d => EF.Functions.Like(criteria.RespOffices, "%|" + d.AMSMain.CPIClientCode + "|%"));

            if (_user.IsAMSIntegrated())
            {
                //Integrated FILTER
                if (!string.IsNullOrEmpty(criteria.Client))
                    annuities = annuities.Where(d =>
                            d.AMSMain.CountryApplication == null ?
                                EF.Functions.Like(d.AMSMain.CPIClient, criteria.Client) :
                                EF.Functions.Like(d.AMSMain.CountryApplication.Invention.Client.ClientCode, criteria.Client));
                if (!string.IsNullOrEmpty(criteria.Owner))
                    annuities = annuities.Where(d =>
                            d.AMSMain.CountryApplication == null ?
                                EF.Functions.Like(d.AMSMain.CPIOwner, criteria.Owner) :
                                    d.AMSMain.CountryApplication.Owners.Any(c => EF.Functions.Like(c.Owner.OwnerName, criteria.Owner)));
                if (!string.IsNullOrEmpty(criteria.Attorney))
                    annuities = annuities.Where(d =>
                            d.AMSMain.CountryApplication == null ?
                                EF.Functions.Like(d.AMSMain.CPIAttorney, criteria.Attorney) :
                                EF.Functions.Like(d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode, criteria.Attorney) ||
                                EF.Functions.Like(d.AMSMain.CountryApplication.Invention.Attorney2.AttorneyCode, criteria.Attorney) ||
                                EF.Functions.Like(d.AMSMain.CountryApplication.Invention.Attorney3.AttorneyCode, criteria.Attorney));
                if (!string.IsNullOrEmpty(criteria.Product))
                    annuities = annuities.Where(d =>
                            d.AMSMain.CountryApplication == null ?
                            d.AMSMain.AMSProducts.Any(c=> EF.Functions.Like(c.Product.ProductCode, criteria.Product)) :
                                    d.AMSMain.CountryApplication.Products.Any(c => EF.Functions.Like(c.Product.ProductCode, criteria.Product)));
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
                if (!string.IsNullOrEmpty(criteria.Products))
                    annuities = annuities.Where(d =>
                            d.AMSMain.CountryApplication == null ?
                            d.AMSMain.AMSProducts.Any(c => EF.Functions.Like(criteria.Products, "%|" + c.Product.ProductCode + "|%")) :
                                    d.AMSMain.CountryApplication.Products.Any(c => EF.Functions.Like(criteria.Products, "%|" + c.Product.ProductCode + "|%")));
            }
            else
            {
                //Standalone FILTER
                if (!string.IsNullOrEmpty(criteria.Client))
                    annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CPIClient, criteria.Client));
                if (!string.IsNullOrEmpty(criteria.Owner))
                    annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CPIOwner, criteria.Owner));
                if (!string.IsNullOrEmpty(criteria.Attorney))
                    annuities = annuities.Where(d => EF.Functions.Like(d.AMSMain.CPIAttorney, criteria.Attorney));
                if (!string.IsNullOrEmpty(criteria.Product))
                    annuities = annuities.Where(d => d.AMSMain.AMSProducts.Any(c => EF.Functions.Like(c.Product.ProductCode, criteria.Product)));
                if (!string.IsNullOrEmpty(criteria.Clients))
                    annuities = annuities.Where(d => EF.Functions.Like(criteria.Clients, "%|" + d.AMSMain.CPIClient + "|%"));
                if (!string.IsNullOrEmpty(criteria.Owners))
                    annuities = annuities.Where(d => EF.Functions.Like(criteria.Owners, "%|" + d.AMSMain.CPIOwner + "|%"));
                if (!string.IsNullOrEmpty(criteria.Attorneys))
                    annuities = annuities.Where(d => EF.Functions.Like(criteria.Attorneys, "%|" + d.AMSMain.CPIAttorney + "|%"));
                if (!string.IsNullOrEmpty(criteria.Products))
                    annuities = annuities.Where(d => d.AMSMain.AMSProducts.Any(c => EF.Functions.Like(criteria.Products, "%|" + c.Product.ProductCode + "|%")));
            }

            var data = await annuities.ProjectTo<AMSCostProjectionReportViewModel>(
                amsSettings, 
                _amsDueService.GetAnnuityCost,
                _user.GetAMSMapperConfig(),
                criteria.IncludeServiceFee,
                criteria.IncludeVAT,
                criteria.ReportFormat != 1 ? criteria.PrintLicenses : null).ToListAsync();

            if (criteria.IncludeFamily)
            {
                var instructableAnnIds = data.Select(i => i.AnnID).Distinct().ToList();
                var instructableCaseNumbers = data.Select(i => i.CaseNumber).Distinct().ToList();

                var familyCasesList = await _amsDueService.ProjectionList
                                    .Where(d => instructableCaseNumbers.Any(caseNumber => caseNumber == d.AMSMain.CaseNumber))
                                    .Select(d => new { DueID = d.DueID, AnnID = d.AnnID })
                                    .ToListAsync();
                familyCasesList.RemoveAll(f => instructableAnnIds.Any(annId => annId == f.AnnID));
                var familyCases = familyCasesList.ToDictionary(d => d.DueID, d => d.AnnID);

                var familyDueIds = familyCases.GroupBy(x => x.Value, (x, y) => y.Max(z => z.Key)).ToList();
                if (familyDueIds.Count > 0)
                {
                    var family = await _amsDueService.ProjectionList
                                        .Where(d => familyDueIds.Any(dueId => dueId == d.DueID))
                                        .ProjectTo<AMSCostProjectionReportViewModel>(
                                            amsSettings,
                                            _amsDueService.GetAnnuityCost,
                                            _user.GetAMSMapperConfig(),
                                            criteria.IncludeServiceFee,
                                            criteria.IncludeVAT,
                                            criteria.ReportFormat != 1 ? criteria.PrintLicenses : null)
                                        .ToListAsync();
                    data.AddRange(family);
                }
            }
            if (data.FirstOrDefault(c => !String.IsNullOrWhiteSpace(c.CPIClient)) == null)
            {
                data.ForEach(c => c.CPIClient = c.CPIClient == null ? "" : c.CPIClient);
                data.ForEach(c => c.ClientName = c.ClientName == null ? "" : c.ClientName);
            }

            if (await _amsDueService.IsLicenseesOn())
            {
                for (var i = 0; i <= data.Count - 1; i++)
                {
                    if (data[i].Licensees.Count == 0)
                        data[i].Licensees.Add(new LicenseeExport()); //DUMMY ROW FOR SSRS

                    var row = 0;
                    for (var ii = 0; ii <= data[i].Licensees.Count - 1; ii++)
                    {
                        data[i].Licensees[ii].LicenseRow = ++row;
                    }
                }
            }

            return Ok(data);
        }
    }
}
