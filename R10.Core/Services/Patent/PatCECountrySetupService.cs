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

namespace R10.Core.Services
{
    public class PatCECountrySetupService : IPatCECountrySetupService
    {
        private readonly IApplicationDbContext _repository;        
        private readonly ISystemSettings<PatSetting> _settings;
        
        public PatCECountrySetupService(IApplicationDbContext repository,            
           ISystemSettings<PatSetting> settings) 
        {
            _repository = repository;           
           _settings = settings;
        }

        public async Task AddCECountrySetup(PatCECountrySetup countrySetup)
        {
            countrySetup.EntityStatus = countrySetup.EntityStatus ?? "";

            //Only 1 default setup per country
            if (countrySetup.IsDefault)
            {
                var countryGroups = await _repository.PatCECountrySetups.Where(d => d.Country == countrySetup.Country).ToListAsync();
                countryGroups.ForEach(d => d.IsDefault = false);
                _repository.PatCECountrySetups.UpdateRange(countryGroups);
                await _repository.SaveChangesAsync();
            }

            _repository.PatCECountrySetups.Add(countrySetup);
            await _repository.SaveChangesAsync();
        }

        public async Task UpdateCECountrySetup(PatCECountrySetup countrySetup)
        {
            countrySetup.EntityStatus = countrySetup.EntityStatus ?? "";

            //Only 1 default setup per country
            if (countrySetup.IsDefault)
            {
                var countryGroups = await _repository.PatCECountrySetups.Where(d => d.Country == countrySetup.Country && d.CECountryId != countrySetup.CECountryId).ToListAsync();
                countryGroups.ForEach(d => d.IsDefault = false);
                _repository.PatCECountrySetups.UpdateRange(countryGroups);
                await _repository.SaveChangesAsync();
            }

            _repository.PatCECountrySetups.Update(countrySetup);
            await _repository.SaveChangesAsync();
        }        

        public async Task DeleteCECountrySetup(PatCECountrySetup countrySetup)
        {
            _repository.PatCECountrySetups.Remove(countrySetup);
            await _repository.SaveChangesAsync();
        }

        public async Task CopyCECountrySetup(int oldCECountryId, int newCECountryId, string userName, bool copyCosts)
        {
            var updatedDate = DateTime.Now;

            //Copy costs
            if (copyCosts)
            {                
                var oldCosts = await _repository.PatCECountryCosts.AsNoTracking()
                                        .Where(d => d.CECountryId == oldCECountryId)                                        
                                        .ToListAsync();

                foreach(var cost in oldCosts)
                {
                    var newCost = new PatCECountryCost()
                    {
                        CECountryId = newCECountryId,
                        Description = cost.Description,
                        DataType = cost.DataType,
                        DefaultValue = cost.DefaultValue,
                        Opts = cost.Opts,
                        Cost = cost.Cost,
                        AltCost = cost.AltCost,
                        MultCost = cost.MultCost,
                        OrderOfEntry = cost.OrderOfEntry,
                        ActiveSwitch = cost.ActiveSwitch,
                        CPICost = false,
                        CreatedBy = userName,
                        UpdatedBy = userName,
                        DateCreated = updatedDate,
                        LastUpdate = updatedDate,
                        CostType = cost.CostType,
                        Stage = cost.Stage
                    };
                    _repository.PatCECountryCosts.Add(newCost);
                    await _repository.SaveChangesAsync();

                    var newChildCosts = await _repository.PatCECountryCostChilds.AsNoTracking()
                                            .Where(d => d.CostId == cost.CostId)
                                            .Select(d => new PatCECountryCostChild()
                                            {
                                                CostId = newCost.CostId,
                                                CDescription = d.CDescription,
                                                CDataType = d.CDataType,
                                                CDefaultValue = d.CDefaultValue,
                                                CAltValue = d.CAltValue,
                                                CCost = d.CCost,
                                                CAltCost = d.CAltCost,
                                                CMultCost = d.CMultCost,
                                                COpts = d.COpts,
                                                CAltOpts = d.CAltOpts,
                                                COrderOfEntry = d.COrderOfEntry,
                                                CCPICost = false,
                                                CActiveSwitch = d.CActiveSwitch,
                                                CreatedBy = userName,
                                                UpdatedBy = userName,
                                                DateCreated = updatedDate,
                                                LastUpdate = updatedDate,
                                                CurrencyType = d.CurrencyType
                                            })
                                            .ToListAsync();
                    if (newChildCosts.Any())
                    {
                        _repository.PatCECountryCostChilds.AddRange(newChildCosts);
                        await _repository.SaveChangesAsync();
                    }                    
                }

            }
        }

