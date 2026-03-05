using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.AMS;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Services
{
    public class AMSInstrxCPiLogViewModelService : IAMSInstrxCPiLogViewModelService
    {
        private readonly IAMSInstrxCPiLogService _instrxCPiLogService;
        private readonly IAMSDueService _amsDueService;
        private readonly ISystemSettings<AMSSetting> _amsSettings;

        public AMSInstrxCPiLogViewModelService(
            IAMSInstrxCPiLogService instrxCPiLogService,
            IAMSDueService amsDueService,
            ISystemSettings<AMSSetting> amsSettings)
        {
            _instrxCPiLogService = instrxCPiLogService;
            _amsDueService = amsDueService;
            _amsSettings = amsSettings;
        }

        public async Task<CPiDataSourceResult> GetLogDetails(DataSourceRequest request, int sendId)
        {
            var details = _instrxCPiLogService.AMSInstrxCPiLogDetails.Where(l => l.SendId == sendId);
            //enforce respofc/entity filter ??
            //details = details.Where(l => _amsDueService.QueryableList.Any(d => d.DueID == l.DueId));

            var amsSettings = await _amsSettings.GetSetting();
            var model = details.ProjectTo<AMSInstrxCPiLogDetailViewModel>(amsSettings, _amsDueService.GetAnnuityCost, AMSQueryableExtensions.DefaultAMSMapper());
            var isSortByAmount = request.Sorts.Any(s => s.Member == "TotalCost");

            //TotalCost is a computed field
            //exec query first before sorting and paging
            if (isSortByAmount)
                model = (await model.ToListAsync()).AsQueryable();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(l => l.CaseNumber).ThenBy(l => l.Country).ThenBy(l => l.SubCase);

            var ids = isSortByAmount ? model.Select(l => l.SendDetailId).ToArray() : await model.Select(l => l.SendDetailId).ToArrayAsync();

            var result = isSortByAmount ? model.ApplyPaging(request.Page, request.PageSize).ToList() : await model.ApplyPaging(request.Page, request.PageSize).ToListAsync();
            return new CPiDataSourceResult()
            {
                Data = result,
                Total = ids.Length,
                Ids = ids
            };
        }

        public async Task<DataSourceResult> GetLogHeaders(DataSourceRequest request, List<QueryFilterViewModel> mainSearchFilters)
        {
            var logs = _instrxCPiLogService.AMSInstrxCPiLogs;

            if (mainSearchFilters.Any())
                logs = QueryHelper.BuildCriteria(logs, mainSearchFilters);

            var model = logs.ProjectTo<AMSInstrxCPiLogViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderByDescending(l => l.SendDate);

            var result =  await model.ApplyPaging(request.Page, request.PageSize).ToListAsync();
            return new DataSourceResult()
            {
                Data = result,
                Total = await model.CountAsync()
            };
        }
    }
}
