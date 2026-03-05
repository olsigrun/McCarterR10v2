using R9.Core.DTOs;
using R9.Core.Identity;
using R9.Core.Interfaces;
using R9.Web.Interfaces;
using System.Linq;

namespace R9.Web.Areas.DMS.Services
{
    public class DMSUserReviewerViewModelService : IDMSUserReviewerViewModelService
    {
        private readonly IAsyncRepository<CPiUser> _repository;

        public DMSUserReviewerViewModelService(IAsyncRepository<CPiUser> repository)

        {
            _repository = repository;
        }
                

        public IQueryable<ReviewerDTO> GetReviewers()
        {
            var vm = _repository.QueryableList.Where(u => u.UserType == CPiUserType.Reviewer)
                     .Select(r => new ReviewerDTO  { ReviewerId = r.Id, FirstName = r.FirstName, LastName = r.LastName }).OrderBy(r => r.FirstName);
            return vm;
        }

    }
}
