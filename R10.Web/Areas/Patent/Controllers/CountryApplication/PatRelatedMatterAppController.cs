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
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Core.Services;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class PatRelatedMatterAppController : BaseController
    {
        protected readonly IChildEntityService<CountryApplication, GMMatterPatent> _matterPatentService;
        private readonly IMapper _mapper;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ICountryApplicationService _applicationService;

        public PatRelatedMatterAppController(
            IChildEntityService<CountryApplication, GMMatterPatent> matterPatentService,
            ICountryApplicationService applicationService,
            IMapper mapper,
            ISystemSettings<PatSetting> settings,
            IStringLocalizer<SharedResource> localizer)
        {
            _matterPatentService = matterPatentService;
            _applicationService = applicationService;
            _mapper = mapper;
            _settings = settings;
            _localizer = localizer;
        }

        public async Task<IActionResult> RelatedMattersRead([DataSourceRequest] DataSourceRequest request, int parentId, string caseNumber)
        {
            var relatedMatters = (await _applicationService.GMMatterPatents.Where(rm => rm.AppId == parentId || (rm.CaseNumber == caseNumber && rm.AppId == null))
                               .Select(p => new RelatedMatterViewModel
                               {
                                   GMPId = p.GMPId,
                                   MatId = p.MatId,
                                   AppId = parentId,
                                   RelatedCaseNumber = p.GMMatter.CaseNumber,
                                   RelatedSubCase = p.GMMatter.SubCase,
                                   MatterType = p.GMMatter.MatterType,
                                   MatterTitle = p.GMMatter.MatterTitle,
                                   CreatedBy = p.CreatedBy,
                                   DateCreated = p.DateCreated,
                                   tStamp = p.tStamp
                               }).Distinct().ToListAsync()).ToDataSourceResult(request);

            return Json(relatedMatters);
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedMattersUpdate(int parentId,
            [Bind(Prefix = "updated")] IList<RelatedMatterViewModel> updated,
            [Bind(Prefix = "new")] IList<RelatedMatterViewModel> added,
            [Bind(Prefix = "deleted")] IList<RelatedMatterViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                var parent = await _applicationService.GetById(parentId);
                var addedMatters = added.Select(a => new GMMatterPatent
                {
                    AppId = parentId,
                    MatId = a.MatId,
                    CaseNumber = parent.CaseNumber,
                    Country=parent.Country,
                    SubCase=parent.SubCase,
                    Patent = parent.AppTitle,
                }).ToList();
                addedMatters.Each(a => UpdateEntityStamps(a, a.GMPId));

                var updatedMatters = updated.Select(a => new GMMatterPatent
                {
                    GMPId = a.GMPId,
                    AppId = parentId,
                    MatId = a.MatId,
                    CaseNumber = parent.CaseNumber,
                    Country = parent.Country,
                    SubCase = parent.SubCase,
                    Patent = parent.AppTitle,
                    CreatedBy=a.CreatedBy,
                    DateCreated=a.DateCreated,
                    tStamp = a.tStamp,
                }).ToList();
                updatedMatters.Each(a => UpdateEntityStamps(a, a.GMPId));

                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _matterPatentService.Update(parentId, User.GetUserName(), updatedMatters, addedMatters, new List<GMMatterPatent>());
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Related Matter has been saved successfully."].ToString() :
                    _localizer["Related Matters have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        [Authorize(Policy = PatentAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> RelatedMatterDelete([Bind(Prefix = "deleted")] GMMatterPatent deleted)
        {
            if (deleted.GMPId >= 0)
            {
                await _matterPatentService.Update(deleted.AppId, User.GetUserName(), new List<GMMatterPatent>(), new List<GMMatterPatent>(), new List<GMMatterPatent>() { deleted });
                return Ok(new { success = _localizer["Related Matter has been deleted successfully."].ToString() });
            }
            return Ok();
        }


    }
}