using AutoMapper.QueryableExtensions;
using Kendo.Mvc;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.DMS;
using R10.Core.Identity;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.Services
{
    public class DisclosureReviewViewModelService : IDisclosureReviewViewModelService
    {
        public IQueryable<Disclosure> AddCriteria(IQueryable<Disclosure> disclosures, List<QueryFilterViewModel> mainSearchFilters, CPiEntityType userReviewerType, int userReviewerId)
        {
            if (mainSearchFilters.Count > 0)
            {
                var showRated = mainSearchFilters.FirstOrDefault(f => f.Property == "ShowRated");
                if (showRated != null)
                {
                    if (bool.Parse(showRated.Value))
                        disclosures = disclosures.Where(d => d.Reviews.Any(r => r.Rating.RatingValue > 0 && (userReviewerId == 0 || (r.ReviewerType == userReviewerType && r.ReviewerId == userReviewerId))));
                    else
                        disclosures = disclosures.Where(d => d.Reviews == null || !d.Reviews.Any(r => r.Rating.RatingValue > 0 && (userReviewerId == 0 || (r.ReviewerType == userReviewerType && r.ReviewerId == userReviewerId))));

                    mainSearchFilters.Remove(showRated);
                }

                var inventor = mainSearchFilters.FirstOrDefault(f => f.Property == "Inventor");
                if (inventor != null)
                {
                    disclosures = disclosures.Where(d => d.Inventors.Any(i => EF.Functions.Like(i.PatInventor.Inventor, inventor.Value)));
                    mainSearchFilters.Remove(inventor);
                }

                if (mainSearchFilters.Any())
                {
                    disclosures = QueryHelper.BuildCriteria<Disclosure>(disclosures, mainSearchFilters);
                }
            }

            return disclosures;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<Disclosure> disclosures, CPiEntityType userReviewerType, int userReviewerId, string userId)
        {
            var model = disclosures.ProjectTo<DMSReviewSearchResultViewModel>(new {
                userReviewerType = (int)userReviewerType,
                userReviewerId = userReviewerId,
                userId = userId
            });

            var ratingSort = request.Sorts.FirstOrDefault(s => s.Member == "Review.RatingValue");

            if (request.Sorts != null && request.Sorts.Any())
            {
                //allow sort by rating                
                if (ratingSort != null)
                {
                    model = (await model.ToListAsync()).AsQueryable();
                    if (ratingSort.SortDirection == ListSortDirection.Ascending)
                        model = model.OrderBy(d => d.Review.RatingValue);
                    else
                        model = model.OrderByDescending(d => d.Review.RatingValue);
                }
                else
                    model = model.ApplySorting(request.Sorts);
            }
            else
                model = model.OrderBy(d => d.DisclosureNumber);

            var ids = ratingSort != null ? model.Select(d => d.DMSId).ToArray() : await model.Select(d => d.DMSId).ToArrayAsync();

            var result = ratingSort != null ? model.ApplyPaging(request.Page, request.PageSize).ToList() : await model.ApplyPaging(request.Page, request.PageSize).ToListAsync();
            return new CPiDataSourceResult()
            {
                Data = result, //await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }
    }
}
