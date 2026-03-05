using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Identity;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using R10.Core.Entities.Patent;

namespace R10.Core.Interfaces
{
    public interface IPatCECountrySetupService
    {
        Task AddCECountrySetup(PatCECountrySetup countrySetup);
        Task UpdateCECountrySetup(PatCECountrySetup countrySetup);
        Task DeleteCECountrySetup(PatCECountrySetup countrySetup);

        Task CopyCECountrySetup(int oldCECountryId, int newCECountryId, string userName, bool copyCosts);

        Task UpdateChild<T>(int parentId, string userName, IEnumerable<PatCECountryCost> updated, IEnumerable<PatCECountryCost> added, IEnumerable<T> deleted) where T : BaseEntity;        
        Task ReorderCECountryCost(int id, string userName, int newIndex);

        Task UpdateCostChild<T>(int parentId, string userName, IEnumerable<PatCECountryCostChild> updated, IEnumerable<PatCECountryCostChild> added, IEnumerable<T> deleted) where T : BaseEntity;
        Task ReorderCECostChild(int id, string userName, int newIndex);

        IQueryable<PatCECountrySetup> PatCECountrySetups { get; }
        IQueryable<PatCECountryCost> PatCECountryCosts { get; }
        IQueryable<PatCECountryCostChild> PatCECountryCostChildren { get; }
        IQueryable<PatCaseType> PatCaseTypes { get; }
    }
}
