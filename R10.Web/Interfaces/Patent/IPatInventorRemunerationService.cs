using R10.Core;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Web.Areas.Patent.ViewModels;
using R10.Core.Entities;

namespace R10.Web.Interfaces
{
    public interface IPatInventorRemunerationService
    {
        Task UpdateDistribution(int remunerationId, List<PatIRProductSale> added, List<PatIRProductSale> updated);
        Task DeleteDistribution(PatIRProductSale deleted);
        Task UpdateDistribution(int remunerationId, List<PatInventorInv> updated);
        InventionInventorRemunerationTotalCostViewModel GetInventorRemunerationTotalCost(int invId);

        double GetTotalCost(Invention invention);
        List<InventionInventorRemunerationYearlyCostViewModel> GetYearlyCost(Invention invention);
        int? CalculateInventorPosition(int? sum);

        Task InitRemuneration(Invention invention);
        Task DeleteRemuneration(int invId);
        InventorRemunerationValuationMatrixViewModel GetInventorRemunerationValuationMatrixViewModels(int remunerationId);
        Task UpdateMatrixes(InventionInventorRemunerationViewModel matrixData, string userName);
        double? GetLumpSumAmount(int remunerationId, InventionInventorRemunerationInventorInfoViewModel invt);
        InventionInventorRemunerationProductSaleStageInfoViewModel GetStaggeredInfo(int productSaleId);
        Task ProcessImportedProductSales(string userName);
        //Task ProcessImportedProductSales(ProductSale imported, string userName);
        Task SharedProductSalesDelete(ProductSale deleted);
        Task SharedProductSalesUpdate(List<ProductSale> updated, string userName);
        Task SharedProductSalesAdd(List<ProductSale> added, string userName);
        Task<double> CalculateDistributionValue(PatIRDistribution distribution);
    }
}
