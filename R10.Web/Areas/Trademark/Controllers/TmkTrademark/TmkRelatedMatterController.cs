using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Trademark;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Trademark;
using R10.Core.Services;
using R10.Web.Areas.Trademark.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Trademark.Controllers
{
    [Area("Trademark"), Authorize(Policy = TrademarkAuthorizationPolicy.CanAccessSystem)]
    public class TmkRelatedMatterController : BaseController
    {
        protected readonly IChildEntityService<TmkTrademark, GMMatterTrademark> _matterTrademarkService;
        private readonly IMapper _mapper;
        private readonly ISystemSettings<TmkSetting> _settings;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ITmkTrademarkService _trademarkService;

        public TmkRelatedMatterController(
            IChildEntityService<TmkTrademark, GMMatterTrademark> matterTrademarkService,
            ITmkTrademarkService trademarkService,
            IMapper mapper,
            ISystemSettings<TmkSetting> settings,
            IStringLocalizer<SharedResource> localizer)
        {
            _matterTrademarkService = matterTrademarkService;
            _trademarkService = trademarkService;
            _mapper = mapper;
            _settings = settings;
            _localizer = localizer;
        }

        public async Task<IActionResult> RelatedMattersRead([DataSourceRequest] DataSourceRequest request, int parentId)
        {
            var relatedMatters = (await _matterTrademarkService.QueryableList.Where(rm => rm.TmkId == parentId)
                                 .Select(t => new RelatedMatterViewModel {
                                     GMPId = t.GMTId,
                                     MatId = t.MatId, 
                                     TmkId= parentId,
                                     RelatedCaseNumber = t.GMMatter.CaseNumber, 
                                     RelatedSubCase = t.GMMatter.SubCase, 
                                     MatterType = t.GMMatter.MatterType, 
                                     MatterTitle = t.GMMatter.MatterTitle,
                                     CreatedBy = t.CreatedBy,
                                     DateCreated = t.DateCreated,
                                     tStamp = t.tStamp
                                 }).ToListAsync()).ToDataSourceResult(request);
            return Json(relatedMatters);
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedMattersUpdate(int parentId,
            [Bind(Prefix = "updated")] IList<RelatedMatterViewModel> updated,
            [Bind(Prefix = "new")] IList<RelatedMatterViewModel> added,
            [Bind(Prefix = "deleted")] IList<RelatedMatterViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                var parent = await _trademarkService.GetByIdAsync(parentId);
                var addedMatters = added.Select(a => new GMMatterTrademark
                {
                    TmkId = parentId,
                    MatId = a.MatId,
                    CaseNumber = parent.CaseNumber,
                    Country = parent.Country,
                    SubCase = parent.SubCase,
                    Trademark = parent.TrademarkName
                }).ToList();
                addedMatters.Each(a => UpdateEntityStamps(a, a.GMTId));

                var updatedMatters = updated.Select(a => new GMMatterTrademark
                {
                    GMTId = a.GMPId,
                    TmkId = parentId,
                    MatId = a.MatId,
                    CaseNumber = parent.CaseNumber,
                    Country = parent.Country,
                    SubCase = parent.SubCase,
                    Trademark = parent.TrademarkName,
                    CreatedBy=a.CreatedBy,
                    DateCreated=a.DateCreated,
                    tStamp = a.tStamp,
                }).ToList();
                updatedMatters.Each(a => UpdateEntityStamps(a, a.GMTId));

                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _matterTrademarkService.Update(parentId, User.GetUserName(), updatedMatters, addedMatters, new List<GMMatterTrademark>());
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Related Matter has been saved successfully."].ToString() :
                    _localizer["Related Matters have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = TrademarkAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedMatterDelete([Bind(Prefix = "deleted")] RelatedMatterViewModel deleted)
        {
            if (deleted.GMPId >= 0)
            {
                await _matterTrademarkService.Update(deleted.TmkId, User.GetUserName(), new List<GMMatterTrademark>(), new List<GMMatterTrademark>(), new List<GMMatterTrademark>() { new GMMatterTrademark {GMTId=deleted.GMPId,tStamp=deleted.tStamp } });
                return Ok(new { success = _localizer["Related Matter has been deleted successfully."].ToString() });
            }
            return Ok();
        }


    }
}