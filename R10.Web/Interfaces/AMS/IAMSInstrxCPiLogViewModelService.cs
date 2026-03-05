using Kendo.Mvc.UI;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IAMSInstrxCPiLogViewModelService
    {
        Task<DataSourceResult> GetLogHeaders(DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters);
        Task<CPiDataSourceResult> GetLogDetails(DataSourceRequest request, int sendId);
    }
}
