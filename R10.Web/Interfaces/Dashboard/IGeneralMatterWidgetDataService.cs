using R10.Core.DTOs;
using R10.Core.Entities.Trademark;
using R10.Web.Models.DashboardViewModels;
using System;
using System.Collections.Generic;
using System.Text;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IGeneralMatterWidgetDataService : IWidgetDataService
    {  
        Task<IEnumerable<ChartDTO>> LitigationCases(UserWidgetViewModel widget);
        Task<IEnumerable<object>> PortfolioByStatus(UserWidgetViewModel widget);
        Task<IEnumerable<ChartDTO>> KeyMattersByProducts(UserWidgetViewModel widget);
        Task<ChartDTO> TotalAgreements(UserWidgetViewModel widget);
        Task<ChartDTO> TotalPortfolioCount(UserWidgetViewModel widget);
        Task<IEnumerable<object>> InactiveCasesByClient(UserWidgetViewModel widget);
        Task<IEnumerable<object>> NumberOfAgreementsExpiring(UserWidgetViewModel widget);
        Task<IEnumerable<object>> PortfolioByMatterType(UserWidgetViewModel widget);
        Task<IEnumerable<ChartDTO>> TopLicensee(UserWidgetViewModel widget);
        Task<IEnumerable<ChartDTO>> CostYearToDate(UserWidgetViewModel widget);
        Task<IEnumerable<object>> NumberOfLicensesExpiring(UserWidgetViewModel widget);
    }
}
