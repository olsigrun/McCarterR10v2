using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Entities.GeneralMatter;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Helpers;
using AutoMapper.QueryableExtensions;

namespace R10.Web.Areas.GeneralMatter.Controllers
{

    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class MatterPatentsController : BaseController
    {
        private readonly IAuthorizationService _authService;
        protected readonly IChildEntityService<GMMatter, GMMatterPatent> _matterPatentService;        
        private readonly ICountryApplicationService _countryApplicationService;
        private readonly IInventionService _inventionService;
        private readonly IChildEntityService<GMMatter, GMMatterOtherPartyPatent> _matterOtherPartyPatentService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public MatterPatentsController(
            IChildEntityService<GMMatter, GMMatterPatent> matterPatentService,
            ICountryApplicationService countryApplicationService,
            IChildEntityService<GMMatter, GMMatterOtherPartyPatent> matterOtherPartyPatent,
            IStringLocalizer<SharedResource> localizer,
            IAuthorizationService authService,
            IInventionService inventionService)
        {
            _matterPatentService = matterPatentService;
            _countryApplicationService = countryApplicationService;
            _matterOtherPartyPatentService = matterOtherPartyPatent;
            _localizer = localizer;
            _authService = authService;
            _inventionService = inventionService;
        }

        public IActionResult GetRelatedPatent(int matId, string patMenuChoice)
        {
            if (patMenuChoice == "OurPatents")
            {
                return RedirectToAction(nameof(GetOurPatents), new { matId = matId });
            }
            else
            {
                return RedirectToAction(nameof(GetOtherPartyPatents), new { matId = matId });
            }
        }

        #region Our Patents
        [HttpGet()]
        public async Task<IActionResult> GetOurPatents(int matId)
        {
            var permission = new DetailPagePermission();
            permission.AddGeneralMatterSecurityPolicies();
            await permission.ApplyDetailPagePermission(User, _authService);

            ViewData["PagePermission"] = permission;

            return PartialView("_GridPatents", matId);
        }

        public async Task<IActionResult> RelatedPatentsRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var MatterPatents = (await _matterPatentService.QueryableList.Where(rt => rt.MatId == id)
                                 .Select(rt => new GMMatterPatentViewModel
                                 {
                                     GMPId = rt.GMPId,
                                     InvID = rt.InvId,
                                     MatId = rt.MatId,
                                     AppID = rt.AppId,
                                     RelatedCaseNumber = rt.InventionData.CaseNumber,
                                     RelatedCountry = rt.Country,
                                     SubCase = rt.SubCase,
                                     CaseType = rt.ApplicationData.CaseType,
                                     Patent = rt.Patent,
                                     AppNumber = rt.AppNumber,
                                     PubNumber = rt.PubNumber,
                                     PatNumber = rt.PatNumber,
                                     CreatedBy = rt.CreatedBy,
                                     DateCreated = rt.DateCreated,
                                     tStamp = rt.tStamp
                                 }).ToListAsync()).ToDataSourceResult(request);
            return Json(MatterPatents);
        }        

        public async Task<IActionResult> GetPatInventionList([DataSourceRequest] DataSourceRequest request)
        {
            var result = await _inventionService.QueryableList.Select(t => new {
                InvID = t.InvId,
                t.CaseNumber,                
                Patent = t.InvTitle                
            }).OrderBy(t => t.CaseNumber).ToDataSourceResultAsync(request);
            return Json(result);
        }

        public async Task<IActionResult> GetPatCountryAppList([DataSourceRequest] DataSourceRequest request, int InvID)
        {
            var result = await _countryApplicationService.CountryApplications
                .Where(m => m.InvId == InvID)
                .Select(t => new {
                    AppID = t.AppId,
                    t.CaseNumber,
                    t.Country,
                    t.SubCase,
                    t.CaseType,
                    Patent = t.AppTitle,
                    CountrySCase = t.Country + (!string.IsNullOrEmpty(t.SubCase) ? "/" : "") + t.SubCase,
                    t.AppNumber,
                    t.PatNumber,
                    t.PubNumber
                })              
                .OrderBy(t => t.CaseNumber).ThenBy(t => t.Country).ThenBy(t => t.SubCase).ToDataSourceResultAsync(request);
            return Json(result);
        }


        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedPatentsUpdate(int id,
            [Bind(Prefix = "updated")] IList<GMMatterPatent> updated,
            [Bind(Prefix = "new")] IList<GMMatterPatent> added,
            [Bind(Prefix = "deleted")] IList<GMMatterPatent> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => a.MatId = id);
                await _matterPatentService.Update(id, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Related Patent has been saved successfully."].ToString() :
                    _localizer["Related Patents have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedPatentDelete([Bind(Prefix = "deleted")] GMMatterPatent deleted)
        {
            if (deleted.GMPId >= 0)
            {
                await _matterPatentService.Update(deleted.MatId, User.GetUserName(), new List<GMMatterPatent>(), new List<GMMatterPatent>(), new List<GMMatterPatent>() { deleted });
                return Ok(new { success = _localizer["Related Patent has been deleted successfully."].ToString() });
            }
            return Ok();
        }
        #endregion

        #region Other Party's Patents
        [HttpGet()]
        public async Task<IActionResult> GetOtherPartyPatents(int matId)
        {
            var permission = new DetailPagePermission();
            permission.AddGeneralMatterSecurityPolicies();
            await permission.ApplyDetailPagePermission(User, _authService);

            ViewData["PagePermission"] = permission;

            return PartialView("_GridOtherPartyPatents", matId);
        }
        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int id)
        {
            var result = await _matterOtherPartyPatentService.QueryableList.Where(p => p.MatId == id).ProjectTo<GMMatterOtherPartyPatentViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }
        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridUpdate(int id,
            [Bind(Prefix = "updated")] IEnumerable<GMMatterOtherPartyPatent> updated,
            [Bind(Prefix = "new")] IEnumerable<GMMatterOtherPartyPatent> added,
            [Bind(Prefix = "deleted")] IEnumerable<GMMatterOtherPartyPatent> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _matterOtherPartyPatentService.Update(id, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Other Party's Patent has been saved successfully."].ToString() :
                    _localizer["Other Party's Patents have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }
        [Authorize(Policy = GeneralMatterAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> GridDelete([Bind(Prefix = "deleted")] GMMatterOtherPartyPatent deleted)
        {
            if (deleted.GMOPPId > 0)
            {
                await _matterOtherPartyPatentService.Update(deleted.MatId, User.GetUserName(), new List<GMMatterOtherPartyPatent>(), new List<GMMatterOtherPartyPatent>(), new List<GMMatterOtherPartyPatent>() { deleted });
                return Ok(new { success = _localizer["Other Party has been deleted successfully."].ToString() });
            }
            return Ok();
        }
        public async Task<IActionResult> GetOtherPartyPatentList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_matterOtherPartyPatentService.QueryableList, request, property, text, filterType);
        }
        #endregion

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            if (property != "OtherPartyPatent")
            {
                return await GetPicklistData(_matterPatentService.QueryableList, request, property, text, filterType, requiredRelation);
            }
            else
            {
                return await GetPicklistData(_matterOtherPartyPatentService.QueryableList, request, property, text, filterType, requiredRelation);
            }

        }
    }
}
