using R10.Core.DTOs;
using R10.Core.Entities.Trademark;
using R10.Web.Models.DashboardViewModels;
using System;
using System.Collections.Generic;
using System.Text;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface ISearchRequestWidgetDataService : IWidgetDataService
    {
        Task<ChartDTO> YearToDateSearched(UserWidgetViewModel widget);
        Task<ChartDTO> YearToDateSubmitted(UserWidgetViewModel widget);
        Task<IEnumerable<object>> PortfolioByStatus(UserWidgetViewModel widget);
        Task<IEnumerable<CaseListViewModel>> DraftRequests(UserWidgetViewModel widget);
        Task<IEnumerable<CaseListViewModel>> SubmittedRequests(UserWidgetViewModel widget);
    }
}