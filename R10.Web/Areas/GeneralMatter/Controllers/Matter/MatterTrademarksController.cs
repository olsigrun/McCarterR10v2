using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.GeneralMatter.Controllers
{

    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class MatterTrademarksController : BaseController
    {
        private readonly IAuthorizationService _authService;
        protected readonly IChildEntityService<GMMatter, GMMatterTrademark> _matterTrademarkService;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IChildEntityService<GMMatter, GMMatterOtherPartyTrademark> _matterOtherPartyTrademarkService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public MatterTrademarksController(IChildEntityService<GMMatter, GMMatterTrademark> matterTrademarkService,
                                         ITmkTrademarkService trademarkService,
                                         IChildEntityService<GMMatter, GMMatterOtherPartyTrademark> matterOtherPartyTrademarkservice, 
                                         IStringLocalizer<SharedResource> localizer,
                                         IAuthorizationService authService)
        {
            _matterTrademarkService = matterTrademarkService;
            _trademarkService = trademarkService;
            _matterOtherPartyTrademarkService = matterOtherPartyTrademarkservice;
            _localizer = localizer;
            _authService = authService;
        }

        public IActionResult GetRelatedTrademark(int matId, string tmkMenuChoice)
        {
            if (tmkMenuChoice == "OurTrademarks")
            {
                return RedirectToAction(nameof(GetOurTrademarks), new { matId = matId });
            }
            else
            {
                return RedirectToAction(nameof(GetOtherPartyTrademarks), new { matId = matId });
            }
        }

        #region Our Trademarks
        [HttpGet()]
        public async Task<IActionResult> GetOurTrademarks(int matId)
        {
            var permission = new DetailPagePermission();
            permission.AddGeneralMatterSecurityPolicies();
            await permission.ApplyDetailPagePermission(User, _authService);
            ViewData["PagePermission"] = permission;
            return PartialView("_GridTrademarks", matId);
        }
        public async Task<IActionResult> RelatedTrademarksRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var MatterTrademarks = (await _matterTrademarkService.QueryableList.Where(rt => rt.MatId == id)
                                 .Select(rt => new GMMatterTrademarkViewModel
                                 {
                                     GMTId = rt.GMTId,
                                     MatId = rt.MatId,
                                     TmkId = rt.TmkId,
                                     RelatedCaseNumber = rt.TrademarkData.CaseNumber,
                                     Country = rt.Country,
                                     SubCase = rt.SubCase,
                                     CaseType = rt.TrademarkData.CaseType,
                                     Trademark = rt.Trademark,
                                     AppNumber = rt.AppNumber,
                                     PubNumber = rt.PubNumber,
                                     RegNumber = rt.RegNumber,
                                     CreatedBy = rt.CreatedBy,
                                     DateCreated = rt.DateCreated,
                                     tStamp = rt.tStamp
                                 }).ToListAsync()).ToDataSourceResult(request);
            return Json(MatterTrademarks);
        }
        public async Task<IActionResult> GetTrademarkList([DataSourceRequest] DataSourceRequest request)
        {
            var result = await _trademarkService.TmkTrademarks.Select(t => new {
                t.TmkId,
                t.CaseNumber,
                t.Country,
                t.SubCase,
                t.CaseType,
                Trademark = t.TrademarkName,
                t.AppNumber,
                t.PubNumber,
                t.RegNumber,
                CountrySCase = t.Country + (!string.IsNullOrEmpty(t.SubCase) ? "/" : "") + t.SubCase
            })
                                        .OrderBy(t => t.CaseNumber).ThenBy(t => t.Country).ThenBy(t => t.SubCase).ToDataSourceResultAsync(request);
            return Json(result);
        }
        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedTrademarksUpdate(int id,
            [Bind(Prefix = "updated")] IList<GMMatterTrademark> updated,
            [Bind(Prefix = "new")] IList<GMMatterTrademark> added,
            [Bind(Prefix = "deleted")] IList<GMMatterTrademark> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.MatId = id);
                await _matterTrademarkService.Update(id, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Related Trademark has been saved successfully."].ToString() :
                    _localizer["Related Trademarks have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }
        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedTrademarkDelete([Bind(Prefix = "deleted")] GMMatterTrademark deleted)
        {
            if (deleted.GMTId >= 0)
            {
                await _matterTrademarkService.Update(deleted.MatId, User.GetUserName(), new List<GMMatterTrademark>(), new List<GMMatterTrademark>(), new List<GMMatterTrademark>() { deleted });
                return Ok(new { success = _localizer["Related Trademark has been deleted successfully."].ToString() });
            }
            return Ok();
        }
        #endregion

        #region Other Party's Trademarks
        [HttpGet()]
        public async Task<IActionResult> GetOtherPartyTrademarks(int matId)
        {
            var permission = new DetailPagePermission();
            permission.AddGeneralMatterSecurityPolicies();
            await permission.ApplyDetailPagePermission(User, _authService);
            ViewData["PagePermission"] = permission;
            return PartialView("_GridOtherPartyTrademarks", matId);
        }
        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _matterOtherPartyTrademarkService.QueryableList.Where(p => p.MatId == id).ProjectTo<GMMatterOtherPartyTrademarkViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }
        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int id,
            [Bind(Prefix = "updated")] IEnumerable<GMMatterOtherPartyTrademark> updated,
            [Bind(Prefix = "new")] IEnumerable<GMMatterOtherPartyTrademark> added,
            [Bind(Prefix = "deleted")] IEnumerable<GMMatterOtherPartyTrademark> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _matterOtherPartyTrademarkService.Update(id, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Other Party's TradeMark has been saved successfully."].ToString() :
                    _localizer["Other Party's Trademarks have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }
        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] GMMatterOtherPartyTrademark deleted)
        {
            if (deleted.GMOPTId > 0)
            {
                await _matterOtherPartyTrademarkService.Update(deleted.MatId, User.GetUserName(), new List<GMMatterOtherPartyTrademark>(), new List<GMMatterOtherPartyTrademark>(), new List<GMMatterOtherPartyTrademark>() { deleted });
                return Ok(new { success = _localizer["Other Party has been deleted successfully."].ToString() });
            }
            return Ok();
        }
        public async Task<IActionResult> GetOtherPartyTrademarkList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_matterOtherPartyTrademarkService.QueryableList, request, property, text, filterType);
        }
        #endregion


        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            if (property != "OtherPartyTrademark")
            {
                return await GetPicklistData(_matterTrademarkService.QueryableList, request, property, text, filterType, requiredRelation);
            }
            else
            {
                return await GetPicklistData(_matterOtherPartyTrademarkService.QueryableList, request, property, text, filterType, requiredRelation);
            }
            
        }
    }
}
