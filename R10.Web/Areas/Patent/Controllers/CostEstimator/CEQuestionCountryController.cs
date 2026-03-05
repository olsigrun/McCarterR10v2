using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.UI;
using Kendo.Mvc.Extensions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Interfaces;
using R10.Web.Security;
using R10.Web.Models;
using R10.Web.Models.PageViewModels;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Core.Helpers;
using ActiveQueryBuilder.Core;
using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessCostEstimator)]
    public class CEQuestionCountryController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IChildEntityService<PatCostEstimator, PatCEQuestionCountry> _questionCountryService;
        private readonly IStringLocalizer<CostEstimatorResource> _localizer;
        private readonly IMapper _mapper;
        private readonly IPatCostEstimatorService _costEstimatorService;
        private readonly IChildEntityService<PatCostEstimator, PatCostEstimatorCountry> _costEstCountryService;
        private readonly IPatCECountrySetupService _ceCountrySetupService;

        public CEQuestionCountryController(
            IAuthorizationService authService,
            IChildEntityService<PatCostEstimator, PatCEQuestionCountry> questionService,
            IPatCostEstimatorService costEstimatorService,
            IStringLocalizer<CostEstimatorResource> localizer, 
            IMapper mapper,
            IChildEntityService<PatCostEstimator, PatCostEstimatorCountry> costEstCountryService,
            IPatCECountrySetupService ceCountrySetupService
            )
        {
            _authService = authService;
            _questionCountryService = questionService;
            _costEstimatorService = costEstimatorService;
            _localizer = localizer;
            _mapper = mapper;
            _costEstCountryService = costEstCountryService;
            _ceCountrySetupService = ceCountrySetupService;
        }
        
        public async Task<IActionResult> GridRead([DataSourceRequest] DataSourceRequest request, int id, int ceCountryId = 0)
        {
            //Get main questions only
            var mainQuestions = await _questionCountryService.QueryableList.AsNoTracking()
                                    .Where(p => p.KeyId == id && p.PatCECountryCost.ActiveSwitch && p.CCId == null
                                        && (ceCountryId == 0 || p.PatCECountryCost.CECountryId == ceCountryId)
                                        && p.PatCECountryCost.DataType != CECostDataType.String
                                    )
                                    .OrderBy(o => o.PatCECountryCost.OrderOfEntry)
                                    .ProjectTo<PatCEQuestionCountryViewModel>()
                                    .ToListAsync();

            //Get boolean children questions for BOOLEAN 
            var childrenBoolQuestions = await _questionCountryService.QueryableList.AsNoTracking()
                                    .Where(p => p.KeyId == id && p.PatCECountryCostChild.CActiveSwitch                                        
                                        && p.PatCECountryCostChild.CDataType == CECostDataType.Boolean
                                    )
                                    .OrderBy(o => o.PatCECountryCost.OrderOfEntry)
                                    .Select(d => new PatCEQuestionCountryViewModel()
                                    {
                                        EntityId = d.EntityId,
                                        KeyId = d.KeyId,
                                        CostId = d.CostId,
                                        CCId = d.CCId,
                                        Answer = d.Answer ?? "",
                                        QuestionGuide = d.PatCECountryCostChild.CDescription,
                                        AnswerType = d.PatCECountryCostChild.CDataType.GetDisplayName(),
                                        CreatedBy = d.CreatedBy,
                                        UpdatedBy = d.UpdatedBy,
                                        DateCreated = d.DateCreated,
                                        LastUpdate = d.LastUpdate,
                                        tStamp = d.tStamp
                                    })
                                    .ToListAsync();

            //Get numeric children questions for BOOLEAN 
            var childrenNumQuestions = await _questionCountryService.QueryableList.AsNoTracking()
                                    .Where(p => p.KeyId == id && p.PatCECountryCostChild.CActiveSwitch
                                        && p.PatCECountryCostChild.CDataType == CECostDataType.Numeric
                                    )
                                    .OrderBy(o => o.PatCECountryCost.OrderOfEntry)
                                    .Select(d => new PatCEQuestionCountryViewModel()
                                    {
                                        EntityId = d.EntityId,
                                        KeyId = d.KeyId,
                                        CostId = d.CostId,
                                        CCId = d.CCId,
                                        Answer = d.Answer ?? "",
                                        QuestionGuide = d.PatCECountryCostChild.CDescription,
                                        AnswerType = d.PatCECountryCostChild.CDataType.GetDisplayName(),
                                        CreatedBy = d.CreatedBy,
                                        UpdatedBy = d.UpdatedBy,
                                        DateCreated = d.DateCreated,
                                        LastUpdate = d.LastUpdate,
                                        tStamp = d.tStamp
                                    })
                                    .ToListAsync();

            //Combine/reorder main and children questions
            var result = new List<PatCEQuestionCountryViewModel>();
            foreach(var main in mainQuestions)
            {
                result.Add(main);
                result.AddRange(childrenBoolQuestions.Where(d => d.CostId == main.CostId));

                //Get numeric children questions for BOOLEAN - only get the first item
                result.AddRange(childrenNumQuestions.Where(d => d.CostId == main.CostId)
                                    .GroupBy(grp => grp.QuestionGuide)
                                    .Select(d => new PatCEQuestionCountryViewModel()
                                    {
                                        EntityId = d.First().EntityId,
                                        KeyId = d.First().KeyId,
                                        CostId = d.First().CostId,
                                        CCId = d.First().CCId,
                                        Answer = d.First().Answer ?? "",
                                        QuestionGuide = d.First().QuestionGuide,
                                        AnswerType = d.First().AnswerType,
                                        CreatedBy = d.First().CreatedBy,
                                        UpdatedBy = d.First().UpdatedBy,
                                        DateCreated = d.First().DateCreated,
                                        LastUpdate = d.First().LastUpdate,
                                        tStamp = d.First().tStamp,
                                        IsNumericGrp = true
                                    })
                                    .ToList());
            }           

            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentAuthorizationPolicy.CostEstimatorModify)]
        public async Task<IActionResult> GridUpdate(int id,
            [Bind(Prefix = "updated")] IEnumerable<PatCEQuestionCountryViewModel> updated,
            [Bind(Prefix = "new")] IEnumerable<PatCEQuestionCountryViewModel> added,
            [Bind(Prefix = "deleted")] IEnumerable<PatCEQuestionCountryViewModel> deleted)
        {
            //no delete validation
            var canDelete = (await _authService.AuthorizeAsync(User, PatentAuthorizationPolicy.CostEstimatorCanDelete)).Succeeded;
            if (deleted.Any() && !canDelete)
                return Forbid("Not authorized.");

            if (updated.Any() || added.Any() || deleted.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                var updatedList = _mapper.Map<List<PatCEQuestionCountry>>(updated);
                //Update answers for numeric children questions for BOOLEAN                
                if (updated.Any(d => d.IsNumericGrp))
                {
                    var numQuestions = _questionCountryService.QueryableList
                                    .Where(p => p.KeyId == id && p.PatCECountryCostChild.CActiveSwitch
                                        && p.PatCECountryCostChild.CDataType == CECostDataType.Numeric
                                    ) 
                                    .Select(d => new PatCEQuestionCountryViewModel()
                                    {
                                        EntityId = d.EntityId,
                                        KeyId = d.KeyId,
                                        CostId = d.CostId,
                                        CCId = d.CCId,
                                        Answer = d.Answer ?? "",
                                        QuestionGuide = d.PatCECountryCostChild.CDescription,
                                        AnswerType = d.PatCECountryCostChild.CDataType.GetDisplayName(),
                                        CreatedBy = d.CreatedBy,
                                        UpdatedBy = d.UpdatedBy,
                                        DateCreated = d.DateCreated,
                                        LastUpdate = d.LastUpdate,
                                        tStamp = d.tStamp,
                                        IsNumericGrp = true
                                    })
                                    .AsEnumerable()
                                    .Where(d => !updated.Any(u => u.EntityId == d.EntityId))
                                    .ToList();

                    foreach(var item in numQuestions)
                    {
                        var updatedAns = updated.Where(u => u.IsNumericGrp && u.CostId == item.CostId && u.QuestionGuide == item.QuestionGuide).Select(u => u.Answer).FirstOrDefault();

                        if (!string.IsNullOrEmpty(updatedAns))
                        {
                            item.Answer = updatedAns;
                            updatedList.AddRange(_mapper.Map<List<PatCEQuestionCountry>>(new List<PatCEQuestionCountryViewModel> { item }));
                        }
                    }
                }

                await _questionCountryService.Update(id, User.GetUserName(),
                    updatedList,
                    _mapper.Map<List<PatCEQuestionCountry>>(added),
                    _mapper.Map<List<PatCEQuestionCountry>>(deleted)
                    );                

                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                    _localizer["Answer has been saved successfully."].ToString() :
                    _localizer["Answers have been saved successfully"].ToString();
                return Ok(new { success = success });
            }
            return Ok();
        }
    }
}