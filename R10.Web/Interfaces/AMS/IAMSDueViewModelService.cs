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
    public interface IAMSDueViewModelService
    {
        IQueryable<AMSDue> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSDue> annuitiesDue);
        //Task<AMSDueDetailViewModel> CreateViewModelForDetailScreen(int id, MapperConfiguration config);
        Task<T> CreateViewModel<T>(int id, MapperConfiguration config) where T : new();
        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSDue> annuitiesDue);

        Task<IQueryable<AMSDueListViewModel>> GetAnnuitiesByAppId(int appId, bool outstandingOnly);
        Task<IQueryable<AMSDueListViewModel>> GetAnnuitiesByAnnId(int annId, bool outstandingOnly);
    }
}
