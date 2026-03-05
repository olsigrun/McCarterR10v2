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
    public interface IPatCostEstimatorService : IEntityService<PatCostEstimator>
    {
        Task ValidatePermission(int keyId, List<string> roles);

        IQueryable<PatCostEstimator> PatCostEstimators { get; }
        IQueryable<PatCEQuestionCountry> PatCEQuestionCountries { get; }
        IQueryable<PatCEQuestionGeneral> PatCEQuestionGenerals { get; }
        IQueryable<PatCostEstimatorBaseAppDTO> PatCostEstimatorBaseApps { get; }

        Task CopyCostEstimator(int oldKeyId, int newKeyId, string userName, bool copyCountries, bool copyAnswers);

        Task AddCountryQuestions(int keyId, string userName, List<int> addedCECountryIds);       

        Task DeleteCountryQuestions(int keyId, string userName, List<int> deletedEntityIds);

        //Task AddGeneralQuestions(int keyId, string userName);

        Task<List<string>> GetCEFeeSetupNames(int keyId);

        Task<List<CEEstimatedCostDTO>> GetEstimatedCosts(int keyId);
    }
}