        #region Question Guide
        public async Task UpdateChild<T>(int parentId, string userName, IEnumerable<PatCECountryCost> updated, IEnumerable<PatCECountryCost> added, IEnumerable<T> deleted) where T : BaseEntity
        {
            if (updated.Any())
            {
                foreach(var item in updated)
                {
                    var oldDataType = await PatCECountryCosts.AsNoTracking().Where(d => d.CostId == item.CostId).FirstOrDefaultAsync();
                    var subCosts = await PatCECountryCostChildren.Where(d => d.CostId == item.CostId).ToListAsync();

                    if (oldDataType != null && oldDataType.DataType != item.DataType && subCosts.Any())
                    {
                        _repository.PatCECountryCostChilds.RemoveRange(subCosts);
                    }
                }
                _repository.Set<PatCECountryCost>().UpdateRange(updated);
            }

            if (added.Any())
            {
                var startIndex = await GetCECountryCostNextOrderOfEntry(parentId);
                foreach (var item in added.AsEnumerable().Reverse())
                {
                    item.OrderOfEntry = startIndex++;
                }
                _repository.Set<PatCECountryCost>().AddRange(added);
            }

            if (deleted.Any())
                _repository.Set<T>().RemoveRange(deleted);

            await UpdateParentStampsAsync(parentId, userName);
            await _repository.SaveChangesAsync();            
        }

        public async Task ReorderCECountryCost(int id, string userName, int newIndex)
        {
            var countryCost = await PatCECountryCosts.SingleOrDefaultAsync(a => a.CostId == id);
            Guard.Against.NoRecordPermission(countryCost != null);
            countryCost.UpdatedBy = userName;
            countryCost.LastUpdate = DateTime.Now;

            int cECountryId = countryCost.CECountryId;
            int oldIndex = countryCost.OrderOfEntry;

            var countrySetup = await PatCECountrySetups.Where(w => w.CECountryId == cECountryId).FirstOrDefaultAsync();
            Guard.Against.NoRecordPermission(countrySetup != null);
            countrySetup.UpdatedBy = countryCost.UpdatedBy;
            countrySetup.LastUpdate = countryCost.LastUpdate;

            List<PatCECountryCost> countryCosts = new List<PatCECountryCost>();
            if (oldIndex > newIndex)
            {
                countryCosts = await PatCECountryCosts.Where(w => w.CECountryId == cECountryId && w.OrderOfEntry >= newIndex && w.OrderOfEntry < oldIndex).ToListAsync();
                countryCosts.ForEach(m => m.OrderOfEntry = m.OrderOfEntry + 1);
            }
            else
            {
                countryCosts = await PatCECountryCosts.Where(w => w.CECountryId == cECountryId && w.OrderOfEntry <= newIndex && w.OrderOfEntry > oldIndex).ToListAsync();
                countryCosts.ForEach(m => m.OrderOfEntry = m.OrderOfEntry - 1);
            }
            countryCost.OrderOfEntry = newIndex;
            countryCosts.Add(countryCost);

            _repository.Set<PatCECountryCost>().UpdateRange(countryCosts);
            _repository.PatCECountrySetups.Update(countrySetup);
            await _repository.SaveChangesAsync();
        }

        private async Task<int> GetCECountryCostNextOrderOfEntry(int cECountryId)
        {
            int lastOrderOfEntry = 0;
            try
            {
                if (await PatCECountryCosts.AnyAsync(d => d.CECountryId == cECountryId))
                {
                    lastOrderOfEntry = await PatCECountryCosts.Where(ma => ma.CECountryId == cECountryId).MaxAsync(ma => ma.OrderOfEntry);
                    return lastOrderOfEntry + 1;
                }
                return lastOrderOfEntry;
            }
            catch (Exception e){
                var err = e.Message;
                return lastOrderOfEntry;
            }
            //return lastOrderOfEntry + 1;
        }


