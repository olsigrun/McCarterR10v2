using Kendo.Mvc.UI;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Patent;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IGMCostTrackingViewModelService
    {

        Task<GMCostTrackingDetailViewModel> CreateViewModelForDetailScreen(int id);

        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<GMCostTrack> costTracks);
        IQueryable<GMCostTrack> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<GMCostTrack> costTracks);
        GMCostTrack ConvertViewModelToCostTracking(GMCostTrackingDetailViewModel viewModel);

        Task<CaseNumberLookupViewModel> CaseNumberSearchValueMapper(IQueryable<GMCostTrack> costTracks, string value);

        Task<List<GMCostTrackingMatterInfoViewModel>> GetMatterInfoList(string caseNumber, string subCase);

        IQueryable<GMCostTrackingMatterInfoViewModel> MatterInfo { get; }
    }
}
