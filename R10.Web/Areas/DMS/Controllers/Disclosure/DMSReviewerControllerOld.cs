using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R9.Core.Entities.DMS;
using R9.Core.Interfaces;
using R9.Web.Helpers;
using R9.Web.Interfaces;
using R9.Web.Security;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSReviewerControllerOld : BaseController
    {
                
        private readonly IDMSReviewerViewModelService _viewModelService;
        private readonly IAsyncRepository<DMSReviewer> _repository;
        private readonly IMapper _mapper;

        public DMSReviewerControllerOld(IDMSReviewerViewModelService viewModelService,
                                    IAsyncRepository<DMSReviewer> repository, IMapper mapper)
        {        
            _viewModelService = viewModelService;
            _repository = repository;
            _mapper = mapper;
        }
                
        public async Task<IActionResult> ReviewerRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {          
            var result = (await _viewModelService.GetReviewers(dmsId)).ToDataSourceResult(request);
            return Json(result);            
        }

        public async Task<IActionResult> GetPicklistData(string property, string text, FilterType filterType, string requiredRelation = "")
        {
            var reviewers = _repository.QueryableList;
            var result = await QueryHelper.GetPicklistDataAsync(reviewers, property, text, filterType, requiredRelation);
            return Json(result);
        }

        public IActionResult GetDisclosureReviewersList(string textProperty, string text, FilterType filterType, string requiredRelation = "")
        {
            var reviewers = _repository.QueryableList;
            reviewers = QueryHelper.BuildCriteria(reviewers, textProperty, text, filterType, requiredRelation);
            var list = reviewers.Select(r => new {r.DMSReviewerID }).OrderBy(r => r.DMSReviewerID).ToList();
            return Json(list);
        }

    }
}