using R10.Core.DTOs;
using R10.Core.Entities.Trademark;
using R10.Web.Models.DashboardViewModels;
using System;
using System.Collections.Generic;
using System.Text;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IDMSWidgetDataService : IWidgetDataService
    {
        Task<ChartDTO> YearToDateGrantedPatents(UserWidgetViewModel widget);  
        Task<ChartDTO> TotalGrantedPatents(UserWidgetViewModel widget);
        Task<IEnumerable<object>> PortfolioByStatus(UserWidgetViewModel widget);
        Task<IEnumerable<CaseListViewModel>> DraftDisclosures(UserWidgetViewModel widget);
        Task<IEnumerable<CaseListViewModel>> SubmittedDisclosures(UserWidgetViewModel widget);
        Task<ChartDTO> YearToDateSubmittedDisclosures(UserWidgetViewModel widget);
        Task<ChartDTO> YearToDateDisclosureReviewed(UserWidgetViewModel widget);
        Task<ChartDTO> YearToDateDisclosureApproved(UserWidgetViewModel widget);
        Task<IEnumerable<CaseListViewModel>> DisclosuresUnderReview(UserWidgetViewModel widget);
        Task<IEnumerable<StackedChartViewModel>> DisclosurePortfolio(UserWidgetViewModel widget);
        Task<ChartDTO> AverageDateSubmissionToFiling(UserWidgetViewModel widget);
        Task<IEnumerable<ChartDTO>> PortfolioByClient(UserWidgetViewModel widget);
        Task<IEnumerable<object>> YearToDatePortfolioByStatus(UserWidgetViewModel widget);
        Task<ChartDTO> AverageDateFilingDecisionToFiling(UserWidgetViewModel widget);
        Task<IEnumerable<ChartDTO>> DisclosuresPerMonth(UserWidgetViewModel widget);
        Task<IEnumerable<CaseListViewModel>> DisclosuresNeedSignature(UserWidgetViewModel widget);
    }
}
