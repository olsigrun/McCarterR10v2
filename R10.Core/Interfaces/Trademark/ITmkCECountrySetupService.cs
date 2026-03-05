using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Identity;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using R10.Core.Entities.Trademark;

namespace R10.Core.Interfaces
{
    public interface ITmkCECountrySetupService
    {
        Task AddCECountrySetup(TmkCECountrySetup countrySetup);
        Task UpdateCECountrySetup(TmkCECountrySetup countrySetup);
        Task DeleteCECountrySetup(TmkCECountrySetup countrySetup);

        Task CopyCECountrySetup(int oldCECountryId, int newCECountryId, string userName, bool copyCosts);

        Task UpdateChild<T>(int parentId, string userName, IEnumerable<TmkCECountryCost> updated, IEnumerable<TmkCECountryCost> added, IEnumerable<T> deleted) where T : BaseEntity;        
        Task ReorderCECountryCost(int id, string userName, int newIndex);

        Task UpdateCostChild<T>(int parentId, string userName, IEnumerable<TmkCECountryCostChild> updated, IEnumerable<TmkCECountryCostChild> added, IEnumerable<T> deleted) where T : BaseEntity;
        Task ReorderCECostChild(int id, string userName, int newIndex);

        IQueryable<TmkCECountrySetup> TmkCECountrySetups { get; }
        IQueryable<TmkCECountryCost> TmkCECountryCosts { get; }
        IQueryable<TmkCECountryCostChild> TmkCECountryCostChildren { get; }
        IQueryable<TmkCaseType> TmkCaseTypes { get; }
    }
}
