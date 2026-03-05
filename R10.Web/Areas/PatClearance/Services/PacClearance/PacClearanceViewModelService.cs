using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core;
using R10.Core.Entities.PatClearance;
using R10.Core.Interfaces;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.PatClearance.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading.Tasks;
using System.Globalization;

namespace R10.Web.Areas.PatClearance.Services
{
    public class PacClearanceViewModelService : IPacClearanceViewModelService
    {
        private readonly IPacClearanceService _clearanceService;
        private readonly IMapper _mapper;
        private readonly IDocumentService _docService;

        public PacClearanceViewModelService(
               IPacClearanceService clearanceService,
               IMapper mapper,
               IDocumentService docService
            )
        {
            _clearanceService = clearanceService;
            _mapper = mapper;
            _docService = docService;
        }

        public IQueryable<PacClearance> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<PacClearance> clearances)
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

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Images.")) != null)
                {
                    var docName = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.DocName");

                    clearances = clearances.Where(a =>
                          _docService.DocDocuments.Any(d =>
                              (d.DocFolder.SystemType == SystemTypeCode.PatClearance && d.DocFolder.DataKey == "PacId" && d.DocFolder.DataKeyValue == a.PacId) &&
                              (docName == null || EF.Functions.Like(d.DocName, docName.Value))
                          )
                    );

                    mainSearchFilters.Remove(docName);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Questionnaire.")) != null)
                {
                    var questions = mainSearchFilters.Where(d => d.Property.StartsWith("Questionnaire.")).ToList();   
                    
                    foreach(var question in questions)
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
                                    clearances = clearances.Where(t => t.PacQuestions.Any(q => q.QuestionId == id && q.Answer != null && q.Answer != "" && (DateTime)(object)q.Answer >= parsedDate));
                                }
                                else if (question.Property.EndsWith("To"))
                                {
                                    clearances = clearances.Where(t => t.PacQuestions.Any(q => q.QuestionId == id && q.Answer != null && q.Answer != "" && (DateTime)(object)q.Answer <= parsedDate));                                   
                                }                                
                            }
                            else
                            {
                                clearances = clearances.Where(t => t.PacQuestions.Any(q => q.QuestionId == id && EF.Functions.Like(q.Answer, question.Value)));
                            }
                        }
                        mainSearchFilters.Remove(question);
                    }                    
                }

                //--------------------------------->>>>>>>>>>>>>>>>>>>>>>>>>>>>

                if (mainSearchFilters.Any())
                    clearances = QueryHelper.BuildCriteria<PacClearance>(clearances, mainSearchFilters);
            }
            return clearances;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<PacClearance> clearances)
        {
            var model = clearances.ProjectTo<PacClearanceSearchResultViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderByDescending(Pac => Pac.DateRequested);

            var ids = await model.Select(Pac => Pac.PacId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        public PacClearance ConvertViewModelToPacClearance(PacClearanceDetailViewModel viewModel)
        {
            var clearance = _mapper.Map<PacClearance>(viewModel);
            return clearance;
        }

        // updated  - patterned from GMMatterViewModelService.CreateViewModelForDetailScreen 
        //          - use automapper ProjectTo for SQL to select only needed fields (http://docs.automapper.org/en/stable/Queryable-Extensions.html)
        public async Task<PacClearanceDetailViewModel> CreateViewModelForDetailScreen(int id)
        {
            var viewModel = new PacClearanceDetailViewModel();

            if (id > 0)
                viewModel = await _clearanceService.QueryableList
                                .ProjectTo<PacClearanceDetailViewModel>().SingleOrDefaultAsync(t => t.PacId == id);

            return viewModel;
        }

        public IQueryable<CaseNumberLookupViewModel> GetCaseNumbersList(IQueryable<PacClearance> clearances, DataSourceRequest request, string textProperty, string text, FilterType filterType)
        {
            if (request.Filters?.Count > 0)
            {
                text = ((FilterDescriptor)request.Filters[0]).Value as string;
            }

            clearances = QueryHelper.BuildCriteria(clearances, textProperty, text, filterType);
            var result = clearances.Select(t => new CaseNumberLookupViewModel { Id = t.PacId, CaseNumber = t.CaseNumber }).OrderBy(t => t.CaseNumber).Distinct();
            return result;
        }

        public async Task<CaseNumberLookupViewModel> CaseNumberSearchValueMapper(IQueryable<PacClearance> clearances, string value)
        {
            var result = await clearances.Where(t => t.CaseNumber == value)
                .Select(t => new CaseNumberLookupViewModel { Id = t.PacId, CaseNumber = t.CaseNumber }).FirstOrDefaultAsync();
            return result;
        }
       
        public async Task<List<PacQuestionTabViewModel>> GetQuestionTabList(int pacId)
        {
            var questionTabs = new List<PacQuestionTabViewModel>();
            if (pacId == 0)
            {
                questionTabs = await _clearanceService.QuestionGroups.Where(g => g.PacQuestionGuides.Any(guide => guide.GroupId == g.GroupId && guide.ActiveSwitch))
                                    .OrderBy(o => o.OrderOfEntry)
                                    .Select(r => new PacQuestionTabViewModel { GroupName = r.GroupName.Replace(" ", ""), TabLabel = r.GroupName, GroupId = r.GroupId })
                                    .ToListAsync();
            }
            else
            {
                questionTabs = await _clearanceService.PacQuestions.Where(q => q.PacId == pacId && q.PacQuestionGuide.ActiveSwitch)
                                .Select(q => new {
                                    q.PacQuestionGuide.PacQuestionGroup.GroupName,
                                    q.PacQuestionGuide.PacQuestionGroup.GroupId,
                                    q.PacQuestionGuide.PacQuestionGroup.OrderOfEntry
                                })
                                .Distinct()
                                .OrderBy(g => g.OrderOfEntry)
                                .Select(r => new PacQuestionTabViewModel { GroupName = r.GroupName.Replace(" ", ""), TabLabel = r.GroupName, GroupId = r.GroupId })
                                .ToListAsync();
            }
            return questionTabs;
        }
    }
}