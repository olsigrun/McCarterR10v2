using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R9.Core.Entities.DMS;
using R9.Core.Interfaces;
using R9.Web.Areas.DMS.ViewModels;
using R9.Web.Areas.Shared.ViewModels;
using R9.Web.Extensions;
using R9.Web.Helpers;
using R9.Web.Interfaces;
using R9.Web.Models;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.DMS.Services
{
    public class DMSReviewerViewModelService : IDMSReviewerViewModelService
    {
        private readonly IAsyncRepository<DMSReviewer> _repository;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _sharedLocalizer;

        public DMSReviewerViewModelService(IAsyncRepository<DMSReviewer> repository, IMapper mapper, IStringLocalizer<SharedResource> sharedLocalizer)

        {
            _repository = repository;
            _mapper = mapper;
            _sharedLocalizer = sharedLocalizer;
        }

        public IQueryable<DMSReviewer> AddCriteria(List<QueryFilterViewModel> mainSearchFilters)
        {
            var reviewers = _repository.QueryableList;
            if (mainSearchFilters != null)
            {
                var moreFilter = mainSearchFilters.ToList();
                reviewers = AddCriteria(reviewers, moreFilter);
            }
            return reviewers;
        }

        public CPiDataSourceResult CreateViewModelForGrid(DataSourceRequest request, IQueryable<DMSReviewer> reviewers)
        {
            if (request.Sorts != null && request.Sorts.Any())
            {
                reviewers = reviewers.ApplySorting(request.Sorts);
            }
            else
            {
                reviewers = reviewers.OrderBy(i => i.DMSReviewerID);
            }
            var ids = reviewers.Select(i => i.DMSReviewerID).ToArray();
            var total = ids.Length;

            var reviewerVM = reviewers.ProjectTo<DisclosureReviewerViewModel>();
            reviewerVM = reviewerVM.ApplyPaging(request.Page, request.PageSize);

            var result = new CPiDataSourceResult()
            {
                Data = reviewerVM,
                Total = total,
                Ids = ids
            };
            return result;
        }   

        public async Task<List<DisclosureReviewerViewModel>> GetReviewers(int dmsId)
        {
            //var vm = await _repository.QueryableList.Where(k => k.DMSId == dmsId).ProjectTo<DisclosureReviewerViewModel>().Include(r => r.ReviewerRating).ToListAsync();
            var vm = await _repository.QueryableList.Where(k => k.DMSId == dmsId).ProjectTo<DisclosureReviewerViewModel>().ToListAsync();

            return vm;
        }

        private IQueryable<DMSReviewer> AddCriteria(IQueryable<DMSReviewer> reviewers, List<QueryFilterViewModel> mainSearchFilters)
        {
            var filteredReviewers = QueryHelper.BuildCriteria<DMSReviewer>(reviewers, mainSearchFilters);
            return filteredReviewers;
        }
    }
}
