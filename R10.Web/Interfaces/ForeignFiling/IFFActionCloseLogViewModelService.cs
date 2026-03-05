using Kendo.Mvc.UI;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces.ForeignFiling
{
    public interface IFFActionCloseLogViewModelService
    {
        Task<DataSourceResult> GetLogHeaders(DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters);
        Task<CPiDataSourceResult> GetLogDetails(DataSourceRequest request, int logId);
    }
}
