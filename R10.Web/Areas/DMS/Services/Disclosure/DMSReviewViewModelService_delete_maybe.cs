using AutoMapper;
using AutoMapper.QueryableExtensions;
using R9.Core.DTOs;
using R9.Core.Interfaces;
using R9.Web.Areas.DMS.ViewModels;
using R9.Web.Interfaces;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using R9.Core.Entities.DMS;

namespace R9.Web.Areas.DMS.Services
{
    public class DMSReviewViewModelService : IDMSReviewViewModelService
    {
        private readonly IDMSReviewRepository_old _repository;
        private readonly IMapper _mapper;

        public DMSReviewViewModelService(IDMSReviewRepository_old repository, IMapper mapper)
        {
            _repository = repository;
            _mapper = mapper;
        }

        public List<DisclosureReviewViewModel_orig> GetDisclosures(DisclosureReviewSearchCriteriaViewModel_orig viewModel)
        {
            var criteria = _mapper.Map<DMSReviewSearchCriteriaDTO_old>(viewModel);
            return _repository.GetDisclosures(criteria).ProjectTo<DisclosureReviewViewModel_orig>().ToList();
        }

        public async Task<DMSReviewerViewModel_old> GetReviewerRating(int dmsId, string userId)
        {
            //var rating = await _repository.DMSReviewersRating.Where(r => r.DMSId == dmsId && r.UserId == userId).Include(r => r.ReviewerRating).FirstOrDefaultAsync();
            var rating = await _repository.DMSReviewersRating.Where(r => r.DMSId == dmsId ).FirstOrDefaultAsync();
            var viewModel = _mapper.Map<DMSReviewerViewModel_old>(rating);
            return viewModel;
        }

        public async Task<List<DMSRecommendationHistoryViewModel_old>> GetRecommendationsHistory(int dmsId)
        {
            var vm = await _repository.DMSRecommendationsHistory.Where(h => h.DMSId == dmsId).OrderByDescending(h => h.LogID).ProjectTo<DMSRecommendationHistoryViewModel_old>().ToListAsync();
            return vm;
        }

        public async Task<List<DMSDiscStatusHistoryViewModel_old>> GetDisclosureStatusHistory(int dmsId)
        {
            var vm = await _repository.DMSDisclosureStatusesHistory.Where(h => h.DMSId == dmsId).OrderByDescending(h => h.LogID).ProjectTo<DMSDiscStatusHistoryViewModel_old>().ToListAsync();
            return vm;
        }
        //public async Task<List<DisclosureReviewerViewModel>> GetReviewersRating(int dmsId)
        //{
        //    var vm = await _repository.DMSReviewersRating.Where(h => h.DMSId == dmsId).ProjectTo<DisclosureReviewerViewModel>().ToListAsync();
        //    return vm;
        //}
    }
}
