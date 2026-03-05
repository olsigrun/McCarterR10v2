using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Security;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Trademark.Controllers
{

    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessTrademarkLinks)]
    public class TLUpdateLookupController : BaseController
    {
        private readonly ITLUpdateLookupService _lookupService;
        public TLUpdateLookupController(ITLUpdateLookupService lookupService)
        {
            _lookupService = lookupService;
        }

        #region Biblio
        public async Task<IActionResult> GetBiblioClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var result = _lookupService.GetClientList<TLBiblioUpdate>().Select(c => new Client { ClientCode = c.Value, ClientName = c.Text });
            return await GetPicklistData(result, request, property, text, filterType, requiredRelation, false);
        }        

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> BiblioClientValueMapper(string value)
        {
            if (!string.IsNullOrEmpty(value))
            {
                var result = await _lookupService.GetClientList<TLBiblioUpdate>().Where(c => c.Value == value).FirstOrDefaultAsync();
                return Json(result);
            }
            return Ok();
        }

        public async Task<IActionResult> GetBiblioCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var result = _lookupService.GetCountryList<TLBiblioUpdate>().Select(c => new CountryLookupViewModel { Country = c.Value, CountryName = c.Text });
            return await GetPicklistData(result, request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetTrademarkNameCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var result = _lookupService.GetCountryList<TLTrademarkNameUpdate>().Select(c => new CountryLookupViewModel { Country = c.Value, CountryName = c.Text });
            return await GetPicklistData(result, request, property, text, filterType, requiredRelation, false);
        }

        public async Task<IActionResult> GetActionCountryList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var result = _lookupService.GetCountryList<TLActionComparePTO>().Select(c => new CountryLookupViewModel { Country = c.Value, CountryName = c.Text });
            return await GetPicklistData(result, request, property, text, filterType, requiredRelation, false);
        }


        public async Task<IActionResult> GetBiblioPicklist([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(BiblioUpdates, request, property, text, filterType, requiredRelation);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> BiblioCaseNumberValueMapper(string value)
        {
            if (!string.IsNullOrEmpty(value))
            {
                var result = await BiblioUpdates.Where(a => a.TMSCaseNumber == value).FirstOrDefaultAsync();
                return Json(result);
            }
            return Ok();
        }
        #endregion
        #region TrademarkName
        public async Task<IActionResult> GetTrademarkNameClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var result = _lookupService.GetClientList<TLTrademarkNameUpdate>().Select(c => new Client { ClientCode = c.Value, ClientName = c.Text }); ;
            return await GetPicklistData(result, request, property, text, filterType, requiredRelation, false);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> TrademarkNameClientValueMapper(string value)
        {
            if (!string.IsNullOrEmpty(value))
            {
                var result = await _lookupService.GetClientList<TLTrademarkNameUpdate>().Where(c => c.Value == value).FirstOrDefaultAsync();
                return Json(result);
            }
            return Ok();
        }


        public async Task<IActionResult> GetTrademarkNamePicklist([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(TrademarkNameUpdates, request, property, text, filterType, requiredRelation);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> TrademarkNameCaseNumberValueMapper(string value)
        {
            if (!string.IsNullOrEmpty(value))
            {
                var result = await TrademarkNameUpdates.Where(a => a.TMSCaseNumber == value).FirstOrDefaultAsync();
                return Json(result);
            }
            return Ok();
        }
        #endregion
        #region Actions
        public async Task<IActionResult> GetActionClientList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var result =  _lookupService.GetClientList<TLActionComparePTO>().Select(c => new Client { ClientCode = c.Value, ClientName = c.Text }); ;
            return await GetPicklistData(result, request, property, text, filterType, requiredRelation,false);

        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> ActionClientValueMapper(string value)
        {
            if (!string.IsNullOrEmpty(value))
            {
                var result = await _lookupService.GetClientList<TLActionComparePTO>().Where(c => c.Value == value).FirstOrDefaultAsync();
                return Json(result);
            }
            return Ok();
        }


        public async Task<IActionResult> GetActionPicklist([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(ActionUpdates, request, property, text, filterType, requiredRelation);
        }

        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> ActionCaseNumberValueMapper(string value)
        {
            if (!string.IsNullOrEmpty(value))
            {
                var result = await ActionUpdates.Where(a => a.TMSCaseNumber == value).FirstOrDefaultAsync();
                return Json(result);
            }
            return Ok();
        }
        #endregion

        protected IQueryable<TLBiblioUpdate> BiblioUpdates {
            get {
                return _lookupService.TLUpdates<TLBiblioUpdate>();
            }
        }

        protected IQueryable<TLTrademarkNameUpdate> TrademarkNameUpdates
        {
            get
            {
                return _lookupService.TLUpdates<TLTrademarkNameUpdate>();
            }
        }

        protected IQueryable<TLActionComparePTO> ActionUpdates
        {
            get
            {
                return _lookupService.TLActionUpdates().Result;
            }
        }


    }
}