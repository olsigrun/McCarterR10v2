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
    public class DMSInventorViewModelService: IDMSInventorViewModelService
    {
        private readonly IDMSInventorRepository _repository;
        private readonly IMapper _mapper;
        private readonly IStringLocalizer<SharedResource> _sharedLocalizer;

        public DMSInventorViewModelService(IDMSInventorRepository repository, IMapper mapper, IStringLocalizer<SharedResource> sharedLocalizer)

        {
            _repository = repository;
            _mapper = mapper;
            _sharedLocalizer = sharedLocalizer;
        }

        public IQueryable<DMSInventor> AddCriteria(List<QueryFilterViewModel> mainSearchFilters)
        {
            var inventors = _repository.DMSInventors;
            if (mainSearchFilters != null)
            {
                var moreFilter = mainSearchFilters.ToList();
                inventors = AddCriteria(inventors, moreFilter);
            }
            return inventors;
        }

        public CPiDataSourceResult CreateViewModelForGrid(DataSourceRequest request, IQueryable<DMSInventor> inventors)
        {
            if (request.Sorts != null && request.Sorts.Any())
            {
                inventors = inventors.ApplySorting(request.Sorts);
            }
            else
            {
                inventors = inventors.OrderBy(i => i.InventorDMSID);
            }
            var ids = inventors.Select(i => i.InventorDMSID).ToArray();
            var total = ids.Length;

            var inventorVm = inventors.ProjectTo<DisclosureInventorViewModel>();
            inventorVm = inventorVm.ApplyPaging(request.Page, request.PageSize);

            var result = new CPiDataSourceResult()
            {
                Data = inventorVm,
                Total = total,
                Ids = ids
            };
            return result;
        }   

        public async Task<List<DisclosureInventorViewModel>> GetDisclosureInventors(int dmsId)
        {
            var vm = await _repository.DMSInventors.Where(k => k.DMSId == dmsId).OrderBy(p => p.OrderOfEntry).ProjectTo<DisclosureInventorViewModel>().ToListAsync();
            return vm;
        }

        private IQueryable<DMSInventor> AddCriteria(IQueryable<DMSInventor> inventors, List<QueryFilterViewModel> mainSearchFilters)
        {
            var filteredInventors = QueryHelper.BuildCriteria<DMSInventor>(inventors, mainSearchFilters);
            return filteredInventors;
        }
    }
}
