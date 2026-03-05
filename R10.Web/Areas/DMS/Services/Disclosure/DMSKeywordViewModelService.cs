using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R9.Core.Entities.DMS;
using R9.Core.Interfaces.DMS;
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
    public class DMSKeywordViewModelService: IDMSKeywordViewModelService
    {
        private readonly IDMSKeywordRepository _repository;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _sharedLocalizer;

        public DMSKeywordViewModelService(IDMSKeywordRepository repository, IMapper mapper, IStringLocalizer<SharedResource> sharedLocalizer)

        {
            _repository = repository;
            _mapper = mapper;
            _sharedLocalizer = sharedLocalizer;
        }

        public IQueryable<DMSKeyword> AddCriteria(List<QueryFilterViewModel> mainSearchFilters)
        {
            var keywords = _repository.DMSKeywords;
            if (mainSearchFilters != null)
            {
                var moreFilter = mainSearchFilters.ToList();
                keywords = AddCriteria(keywords, moreFilter);
            }
            return keywords;
        }

        public CPiDataSourceResult CreateViewModelForGrid(DataSourceRequest request, IQueryable<DMSKeyword> keywords)
        {
            if (request.Sorts != null && request.Sorts.Any())
            {
                keywords = keywords.ApplySorting(request.Sorts);
            }
            else
            {
                keywords = keywords.OrderBy(k => k.KwdId);
            }
            var ids = keywords.Select(i => i.KwdId).ToArray();
            var total = ids.Length;

            var keywordVm = keywords.ProjectTo<DisclosureKeywordViewModel>();
            keywordVm = keywordVm.ApplyPaging(request.Page, request.PageSize);

            var result = new CPiDataSourceResult()
            {
                Data = keywordVm,
                Total = total,
                Ids = ids
            };
            return result;
        }   

        public async Task<List<DisclosureKeywordViewModel>> GetDisclosureKeywords(int dmsId)
        {
            var vm = await _repository.DMSKeywords.Where(k => k.DMSId == dmsId).OrderBy(o => o.OrderOfEntry).ProjectTo<DisclosureKeywordViewModel>().ToListAsync();
            return vm;
        }

        private IQueryable<DMSKeyword> AddCriteria(IQueryable<DMSKeyword> keywords, List<QueryFilterViewModel> mainSearchFilters)
        {
            var filteredKeywords = QueryHelper.BuildCriteria<DMSKeyword>(keywords, mainSearchFilters);
            return filteredKeywords;
        }
    }
}
