using R10.Core.Interfaces;
using System.Threading.Tasks;
using System.Collections.Generic;
using System.Linq;
using R10.Core.Entities.Patent;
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
    public class PatCostEstimatorService : EntityService<PatCostEstimator>, IPatCostEstimatorService
    {
        private readonly IApplicationDbContext _repository;        
        private readonly ISystemSettings<PatSetting> _settings;
        
        public PatCostEstimatorService(
            ICPiDbContext cpiDbContext,
            IApplicationDbContext repository,
            ClaimsPrincipal user,
            ISystemSettings<PatSetting> settings) : base(cpiDbContext, user)
        {
            _repository = repository;           
           _settings = settings;
        }              

        public IQueryable<PatCostEstimator> PatCostEstimators
        {
            get
            {
                IQueryable<PatCostEstimator> costEstimators = base.QueryableList;

                if (!_user.IsAdmin())
                {
                    costEstimators = costEstimators.Where(d => d.UserId == _user.GetUserIdentifier());
                }

                return costEstimators;
            }
        }

        public IQueryable<PatCEQuestionCountry> PatCEQuestionCountries => _repository.PatCEQuestionCountries.AsNoTracking();
        public IQueryable<PatCEQuestionGeneral> PatCEQuestionGenerals => _repository.PatCEQuestionGenerals.AsNoTracking();

        public IQueryable<PatCostEstimatorBaseAppDTO> PatCostEstimatorBaseApps => _repository.PatCostEstimatorBaseAppDTO.AsNoTracking();        


        public override async Task<PatCostEstimator> GetByIdAsync(int keyId)
        {
            return await QueryableList.SingleOrDefaultAsync(ce => ce.KeyId == keyId);
        }

        public override async Task Add(PatCostEstimator costEstimator)
        {
            Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Patent, CPiPermissions.CostEstimatorModify, ""));                                  
            if (string.IsNullOrEmpty(costEstimator.UserId)) costEstimator.UserId = _user.GetUserIdentifier();
            await base.Add(costEstimator);
        }

        public override async Task Update(PatCostEstimator costEstimator)
        {
            await ValidatePermission(costEstimator.KeyId, CPiPermissions.CostEstimatorModify);           

            var oldCostEstimator = await PatCostEstimators.Where(d => d.KeyId == costEstimator.KeyId).FirstOrDefaultAsync();            

            //Clear added Countries and Questions if Applicant changes
            if (oldCostEstimator.Applicant != costEstimator.Applicant)
            {
                //Delete countries questions
                var questions = await _repository.PatCEQuestionCountries.Where(d => d.KeyId == costEstimator.KeyId).ToListAsync();
                var countries = await _repository.PatCostEstimatorCountries.Where(d => d.KeyId == costEstimator.KeyId).ToListAsync();
                _cpiDbContext.GetRepository<PatCEQuestionCountry>().Delete(questions);
                _cpiDbContext.GetRepository<PatCostEstimatorCountry>().Delete(countries);
                await _cpiDbContext.SaveChangesAsync();
                _cpiDbContext.Detach(questions);
                _cpiDbContext.Detach(countries);
            }

            await base.Update(costEstimator);
            _cpiDbContext.Detach(costEstimator);
        }

        public override async Task UpdateRemarks(PatCostEstimator entity)
        {
            await ValidatePermission(entity.KeyId, CPiPermissions.CostEstimatorRemarksOnly);
            await base.UpdateRemarks(entity);
        }

        public override async Task Delete(PatCostEstimator costEstimator)
        {
            await ValidatePermission(costEstimator.KeyId, CPiPermissions.CostEstimatorModify);
            await base.Delete(costEstimator);
        }

        public async Task ValidatePermission(int keyId, List<string> roles)
        {     
            Guard.Against.NoRecordPermission(await ValidatePermission(SystemType.Patent, roles, null));
        }

        public async Task CopyCostEstimator(int oldKeyId, int newKeyId, string userName, bool copyCountries, bool copyAnswers)
        {
            //Copy Countries
            if (copyCountries)
            {
                var newCountries = await _repository.PatCostEstimatorCountries.AsNoTracking()
                                    .Where(d => d.KeyId == oldKeyId)
                                    .Select(d => new PatCostEstimatorCountry()
                                    {
                                        KeyId = newKeyId,
                                        CECountryId = d.CECountryId,
                                        Country = d.Country,
                                        CaseType = d.CaseType,
                                        EntityStatus = d.EntityStatus,
                                        Source = d.Source,
                                        EstimatedCost = copyAnswers ? d.EstimatedCost : 0,
                                        CreatedBy = userName,
                                        UpdatedBy = userName,
                                        DateCreated = DateTime.Now,
                                        LastUpdate = DateTime.Now
                                    }).ToListAsync();
                if (newCountries.Any())
                {
                    _repository.PatCostEstimatorCountries.AddRange(newCountries);
                    await _repository.SaveChangesAsync();
                }

                var newQuestions = await _repository.PatCEQuestionCountries.AsNoTracking()
                                    .Where(d => d.KeyId == oldKeyId)
                                    .Select(d => new PatCEQuestionCountry()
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
                    _repository.PatCEQuestionCountries.AddRange(newQuestions);
                    await _repository.SaveChangesAsync();
                }
            }
        }

        public async Task AddCountryQuestions(int keyId, string userName, List<int> addedCECountryIds)
        {
            await ValidatePermission(keyId, CPiPermissions.CostEstimatorModify);

            //Get existing guidIds in tblPatCostEstimatorQuestion
            var existingCostIds = await _repository.PatCEQuestionCountries
                                    .Where(d => d.KeyId == keyId)
                                    .Select(d => new { d.CostId, d.CCId })
                                    .ToListAsync();

            //Get new questions for insert
            var questions = _repository.PatCECountryCosts
                                    .Where(d => d.ActiveSwitch)
                                    .Select(d => new
                                    {                                                                            
                                        d.CECountryId,
                                        d.CostId,                                       
                                    })
                                    .AsEnumerable()
                                    .Where(d => addedCECountryIds.Contains(d.CECountryId) && (!existingCostIds.Any() || !existingCostIds.Any(c => c.CostId == d.CostId)))
                                    .Select(d => new
                                    {
                                        CostId = d.CostId,
                                        CCId = 0
                                    })
                                    .ToList();
            
            //Get new child questions for Boolean data type for insert
            questions.AddRange(_repository.PatCECountryCostChilds
                                    .Where(d => d.CActiveSwitch && (d.CDataType == CECostDataType.Boolean || d.CDataType == CECostDataType.Numeric))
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
                    var newQuestion = new PatCEQuestionCountry()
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

                    _repository.Set<PatCEQuestionCountry>().Add(newQuestion);
                }
                await _repository.SaveChangesAsync();                
            }
        }        

        public async Task DeleteCountryQuestions(int keyId, string userName, List<int> deletedEntityIds)
        {
            //Remove country questions based on country code - don't care about casetype/entitystatus
            await ValidatePermission(keyId, CPiPermissions.CostEstimatorModify);

            var oldCECountryIds = _repository.PatCostEstimatorCountries.AsNoTracking()
                                    .AsEnumerable()
                                    .Where(d => deletedEntityIds.Contains(d.EntityId))
                                    .Select(d => d.CECountryId)                                    
                                    .ToList();

            var oldQuestions = await _repository.PatCEQuestionCountries
                                    .Where(d => d.KeyId == keyId && oldCECountryIds.Contains(d.PatCECountryCost.CECountryId))
                                    .ToListAsync();

            if (oldQuestions.Count > 0)
            {
                _cpiDbContext.GetRepository<PatCEQuestionCountry>().Delete(oldQuestions);
                await _cpiDbContext.SaveChangesAsync();
                _cpiDbContext.Detach(oldQuestions);
            }            
        }

        //public async Task AddGeneralQuestions(int keyId, string userName)
        //{
        //    await ValidatePermission(keyId, CPiPermissions.CostEstimatorModify);

        //    //Get existing guidIds in tblPatCostEstimatorQuestion
        //    var existingCostIds = await _repository.PatCEQuestionGenerals
        //                            .Where(d => d.KeyId == keyId)
        //                            .Select(d => d.CostId)
        //                            .ToListAsync();

        //    //Get new questions for insert
        //    var questions = _repository.PatCEGeneralCosts
        //                            .Where(d => d.ActiveSwitch)
        //                            .Select(d => new
        //                            {                                        
        //                                d.CostId                                        
        //                            })   
        //                            .AsEnumerable()
        //                            .Where(d => !existingCostIds.Any() || !existingCostIds.Contains(d.CostId))
        //                            .ToList();

        //    if (questions.Count > 0)
        //    {
        //        foreach (var question in questions)
        //        {
        //            var newQuestion = new PatCEQuestionGeneral()
        //            {
        //                KeyId = keyId,
        //                CostId = question.CostId,
        //                Answer = null,
        //                CreatedBy = userName,
        //                UpdatedBy = userName,
        //                DateCreated = DateTime.Now,
        //                LastUpdate = DateTime.Now
        //            };

        //            _repository.Set<PatCEQuestionGeneral>().Add(newQuestion);
        //        }
        //        await _repository.SaveChangesAsync();
        //    }
        //}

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
                var result = await _repository.CEEstimatedCostDTOs.FromSqlInterpolated($"procWebPatCostEstimatorGetAllCost @KeyId={keyId}").AsNoTracking().ToListAsync();
                return result;
            }
            catch (Exception)
            {
                return null;
            }
        }
    }
}

