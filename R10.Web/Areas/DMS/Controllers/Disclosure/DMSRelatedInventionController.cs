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
    public class DMSRelatedInventionController : BaseController
    {
                
        private readonly IDMSRelatedInventionRepository _repository;
        private readonly IMapper _mapper;

        public DMSRelatedInventionController(IDMSRelatedInventionRepository repository, IMapper mapper)
        {        
            _repository = repository;
            _mapper = mapper;
        }
                
        public async Task<IActionResult> RelatedInventionRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = (await _repository.DMSRelatedInventions.Where(k => k.DMSId == dmsId).ProjectTo<DisclosureRelatedInventionViewModel>().ToListAsync()).ToDataSourceResult(request);
            return Json(result);            
        }

        public async Task<IActionResult> GetPicklistData(string property, string text, FilterType filterType, string requiredRelation = "")
        {
         var relatedInventions = _repository.DMSRelatedInventions;
            var result = await QueryHelper.GetPicklistDataAsync(relatedInventions, property, text, filterType, requiredRelation);
            return Json(result);
        }

        public IActionResult GetDMSRelatedInventionsList(string textProperty, string text, FilterType filterType, string requiredRelation = "")
        {
            var relatedInventions = _repository.DMSRelatedInventions;
            relatedInventions = QueryHelper.BuildCriteria(relatedInventions, textProperty, text, filterType, requiredRelation);
            var list = relatedInventions.Select(r => new {r.KeyId, r.CaseNumber }).OrderBy(r => r.KeyId).ToList();
            return Json(list);
        }
    }
}