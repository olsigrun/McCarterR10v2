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
    public class DMSAbstractViewModelService: IDMSAbstractViewModelService
    {
        private readonly IDMSAbstractRepository _repository;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _sharedLocalizer;

        public DMSAbstractViewModelService(IDMSAbstractRepository repository, IMapper mapper, IStringLocalizer<SharedResource> sharedLocalizer)

        {
            _repository = repository;
            _mapper = mapper;
            _sharedLocalizer = sharedLocalizer;
        }

        public IQueryable<DMSAbstract> AddCriteria(List<QueryFilterViewModel> mainSearchFilters)
        {
            var abstracts = _repository.DMSAbstracts;
            if (mainSearchFilters != null)
            {
                var moreFilter = mainSearchFilters.ToList();
                abstracts = AddCriteria(abstracts, moreFilter);
            }
            return abstracts;
        }

        public CPiDataSourceResult CreateViewModelForGrid(DataSourceRequest request, IQueryable<DMSAbstract> abstracts)
        {
            if (request.Sorts != null && request.Sorts.Any())
            {
                abstracts = abstracts.ApplySorting(request.Sorts);
            }
            else
            {
                abstracts = abstracts.OrderBy(a => a.AbstractId);
            }
            var ids = abstracts.Select(a => a.AbstractId).ToArray();
            var total = ids.Length;

            var abstractVM = abstracts.ProjectTo<DisclosureAbstractViewModel>();
            abstractVM = abstractVM.ApplyPaging(request.Page, request.PageSize);

            var result = new CPiDataSourceResult()
            {
                Data = abstractVM,
                Total = total,
                Ids = ids
            };
            return result;
        }
     

        public async Task<List<DisclosureAbstractViewModel>> GetDisclosureAbstracts(int dmsId)
        {
            var vm = await _repository.DMSAbstracts.Where(p => p.DMSId == dmsId).OrderBy(o => o.OrderOfEntry).ProjectTo<DisclosureAbstractViewModel>().ToListAsync();
            return vm;
        }

        private IQueryable<DMSAbstract> AddCriteria(IQueryable<DMSAbstract> abstracts, List<QueryFilterViewModel> mainSearchFilters)
        {
            var filteredPriorities = QueryHelper.BuildCriteria<DMSAbstract>(abstracts, mainSearchFilters);
            return filteredPriorities;
        }
    }
}
