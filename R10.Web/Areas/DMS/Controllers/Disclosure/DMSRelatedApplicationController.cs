using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R9.Core.Interfaces.DMS;
using R9.Web.Areas.DMS.ViewModels;
using R9.Web.Helpers;
using R9.Web.Security;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSRelatedApplicationController : BaseController
    {
                
        private readonly IDMSRelatedApplicationRepository _repository;
        private readonly IMapper _mapper;

        public DMSRelatedApplicationController(IDMSRelatedApplicationRepository repository, IMapper mapper)
        {        
            _repository = repository;
            _mapper = mapper;
        }
                
        public async Task<IActionResult> RelatedApplicationRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = (await _repository.DMSRelatedApplications.Where(k => k.DMSId == dmsId).ProjectTo<DisclosureRelatedApplicationViewModel>().ToListAsync()).ToDataSourceResult(request);
            return Json(result);            
        }

        public async Task<IActionResult> GetPicklistData(string property, string text, FilterType filterType, string requiredRelation = "")
        {
         var relatedApplications = _repository.DMSRelatedApplications;
            var result = await QueryHelper.GetPicklistDataAsync(relatedApplications, property, text, filterType, requiredRelation);
            return Json(result);
        }

        //public IActionResult GetDMSRelatedApplicationsList(string textProperty, string text, FilterType filterType, string requiredRelation = "")
        //{
        //    var relatedApplications = _repository.DMSRelatedApplications;
        //    relatedApplications = QueryHelper.BuildCriteria(relatedApplications, textProperty, text, filterType, requiredRelation);
        //    var list = relatedApplications.Select(r => new {r.KeyId, CaseNumber = r.CaseNumber }).OrderBy(r => r.KeyId).ToList();
        //    return Json(list);
        //}
    }
}