        public async Task UpdateCostChild<T>(int parentId, string userName, IEnumerable<PatCECountryCostChild> updated, IEnumerable<PatCECountryCostChild> added, IEnumerable<T> deleted) where T : BaseEntity
        {
            if (updated.Any())
            {
                _repository.Set<PatCECountryCostChild>().UpdateRange(updated);
            }

            if (added.Any())
            {
                var startIndex = await GetCECostChildNextOrderOfEntry(parentId);
                foreach (var item in added.AsEnumerable().Reverse())
                {
                    item.COrderOfEntry = startIndex++;
                }
                _repository.Set<PatCECountryCostChild>().AddRange(added);
            }

            if (deleted.Any())
                _repository.Set<T>().RemoveRange(deleted);

            await UpdateCostParentStampsAsync(parentId, userName);
            await _repository.SaveChangesAsync();
        }
        private async Task<int> GetCECostChildNextOrderOfEntry(int costId)
        {
            int lastOrderOfEntry = 0;
            try
            {
                if (await PatCECountryCostChildren.AnyAsync(d => d.CostId == costId))
                {
                    lastOrderOfEntry = await PatCECountryCostChildren.Where(ma => ma.CostId == costId).MaxAsync(ma => ma.COrderOfEntry);
                    return lastOrderOfEntry + 1;
                }
                return lastOrderOfEntry;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return lastOrderOfEntry;
            }
            //return lastOrderOfEntry + 1;
        }
        public async Task ReorderCECostChild(int id, string userName, int newIndex)
        {
            var costChild = await PatCECountryCostChildren.SingleOrDefaultAsync(a => a.CCId == id);
            Guard.Against.NoRecordPermission(costChild != null);
            costChild.UpdatedBy = userName;
            costChild.LastUpdate = DateTime.Now;

            int costId = costChild.CostId;
            int oldIndex = costChild.COrderOfEntry;

            var costSetup = await PatCECountryCosts.Where(w => w.CostId == costId).FirstOrDefaultAsync();
            Guard.Against.NoRecordPermission(costSetup != null);
            costSetup.UpdatedBy = costChild.UpdatedBy;
            costSetup.LastUpdate = costChild.LastUpdate;

            List<PatCECountryCostChild> costChildren = new List<PatCECountryCostChild>();
            if (oldIndex > newIndex)
            {
                costChildren = await PatCECountryCostChildren.Where(w => w.CostId == costId && w.COrderOfEntry >= newIndex && w.COrderOfEntry < oldIndex).ToListAsync();
                costChildren.ForEach(m => m.COrderOfEntry = m.COrderOfEntry + 1);
            }
            else
            {
                costChildren = await PatCECountryCostChildren.Where(w => w.CostId == costId && w.COrderOfEntry <= newIndex && w.COrderOfEntry > oldIndex).ToListAsync();
                costChildren.ForEach(m => m.COrderOfEntry = m.COrderOfEntry - 1);
            }
            costChild.COrderOfEntry = newIndex;
            costChildren.Add(costChild);
            
            _repository.Set<PatCECountryCostChild>().UpdateRange(costChildren);
            _repository.PatCECountryCosts.Update(costSetup);
            await _repository.SaveChangesAsync();            
        }
        #endregion        

        public IQueryable<PatCECountrySetup> PatCECountrySetups => _repository.PatCECountrySetups.AsNoTracking();
        public IQueryable<PatCECountryCost> PatCECountryCosts => _repository.PatCECountryCosts;
        public IQueryable<PatCECountryCostChild> PatCECountryCostChildren => _repository.PatCECountryCostChilds;
        public IQueryable<PatCaseType> PatCaseTypes => _repository.PatCaseTypes.AsNoTracking();

        protected async Task UpdateParentStampsAsync(int ceCountryId, string userName)
        {
            var countrySetup = await _repository.PatCECountrySetups.Where(w => w.CECountryId == ceCountryId).FirstOrDefaultAsync();

            countrySetup.UpdatedBy = userName;
            countrySetup.LastUpdate = DateTime.Now;

            var entity = _repository.PatCECountrySetups.Attach(countrySetup);
            entity.Property(c => c.UpdatedBy).IsModified = true;
            entity.Property(c => c.LastUpdate).IsModified = true;            
        }

        protected async Task UpdateCostParentStampsAsync(int costId, string userName)
        {
            var parentCost = await PatCECountryCosts.Where(w => w.CostId == costId).FirstOrDefaultAsync();

            parentCost.UpdatedBy = userName;
            parentCost.LastUpdate = DateTime.Now;

            var entity = _repository.PatCECountryCosts.Attach(parentCost);
            entity.Property(c => c.UpdatedBy).IsModified = true;
            entity.Property(c => c.LastUpdate).IsModified = true;            
        }
    }
}
