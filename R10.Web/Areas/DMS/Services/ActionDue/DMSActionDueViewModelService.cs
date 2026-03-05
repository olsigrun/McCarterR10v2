using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core;
using R10.Core.Entities.DMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.Services
{
    public class DMSActionDueViewModelService : IDMSActionDueViewModelService
    {
        private readonly IActionDueService<DMSActionDue, DMSDueDate> _actionDueService;
        private readonly IDisclosureService _disclosureService;
        private readonly IMapper _mapper;
        private Expression<Func<DMSDueDate, bool>> _duedateCriteria;

        public DMSActionDueViewModelService(IActionDueService<DMSActionDue, DMSDueDate> costTrackingService, IDisclosureService disclosureService, IMapper mapper)
        {
            _actionDueService = costTrackingService;
            _disclosureService = disclosureService;
            _mapper = mapper;
        }

        public IQueryable<DMSActionDueDiscInfoViewModel> DiscInfo => _disclosureService.QueryableList.ProjectTo<DMSActionDueDiscInfoViewModel>();

        public IQueryable<DMSActionDue> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<DMSActionDue> actionsDue)
        {
            _duedateCriteria = BuildDueDateCriteria(mainSearchFilters);
            if (mainSearchFilters.Count > 0)
            {
                var disclosureStatusOp = mainSearchFilters.GetFilterOperator("DisclosureStatusOp");
                var disclosureStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "Disclosure.DMSDisclosureStatus");
                if (disclosureStatus != null)
                {
                    disclosureStatus.Operator = disclosureStatusOp;
                    var disclosureStatuses = disclosureStatus.GetValueList();

                    if (disclosureStatuses.Count > 0)
                    {
                        if (disclosureStatus.Operator == "eq")
                            actionsDue = actionsDue.Where(ad => disclosureStatuses.Contains(ad.Disclosure.DisclosureStatus));
                        else
                            actionsDue = actionsDue.Where(ad => !disclosureStatuses.Contains(ad.Disclosure.DisclosureStatus));

                        mainSearchFilters.Remove(disclosureStatus);
                    }
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("DueDates.")) != null)
                {
                    var actionDue = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.ActionDue");
                    var indicator = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.Indicator");
                    var dueDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DueDateFrom");
                    var dueDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DueDateTo");
                    var dateTakenFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DateTakenFrom");
                    var dateTakenTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DateTakenTo");
                    var outstandingOnly = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.ShowOutstandingActionsOnly");

                    actionsDue = actionsDue.Where(ad => ad.DueDates.Any(d => (actionDue == null || EF.Functions.Like(d.ActionDue, actionDue.Value)) &&
                                                                             (indicator == null || EF.Functions.Like(d.Indicator, indicator.Value)) &&
                                                                             (dueDateFrom == null || d.DueDate >= Convert.ToDateTime(dueDateFrom.Value)) &&
                                                                             (dueDateTo == null || d.DueDate <= Convert.ToDateTime(dueDateTo.Value)) &&
                                                                             (dateTakenFrom == null || d.DateTaken >= Convert.ToDateTime(dateTakenFrom.Value)) &&
                                                                             (dateTakenTo == null || d.DateTaken <= Convert.ToDateTime(dateTakenTo.Value)) &&
                                                                             (outstandingOnly == null || d.DateTaken == null)));

                    mainSearchFilters.Remove(actionDue);
                    mainSearchFilters.Remove(indicator);
                    mainSearchFilters.Remove(dueDateFrom);
                    mainSearchFilters.Remove(dueDateTo);
                    mainSearchFilters.Remove(dateTakenFrom);
                    mainSearchFilters.Remove(dateTakenTo);
                    mainSearchFilters.Remove(outstandingOnly);
                }


                if (mainSearchFilters.Any())
                    actionsDue = QueryHelper.BuildCriteria<DMSActionDue>(actionsDue, mainSearchFilters);
            }

            return actionsDue;
        }

        public DMSActionDue ConvertViewModelToActionDue(DMSActionDueDetailViewModel viewModel)
        {
            return _mapper.Map<DMSActionDue>(viewModel);
        }

        public async Task<DMSActionDueDetailViewModel> CreateViewModelForDetailScreen(int id)
        {
            var viewModel = new DMSActionDueDetailViewModel();

            if (id > 0)
            {
                viewModel = await _actionDueService.QueryableList.ProjectTo<DMSActionDueDetailViewModel>()
                    .SingleOrDefaultAsync(i => i.ActId == id);

                if (viewModel != null)
                    viewModel.CanModifyAttorney = await _actionDueService.CanModifyAttorney(viewModel.ResponsibleID ?? 0);
            }

            return viewModel;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<DMSActionDue> actionsDue, List<QueryFilterViewModel> dueDateFilters)
        {

            IQueryable<DMSActionDueSearchResultViewModel> model;
            if (dueDateFilters.Count() == 0)
            {
                model = actionsDue.Select(ad => new DMSActionDueSearchResultViewModel
                {
                    ActId = ad.ActId,
                    DisclosureNumber = ad.DisclosureNumber,
                    ActionType = ad.ActionType,
                    BaseDate = ad.BaseDate,
                    DisclosureStatus = ad.Disclosure.DisclosureStatus,
                    DueDate = ad.DueDates.OrderBy(dd => dd.DueDate).FirstOrDefault().DueDate,
                    ActionDue = ad.DueDates.OrderBy(dd => dd.DueDate).FirstOrDefault().ActionDue,
                    DateTaken = ad.DueDates.OrderBy(dd => dd.DueDate).FirstOrDefault().DateTaken,
                    CreatedBy = ad.CreatedBy,
                    UpdatedBy = ad.UpdatedBy,
                    DateCreated = ad.DateCreated,
                    LastUpdate = ad.LastUpdate
                });
            }
            else
            {

                var actionDue = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.ActionDue");
                var indicator = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.Indicator");
                var dueDateFrom = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.DueDateFrom");
                var dueDateTo = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.DueDateTo");
                var dateTakenFrom = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.DateTakenFrom");
                var dateTakenTo = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.DateTakenTo");
                var outstandingOnly = dueDateFilters.FirstOrDefault(f => f.Property == "DueDates.ShowOutstandingActionsOnly");

                Expression<Func<DMSDueDate, bool>> dueDatePredicate = (item) => false;
                Expression<Func<DMSDueDate, bool>> dueDateDummyPredicate = (item) => false;

                if (actionDue != null)
                {
                    var actionDues = actionDue.GetValueListForLoop();
                    if (actionDues.Count > 0)
                    {
                        var actionDuePredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<DMSDueDate>("ActionDue", actionDues, false);
                        if (dueDatePredicate.ToString() == dueDateDummyPredicate.ToString())
                            dueDatePredicate = dueDatePredicate.Or(actionDuePredicate);
                        else
                            dueDatePredicate = dueDatePredicate.And(actionDuePredicate);
                    }
                }
                if (indicator != null)
                {
                    indicator.Operator = "eq";
                    var indicators = indicator.GetValueListForLoop();
                    if (indicators.Count > 0)
                    {
                        Expression<Func<DMSDueDate, bool>> indicatorPredicate = dd => ((indicator.Operator == "eq" && indicators.Contains(dd.Indicator))
                                                                                            || (indicator.Operator != "eq" && !indicators.Contains(dd.Indicator)));
                        if (dueDatePredicate.ToString() == dueDateDummyPredicate.ToString())
                            dueDatePredicate = dueDatePredicate.Or(indicatorPredicate);
                        else
                            dueDatePredicate = dueDatePredicate.And(indicatorPredicate);
                    }
                }
                

                Expression<Func<DMSDueDate, bool>> dueDateCombinedPredicate = d => (
                                                                    (dueDateFrom == null || d.DueDate >= Convert.ToDateTime(dueDateFrom.Value)) &&
                                                                    (dueDateTo == null || d.DueDate <= Convert.ToDateTime(dueDateTo.Value)) &&
                                                                    (dateTakenFrom == null || d.DateTaken >= Convert.ToDateTime(dateTakenFrom.Value)) &&
                                                                    (dateTakenTo == null || d.DateTaken <= Convert.ToDateTime(dateTakenTo.Value)) &&
                                                                    (outstandingOnly == null || d.DateTaken == null)
                                                                );

                if (dueDatePredicate.ToString() == dueDateDummyPredicate.ToString())
                    dueDatePredicate = dueDatePredicate.Or(dueDateCombinedPredicate);
                else
                    dueDatePredicate = dueDatePredicate.And(dueDateCombinedPredicate);


                model = actionsDue.Select(ad => new DMSActionDueSearchResultViewModel
                {
                    ActId = ad.ActId,
                    DisclosureNumber = ad.DisclosureNumber,
                    ActionType = ad.ActionType,
                    BaseDate = ad.BaseDate,
                    DisclosureStatus = ad.Disclosure.DisclosureStatus,
                    DueDate = ad.DueDates
                                      .AsQueryable().Where(dueDatePredicate)
                                    .OrderBy(dd => dd.DueDate).FirstOrDefault().DueDate,
                    ActionDue = ad.DueDates
                                      .AsQueryable().Where(dueDatePredicate)
                                    .OrderBy(dd => dd.DueDate).FirstOrDefault().ActionDue,
                    DateTaken = ad.DueDates
                                      .AsQueryable().Where(dueDatePredicate)
                                    .OrderBy(dd => dd.DueDate).FirstOrDefault().DateTaken,
                    //DueDate = ad.DueDates.Where(d => (actionDue == null || EF.Functions.Like(d.ActionDue, actionDue.Value)) &&
                    //                                (indicator == null || EF.Functions.Like(d.Indicator, indicator.Value)) &&
                    //                                (dueDateFrom == null || d.DueDate >= Convert.ToDateTime(dueDateFrom.Value)) &&
                    //                                (dueDateTo == null || d.DueDate <= Convert.ToDateTime(dueDateTo.Value)) &&
                    //                                (dateTakenFrom == null || d.DateTaken >= Convert.ToDateTime(dateTakenFrom.Value)) &&
                    //                                (dateTakenTo == null || d.DateTaken <= Convert.ToDateTime(dateTakenTo.Value)) 
                    //)
                    //.OrderBy(dd => dd.DueDate).FirstOrDefault().DueDate,
                    CreatedBy = ad.CreatedBy,
                    UpdatedBy = ad.UpdatedBy,
                    DateCreated = ad.DateCreated,
                    LastUpdate = ad.LastUpdate
                });
            }


            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(vm => vm.DisclosureNumber);

            var ids = await model.Select(ad => ad.ActId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        public async Task<List<DMSActionDueDiscInfoViewModel>> GetDiscInfoList(string disclosureNumber)
        {
            var discInfo = await _disclosureService.QueryableList
                .Where(d => d.DisclosureNumber == disclosureNumber)
                .ProjectTo<DMSActionDueDiscInfoViewModel>()
                .ToListAsync();

            return discInfo;
        }

        private Expression<Func<DMSDueDate, bool>> BuildDueDateCriteria(List<QueryFilterViewModel> mainSearchFilters)
        {
            if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("DueDates.")) != null)
            {
                var actionDue = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.ActionDue");
                var indicator = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.Indicator");
                var dueDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DueDateFrom");
                var dueDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DueDateTo");
                var dateTakenFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DateTakenFrom");
                var dateTakenTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.DateTakenTo");
                var outstandingOnly = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDates.ShowOutstandingActionsOnly");

                Expression<Func<DMSDueDate, bool>> criteria = d => (actionDue == null || EF.Functions.Like(d.ActionDue, actionDue.Value)) &&
                                                                        (indicator == null || EF.Functions.Like(d.Indicator, indicator.Value)) &&
                                                                        (dueDateFrom == null || d.DueDate >= Convert.ToDateTime(dueDateFrom.Value)) &&
                                                                        (dueDateTo == null || d.DueDate <= Convert.ToDateTime(dueDateTo.Value)) &&
                                                                        (dateTakenFrom == null || d.DateTaken >= Convert.ToDateTime(dateTakenFrom.Value)) &&
                                                                        (dateTakenTo == null || d.DateTaken <= Convert.ToDateTime(dateTakenTo.Value)) &&
                                                                        (outstandingOnly == null || d.DateTaken == null);
                return criteria;

            }
            return d => true;
        }
    }


}
