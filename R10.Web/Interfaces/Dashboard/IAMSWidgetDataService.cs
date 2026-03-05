using R10.Core.DTOs;
using R10.Web.Models.DashboardViewModels;
using System;
using System.Collections.Generic;
using System.Text;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IAMSWidgetDataService : IWidgetDataService
    {
        Task<object> YearToDateCostSavings(UserWidgetViewModel widget);
        Task<IEnumerable<object>> AnnuitiesDueThisYearByClient(UserWidgetViewModel widget);
        Task<IEnumerable<object>> AnnuitiesDueThisYearByCountry(UserWidgetViewModel widget);
        Task<IEnumerable<ChartDTO>> AnnuitiesDueThisYearByRegion(UserWidgetViewModel widget);
        Task<IEnumerable<object>> ExpendituresThisYearByClient(UserWidgetViewModel widget);
        Task<IEnumerable<object>> ExpendituresThisYearByCountry(UserWidgetViewModel widget);
        Task<IEnumerable<object>> AnnuitiesInGracePeriod(UserWidgetViewModel widget);        
        Task<IEnumerable<ChartDTO>> ProjectedAnnuityCostByClient(UserWidgetViewModel widget);
        Task<IEnumerable<object>> ProjectedAnnuityCostByCountry(UserWidgetViewModel widget);
        Task<IEnumerable<ChartDTO>> AveragePatentLifeByClient(UserWidgetViewModel widget);
        Task<IEnumerable<AMSTotalAnnuitiesDueCostViewModel>> TotalAnnuitiesDueCostThisYearByArea(UserWidgetViewModel widget);
        Task<object> ProjectedAnnuityCostIn2Years(UserWidgetViewModel widget);
        Task<object> TotalAnnuityCostThisYear(UserWidgetViewModel widget);
        Task<IEnumerable<ChartViewModel>> PortfolioRenewalRates(UserWidgetViewModel widget);
        Task<IEnumerable<object>> InstructionsNotSend(UserWidgetViewModel widget);
        Task<IEnumerable<ChartDTO>> KeyPatentsByProducts(UserWidgetViewModel widget);
        Task<IEnumerable<WorldwideCoverageViewModel>> PatentRenewalCoverageThisYear(UserWidgetViewModel widget);
        Task<IEnumerable<object>> ProjectedAnnuityCostBreakdown(UserWidgetViewModel widget);
        Task<IEnumerable<object>> OrphanRecords(UserWidgetViewModel widget);
        Task<IEnumerable<ChartViewModel>> TotalAnnuityPaid(UserWidgetViewModel widget);
        Task<IEnumerable<object>> PrepaidClientsWithInstructions(UserWidgetViewModel widget);
    }
}
