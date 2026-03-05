using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Entities;
using R10.Core.Identity;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkTrademarkClassController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly ITmkTrademarkService _trademarkService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<TmkSetting> _settings;
        private readonly ICPiSystemSettingManager _systemSettingManager;

        public TmkTrademarkClassController(
            IAuthorizationService authService,
            ITmkTrademarkService trademarkService,
            IMapper mapper,
            IStringLocalizer<SharedResource> localizer,
            ISystemSettings<TmkSetting> settings,
            ICPiSystemSettingManager systemSettingManager
            )
        {
            _authService = authService;
            _trademarkService = trademarkService;
            _mapper = mapper;
            _localizer = localizer;
            _settings = settings;
            _systemSettingManager = systemSettingManager;
        }

        public async Task<IActionResult> ClassesRead([DataSourceRequest] DataSourceRequest request, int tmkId)
        {
            var result = await _trademarkService.QueryableChildList<TmkTrademarkClass>().Where(k => k.TmkId == tmkId).ProjectTo<TmkTrademarkClassViewModel>().ToListAsync();
            return Json(result.ToDataSourceResult(request));
        }

        //Allow dedocket user if Goods is enabled in DeDocket Fields setup
        //[Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ClassesUpdate(int parentId, 
            [Bind(Prefix = "updated")]IEnumerable<TmkTrademarkClassViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<TmkTrademarkClassViewModel> added, 
            [Bind(Prefix = "deleted")]IEnumerable<TmkTrademarkClassViewModel> deleted)
        {
            var settings = await _settings.GetSetting();
            var deDocketFields = await _systemSettingManager.GetSystemSetting<DeDocketFields>();
            var isDeDocketer = settings.IsDeDocketOn && User.IsInRoles(SystemType.Trademark, CPiPermissions.DeDocketer) && deDocketFields.Trademark !=null && deDocketFields.Trademark.Goods;

            if (!(await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded && !isDeDocketer)
                return Forbid();

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                added.Each(a => { 
                    a.TmkId = parentId;
                    a.IsStandardGoods = _trademarkService.TmkStandardGoods.Any(g=> g.ClassId==a.TmkStandardGood.ClassId && g.StandardGoods==a.Goods);
                });
                updated.Each(a => {
                    a.IsStandardGoods =  _trademarkService.TmkStandardGoods.Any(g => g.ClassId == a.TmkStandardGood.ClassId && g.StandardGoods == a.Goods);
                });

                await _trademarkService.UpdateChild(parentId, User.GetUserName(),
                    _mapper.Map<List<TmkTrademarkClass>>(updated),
                    _mapper.Map<List<TmkTrademarkClass>>(added),
                    _mapper.Map<List<TmkTrademarkClass>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Class has been saved successfully."].ToString() :
                    _localizer["Classes have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        //Allow dedocket user if Goods is enabled in DeDocket Fields setup
        //[Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> ClassDelete([Bind(Prefix = "deleted")] TmkTrademarkClassViewModel deleted)
        {
            var settings = await _settings.GetSetting();
            var deDocketFields = await _systemSettingManager.GetSystemSetting<DeDocketFields>();
            var isDeDocketer = settings.IsDeDocketOn && User.IsInRoles(SystemType.Trademark, CPiPermissions.DeDocketer) && deDocketFields.Trademark.Goods;

            if (!(await _authService.AuthorizeAsync(User, TrademarkAuthorizationPolicy.FullModify)).Succeeded && !isDeDocketer)
                return Forbid();

            if (deleted.TmkClassId >= 0)
            {
                await _trademarkService.UpdateChild(deleted.TmkId, User.GetUserName(), new List<TmkTrademarkClass>(), new List<TmkTrademarkClass>(), new List<TmkTrademarkClass>() { _mapper.Map<TmkTrademarkClass>(deleted) });
                return Ok(new { success = _localizer["Class has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> GetPicklistData([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType, string requiredRelation = "")
        {
            return await GetPicklistData(_trademarkService.QueryableChildList<TmkTrademarkClass>(), request, property, text, filterType, requiredRelation);
        }

        //todo: use getpicklistdata helper?
        public async Task<IActionResult> GetClassList(string property, string text, FilterType filterType)
        {
            var list = await _trademarkService.QueryableChildList<TmkTrademarkClass>().Select(c => new { ClassId = c.ClassId, ClassDesc = c.TmkStandardGood.Class + " " + c.TmkStandardGood.ClassType }).Distinct()
                                .OrderBy(c => c.ClassDesc).ToListAsync();
            return Json(list);
        }
    }
}
