using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Interfaces.ForeignFiling;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces.ForeignFiling;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.Services
{
    public class FFActionCloseLogViewModelService : IFFActionCloseLogViewModelService
    {
        private readonly IFFActionCloseService _logService;

        public FFActionCloseLogViewModelService(IFFActionCloseService logService)
        {
            _logService = logService;
        }

        public async Task<DataSourceResult> GetLogHeaders(DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            var logs = _logService.FFActionCloseLogs;

            if (mainSearchFilters.Any())
                logs = QueryHelper.BuildCriteria(logs, mainSearchFilters);

            var model = logs.ProjectTo<FFActionCloseLogViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderByDescending(l => l.CloseDate);

            var result = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync();
            return new DataSourceResult()
            {
                Data = result,
                Total = await model.CountAsync()
            };
        }

        public async Task<CPiDataSourceResult> GetLogDetails(DataSourceRequest request, int logId)
        {
            var details = _logService.FFActionCloseLogDues.Where(l => l.LogId == logId);
            var model = details.ProjectTo<FFActionCloseLogDueViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(l => l.CaseNumber).ThenBy(l => l.Country).ThenBy(l => l.SubCase);

            var ids = await model.Select(l => l.LogDueId).ToArrayAsync();

            var result = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync();
            return new CPiDataSourceResult()
            {
                Data = result,
                Total = ids.Length,
                Ids = ids
            };
        }
    }
}
