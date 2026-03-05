using Kendo.Mvc.UI;
using R10.Core.DTOs;
using R10.Core.Entities.PatClearance;
using R10.Web.Areas.PatClearance.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core;

namespace R10.Web.Interfaces
{
    public interface IPacClearanceViewModelService
    {
        Task<PacClearanceDetailViewModel> CreateViewModelForDetailScreen(int id);

        Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<PacClearance> clearances);
        IQueryable<PacClearance> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<PacClearance> clearances);
        PacClearance ConvertViewModelToPacClearance(PacClearanceDetailViewModel viewModel);
        IQueryable<CaseNumberLookupViewModel> GetCaseNumbersList(IQueryable<PacClearance> clearances,
            DataSourceRequest request, string textProperty, string text, FilterType filterType);

        Task<CaseNumberLookupViewModel> CaseNumberSearchValueMapper(IQueryable<PacClearance> clearances, string value);        

        Task<List<PacQuestionTabViewModel>> GetQuestionTabList(int tmcId);
    }
}