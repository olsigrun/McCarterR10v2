using System;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces.Patent;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.DTOs;
using R10.Web.Models;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces;
using R10.Web.Areas.Patent.ViewModels;
using R10.Core.Helpers;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatTaxStartExpirationController : BaseController
    {
        private readonly IPatTaxStartExpirationService _service;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<PatSetting> _settings;
        public PatTaxStartExpirationController(IPatTaxStartExpirationService service, IStringLocalizer<SharedResource> localizer, ISystemSettings<PatSetting> settings)
        {
            _service = service;
            _localizer = localizer;
            _settings = settings;
        }

        public async Task<IActionResult> TaxInfoConfirm(int appId)
        {
            var viewModel = new TaxInfoViewModel {AppId = appId};
            var isTaxStartCalculationOn = (await _settings.GetSetting()).IsTaxStartCalcOn;
            if (isTaxStartCalculationOn)
            {
                viewModel.TaxStartInfo = await GetTaxStart(appId);
            }
            viewModel.TaxExpirationInfo = await GetExpiration(appId);

            if ((viewModel.TaxExpirationInfo.RequireUserResponse != PatCountryLawTaxInfoDTO.UserResponse.NotNeeded) 
               || (isTaxStartCalculationOn && viewModel.TaxStartInfo.RequireUserResponse != PatCountryLawTaxInfoDTO.UserResponse.NotNeeded)) {
                return PartialView("_TaxInfoConfirm", viewModel);
            }
            else
            {
                return NoContent();
            }
        }

        [ValidateAntiForgeryToken]
        public async Task<IActionResult> UpdateTaxInfo(TaxInfoUpdateType updateType, int appId, DateTime? taxStartDate, DateTime? expireDate)
        {
            var updatedBy = User.GetUserName();
            await _service.UpdateTaxInfo(updateType, appId, taxStartDate, expireDate,updatedBy);
            return Ok();
        }
        
        protected async Task<PatCountryLawTaxInfoDTO> GetTaxStart(int appId)
        {
            var taxStartInfo = await _service.ComputeTaxStart(appId);

            if (!string.IsNullOrEmpty(taxStartInfo.MessageType))
            {
                switch (taxStartInfo.MessageType)
                {
                    case TaxDateMessageType.MultipleNoBaseDate:
                        taxStartInfo.Message = string.Format(_localizer["{0} Tax Start Dates may apply to this Application, but {1} Tax Start Date(s) cannot be determined because the following Based On Dates do not exist for this Application {2}.  The earliest Tax Start Date that the system can calculate is <nobr><b>{3:dd-MMM-yyyy}</b></nobr><br/><br/>Do you want to accept it?"], taxStartInfo.ExpTaxNoBaseDateCount, taxStartInfo.MissingBasedOnDateLawList, taxStartInfo.ExpTaxDate);
                        break;

                    case TaxDateMessageType.SingleNoBaseDate:
                        taxStartInfo.Message = string.Format(_localizer["An Tax Start Date may apply to this Application, but {0} Tax Start Date(s) cannot be determined because the following Based On Dates do not exist for this Application {1}.  The earliest Tax Start Date that the system can calculate is <nobr><b>{2:dd-MMM-yyyy}</b></nobr><br/><br/>Do you want to accept it?"], taxStartInfo.ExpTaxNoBaseDateCount, taxStartInfo.MissingBasedOnDateLawList, taxStartInfo.ExpTaxDate);
                        break;

                    case TaxDateMessageType.Multiple:
                        taxStartInfo.Message = string.Format(_localizer["{0} Tax Start Dates  apply to this Application. The earliest Tax Start Date is <nobr><b>{1:dd-MMM-yyyy}</b></nobr>.<br/><br/>Do you want to accept it?"], taxStartInfo.ExpTaxDateCount, taxStartInfo.ExpTaxDate);
                        break;

                    case TaxDateMessageType.Single:
                        taxStartInfo.Message = string.Format(_localizer["According to the Country Law Data, the Tax Start Date should be <nobr><b>{0:dd-MMM-yyyy}</b></nobr><br/><br/>Do you want to accept it?"], taxStartInfo.ExpTaxDate);
                        break;

                    
                    default: //no tax date because of missing based on date
                        taxStartInfo.Message = string.Format(_localizer["{0} Tax Start Date(s) may apply to this Application, but none of them can be determined because the following Based On Date(s) Do(es) not exist for this Application: <b>{1}</b>"], taxStartInfo.ExpTaxNoBaseDateCount, taxStartInfo.MissingBasedOnDateLawList);
                        break;
                }
            }
            return taxStartInfo;
        }

        protected async Task<PatCountryLawTaxInfoDTO> GetExpiration(int appId)
        {
            var expireInfo = await _service.ComputeExpiration(appId);

            if (!string.IsNullOrEmpty(expireInfo.MessageType))
            {
                switch (expireInfo.MessageType)
                {
                    case TaxDateMessageType.Multiple:
                        expireInfo.Message = string.Format(_localizer["{0} Expiration Dates  apply to this Application. Please select which one to use."],expireInfo.ExpTaxDateCount);
                        break;

                    case TaxDateMessageType.WithPta:
                        expireInfo.Message = string.Format(_localizer["According to the Country Law Data, the adjusted Expiration Date should be <nobr><b>{0:dd-MMM-yyyy}</b></nobr>.<br/><br/>Do you want to accept it?"], expireInfo.ExpTaxDate);
                        break;

                    case TaxDateMessageType.Single:
                        expireInfo.Message = string.Format(_localizer["According to the Country Law Data, the  Expiration Date should be <nobr><b>{0:dd-MMM-yyyy}</b></nobr>.<br/><br/>Do you want to accept it?"], expireInfo.ExpTaxDate);
                        break;

                    default: //no tax date because of missing based on date
                        expireInfo.Message = string.Format(_localizer["{0} Expiration Date(s) may apply to this Application, but none of them can be determined because the following Based On Date(s) Do(es) not exist for this Application: <b>{1}</b>"], expireInfo.ExpTaxNoBaseDateCount, expireInfo.MissingBasedOnDateLawList);
                        break;
                }
            }
            return expireInfo;
        }

       


    }
}
