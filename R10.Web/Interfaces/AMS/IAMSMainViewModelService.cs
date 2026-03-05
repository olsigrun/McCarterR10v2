using AutoMapper;
using Kendo.Mvc.UI;
using R10.Core.Entities.AMS;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IAMSMainViewModelService
    {
        Task<IQueryable<AMSMain>> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSMain> amsMain, bool isAMSIntegrated);
        //Task<AMSMainDetailViewModel> CreateViewModelForDetailScreen(int id, MapperConfiguration config);
        Task<T> CreateViewModel<T>(int id, MapperConfiguration config) where T : new();
        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSMain> amsMain, MapperConfiguration config);
        AMSMain ConvertViewModelToAMSMain(AMSMainDetailViewModel viewModel);
    }
}
