using R10.Core.Entities.Trademark;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace R10.Core.Interfaces
{
    public interface ITmkDesignationService
    {
        //below are defined in TmkTrademarkService
        //Task<bool> CanHaveDesignatedCountry(string country, string caseType);
        //Task<List<PatParentCaseDTO>> GetPossibleFamilyReferences(int tmkId, string trademarkName);

        Task<object[]> GetSelectableDesignatedCountries(string country, string caseType, int tmkId);
        Task<string[]> GetSelectableDesignatedCaseTypes(string country, string caseType);
        Task DesignateCountries(int tmkId, bool fromCountryLaw, string createdBy);
        Task<List<TmkDesignatedCountry>> GetSelectableCountries(int tmkId);
        Task GenerateTrademarks(int parentTmkId, string desCountries, string updatedBy);
        Task<TmkDesignatedCountry> GetDesignatedCountry(int desId);
        Task<List<TmkDesignatedCountry>> GetDesignatedCountries(int tmkId);
        Task DesignatedCountriesUpdate(int tmkId, string userName, IEnumerable<TmkDesignatedCountry> updatedDesignatedCountries,
                IEnumerable<TmkDesignatedCountry> newDesignatedCountries, IEnumerable<TmkDesignatedCountry> deletedDesignatedCountries);
        Task DesignatedCountriesDelete(TmkDesignatedCountry deletedDesignatedCountry);
    }
}
