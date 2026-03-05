using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.Clearance;
using R10.Core.Identity;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Clearance.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Clearance.Services
{
    public class TmcReviewViewModelService : ITmcReviewViewModelService
    {
        public IQueryable<TmcClearance> AddCriteria(IQueryable<TmcClearance> clearances, List<QueryFilterViewModel> mainSearchFilters, CPiEntityType userReviewerType, int userReviewerId)
        {
            if (mainSearchFilters.Count > 0)
            {                
                if (mainSearchFilters.Any())
                {
                    clearances = QueryHelper.BuildCriteria<TmcClearance>(clearances, mainSearchFilters);
                }
            }

            return clearances;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<TmcClearance> clearances, CPiEntityType userReviewerType, int userReviewerId)
        {
            var model = clearances.ProjectTo<TmcReviewSearchResultViewModel>(new {
                userReviewerType = (int)userReviewerType,
                userReviewerId = userReviewerId
            });

            if (request.Sorts != null && request.Sorts.Any())
            {
               model = model.ApplySorting(request.Sorts);
            }
            else
                model = model.OrderByDescending(d => d.DateRequested);

            var ids = await model.Select(d => d.TmcId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }
    }
}
