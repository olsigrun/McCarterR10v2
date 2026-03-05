using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core;
using R10.Core.Entities.Clearance;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Clearance.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading.Tasks;
using R10.Core.Entities.DMS;

namespace R10.Web.Areas.Clearance.Services
{
    public class TmcClearanceViewModelService : ITmcClearanceViewModelService
    {
        private readonly ITmcClearanceService _clearanceService;
        private readonly IMapper _mapper;
        private readonly IDocumentService _docService;

        public TmcClearanceViewModelService(
               ITmcClearanceService clearanceService,
               IMapper mapper,
               IDocumentService docService
            )
        {
            _clearanceService = clearanceService;
            _mapper = mapper;
            _docService = docService;
        }

        public IQueryable<TmcClearance> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<TmcClearance> clearances)
        {
            if (mainSearchFilters.Count > 0)
            {
                var clearanceStatusOp = mainSearchFilters.GetFilterOperator("ClearanceStatusOp");
                var clearanceStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "ClearanceStatus");
                if (clearanceStatus != null)
                {
                    clearanceStatus.Operator = clearanceStatusOp;
                    var statuses = clearanceStatus.GetValueList();

                    if (statuses.Count > 0)
                    {
                        if (clearanceStatus.Operator == "eq")
                            clearances = clearances.Where(m => statuses.Contains(m.ClearanceStatus));
                        else
                            clearances = clearances.Where(m => !statuses.Contains(m.ClearanceStatus));

                        mainSearchFilters.Remove(clearanceStatus);
                    }
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("MarkInfo.")) != null)
                {
                    var trademarkTagline = mainSearchFilters.FirstOrDefault(f => f.Property == "MarkInfo.TmcTagline");
                    clearances = clearances.Where(c => c.TmcQuestions.Any(q => q.TmcQuestionGuide.GroupId == 1 && q.TmcQuestionGuide.OrderOfEntry == 1
                                                                                    && (trademarkTagline == null || EF.Functions.Like(q.Answer, trademarkTagline.Value))
                                                                                    )
                                                    );

                    mainSearchFilters.Remove(trademarkTagline);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Client.")) != null)
                {
                    var clientCode = mainSearchFilters.FirstOrDefault(f => f.Property == "Client.ClientCode");
                    var clientName = mainSearchFilters.FirstOrDefault(f => f.Property == "Client.ClientName");

                    clearances = clearances.Where(t =>
                        (clientCode == null || EF.Functions.Like(t.Client.ClientCode, clientCode.Value)) &&
                        (clientName == null || EF.Functions.Like(t.Client.ClientName, clientName.Value))
                    );

                    mainSearchFilters.Remove(clientCode);
                    mainSearchFilters.Remove(clientName);
                }

                var country = mainSearchFilters.FirstOrDefault(f => f.Property == "Country");
                if (country != null)
                {
                    clearances = clearances.Where(t =>
                        country == null || EF.Functions.Like(t.NAmerica, country.Value)
                        || EF.Functions.Like(t.CSAmerica, country.Value)
                        || EF.Functions.Like(t.Europe, country.Value)
                        || EF.Functions.Like(t.MiddleEast, country.Value)
                        || EF.Functions.Like(t.Africa, country.Value)
                        || EF.Functions.Like(t.Asia, country.Value)
                        || EF.Functions.Like(t.Oceana, country.Value)
                    );

                    mainSearchFilters.Remove(country);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Images.")) != null)
                {
                    var docName = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.DocName");

                    clearances = clearances.Where(a =>
                          _docService.DocDocuments.Any(d =>
                              (d.DocFolder.SystemType == SystemTypeCode.Clearance && d.DocFolder.DataKey == "TmcId" && d.DocFolder.DataKeyValue == a.TmcId) &&
                              (docName == null || EF.Functions.Like(d.DocName, docName.Value))
                          )
                    );

                    mainSearchFilters.Remove(docName);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Questionnaire.")) != null)
                {
                    var questions = mainSearchFilters.Where(d => d.Property.StartsWith("Questionnaire.")).ToList();

                    foreach (var question in questions)
                    {
                        var questionInfo = question.Property.Split(".")[1];
                        var groupId = questionInfo.Split("_")[0];
                        var answerType = questionInfo.Split("_")[1];
                        var questionId = questionInfo.Split("_")[2];

                        if (Int32.TryParse(questionId, out var id))
                        {
                            if (answerType.Contains("datetime") && DateTime.TryParse(question.Value, out DateTime parsedDate))
                            {
                                if (question.Property.EndsWith("From"))
                                {
                                    clearances = clearances.Where(t => t.TmcQuestions.Any(q => q.QuestionId == id && q.Answer != null && q.Answer != "" && (DateTime)(object)q.Answer >= parsedDate));
                                }
                                else if (question.Property.EndsWith("To"))
                                {
                                    clearances = clearances.Where(t => t.TmcQuestions.Any(q => q.QuestionId == id && q.Answer != null && q.Answer != "" && (DateTime)(object)q.Answer <= parsedDate));
                                }
                            }
                            else
                            {
                                clearances = clearances.Where(t => t.TmcQuestions.Any(q => q.QuestionId == id && EF.Functions.Like(q.Answer, question.Value)));
                            }
                        }
                        mainSearchFilters.Remove(question);
                    }
                }
                //--------------------------------->>>>>>>>>>>>>>>>>>>>>>>>>>>>

                if (mainSearchFilters.Any())
                    clearances = QueryHelper.BuildCriteria<TmcClearance>(clearances, mainSearchFilters);
            }
            return clearances;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<TmcClearance> clearances)
        {
            var model = clearances.ProjectTo<TmcClearanceSearchResultViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderByDescending(Tmc => Tmc.DateRequested);

            var ids = await model.Select(Tmc => Tmc.TmcId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        public TmcClearance ConvertViewModelToTmcClearance(TmcClearanceDetailViewModel viewModel)
        {
            var clearance = _mapper.Map<TmcClearance>(viewModel);
            return clearance;
        }

        // updated  - patterned from GMMatterViewModelService.CreateViewModelForDetailScreen 
        //          - use automapper ProjectTo for SQL to select only needed fields (http://docs.automapper.org/en/stable/Queryable-Extensions.html)
        public async Task<TmcClearanceDetailViewModel> CreateViewModelForDetailScreen(int id)
        {
            var viewModel = new TmcClearanceDetailViewModel();

            if (id > 0)
                viewModel = await _clearanceService.QueryableList
                                .ProjectTo<TmcClearanceDetailViewModel>().SingleOrDefaultAsync(t => t.TmcId == id);

            return viewModel;
        }

        public IQueryable<CaseNumberLookupViewModel> GetCaseNumbersList(IQueryable<TmcClearance> clearances, DataSourceRequest request, string textProperty, string text, FilterType filterType)
        {
            if (request.Filters?.Count > 0)
            {
                text = ((FilterDescriptor)request.Filters[0]).Value as string;
            }

            clearances = QueryHelper.BuildCriteria(clearances, textProperty, text, filterType);
            var result = clearances.Select(t => new CaseNumberLookupViewModel { Id = t.TmcId, CaseNumber = t.CaseNumber }).OrderBy(t => t.CaseNumber).Distinct();
            return result;
        }

        public async Task<CaseNumberLookupViewModel> CaseNumberSearchValueMapper(IQueryable<TmcClearance> clearances, string value)
        {
            var result = await clearances.Where(t => t.CaseNumber == value)
                .Select(t => new CaseNumberLookupViewModel { Id = t.TmcId, CaseNumber = t.CaseNumber }).FirstOrDefaultAsync();
            return result;
        }
       
        public async Task<List<TmcQuestionTabViewModel>> GetQuestionTabList(int tmcId)
        {
            var questionTabs = new List<TmcQuestionTabViewModel>();
            if (tmcId == 0)
            {
                questionTabs = await _clearanceService.QuestionGroups.Where(g => g.TmcQuestionGuides.Any(guide => guide.GroupId == g.GroupId && guide.ActiveSwitch))
                                    .OrderBy(o => o.OrderOfEntry)
                                    .Select(r => new TmcQuestionTabViewModel { GroupName = r.GroupName.Replace(" ", ""), TabLabel = r.GroupName, GroupId = r.GroupId })
                                    .ToListAsync();
            }
            else
            {
                questionTabs = await _clearanceService.TmcQuestions.Where(q => q.TmcId == tmcId && q.TmcQuestionGuide.ActiveSwitch)
                                .Select(q => new {
                                    q.TmcQuestionGuide.TmcQuestionGroup.GroupName,
                                    q.TmcQuestionGuide.TmcQuestionGroup.GroupId,
                                    q.TmcQuestionGuide.TmcQuestionGroup.OrderOfEntry
                                })
                                .Distinct()
                                .OrderBy(g => g.OrderOfEntry)
                                .Select(r => new TmcQuestionTabViewModel { GroupName = r.GroupName.Replace(" ", ""), TabLabel = r.GroupName, GroupId = r.GroupId })
                                .ToListAsync();
            }
            return questionTabs;
        }
    }
}