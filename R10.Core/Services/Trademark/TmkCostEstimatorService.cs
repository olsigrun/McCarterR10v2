using R10.Core.Interfaces;
using System.Threading.Tasks;
using System.Collections.Generic;
using System.Linq;
using R10.Core.Entities.Trademark;
using System;
using Microsoft.EntityFrameworkCore;
using R10.Core.DTOs;
using R10.Core.Entities;
using System.Transactions;
using R10.Core.Exceptions;
using System.Security.Claims;
using R10.Core.Helpers;
using R10.Core.Entities.DMS;
using System.Data;

namespace R10.Core.Services
{
    public class TmkCostEstimatorService : EntityService<TmkCostEstimator>, ITmkCostEstimatorService
    {
        private readonly IApplicationDbContext _repository;        
        private readonly ISystemSettings<TmkSetting> _settings;
        
        public TmkCostEstimatorService(
            ICPiDbContext cpiDbContext,
            IApplicationDbContext repository,
            ClaimsPrincipal user,
            ISystemSettings<TmkSetting> settings) : base(cpiDbContext, user)
        {
            _repository = repository;           
           _settings = settings;
        }              

        public IQueryable<TmkCostEstimator> TmkCostEstimators
        {
            get
            {
                IQueryable<TmkCostEstimator> costEstimators = base.QueryableList;

                if (!_user.IsAdmin())
                {
                    costEstimators = costEstimators.Where(d => d.UserId == _user.GetUserIdentifier());
                }

                return costEstimators;
            }
        }

        public IQueryable<TmkCEQuestionCountry> TmkCEQuestionCountries => _repository.TmkCEQuestionCountries.AsNoTracking();
        public IQueryable<TmkCEQuestionGeneral> TmkCEQuestionGenerals => _repository.TmkCEQuestionGenerals.AsNoTracking();

        public IQueryable<TmkTrademark> TmkCostEstimatorBaseTmks => _repository.TmkTrademarks.AsNoTracking();        


        public override async Task<TmkCostEstimator> GetByIdAsync(int keyId)
        {
            return await QueryableList.SingleOrDefaultAsync(ce => ce.KeyId == keyId);
        }

