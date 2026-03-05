using R10.Web.Helpers;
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
using R10.Core.Entities.Clearance;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Clearance.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Clearance.Controllers
{
    [Area("SearchRequest"), Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
    public class TmcQuestionController : BaseController
    {
        private readonly ITmcClearanceService _clearanceService;
        private readonly IChildEntityService<TmcClearance, TmcQuestion> _questionService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<TrademarkResource> _localizer;
        private readonly ITmcQuestionnaireService _questionnaireService;

        public TmcQuestionController(
                ITmcClearanceService clearanceService,
                IChildEntityService<TmcClearance, TmcQuestion> questionService,
                IMapper mapper,
                IStringLocalizer<TrademarkResource> localizer,
                ITmcQuestionnaireService questionnaireService
            )
        {
            _clearanceService = clearanceService;
            _questionService = questionService;
            _mapper = mapper;
            _localizer = localizer;
            _questionnaireService = questionnaireService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int tmcId, int groupId)
        {
            var result = await _questionService.QueryableList
                                    .Where(q => q.TmcId == tmcId && q.TmcQuestionGuide.GroupId == groupId && q.TmcQuestionGuide.ActiveSwitch)
                                    .OrderBy(q => q.TmcQuestionGuide.OrderOfEntry)
                                    .ProjectTo<TmcQuestionViewModel>().ToListAsync();

            var userCanEditQuestions = await _clearanceService.UserCanEditClearance(tmcId);
            if (userCanEditQuestions)
            {
                result.ForEach(vm => vm.CanEdit = true);
            }

            return Json(result.ToDataSourceResult(request));
        }

        //[Authorize(Policy = DMSAuthorizationPolicy.Inventor)]
        public async Task<IActionResult> GridUpdate(int tmcId,
            [Bind(Prefix = "updated")] IEnumerable<TmcQuestionViewModel> updated,
            [Bind(Prefix = "new")] IEnumerable<TmcQuestionViewModel> added,
            [Bind(Prefix = "deleted")] IEnumerable<TmcQuestionViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _questionService.Update(tmcId, User.GetUserName(),
                    _mapper.Map<List<TmcQuestion>>(updated),
                    _mapper.Map<List<TmcQuestion>>(added),
                    _mapper.Map<List<TmcQuestion>>(deleted)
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
            var data = await _questionnaireService.TmcQuestionGuideChildren.AsNoTracking().Where(d => d.QuestionId == questionId)
                                                    .OrderBy(o => o.OrderOfEntry)
                                                    .Select(d => new { Text = d.Description, Value = d.Description })
                                                    .ToListAsync();
            return Json(data);
        }
    }
}