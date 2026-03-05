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
    public interface ITmkCostEstimatorService : IEntityService<TmkCostEstimator>
    {
        Task ValidatePermission(int keyId, List<string> roles);

        IQueryable<TmkCostEstimator> TmkCostEstimators { get; }
        IQueryable<TmkCEQuestionCountry> TmkCEQuestionCountries { get; }
        IQueryable<TmkCEQuestionGeneral> TmkCEQuestionGenerals { get; }
        IQueryable<TmkTrademark> TmkCostEstimatorBaseTmks { get; }

        Task CopyCostEstimator(int oldKeyId, int newKeyId, string userName, bool copyCountries, bool copyAnswers);

        Task AddCountryQuestions(int keyId, string userName, IEnumerable<TmkCostEstimatorCountry> added);       

        Task DeleteCountryQuestions(int keyId, string userName, IEnumerable<TmkCostEstimatorCountry> deleted);

        //Task AddGeneralQuestions(int keyId, string userName);

        Task<List<string>> GetCEFeeSetupNames(int keyId);

        Task<List<CEEstimatedCostDTO>> GetEstimatedCosts(int keyId);
    }
}