        public override async Task Add(TmkCostEstimator costEstimator)
        {
            Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Trademark, CPiPermissions.CostEstimatorModify, ""));                                  
            if (string.IsNullOrEmpty(costEstimator.UserId)) costEstimator.UserId = _user.GetUserIdentifier();
            await base.Add(costEstimator);
        }

        public override async Task Update(TmkCostEstimator costEstimator)
        {
            await ValidatePermission(costEstimator.KeyId, CPiPermissions.CostEstimatorModify);           

            var oldCostEstimator = await TmkCostEstimators.Where(d => d.KeyId == costEstimator.KeyId).FirstOrDefaultAsync();                        

            await base.Update(costEstimator);
            _cpiDbContext.Detach(costEstimator);
        }

        public override async Task UpdateRemarks(TmkCostEstimator entity)
        {
            await ValidatePermission(entity.KeyId, CPiPermissions.CostEstimatorRemarksOnly);
            await base.UpdateRemarks(entity);
        }

        public override async Task Delete(TmkCostEstimator costEstimator)
        {
            await ValidatePermission(costEstimator.KeyId, CPiPermissions.CostEstimatorModify);
            await base.Delete(costEstimator);
        }

        public async Task ValidatePermission(int keyId, List<string> roles)
        {     
            Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Trademark, roles, ""));
        }

        public async Task CopyCostEstimator(int oldKeyId, int newKeyId, string userName, bool copyCountries, bool copyAnswers)
        {
            //Copy Countries
            if (copyCountries)
            {
                var newCountries = await _repository.TmkCostEstimatorCountries.AsNoTracking()
                                    .Where(d => d.KeyId == oldKeyId)
                                    .Select(d => new TmkCostEstimatorCountry()
                                    {
                                        KeyId = newKeyId,
                                        CECountryId = d.CECountryId,
                                        Country = d.Country,
                                        CaseType = d.CaseType,                                        
                                        Source = d.Source,
                                        EstimatedCost = copyAnswers ? d.EstimatedCost : 0,
                                        CreatedBy = userName,
                                        UpdatedBy = userName,
                                        DateCreated = DateTime.Now,
                                        LastUpdate = DateTime.Now
                                    }).ToListAsync();
                if (newCountries.Any())
                {
                    _repository.TmkCostEstimatorCountries.AddRange(newCountries);
                    await _repository.SaveChangesAsync();
                }

                var newQuestions = await _repository.TmkCEQuestionCountries.AsNoTracking()
                                    .Where(d => d.KeyId == oldKeyId)
                                    .Select(d => new TmkCEQuestionCountry()
                                    {
                                        KeyId = newKeyId,
                                        CostId = d.CostId,
                                        Answer = copyAnswers ? d.Answer : null,
                                        CCId = d.CCId,
                                        CreatedBy = userName,
                                        UpdatedBy = userName,
                                        DateCreated = DateTime.Now,
                                        LastUpdate = DateTime.Now
                                    }).ToListAsync();
                if (newQuestions.Any())
                {
                    _repository.TmkCEQuestionCountries.AddRange(newQuestions);
                    await _repository.SaveChangesAsync();
                }
            }
        }

        public async Task AddCountryQuestions(int keyId, string userName, IEnumerable<TmkCostEstimatorCountry> added)
        {
            await ValidatePermission(keyId, CPiPermissions.CostEstimatorModify);

            //Get existing guidIds in tblTmkCostEstimatorQuestion
            var existingCostIds = await _repository.TmkCEQuestionCountries
                                    .Where(d => d.KeyId == keyId)
                                    .Select(d => new { d.CostId, d.CCId })
                                    .ToListAsync();

            //Get new questions for insert
            var questions = _repository.TmkCECountryCosts
                                    .Where(d => d.ActiveSwitch)
                                    .Select(d => new
                                    {                                                                            
                                        d.CECountryId,
                                        d.CostId,                                       
                                    })
                                    .AsEnumerable()
                                    .Where(d => added.Any(c => c.CECountryId == d.CECountryId) && (!existingCostIds.Any() || !existingCostIds.Any(c => c.CostId == d.CostId)))
                                    .Select(d => new
                                    {
                                        CostId = d.CostId,
                                        CCId = 0
                                    })
                                    .ToList();
            
            //Get new child questions for Boolean data type for insert
            questions.AddRange(_repository.TmkCECountryCostChilds
                                    .Where(d => d.CActiveSwitch && (d.CDataType == TmkCECostDataType.Boolean || d.CDataType == TmkCECostDataType.Numeric))
                                    .Select(d => new
                                    {
                                        d.CostId,
                                        d.CCId
                                    })
                                    .AsEnumerable()
                                    .Where(d => (!existingCostIds.Any() || !existingCostIds.Any(c => c.CostId == d.CostId && c.CCId == d.CCId)) && (questions.Any(q => q.CostId == d.CostId)))
                                    .ToList());
            
            if (questions.Count > 0)
            {
                foreach (var question in questions)
                {
                    var newQuestion = new TmkCEQuestionCountry()
                    {
                        KeyId = keyId,
                        CostId = question.CostId,
                        CCId = question.CCId == 0 ? null : question.CCId,
                        Answer = null,
                        CreatedBy = userName,
                        UpdatedBy = userName,
                        DateCreated = DateTime.Now,
                        LastUpdate = DateTime.Now
                    };

                    _repository.Set<TmkCEQuestionCountry>().Add(newQuestion);
                }
                await _repository.SaveChangesAsync();                
            }
        }        

        public async Task DeleteCountryQuestions(int keyId, string userName, IEnumerable<TmkCostEstimatorCountry> deleted)
        {
            //Remove country questions based on country code - don't care about casetype/entitystatus
            await ValidatePermission(keyId, CPiPermissions.CostEstimatorModify);

            var oldCECountryIds = _repository.TmkCostEstimatorCountries.AsNoTracking()
                                    .AsEnumerable()
                                    .Where(d => deleted.Any(u => u.EntityId == d.EntityId))
                                    .Select(d => d.CECountryId)                                    
                                    .ToList();

            var oldQuestions = await _repository.TmkCEQuestionCountries
                                    .Where(d => d.KeyId == keyId && oldCECountryIds.Contains(d.TmkCECountryCost.CECountryId))
                                    .ToListAsync();

            if (oldQuestions.Count > 0)
            {
                _cpiDbContext.GetRepository<TmkCEQuestionCountry>().Delete(oldQuestions);
                await _cpiDbContext.SaveChangesAsync();
                _cpiDbContext.Detach(oldQuestions);
            }            
        }
                
        public async Task<List<string>> GetCEFeeSetupNames(int keyId)
        {
            var ceUserId = await QueryableList.Where(d => d.KeyId == keyId).Select(d => d.UserId).FirstOrDefaultAsync();
            var user = await _repository.CPiUser.Where(d => d.Id == ceUserId).FirstOrDefaultAsync();
            
            if (user != null)
            {
                //Contact Person
                if (user.UserType == Identity.CPiUserType.ContactPerson)
                {
                    var contactId = await _repository.CPiUserEntityFilters.Where(d => d.UserId == ceUserId).Select(d => d.EntityId).FirstOrDefaultAsync();
                    if (contactId > 0)
                    {
                        return await _repository.Clients.Where(c => c.ClientContacts.Any(cc => cc.ContactID == contactId)).Select(d => d.CEFeeSetupName).ToListAsync();
                    }                    
                }
                else
                {
                    return new List<string> { "Default" };
                }
            }
            return new List<string>();
        }

        public async Task<List<CEEstimatedCostDTO>> GetEstimatedCosts(int keyId)
        {
            try
            {
                var result = await _repository.CEEstimatedCostDTOs.FromSqlInterpolated($"procWebTmkCostEstimatorGetAllCost @KeyId={keyId}").AsNoTracking().ToListAsync();
                return result;
            }
            catch (Exception)
            {
                return null;
            }
        }
    }
}

