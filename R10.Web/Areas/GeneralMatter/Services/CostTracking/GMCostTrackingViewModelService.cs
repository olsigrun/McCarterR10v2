using Kendo.Mvc.UI;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using Microsoft.EntityFrameworkCore;
using R10.Core.Interfaces;
using R10.Core.Entities.GeneralMatter;
using R10.Web.Areas.GeneralMatter.ViewModels;

namespace R10.Web.Areas.GeneralMatter.Services
{
    public class GMCostTrackingViewModelService: IGMCostTrackingViewModelService
    {
        private readonly ICostTrackingService<GMCostTrack> _costTrackingService;
        private readonly IGMMatterService _matterService;
        private readonly IMapper _mapper;

        public GMCostTrackingViewModelService(ICostTrackingService<GMCostTrack> costTrackingService, IGMMatterService matterService, IMapper mapper)
        {
            _costTrackingService = costTrackingService;
            _matterService = matterService;
            _mapper = mapper;
        }

        public IQueryable<GMCostTrack> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<GMCostTrack> costTracks)
        {
            if (mainSearchFilters.Count > 0)
            {
                var matterTypeOp = mainSearchFilters.GetFilterOperator("MatterTypeOp");
                var matterType = mainSearchFilters.FirstOrDefault(f => f.Property == "GMMatter.MatterType");
                if (matterType != null)
                {
                    matterType.Operator = matterTypeOp;
                    var matterTypes = matterType.GetValueList();

                    if (matterTypes.Count > 0)
                    {
                        if (matterType.Operator == "eq")
                            costTracks = costTracks.Where(c => matterTypes.Contains(c.GMMatter.MatterType));
                        else
                            costTracks = costTracks.Where(c => !matterTypes.Contains(c.GMMatter.MatterType));

                        mainSearchFilters.Remove(matterType);
                    }
                }

                var costTypeOp = mainSearchFilters.GetFilterOperator("CostTypeOp");
                var costType = mainSearchFilters.FirstOrDefault(f => f.Property == "CostType");
                if (costType != null)
                {
                    costType.Operator = costTypeOp;
                    var costTypes = costType.GetValueList();

                    if (costTypes.Count > 0)
                    {
                        if (costType.Operator == "eq")
                            costTracks = costTracks.Where(c => costTypes.Contains(c.CostType));
                        else
                            costTracks = costTracks.Where(c => !costTypes.Contains(c.CostType));

                        mainSearchFilters.Remove(costType);
                    }
                }

                var invoiceAmountOp = mainSearchFilters.GetFilterOperator("InvoiceAmountOp");
                var invoiceAmount = mainSearchFilters.FirstOrDefault(f => f.Property == "InvoiceAmount");
                if (invoiceAmount != null)
                    invoiceAmount.Operator = invoiceAmountOp;

                var netCostOp = mainSearchFilters.GetFilterOperator("NetCostOp");
                var netCost = mainSearchFilters.FirstOrDefault(f => f.Property == "NetCost");
                if (netCost != null)
                    netCost.Operator = netCostOp;

                if (mainSearchFilters.Any())
                    costTracks = QueryHelper.BuildCriteria<GMCostTrack>(costTracks, mainSearchFilters);
            }

            return costTracks;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<GMCostTrack> costTracks)
        {
            var model = costTracks.ProjectTo<GMCostTrackingSearchResultViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.SubCase);

            var ids = await model.Select(c => c.CostTrackId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }

        public async Task<GMCostTrackingDetailViewModel> CreateViewModelForDetailScreen(int id)
        {
            var viewModel = new GMCostTrackingDetailViewModel();

            if (id > 0)
            {
                viewModel = await _costTrackingService.QueryableList.ProjectTo<GMCostTrackingDetailViewModel>()
                    .SingleOrDefaultAsync(i => i.CostTrackId == id);

                if (viewModel != null)
                    viewModel.CanModifyAgent = await _costTrackingService.CanModifyAgent(viewModel.AgentID ?? 0);
            }

            return viewModel;
        }

        public GMCostTrack ConvertViewModelToCostTracking(GMCostTrackingDetailViewModel viewModel)
        {
            return _mapper.Map<GMCostTrack>(viewModel);
        }

        public async Task<CaseNumberLookupViewModel> CaseNumberSearchValueMapper(IQueryable<GMCostTrack> costTracks, string value)
        {
            var result = await _costTrackingService.QueryableList.Where(i => i.CaseNumber == value)
                .Select(ct => new CaseNumberLookupViewModel { Id = ct.CostTrackId, CaseNumber = ct.CaseNumber }).FirstOrDefaultAsync();
            return result;
        }

        public async Task<List<GMCostTrackingMatterInfoViewModel>> GetMatterInfoList(string caseNumber, string subCase)
        {
            var matterInfo = await _matterService.QueryableList
                .Where(c => c.CaseNumber == caseNumber)
                .ProjectTo<GMCostTrackingMatterInfoViewModel>()
                .ToListAsync();

            return matterInfo;
        }

        public IQueryable<GMCostTrackingMatterInfoViewModel> MatterInfo => _matterService.QueryableList.ProjectTo<GMCostTrackingMatterInfoViewModel>();
    }
}
