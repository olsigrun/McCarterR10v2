using AutoMapper;
using Kendo.Mvc.UI;
using R10.Core.Entities.AMS;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using static R10.Web.Areas.AMS.Helpers.Delegates;

namespace R10.Web.Interfaces
{
    public interface IAMSStatusUpdateViewModelService
    {
        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<AMSStatusChangeLog> statusChangeLogs, GetNewStatus GetNewStatus, MapperConfiguration config);
        IQueryable<AMSStatusChangeLog> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<AMSStatusChangeLog> statusChangeLogs);
    }
}
