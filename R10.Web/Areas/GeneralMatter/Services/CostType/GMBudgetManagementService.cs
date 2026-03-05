using R10.Core.Entities.GeneralMatter;
using R10.Core.Interfaces;
using R10.Web.Areas.GeneralMatter.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.Services
{
    public class GMBudgetManagementService
    {
        private readonly ICostTrackingService<GMCostTrack> _costTrackingService;

        public GMBudgetManagementService(ICostTrackingService<GMCostTrack> costTrackingService)
        {
            _costTrackingService = costTrackingService;
        }

        public decimal GetRealCost(GMCostType costType, GMBudgetManagementViewModel viewModel)
        {
            decimal result = 0;
            var costTrackings = _costTrackingService.QueryableList.Where(c => c.CostType.Equals(costType.CostType)
            && (String.IsNullOrEmpty(viewModel.Country) || c.GMMatter.Countries.Any(mc=>mc.GMCountry.Country.Equals(viewModel.Country)))
            && (String.IsNullOrEmpty(viewModel.CurrencyType) || c.CurrencyType.Equals(viewModel.CurrencyType))
            && (String.IsNullOrEmpty(viewModel.MatterType) || c.GMMatter.MatterType.Equals(viewModel.MatterType))
            && (c.InvoiceDate >= viewModel.FromDate) && (c.InvoiceDate <= viewModel.ToDate)
            );
            foreach (GMCostTrack costTracking in costTrackings)
            {
                result += costTracking.InvoiceAmount;
            }

            return result;
        }
    }
}
