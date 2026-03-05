using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core;
using R10.Core.Entities.DMS;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Security;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSQuestionController : BaseController
    {
        private readonly IDisclosureService _disclosureService;
        private readonly IDMSInventorService _dmsInventorService;
        private readonly IChildEntityService<Disclosure, DMSQuestion> _questionService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IDMSQuestionnaireService _questionGroupService;

        public DMSQuestionController(
                IDisclosureService disclosureService,
                IDMSInventorService dmsInventorService,
                IChildEntityService<Disclosure, DMSQuestion> questionService,
                IMapper mapper,
                IStringLocalizer<SharedResource> localizer,
                IDMSQuestionnaireService questionGroupService
            )
        {
            _disclosureService = disclosureService;
            _dmsInventorService = dmsInventorService;
            _questionService = questionService;
            _mapper = mapper;
            _localizer = localizer;
            _questionGroupService = questionGroupService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int dmsId, int groupId)
        {
            var result = await _questionService.QueryableList
                                    .Where(q => q.DMSId == dmsId && q.DMSQuestionGuide.GroupId == groupId && q.DMSQuestionGuide.ActiveSwitch)
                                    .OrderBy(q => q.DMSQuestionGuide.OrderOfEntry)
                                    .ProjectTo<DisclosureQuestionViewModel>().ToListAsync();

            var userCanEditQuestions = await _disclosureService.UserCanEditDisclosure(dmsId);
            if (userCanEditQuestions)
            {
                result.ForEach(vm => vm.CanEdit = true);
            }

            return Json(result.ToDataSourceResult(request));
        }

        //[Authorize(Policy = DMSAuthorizationPolicy.Inventor)]
        public async Task<IActionResult> GridUpdate(int dmsId, 
            [Bind(Prefix = "updated")]IEnumerable<DisclosureQuestionViewModel> updated,
            [Bind(Prefix = "new")]IEnumerable<DisclosureQuestionViewModel> added,
            [Bind(Prefix = "deleted")]IEnumerable<DisclosureQuestionViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _questionService.Update(dmsId, User.GetUserName(),
                    _mapper.Map<List<DMSQuestion>>(updated),
                    _mapper.Map<List<DMSQuestion>>(added),
                    _mapper.Map<List<DMSQuestion>>(deleted)
                    );
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Answer has been saved successfully."].ToString() :
                    _localizer["Answers have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }

        public async Task<IActionResult> GetQuestionSelectionList(int questionId)
        {
            var data = await _questionGroupService.DMSQuestionGuideChildren.AsNoTracking().Where(d => d.QuestionId == questionId)
                                                    .OrderBy(o => o.OrderOfEntry)
                                                    .Select(d => new { Text = d.Description, Value = d.Description })
                                                    .ToListAsync();
            return Json(data);
        }
    }
}
