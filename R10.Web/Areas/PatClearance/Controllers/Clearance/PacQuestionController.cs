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
using R10.Core.Entities.PatClearance;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.PatClearance.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.PatClearance.Controllers
{
    [Area("PatClearance"), Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
    public class PacQuestionController : BaseController
    {
        private readonly IPacClearanceService _clearanceService;
        private readonly IChildEntityService<PacClearance, PacQuestion> _questionService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<PatentResource> _localizer;
        private readonly IPacQuestionnaireService _questionnaireService;

        public PacQuestionController(
                IPacClearanceService clearanceService,
                IChildEntityService<PacClearance, PacQuestion> questionService,
                IMapper mapper,
                IStringLocalizer<PatentResource> localizer,
                IPacQuestionnaireService questionnaireService
            )
        {
            _clearanceService = clearanceService;
            _questionService = questionService;
            _mapper = mapper;
            _localizer = localizer;
            _questionnaireService = questionnaireService;
        }

        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int pacId, int groupId)
        {
            var result = await _questionService.QueryableList
                                    .Where(q => q.PacId == pacId && q.PacQuestionGuide.GroupId == groupId && q.PacQuestionGuide.ActiveSwitch)
                                    .OrderBy(q => q.PacQuestionGuide.OrderOfEntry)
                                    .ProjectTo<PacQuestionViewModel>().ToListAsync();

            var userCanEditQuestions = await _clearanceService.UserCanEditClearance(pacId);
            if (userCanEditQuestions)
            {
                result.ForEach(vm => vm.CanEdit = true);
            }

            return Json(result.ToDataSourceResult(request));
        }

        public async Task<IActionResult> GridUpdate(int pacId,
            [Bind(Prefix = "updated")] IEnumerable<PacQuestionViewModel> updated,
            [Bind(Prefix = "new")] IEnumerable<PacQuestionViewModel> added,
            [Bind(Prefix = "deleted")] IEnumerable<PacQuestionViewModel> deleted)
        {
            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                await _questionService.Update(pacId, User.GetUserName(),
                    _mapper.Map<List<PacQuestion>>(updated),
                    _mapper.Map<List<PacQuestion>>(added),
                    _mapper.Map<List<PacQuestion>>(deleted)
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
            var data = await _questionnaireService.PacQuestionGuideChildren.AsNoTracking().Where(d => d.QuestionId == questionId)
                                                    .OrderBy(o => o.OrderOfEntry)
                                                    .Select(d => new { Text = d.Description, Value = d.Description })
                                                    .ToListAsync();
            return Json(data);
        }

        public async Task<IActionResult> GetQuestionAnswerList(int questionId)
        {
            var data = await _questionService.QueryableList.AsNoTracking()
                                            .Where(d => d.QuestionId == questionId && !string.IsNullOrEmpty(d.Answer)) 
                                            .Select(d => new { Text = d.Answer, Value = d.Answer })
                                            .ToListAsync();
            return Json(data);
        }
    }
}