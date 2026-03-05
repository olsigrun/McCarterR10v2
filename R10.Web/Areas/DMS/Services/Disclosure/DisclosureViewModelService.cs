using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.DMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Models;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.Services
{
    public class DisclosureViewModelService: IDisclosureViewModelService
    {
        private readonly IDisclosureService _disclosureService;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _sharedLocalizer;
        private readonly IDocumentService _docService;

        public DisclosureViewModelService(
                IDisclosureService disclosureService,
                IMapper mapper, 
                IStringLocalizer<SharedResource> sharedLocalizer,
                IDocumentService docService)

        {
            _disclosureService = disclosureService;

            _mapper = mapper;
            _sharedLocalizer = sharedLocalizer;
            _docService = docService;
        }


        public IQueryable<Disclosure> AddCriteria(IQueryable<Disclosure> disclosures, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (mainSearchFilters.Count > 0)
            {
                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("DueDate.")) != null)
                {
                    var actionDue = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.ActionDue");
                    var indicator = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.Indicator");
                    var dueDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.DueDateFrom");
                    var dueDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.DueDateTo");
                    var dateTakenFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.DateTakenFrom");
                    var dateTakenTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.DateTakenTo");

                    disclosures = disclosures.Where(d => d.ActionDues.Any(ad => ad.DueDates.Any(dd => (actionDue == null || EF.Functions.Like(dd.ActionDue, actionDue.Value)) &&
                                                                                                       (indicator == null || EF.Functions.Like(dd.Indicator, indicator.Value)) &&
                                                                                                       (dueDateFrom == null || dd.DueDate >= Convert.ToDateTime(dueDateFrom.Value)) &&
                                                                                                       (dueDateTo == null || dd.DueDate <= Convert.ToDateTime(dueDateTo.Value)) &&
                                                                                                       (dateTakenFrom == null || dd.DateTaken >= Convert.ToDateTime(dateTakenFrom.Value)) &&
                                                                                                       (dateTakenTo == null || dd.DateTaken <= Convert.ToDateTime(dateTakenTo.Value)))));
                    mainSearchFilters.Remove(actionDue);
                    mainSearchFilters.Remove(indicator);
                    mainSearchFilters.Remove(dueDateFrom);
                    mainSearchFilters.Remove(dueDateTo);
                    mainSearchFilters.Remove(dateTakenFrom);
                    mainSearchFilters.Remove(dateTakenTo);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("RelatedInv.")) != null)
                {
                    var caseNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedInv.CaseNumber");
                    var disclosureStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedInv.DisclosureStatus");
                    var invTitle = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedInv.InvTitle");
                    var owner = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedInv.OwnerCode");
                    var ownerName = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedInv.OwnerName");
                    var attorney = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedInv.AttorneyCode");
                    var attorneyName = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedInv.AttorneyName");


                    disclosures = disclosures.Where(d => d.InventionRelatedDisclosures.Any(ri => (caseNumber == null || EF.Functions.Like(ri.Invention.CaseNumber, caseNumber.Value)) &&
                                                                                       (disclosureStatus == null || EF.Functions.Like(ri.Invention.DisclosureStatus, disclosureStatus.Value)) &&
                                                                                       (invTitle == null || EF.Functions.Like(ri.Invention.InvTitle, invTitle.Value)) &&
                                                                                       (owner == null || ri.Invention.Owners.Any(a => EF.Functions.Like(a.Owner.OwnerCode, owner.Value))) &&
                                                                                       (ownerName == null || ri.Invention.Owners.Any(a => EF.Functions.Like(a.Owner.OwnerName, ownerName.Value))) &&
                                                                                       (attorney == null || (EF.Functions.Like(ri.Invention.Attorney1.AttorneyCode, attorney.Value) ||
                                                                                                             EF.Functions.Like(ri.Invention.Attorney2.AttorneyCode, attorney.Value) ||
                                                                                                             EF.Functions.Like(ri.Invention.Attorney3.AttorneyCode, attorney.Value)
                                                                                                            )) && 
                                                                                       (attorneyName == null || (EF.Functions.Like(ri.Invention.Attorney1.AttorneyName, attorneyName.Value) ||
                                                                                                             EF.Functions.Like(ri.Invention.Attorney2.AttorneyName, attorneyName.Value) ||
                                                                                                             EF.Functions.Like(ri.Invention.Attorney3.AttorneyName, attorneyName.Value)
                                                                                                            )) 
                    ));

                    mainSearchFilters.Remove(caseNumber);
                    mainSearchFilters.Remove(disclosureStatus);
                    mainSearchFilters.Remove(invTitle);
                    mainSearchFilters.Remove(owner);
                    mainSearchFilters.Remove(ownerName);
                    mainSearchFilters.Remove(attorney);
                    mainSearchFilters.Remove(attorneyName);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("RelatedApp.")) != null)
                {
                    var caseNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedApp.CaseNumber");
                    var country = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedApp.Country");
                    var subCase = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedApp.SubCase");
                    var caseType = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedApp.CaseType");
                    var applicationStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedApp.ApplicationStatus");
                    var appNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedApp.AppNumber");
                    var filDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedApp.FilDateFrom");
                    var filDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedApp.FilDateTo");
                    var patNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedApp.PatNumber");
                    var issDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedApp.IssDateFrom");
                    var issDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedApp.IssDateTo");
                    var countryName = mainSearchFilters.FirstOrDefault(f => f.Property == "RelatedApp.CountryName");

                    disclosures = disclosures.Where(d => d.InventionRelatedDisclosures.Any(ri => 
                                ri.Invention.CountryApplications.Any(ca => (caseNumber == null || EF.Functions.Like(ca.CaseNumber, caseNumber.Value) &&
                                                                           (country == null || EF.Functions.Like(ca.Country, country.Value)) &&
                                                                           (subCase == null || EF.Functions.Like(ca.SubCase, subCase.Value)) &&
                                                                           (caseType == null || EF.Functions.Like(ca.CaseType, caseType.Value)) &&
                                                                           (applicationStatus == null || EF.Functions.Like(ca.ApplicationStatus, applicationStatus.Value)) &&
                                                                           (appNumber == null || EF.Functions.Like(ca.AppNumber, appNumber.Value)) &&
                                                                           (filDateFrom == null || ca.FilDate >= Convert.ToDateTime(filDateFrom.Value)) &&
                                                                           (filDateTo == null || ca.FilDate <= Convert.ToDateTime(filDateTo.Value)) &&
                                                                           (patNumber == null || EF.Functions.Like(ca.PatNumber, patNumber.Value)) &&
                                                                           (issDateFrom == null || ca.IssDate >= Convert.ToDateTime(issDateFrom.Value)) &&
                                                                           (issDateTo == null || ca.IssDate <= Convert.ToDateTime(issDateTo.Value)) &&
                                                                           (countryName == null || EF.Functions.Like(ca.PatCountry.CountryName, countryName.Value))
                    ))));

                    mainSearchFilters.Remove(caseNumber);
                    mainSearchFilters.Remove(country);
                    mainSearchFilters.Remove(subCase);
                    mainSearchFilters.Remove(caseType);
                    mainSearchFilters.Remove(applicationStatus);
                    mainSearchFilters.Remove(appNumber);
                    mainSearchFilters.Remove(filDateFrom);
                    mainSearchFilters.Remove(filDateTo);
                    mainSearchFilters.Remove(patNumber);
                    mainSearchFilters.Remove(issDateFrom);
                    mainSearchFilters.Remove(issDateTo);
                    mainSearchFilters.Remove(countryName);

                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Client.")) != null)
                {
                    var clientCode = mainSearchFilters.FirstOrDefault(f => f.Property == "Client.ClientCode");
                    var clientName = mainSearchFilters.FirstOrDefault(f => f.Property == "Client.ClientName");

                    disclosures = disclosures.Where(d =>
                        (clientCode == null || EF.Functions.Like(d.Client.ClientCode, clientCode.Value)) &&
                        (clientName == null || EF.Functions.Like(d.Client.ClientName, clientName.Value))
                    );

                    mainSearchFilters.Remove(clientCode);
                    mainSearchFilters.Remove(clientName);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Owner.")) != null)
                {
                    var ownerCode = mainSearchFilters.FirstOrDefault(f => f.Property == "Owner.OwnerCode");
                    var ownerName = mainSearchFilters.FirstOrDefault(f => f.Property == "Owner.OwnerName");

                    disclosures = disclosures.Where(d => (ownerCode == null || EF.Functions.Like(d.Owner.OwnerCode, ownerCode.Value)) &&
                                                           (ownerName == null || EF.Functions.Like(d.Owner.OwnerName, ownerName.Value)));
                    mainSearchFilters.Remove(ownerCode);
                    mainSearchFilters.Remove(ownerName);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Attorney.")) != null)
                {
                    var attorneyCode = mainSearchFilters.FirstOrDefault(f => f.Property == "Attorney.AttorneyCode");
                    var attorneyName = mainSearchFilters.FirstOrDefault(f => f.Property == "Attorney.AttorneyName");

                    disclosures = disclosures.Where(d => (attorneyCode == null || EF.Functions.Like(d.Attorney.AttorneyCode, attorneyCode.Value)) &&
                                                         (attorneyName == null || EF.Functions.Like(d.Attorney.AttorneyName, attorneyName.Value)));
                    mainSearchFilters.Remove(attorneyCode);
                    mainSearchFilters.Remove(attorneyName);
                }

                var inventor = mainSearchFilters.FirstOrDefault(f => f.Property == "Inventor");
                if (inventor != null)
                {
                    disclosures = disclosures.Where(d => d.Inventors.Any(i => i.PatInventor.Inventor == inventor.Value));
                    mainSearchFilters.Remove(inventor);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Keywords.")) != null)
                {
                    var keyword = mainSearchFilters.FirstOrDefault(f => f.Property == "Keywords.Keyword");
                    disclosures = disclosures.Where(d => d.Keywords.Any(k => (keyword == null || EF.Functions.Like(k.Keyword, keyword.Value))));
                    mainSearchFilters.Remove(keyword);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Images.")) != null)
                {
                    var docName = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.DocName");

                    disclosures = disclosures.Where(a =>
                          _docService.DocDocuments.Any(d =>
                              (d.DocFolder.SystemType == SystemTypeCode.DMS && d.DocFolder.DataKey == "DMSId" && d.DocFolder.DataKeyValue == a.DMSId) &&
                              (docName == null || EF.Functions.Like(d.DocName, docName.Value))
                          )
                    );

                    mainSearchFilters.Remove(docName);
                }

                var relatedDMSDisclosureNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "DisclosureRelatedDisclosures.RelatedDisclosureNumber");
                if (relatedDMSDisclosureNumber != null)
                {
                    disclosures = disclosures.Where(w => w.DisclosureRelatedDisclosures.Any(a => EF.Functions.Like(a.RelatedDisclosure.DisclosureNumber, relatedDMSDisclosureNumber.Value)));
                    mainSearchFilters.Remove(relatedDMSDisclosureNumber);
                }

                var relatedDMSDisclosureTitle = mainSearchFilters.FirstOrDefault(f => f.Property == "DisclosureRelatedDisclosures.DisclosureTitle");
                if (relatedDMSDisclosureTitle != null)
                {
                    disclosures = disclosures.Where(w => w.DisclosureRelatedDisclosures.Any(a => EF.Functions.Like(a.RelatedDisclosure.DisclosureTitle, relatedDMSDisclosureTitle.Value)));
                    mainSearchFilters.Remove(relatedDMSDisclosureTitle);
                }

                var relatedDMSDisclosureStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "DisclosureRelatedDisclosures.DisclosureStatus");
                if (relatedDMSDisclosureStatus != null)
                {
                    disclosures = disclosures.Where(w => w.DisclosureRelatedDisclosures.Any(a => EF.Functions.Like(a.RelatedDisclosure.DisclosureStatus, relatedDMSDisclosureStatus.Value)));
                    mainSearchFilters.Remove(relatedDMSDisclosureStatus);
                }

                var relatedDMSDisclosureDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DisclosureRelatedDisclosures.DisclosureDateFrom");
                var relatedDMSDisclosureDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DisclosureRelatedDisclosures.DisclosureDateTo");
                if (relatedDMSDisclosureDateFrom != null && relatedDMSDisclosureDateTo == null)
                {
                    disclosures = disclosures.Where(w => w.DisclosureRelatedDisclosures.Any(a => a.RelatedDisclosure.DisclosureDate >= DateTime.Parse(relatedDMSDisclosureDateFrom.Value)));
                    mainSearchFilters.Remove(relatedDMSDisclosureDateFrom);
                }
                else if (relatedDMSDisclosureDateFrom == null && relatedDMSDisclosureDateTo != null)
                {
                    disclosures = disclosures.Where(w => w.DisclosureRelatedDisclosures.Any(a => a.RelatedDisclosure.DisclosureDate <= DateTime.Parse(relatedDMSDisclosureDateTo.Value)));
                    mainSearchFilters.Remove(relatedDMSDisclosureDateTo);
                }
                else if (relatedDMSDisclosureDateFrom != null && relatedDMSDisclosureDateTo != null)
                {
                    disclosures = disclosures.Where(w => w.DisclosureRelatedDisclosures.Any(a => a.RelatedDisclosure.DisclosureDate >= DateTime.Parse(relatedDMSDisclosureDateFrom.Value) && a.RelatedDisclosure.DisclosureDate <= DateTime.Parse(relatedDMSDisclosureDateTo.Value)));
                    mainSearchFilters.Remove(relatedDMSDisclosureDateFrom);
                    mainSearchFilters.Remove(relatedDMSDisclosureDateTo);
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
                                    disclosures = disclosures.Where(t => t.DMSQuestions.Any(q => q.QuestionId == id && q.Answer != null && q.Answer != "" && (DateTime)(object)q.Answer >= parsedDate));
                                }
                                else if (question.Property.EndsWith("To"))
                                {
                                    disclosures = disclosures.Where(t => t.DMSQuestions.Any(q => q.QuestionId == id && q.Answer != null && q.Answer != "" && (DateTime)(object)q.Answer <= parsedDate));
                                }
                            }
                            else
                            {
                                disclosures = disclosures.Where(t => t.DMSQuestions.Any(q => q.QuestionId == id && EF.Functions.Like(q.Answer, question.Value)));
                            }
                        }
                        mainSearchFilters.Remove(question);
                    }
                }

                if (mainSearchFilters.Any())
                {
                    disclosures = QueryHelper.BuildCriteria<Disclosure>(disclosures, mainSearchFilters);
                }
            }

            return disclosures;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<Disclosure> disclosures)
        {
            var model = disclosures.ProjectTo<DisclosureSearchResultViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(d => d.DisclosureNumber);

            var ids = await model.Select(d => d.DMSId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        //public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<DisclosureView> disclosures)
        //{
        //    var model = disclosures.ProjectTo<DisclosureSearchResultViewModel>();

        //    if (request.Sorts != null && request.Sorts.Any())
        //        model = model.ApplySorting(request.Sorts);
        //    else
        //        model = model.OrderBy(d => d.DisclosureNumber);

        //    var ids = await model.Select(i=> i.DMSId).ToArrayAsync();

        //    return new CPiDataSourceResult()
        //    {
        //        Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
        //        Total = ids.Length,
        //        Ids = ids
        //    };
        //}

        //public Disclosure ConvertViewModelToDisclosure(DisclosureDetailViewModel viewModel)
        //{
        //    var disclosure = _mapper.Map<R10.Core.Entities.DMS.Disclosure>(viewModel);
        //    return disclosure;
        //}

        public async Task<DisclosureDetailViewModel> CreateViewModelForDetailScreen(int id)
        {
            var disclosure = await _disclosureService.QueryableList.Where(d => d.DMSId == id).Include(d => d.Attorney)
                            .Include(d => d.Owner).Include(d => d.Client).FirstOrDefaultAsync();
            return _mapper.Map<DisclosureDetailViewModel>(disclosure);
        }

        public async Task<List<DMSQuestionTabViewModel>> GetQuestionTabList(int dmsId)
        {
            var questionTabs = new List<DMSQuestionTabViewModel>();
            if (dmsId == 0)
            {
                questionTabs = await _disclosureService.QuestionGroups.Where(g => g.DMSQuestionGuides.Any(guide => guide.GroupId == g.GroupId && guide.ActiveSwitch))
                                    .OrderBy(o => o.OrderOfEntry)
                                    .Select(r => new DMSQuestionTabViewModel { GroupName = r.GroupName.Replace(" ", ""), TabLabel = r.GroupName, GroupId = r.GroupId })
                                    .ToListAsync();
            }
            else
            {
                questionTabs = await _disclosureService.DMSQuestions.Where(q => q.DMSId == dmsId && q.DMSQuestionGuide.ActiveSwitch)
                                .Select(q => new { 
                                    q.DMSQuestionGuide.DMSQuestionGroup.GroupName, 
                                    q.DMSQuestionGuide.DMSQuestionGroup.GroupId, 
                                    q.DMSQuestionGuide.DMSQuestionGroup.OrderOfEntry })
                                .Distinct()
                                .OrderBy(g => g.OrderOfEntry)
                                .Select(r => new DMSQuestionTabViewModel { GroupName = r.GroupName.Replace(" ", ""), TabLabel = r.GroupName, GroupId = r.GroupId })
                                .ToListAsync();
            }            
            return questionTabs;
        }
    }
}
