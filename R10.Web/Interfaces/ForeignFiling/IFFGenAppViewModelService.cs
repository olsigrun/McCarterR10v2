using Kendo.Mvc.UI;
using R10.Core.Entities.ForeignFiling;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces.ForeignFiling
{
    public interface IFFGenAppViewModelService
    {
        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<FFDueCountry> dueCountries, List<CaseTypeViewModel> caseTypes);
        IQueryable<FFDueCountry> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<FFDueCountry> dueCountries);
    }
}
