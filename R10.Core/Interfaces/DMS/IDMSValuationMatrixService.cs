using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Identity;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Core.Interfaces.DMS
{
    public interface IDMSValuationMatrixService
    {
        Task AddValuationMatrix(DMSValuationMatrix valuationMatrix);
        Task UpdateValuationMatrix(DMSValuationMatrix valuationMatrix);
        Task DeleteValuationMatrix(DMSValuationMatrix valuationMatrix);
        Task CopyValuationMatrix(int oldValId, int newValId, string userName, bool copyRating);
        Task UpdateChild<T>(int parentId, string userName, IEnumerable<T> updated, IEnumerable<DMSValuationMatrixRate> added, IEnumerable<T> deleted) where T : BaseEntity;
        Task DeleteValuationMatrixRate(int parentId, string userName, IEnumerable<DMSValuationMatrixRate> deleted);


        Task<List<DMSValuationMatrixRate>> GetValuationMatrixRates(int valId);
        Task<DMSValuationMatrixRate> GetValuationMatrixRate(int rateId);
        Task ValuationMatrixRateUpdate(DMSValuationMatrixRate valuationMatrixRate);
        Task ReorderValuationMatrixRate(int id, string userName, int newIndex);

        IQueryable<DMSValuationMatrix> DMSValuationMatrices { get; }
        IQueryable<DMSValuationMatrixRate> DMSValuationMatrixRates { get; }

    }
}
