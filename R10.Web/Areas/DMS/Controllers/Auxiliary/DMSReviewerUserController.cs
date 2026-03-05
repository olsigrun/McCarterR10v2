using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R9.Web.Helpers;
using R9.Web.Interfaces;
using R9.Web.Security;
using System.Linq;
using System.Threading.Tasks;
using R9.Core.Identity;
using R9.Core.Interfaces;

namespace R9.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSReviewerUserController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IDMSUserReviewerViewModelService _viewModelService;
        private readonly IAsyncRepository<CPiUser> _repository;


        public DMSReviewerUserController(IDMSUserReviewerViewModelService viewModelService, 
            IAuthorizationService authService, IAsyncRepository<CPiUser> repository)
        {
            _viewModelService = viewModelService;
            _authService = authService;
            _repository = repository;
        }

        public async Task<IActionResult> GetReviewersList(string textProperty, string text, FilterType filterType, string requiredRelation = "")
        {
            var reviewers = _repository.QueryableList.Where(u => u.UserType == CPiUserType.Reviewer);
            reviewers = QueryHelper.BuildCriteria(reviewers, textProperty, text, filterType, requiredRelation);
            var list = await reviewers.Select(u => new { Id = u.Id, FullName = u.FullName, FirstName = u.FirstName, LastName = u.LastName }).ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetPicklistData(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var reviewers = _viewModelService.GetReviewers();
            var result = await QueryHelper.GetPicklistDataAsync(reviewers, property, text, filterType, requiredRelation);
            return Json(result);
        }
        
    }
}