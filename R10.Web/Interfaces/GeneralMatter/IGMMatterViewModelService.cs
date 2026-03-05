using Kendo.Mvc.UI;
using R10.Core.Entities.GeneralMatter;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IGMMatterViewModelService
    {
        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<GMMatter> gmMatters);

        Task<GMMatterDetailViewModel> CreateViewModelForDetailScreen(int id);

        IQueryable<GMMatter> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<GMMatter> gmMatters);

        IQueryable<CaseNumberLookupViewModel> GetCaseNumbersList(IQueryable<GMMatter> gmMatters, DataSourceRequest request, string textProperty, string text, FilterType filterType);

        Task<CaseNumberLookupViewModel> CaseNumberSearchValueMapper(IQueryable<GMMatter> gmMatters, string value);

        GMMatter ConvertViewModelToMatter(GMMatterDetailViewModel viewModel);
    }
}
