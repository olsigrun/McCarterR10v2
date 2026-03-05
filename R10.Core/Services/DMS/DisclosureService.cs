using System;
using R10.Core.Interfaces;
using System.Threading.Tasks;
using System.Collections.Generic;
using R10.Core.Entities;
using System.Linq;
using R10.Core.Interfaces.DMS;
using R10.Core.Entities.DMS;
using R10.Core.Identity;
using System.Linq.Expressions;
using System.Security.Claims;
using Microsoft.AspNetCore.Identity;
using R10.Core.Entities.Patent;
using Microsoft.EntityFrameworkCore;
using R10.Core.Helpers;
using R10.Core.Exceptions;
using R10.Core.DTOs;
using R10.Core.Entities.PatClearance;
using WorkflowTriggerType = R10.Core.Entities.DMS.WorkflowTriggerType;
using R10.Core.Entities.Documents;
using Microsoft.EntityFrameworkCore.Metadata.Conventions;
using R10.Core.Entities.GeneralMatter;

namespace R10.Core.Services
{
    public class DisclosureService : EntityService<Disclosure>, IDisclosureService
    {
        private readonly ISystemSettings<DMSSetting> _settings;

        public DisclosureService(
            ICPiDbContext cpiDbContext,
            ClaimsPrincipal user,
            ISystemSettings<DMSSetting> settings
            ) : base(cpiDbContext, user)

        {
            _settings = settings;
        }

        private CPiEntityType ReviewerEntityType => _settings.GetSetting().Result.ReviewerEntityType;
        private bool IsDefaultReviewerOn => _settings.GetSetting().Result.IsDefaultReviewerOn;
        private bool IsPreviewOn => _settings.GetSetting().Result.IsPreviewOn;
        private bool IsESignatureOn => _settings.GetSetting().Result.IsESignatureOn;
        private string InitialReviewStatus => _settings.GetSetting().Result.InitialReviewStatus ?? "Initial Review";
        private string FinalReviewStatus => _settings.GetSetting().Result.FinalReviewStatus ?? "Final Review";
        private string UnderReviewStatus => _settings.GetSetting().Result.UnderReviewStatus ?? "Under Review";
        private string SignatureStatus => _settings.GetSetting().Result.SignatureStatus ?? "Pending Signature";


        public override IQueryable<Disclosure> QueryableList
        {
            get
            {
                IQueryable<Disclosure> disclosures = base.QueryableList;

                if (_user.HasEntityFilter())
                    disclosures = disclosures.Where(EntityFilter());

                return disclosures;
            }
        }
        
        public IQueryable<Disclosure> ForReviewList
        {
            get
            {
                var forReviewList = QueryableList.Where(d => d.DMSDisclosureStatus.CanReview);

                if (IsPreviewOn)
                {
                    forReviewList = forReviewList.Where(d => d.Previews.Any(p => p.DMSId == d.DMSId));
                }

                if (_user.GetEntityFilterType() == CPiEntityType.Inventor)
                    if (IsDefaultReviewerOn)
                    {
                        forReviewList = forReviewList.Where(d => UserEntityFilters.Any(f => f.UserId == UserId && (
                                                    DMSEntityReviewers.Any(r => r.EntityType == CPiEntityType.None && r.EntityId == null && r.ReviewerType == CPiEntityType.Inventor && r.ReviewerId == f.EntityId)
                                                    )));
                    }
                    else
                    {
                        switch (ReviewerEntityType)
                        {
                            case CPiEntityType.Owner:
                                forReviewList = forReviewList.Where(d => UserEntityFilters.Any(f => f.UserId == UserId && (
                                                    d.Owner.Reviewers.Any(r => r.EntityType == CPiEntityType.Owner && r.ReviewerType == CPiEntityType.Inventor && r.ReviewerId == f.EntityId)
                                                    )));
                                break;

                            default:
                                forReviewList = forReviewList.Where(d => UserEntityFilters.Any(f => f.UserId == UserId && (
                                                    d.Client.Reviewers.Any(r => r.EntityType == CPiEntityType.Client && r.ReviewerType == CPiEntityType.Inventor && r.ReviewerId == f.EntityId)
                                                    )));
                                break;
                        }
                    }

                return forReviewList;
            }
        }

        public IQueryable<Disclosure> ForPreviewList
        {
            get
            {
                var forReviewList = QueryableList.Where(d => d.DMSDisclosureStatus.CanPreview && !d.Reviews.Any(r => r.DMSId == d.DMSId));                              

                return forReviewList;
            }
        }

        public IQueryable<DMSDisclosureStatus> DisclosureStatuses
        {
            get
            {
                var disclosureStatuses = _cpiDbContext.GetReadOnlyRepositoryAsync<DMSDisclosureStatus>().QueryableList;

                if (!IsPreviewOn)
                {
                    disclosureStatuses = disclosureStatuses.Where(d => d.DisclosureStatus.ToLower() != InitialReviewStatus.ToLower()
                                                                    && d.DisclosureStatus.ToLower() != FinalReviewStatus.ToLower());
                }
                else
                {
                    disclosureStatuses = disclosureStatuses.Where(d => d.DisclosureStatus.ToLower() != UnderReviewStatus.ToLower());
                }

                if (!IsESignatureOn)
                {
                    disclosureStatuses = disclosureStatuses.Where(d => d.DisclosureStatus.ToLower() != SignatureStatus.ToLower());
                }

                return disclosureStatuses;
            }
        }

        public Expression<Func<Disclosure, bool>> EntityFilter()
        {
            switch (_user.GetEntityFilterType())
            {
                case CPiEntityType.Client:
                    return d => UserEntityFilters.Any(f => f.UserId == UserId && f.EntityId == d.ClientID);


                case CPiEntityType.Owner:
                    return d => UserEntityFilters.Any(f => f.UserId == UserId && f.EntityId == d.OwnerID);

                case CPiEntityType.Attorney:
                    return d => UserEntityFilters.Any(f => f.UserId == UserId && f.EntityId == d.AttorneyID);

                case CPiEntityType.Inventor:
                    if (IsDefaultReviewerOn)
                    {
                        return d => UserEntityFilters.Any(f => f.UserId == UserId &&
                                                    (d.Inventors.Any(i => i.InventorID == f.EntityId) ||
                                                    DMSEntityReviewers.Any(r => r.EntityType == CPiEntityType.None && r.EntityId == null && r.ReviewerType == CPiEntityType.Inventor && r.ReviewerId == f.EntityId)
                                                    ));
                    }
                    else
                    {
                        switch (ReviewerEntityType)
                        {
                            case CPiEntityType.Owner:
                                return d => UserEntityFilters.Any(f => f.UserId == UserId && (
                                                    d.Inventors.Any(i => i.InventorID == f.EntityId) ||
                                                    d.Owner.Reviewers.Any(r => r.EntityType == CPiEntityType.Owner && r.ReviewerType == CPiEntityType.Inventor && r.ReviewerId == f.EntityId)
                                                    ));

                            default:
                                return d => UserEntityFilters.Any(f => f.UserId == UserId && (
                                                    d.Inventors.Any(i => i.InventorID == f.EntityId) ||
                                                    d.Client.Reviewers.Any(r => r.EntityType == CPiEntityType.Client && r.ReviewerType == CPiEntityType.Inventor && r.ReviewerId == f.EntityId)
                                                    ));
                        }
                    }
                //REVIEWERS
                case CPiEntityType.ContactPerson:
                    if (IsDefaultReviewerOn)
                    {
                        return d => UserEntityFilters.Any(f => f.UserId == UserId &&
                                                    (d.Inventors.Any(i => i.InventorID == f.EntityId) ||
                                                    DMSEntityReviewers.Any(r => r.EntityType == CPiEntityType.None && r.EntityId == null && r.ReviewerType == CPiEntityType.ContactPerson && r.ReviewerId == f.EntityId)
                                                    ));
                    }
                    else
                    {
                        switch (ReviewerEntityType)
                        {
                            case CPiEntityType.Owner:
                                return d => UserEntityFilters.Any(f => f.UserId == UserId && (
                                                d.Owner.Reviewers.Any(r => r.EntityType == CPiEntityType.Owner && r.ReviewerType == CPiEntityType.ContactPerson && r.ReviewerId == f.EntityId)
                                                ));

                            default:
                                return d => UserEntityFilters.Any(f => f.UserId == UserId && (
                                                d.Client.Reviewers.Any(r => r.EntityType == CPiEntityType.Client && r.ReviewerType == CPiEntityType.ContactPerson && r.ReviewerId == f.EntityId)
                                                ));
                        }
                    }
            }

            return a => true; ;
        }
        public IQueryable<DMSEntityReviewer> DMSEntityReviewers => _cpiDbContext.GetReadOnlyRepositoryAsync<DMSEntityReviewer>().QueryableList;
        public IQueryable<DisclosureCopySetting> DisclosureCopySettings => _cpiDbContext.GetRepository<DisclosureCopySetting>().QueryableList;
        public IQueryable<DMSQuestionGroup> QuestionGroups => _cpiDbContext.GetReadOnlyRepositoryAsync<DMSQuestionGroup>().QueryableList;
        public IQueryable<DMSQuestion> DMSQuestions => _cpiDbContext.GetReadOnlyRepositoryAsync<DMSQuestion>().QueryableList;
        public IQueryable<DisclosureCopyClearanceSetting> DisclosureCopyClearanceSettings => _cpiDbContext.GetRepository<DisclosureCopyClearanceSetting>().QueryableList;


        public override async Task<Disclosure> GetByIdAsync(int dmsId)
        {
            return await QueryableList.SingleOrDefaultAsync(d => d.DMSId == dmsId);
        }

        public override async Task Add(Disclosure disclosure)
        {
            var isModifyUser = await ValidateRole(CPiPermissions.FullModify);
            //ONLY INVENTORS OR MODIFY USERS CAN ADD DISCLOSURES
            Guard.Against.NoRecordPermission(await ValidateRole(CPiPermissions.Inventor) || isModifyUser);

            //REQUIRE CLIENT (OR OWNER) OTHERWISE NO ONE WILL BE ABLE TO REVIEW - only check if not using default reviewers
            var settings = await _settings.GetSetting();
            if (!settings.IsDefaultReviewerOn)
            {
                if (settings.ReviewerEntityType == CPiEntityType.Owner)
                    Guard.Against.NullOrZero(disclosure.OwnerID, settings.LabelClient);
                else
                    Guard.Against.NullOrZero(disclosure.ClientID, settings.LabelClient);
            }

            //Popuplate DisclosureStatusDate if empty
            if (disclosure.DisclosureStatusDate == null) disclosure.DisclosureStatusDate = DateTime.Now.Date;

            //LET SQL GENERATE DEFAULT DISCLOSURE NUMBER
            if (disclosure.DisclosureNumber.Contains("{auto}")) disclosure.DisclosureNumber = null;

            _cpiDbContext.GetRepository<Disclosure>().Add(disclosure);

            await _cpiDbContext.SaveChangesAsync();

            //IGNORE DEFAULT INVENTOR IF MODIFY USERS
            if (!isModifyUser) await AddDefaultInventor(disclosure);

            await AddDisclosureQuestions(disclosure);

            //NOT NEEDED
            //await AddDefaultReviewers(disclosure);

            //LOG NEW STATUS
            LogStatusHistory(disclosure);

            await _cpiDbContext.SaveChangesAsync();
        }

        private async Task AddDefaultInventor(Disclosure disclosure)
        {
            //DO NOT ALLOW SAVE IF USER ACCOUNT HAS NO LINKED INVENTOR
            var inventorId = await GetUserInventorId();
            if (inventorId == 0)
                throw new ValueNotAllowedException("Your user account is not linked to an Inventor. Unable to add disclosure.");

            _cpiDbContext.GetRepository<DMSInventor>().Add(new DMSInventor
            {
                DMSId = disclosure.DMSId,
                InventorID = inventorId,
                IsDefaultInventor = true,
                IsNonEmployee = false,
                OrderOfEntry = 1,
                CreatedBy = disclosure.CreatedBy,
                UpdatedBy = disclosure.UpdatedBy,
                DateCreated = disclosure.DateCreated,
                LastUpdate = disclosure.LastUpdate
            });
        }

        private async Task AddDisclosureQuestions(Disclosure disclosure)
        {
            var questionGuides = await _cpiDbContext.GetReadOnlyRepositoryAsync<DMSQuestionGuide>().QueryableList
                .Where(q => q.AddToFuture)
                .Select(q => new DMSQuestion
                {
                    DMSId = disclosure.DMSId,
                    QuestionId = q.QuestionId,
                    CreatedBy = disclosure.CreatedBy,
                    UpdatedBy = disclosure.UpdatedBy,
                    DateCreated = disclosure.DateCreated,
                    LastUpdate = disclosure.LastUpdate
                }).ToListAsync();

            _cpiDbContext.GetRepository<DMSQuestion>().Add(questionGuides);
        }

        public override async Task Update(Disclosure disclosure)
        {
            var cpiPermissions = CPiPermissions.Inventor;
            cpiPermissions.Add("modify");
            //await ValidatePermission(disclosure.DMSId, CPiPermissions.Inventor, true);
            await ValidatePermission(disclosure.DMSId, cpiPermissions, true);

            //ONLY DEFAULT INVENTOR OR MODIFY USERS CAN UPDATE DISCLOSURE
            Guard.Against.NoRecordPermission(await IsUserDefaultInventor(disclosure.DMSId) || await ValidateRole(CPiPermissions.FullModify));

            //REQUIRE CLIENT (OR OWNER) OTHERWISE NO ONE WILL BE ABLE TO REVIEW - only check if not using default reviewers
            var settings = await _settings.GetSetting();
            if (!settings.IsDefaultReviewerOn)
            {
                if (settings.ReviewerEntityType == CPiEntityType.Owner)
                    Guard.Against.NullOrZero(disclosure.OwnerID, settings.LabelClient);
                else
                    Guard.Against.NullOrZero(disclosure.ClientID, settings.LabelClient);
            }

            var disclosureStat = await QueryableList.Where(d => d.DMSId == disclosure.DMSId).Select(d => d.DisclosureStatus).FirstOrDefaultAsync();
            var disclosureDate = await QueryableList.Where(d => d.DMSId == disclosure.DMSId).Select(d => d.DisclosureDate).FirstOrDefaultAsync();
            var disclosureStatusDate = await QueryableList.Where(d => d.DMSId == disclosure.DMSId).Select(d => d.DisclosureStatusDate).FirstOrDefaultAsync();

            //Log to Status History if status, disclosure date, or status date changes
            if (disclosureStat != disclosure.DisclosureStatus || disclosureDate != disclosure.DisclosureDate || disclosureStatusDate != disclosure.DisclosureStatusDate)
            {
                if (disclosure.DisclosureStatus == "Submitted")
                {
                    disclosure.SubmittedDate = DateTime.Now.Date;
                }

                //Update status date if no change to status date
                if (disclosureStatusDate == disclosure.DisclosureStatusDate)
                {
                    disclosure.DisclosureStatusDate = DateTime.Now.Date;
                }

                //disclosure.DisclosureDate = DateTime.Now.Date;
                LogStatusHistory(disclosure);
            }
            _cpiDbContext.GetRepository<Disclosure>().Update(disclosure);            

            await _cpiDbContext.SaveChangesAsync();
        }

        //UPDATING REMARKS FROM REVIEW SCREEN NEEDS NEW tStamp AS RETURN VALUE
        public new async Task<byte[]> UpdateRemarks(Disclosure disclosure)
        {
            //REVIEWERS AND FULLMDOFIY CAN UPDATE REMARKS
            //DMS has no remarks-only role. 
            //Inventors can no longer edit remarks  when disclosure is for review.
            Guard.Against.NoRecordPermission(await ValidateRole(CPiPermissions.Reviewer.Concat(CPiPermissions.FullModify).ToList()));

            //Validate disclosure record using ForReviewList
            var updated = await ForReviewList.Where(d => d.DMSId == disclosure.DMSId).FirstOrDefaultAsync();
            Guard.Against.NoRecordPermission(updated != null);

            _cpiDbContext.GetRepository<Disclosure>().Attach(updated);
            updated.Remarks = disclosure.Remarks;
            updated.UpdatedBy = disclosure.UpdatedBy;
            updated.LastUpdate = disclosure.LastUpdate;
            updated.tStamp = disclosure.tStamp;

            await _cpiDbContext.SaveChangesAsync();

            return updated.tStamp;
        }

        //RETURNS IF EMAIL NEEDS TO BE SENT
        public async Task<(byte[] tStamp, bool IsSendEmail)> UpdateRecommendation(Disclosure disclosure)
        {
            //REVIEWERS AND FULLMDOFIY CAN UPDATE RECOMMENDATION
            Guard.Against.NoRecordPermission(await ValidateRole(CPiPermissions.Reviewer.Concat(CPiPermissions.FullModify).ToList()));

            //Validate disclosure record using ForReviewList
            var updated = await ForReviewList.Where(d => d.DMSId == disclosure.DMSId).FirstOrDefaultAsync();
            Guard.Against.NoRecordPermission(updated != null);

            //GET RECOMMENDATION
            var recommendation = await _cpiDbContext.GetReadOnlyRepositoryAsync<DMSRecommendation>().QueryableList.Where(r => r.Recommendation == disclosure.Recommendation).FirstOrDefaultAsync();
            Guard.Against.ValueNotAllowed(recommendation != null, "Recommendation");

            string oldRecommendation = updated.Recommendation;

            _cpiDbContext.GetRepository<Disclosure>().Attach(updated);
            updated.Recommendation = disclosure.Recommendation;
            updated.RecommendationDate = DateTime.Now.Date;
            updated.UpdatedBy = disclosure.UpdatedBy;
            updated.LastUpdate = disclosure.LastUpdate;
            updated.tStamp = disclosure.tStamp;

            if (recommendation.IsResetStatus)
            {
                // reset status
                updated.DisclosureStatus = await GetDraftStatus();
                updated.DisclosureStatusDate = DateTime.Now.Date;
                updated.SubmittedDate = null;
                updated.SignatureFileId = 0;
                await _cpiDbContext.GetRepository<DMSInventor>().QueryableList.Where(d => d.DMSId == updated.DMSId).ExecuteUpdateAsync(d => d.SetProperty(p => p.IsReviewed, p => false));

                if (!string.IsNullOrEmpty(recommendation.DisclosureStatus))
                    updated.DisclosureStatus = recommendation.DisclosureStatus;

                //LOG NEW STATUS
                LogStatusHistory(updated);

                //Clear all inventors' initial and date
                var inventorList = await _cpiDbContext.GetRepository<DMSInventor>().QueryableList.Where(i => i.DMSId == disclosure.DMSId).ToListAsync();
                if (inventorList.Any())
                {
                    inventorList.ForEach(d => { d.Initial = null; d.InitialDate = null; });                    
                    _cpiDbContext.GetRepository<DMSInventor>().Update(inventorList);
                }
            }
            else if (recommendation.IsGenInvention)
            {
                // add invention to Patent system
                await AddInventionRecord(updated);
            }

            if (!recommendation.IsResetStatus && !string.IsNullOrEmpty(recommendation.DisclosureStatus))
            {
                updated.DisclosureStatus = recommendation.DisclosureStatus;
                updated.DisclosureStatusDate = DateTime.Now.Date;

                //LOG NEW STATUS
                LogStatusHistory(updated);
            }

            //LOG NEW RECOMMENDATION
            LogRecommendationHistory(updated);

            await _cpiDbContext.SaveChangesAsync();

            _cpiDbContext.Detach(updated);

            return (updated.tStamp, recommendation.IsSendEmail);
        }

        private void LogRecommendationHistory(Disclosure disclosure)
        {
            var recommendationHistory = new DMSRecommendationHistory()
            {
                DMSId = disclosure.DMSId,
                Recommendation = disclosure.Recommendation,
                CreatedBy = disclosure.UpdatedBy,
                DateChanged = disclosure.LastUpdate,
            };
            _cpiDbContext.GetRepository<DMSRecommendationHistory>().Add(recommendationHistory);
        }

        private void LogStatusHistory(Disclosure disclosure)
        {
            var statusHistory = new DMSDisclosureStatusHistory()
            {
                DMSId = disclosure.DMSId,
                DisclosureStatus = disclosure.DisclosureStatus,
                DisclosureStatusDate = disclosure.DisclosureStatusDate,
                DisclosureDate = disclosure.DisclosureDate,
                Recommendation = disclosure.Recommendation,
                CreatedBy = disclosure.UpdatedBy,
                DateChanged = disclosure.LastUpdate,
            };
            _cpiDbContext.GetRepository<DMSDisclosureStatusHistory>().Add(statusHistory);
        }

        private async Task AddInventionRecord(Disclosure disclosure)
        {
            // check first if previously added
            var addInventionRecord = !(await _cpiDbContext.GetRepository<Invention>().QueryableList.AnyAsync(i => i.DMSId == disclosure.DMSId));
            if (!addInventionRecord) return;

            var invention = new Invention()
            {
                DMSId = disclosure.DMSId,
                CaseNumber = disclosure.DisclosureNumber,
                InvTitle = disclosure.DisclosureTitle,
                DisclosureDate = disclosure.DisclosureDate,
                ClientID = disclosure.ClientID,
               // OwnerID = disclosure.OwnerID,
                Attorney1ID = disclosure.AttorneyID,
                Remarks = disclosure.Remarks,
                CreatedBy = disclosure.UpdatedBy,
                UpdatedBy = disclosure.UpdatedBy,
                DateCreated = disclosure.DateCreated,
                LastUpdate = disclosure.LastUpdate
            };
            _cpiDbContext.GetRepository<Invention>().Add(invention);
            await _cpiDbContext.SaveChangesAsync();

            // add owner
            if (disclosure.OwnerID > 0)
            {
                var owner = new PatOwnerInv
                {
                    InvId = invention.InvId,
                    OwnerID = (int)disclosure.OwnerID,
                    CreatedBy = disclosure.CreatedBy,
                    UpdatedBy = disclosure.UpdatedBy,
                    DateCreated = disclosure.DateCreated,
                    LastUpdate = disclosure.LastUpdate
                };
                _cpiDbContext.GetRepository<PatOwnerInv>().Add(owner);
            }

            // add inventors
            var patInventors = await _cpiDbContext.GetRepository<DMSInventor>().QueryableList.Where(i => i.DMSId == disclosure.DMSId)
                                        .Select(i => new PatInventorInv()
                                        {
                                            InvId = invention.InvId,
                                            InventorID = i.InventorID,
                                            Percentage = i.Percentage,
                                            OrderOfEntry = i.OrderOfEntry,
                                            Remarks = i.Remarks,
                                            CreatedBy = disclosure.CreatedBy,
                                            UpdatedBy = disclosure.UpdatedBy,
                                            DateCreated = disclosure.DateCreated,
                                            LastUpdate = disclosure.LastUpdate

                                        }).ToListAsync();

            _cpiDbContext.GetRepository<PatInventorInv>().Add(patInventors);

            // add keywords
            var patKeywords = await _cpiDbContext.GetReadOnlyRepositoryAsync<DMSKeyword>().QueryableList.Where(k => k.DMSId == disclosure.DMSId)
                                        .Select(k => new PatKeyword
                                        {
                                            InvId = invention.InvId,
                                            Keyword = k.Keyword,
                                            CreatedBy = k.CreatedBy,
                                            UpdatedBy = k.UpdatedBy,
                                            DateCreated = k.DateCreated,
                                            LastUpdate = k.LastUpdate
                                        }).ToListAsync();

            _cpiDbContext.GetRepository<PatKeyword>().Add(patKeywords);

            //add documents
            var docFolders = await _cpiDbContext.GetReadOnlyRepositoryAsync<DocFolder>().QueryableList.Where(f => f.SystemType == "D" && f.DataKey == "DMSId" && f.DataKeyValue == disclosure.DMSId).Include(f => f.DocDocuments).ToListAsync();
            docFolders.ForEach(f => {
                f.FolderId = 0;
                f.DocDocuments.ForEach(d =>
                {
                    d.DocId = 0;
                });
                f.SystemType = "P";
                f.ScreenCode = "Inv";
                f.DataKey = "InvId";
                f.DataKeyValue = invention.InvId;
            });
            _cpiDbContext.GetRepository<DocFolder>().Add(docFolders);

            // add references
            int orderOfEntry = (await _cpiDbContext.GetRepository<InventionRelatedDisclosure>().QueryableList.Where(r => r.DMSId == disclosure.DMSId)
                                        .MaxAsync(r => (int?)r.OrderOfEntry) ?? 0) + 1;
            
            var dmsRelatedInvention = new InventionRelatedDisclosure
            {
                DMSId = disclosure.DMSId,
                InvId = invention.InvId,
                OrderOfEntry = orderOfEntry,
                CreatedBy = disclosure.CreatedBy,
                UpdatedBy = disclosure.UpdatedBy,
                DateCreated = disclosure.DateCreated,
                LastUpdate = disclosure.LastUpdate
            };
            _cpiDbContext.GetRepository<InventionRelatedDisclosure>().Add(dmsRelatedInvention);
        }

        public override async Task Delete(Disclosure disclosure)
        {
            //ONLY INVENTORS OR MODIFY CAN DELETE DISCLOSURES
            var cpiPermissions = CPiPermissions.Inventor;
            cpiPermissions.Add("modify");
            await ValidatePermission(disclosure.DMSId, cpiPermissions, true);

            //ONLY DEFAULT INVENTOR OR MODIFY CAN UPDATE DISCLOSURE
            var isModifyUser = await ValidateRole(CPiPermissions.FullModify);
            Guard.Against.NoRecordPermission(await IsUserDefaultInventor(disclosure.DMSId) || isModifyUser);

            //Check if record is being used in Related Disclosures tab on Invention screen            
            if (await _cpiDbContext.GetRepository<InventionRelatedDisclosure>().QueryableList.AnyAsync(d => d.DMSId == disclosure.DMSId))
            {
                var canDeleteInventionRelatedDisclosure = true;
                //If so, only allow to delete if user has patent delete permission
                if (_user.IsInSystem(SystemType.Patent))
                {
                    var hasRespOfficeFilter = _user.HasRespOfficeFilter(SystemType.Patent);
                    if (!hasRespOfficeFilter && !(await ValidatePermission(SystemType.Patent, CPiPermissions.CanDelete, "")))
                    {
                        canDeleteInventionRelatedDisclosure = false;
                    }
                    else
                    {
                        var relatedInventionRespOfc = await _cpiDbContext.GetRepository<InventionRelatedDisclosure>().QueryableList.Where(c => c.DMSId == disclosure.DMSId)
                                                    .Select(d => d.Invention.RespOffice).ToListAsync();
                        foreach (var respOfc in relatedInventionRespOfc)
                        {
                            if (!await ValidatePermission(SystemType.Patent, CPiPermissions.CanDelete, respOfc))
                            {
                                canDeleteInventionRelatedDisclosure = false;
                            }
                        }
                    }
                }
                else
                {
                    //User doesn't have any permission for Patent
                    canDeleteInventionRelatedDisclosure = false;
                }
                if (!canDeleteInventionRelatedDisclosure)
                    throw new NoRecordPermissionException("Record cannot be deleted. It is already in use under Related Disclosures tab on Invention");
            }

            _cpiDbContext.GetRepository<Disclosure>().Delete(disclosure);
            await _cpiDbContext.SaveChangesAsync();
        }

        public async Task UpdateStatus(Disclosure updated, bool resetSignatureFile = false)
        {
            //ONLY FULL MODIFY USERS CAN UPDATE STATUS
            //Also allow default inventor - this is for e-signature
            var cpiPermissions = CPiPermissions.Inventor;
            cpiPermissions.Add("modify");            
            await ValidatePermission(updated.DMSId, cpiPermissions, false);
            Guard.Against.NoRecordPermission(await IsUserDefaultInventor(updated.DMSId) || await ValidateRole(CPiPermissions.FullModify));
                        
            if (updated.DisclosureStatus == await GetDraftStatus()) resetSignatureFile = true;
            
            //Use ExecuteUpdateAsync to avoid tracking issue when using Blob with DocuSign;
            await _cpiDbContext.GetRepository<Disclosure>().QueryableList
                                    .Where(d => d.DMSId == updated.DMSId)
                                    .ExecuteUpdateAsync(d => d.SetProperty(p => p.DisclosureStatus, p => updated.DisclosureStatus)
                                                        .SetProperty(p => p.DisclosureStatusDate, p => DateTime.Now)
                                                        .SetProperty(p => p.SubmittedDate, p => updated.DisclosureStatus.ToLower() == "submitted" ? DateTime.Now : p.SubmittedDate)
                                                        .SetProperty(p => p.UpdatedBy, p => updated.UpdatedBy)
                                                        .SetProperty(p => p.LastUpdate, p => updated.LastUpdate)                                                        
                                                        .SetProperty(p => p.SignatureFileId, p => resetSignatureFile ? 0 : p.SignatureFileId));

            if (resetSignatureFile)
            {
                await _cpiDbContext.GetRepository<DMSInventor>().QueryableList.Where(d => d.DMSId == updated.DMSId).ExecuteUpdateAsync(d => d.SetProperty(p => p.IsReviewed, p => false));
            }

            //LOG NEW STATUS
            var disclosure = await _cpiDbContext.GetReadOnlyRepositoryAsync<Disclosure>().QueryableList.AsNoTracking().Where(d => d.DMSId == updated.DMSId).FirstOrDefaultAsync();
            LogStatusHistory(disclosure);
            await _cpiDbContext.SaveChangesAsync();
        }

        public async Task Submit(Disclosure submitted)
        {
            var settings = await _settings.GetSetting();
            //ONLY DEFAULT INVENTOR OR MODIFY USERS CAN SUBMIT
            var cpiPermissions = CPiPermissions.Inventor;
            cpiPermissions.Add("modify");

            var checkStatus = true;
            //Ignore check LockRecord-status if E-Signature is on and current status is Pending Signature status
            if (settings.IsESignatureOn)
            {
                var signatureStatus = await DisclosureStatuses.Where(d => d.DisclosureStatus.ToLower() == SignatureStatus.ToLower()).FirstOrDefaultAsync();
                var currentStatus = await QueryableList.Where(d => d.DMSId == submitted.DMSId).Select(d => d.DisclosureStatus).FirstOrDefaultAsync();
                if (!string.IsNullOrEmpty(currentStatus) && signatureStatus != null && currentStatus.ToLower() == signatureStatus.DisclosureStatus.ToLower() && signatureStatus.LockRecord)
                    checkStatus = false;
            }

            await ValidatePermission(submitted.DMSId, cpiPermissions, checkStatus);
            Guard.Against.NoRecordPermission(await CanSubmitDiclosure(submitted.DMSId));

            var disclosure = await QueryableList.Where(d => d.DMSId == submitted.DMSId).FirstOrDefaultAsync();

            //REQUIRE CLIENT (OR OWNER) OTHERWISE NO ONE WILL BE ABLE TO REVIEW - only check if not using default reviewers            
            if (!settings.IsDefaultReviewerOn)
            {
                if (settings.ReviewerEntityType == CPiEntityType.Owner)
                    Guard.Against.NullOrZero(disclosure.OwnerID, settings.LabelClient);
                else
                    Guard.Against.NullOrZero(disclosure.ClientID, settings.LabelClient);
            }

            var submittedStatus = await DisclosureStatuses.Where(s => s.DisclosureStatus.ToLower() == "submitted").Select(s => s.DisclosureStatus).FirstOrDefaultAsync();

            //Log submit status
            LogStatusHistory(new Disclosure() { 
                DMSId = disclosure.DMSId,                
                DisclosureStatus = submittedStatus,
                DisclosureStatusDate = DateTime.Now.Date,
                DisclosureDate = submitted.DisclosureDate,
                Recommendation = disclosure.Recommendation,
                CreatedBy = submitted.UpdatedBy,
                LastUpdate = submitted.LastUpdate.Value.AddMilliseconds(-5),
            });

            //Change Submitted to Initial Review if Preview is on
            var reviewStatus = "submitted";
            if (settings.IsPreviewOn)
            {
                reviewStatus = await DisclosureStatuses.Where(s => s.DisclosureStatus.ToLower() == settings.InitialReviewStatus.ToLower()).Select(s => s.DisclosureStatus).FirstOrDefaultAsync();
            }          
            else
            {
                //Else change Submitted to Under Review if Preview is off
                reviewStatus = await DisclosureStatuses.Where(s => s.DisclosureStatus.ToLower() == settings.UnderReviewStatus.ToLower()).Select(s => s.DisclosureStatus).FirstOrDefaultAsync();
            }

            _cpiDbContext.GetRepository<Disclosure>().Attach(disclosure);
            disclosure.DisclosureStatus = reviewStatus;
            disclosure.DisclosureStatusDate = DateTime.Now.Date;
            disclosure.SubmittedDate = submitted.LastUpdate;
            disclosure.UpdatedBy = submitted.UpdatedBy;
            disclosure.LastUpdate = submitted.LastUpdate;
            disclosure.tStamp = submitted.tStamp;

            //LOG NEW STATUS
            LogStatusHistory(disclosure);

            await _cpiDbContext.SaveChangesAsync();

            _cpiDbContext.Detach(disclosure);
        }

        public async Task<bool> CanSubmitDiclosure(int dmsId)
        {
            var settings = await _settings.GetSetting();
            var isRoleInventor = await ValidateRole(CPiPermissions.Inventor);
            bool statusCanSubmitDisclosure = await QueryableList.Where(d => d.DMSId == dmsId).Select(d => d.DMSDisclosureStatus.CanSubmit).FirstOrDefaultAsync();
            bool isUserDefaultInventor = await IsUserDefaultInventor(dmsId);

            //ONLY DEFAULT INVENTOR OR MODIFY USERS CAN SUBMIT DISCLOSURE
            if (statusCanSubmitDisclosure && (isUserDefaultInventor && isRoleInventor || await ValidateRole(CPiPermissions.FullModify)))
            {               
                //IF INITIAL AND DATE IS ON
                if (settings.IsInventorInitialOn && !settings.IsESignatureOn)
                {
                    bool hasMissingInitials = true;
                    if (settings.IsDefaultInventorInitialOn)
                    {
                        hasMissingInitials = await _cpiDbContext.GetReadOnlyRepositoryAsync<DMSInventor>().QueryableList.AsNoTracking()
                                            .AnyAsync(i => i.DMSId == dmsId
                                                && (string.IsNullOrEmpty(i.Initial) || i.InitialDate == null) && !i.IsNonEmployee
                                                && i.IsDefaultInventor
                                            );
                    }
                    else
                    {
                        hasMissingInitials = await _cpiDbContext.GetReadOnlyRepositoryAsync<DMSInventor>().QueryableList.AsNoTracking()
                                            .AnyAsync(i => i.DMSId == dmsId
                                                && (string.IsNullOrEmpty(i.Initial) || i.InitialDate == null) && !i.IsNonEmployee
                                            );
                    }

                    return !hasMissingInitials;
                }

                //ELSE IF E-SIGNATURE IS ON
                else if (settings.IsESignatureOn)
                {
                    var signatureFileId = await _cpiDbContext.GetReadOnlyRepositoryAsync<Disclosure>().QueryableList.AsNoTracking().Where(d => d.DMSId == dmsId).Select(d => d.SignatureFileId).FirstOrDefaultAsync();
                    if (settings.IsSharePointIntegrationOn)
                    {
                        return await _cpiDbContext.GetReadOnlyRepositoryAsync<SharePointFileSignature>().QueryableList.AsNoTracking()
                                                                    .AnyAsync(d => d.SignatureCompleted == true && (d.SignatureFileId == (signatureFileId ?? 0)) && !string.IsNullOrEmpty(d.SignedDocDriveItemId));
                    }
                    else
                    {
                        return await _cpiDbContext.GetReadOnlyRepositoryAsync<DocFileSignature>().QueryableList.AsNoTracking()
                                                                    .AnyAsync(d => d.SignatureCompleted == true && (d.SignatureFileId == (signatureFileId ?? 0)) && d.SignedDocFileId > 0);
                    }
                }

                return true;
            }
            return false;
        }

        public async Task<bool> UserCanEditDisclosure(int dmsId)
        {
            var isRoleInventor = await ValidateRole(CPiPermissions.Inventor);
            var isModifyUser = await ValidateRole(CPiPermissions.FullModify);
            var isUserDefaultInventor = await IsUserDefaultInventor(dmsId);
            //var statusCanEdit = await QueryableList.Where(d => d.DMSId == dmsId).Select(d => d.DMSDisclosureStatus.CanEdit).FirstOrDefaultAsync();
            var statusCanEdit = await QueryableList.Where(d => d.DMSId == dmsId).Select(d => d.DMSDisclosureStatus.LockRecord).FirstOrDefaultAsync();
            return (isRoleInventor && isUserDefaultInventor || isModifyUser) && statusCanEdit;
        }

        public async Task<string> GetDraftStatus()
        {            
            var status = await DisclosureStatuses.AsNoTracking().Where(s => !s.LockRecord && s.IsDefault).Select(s => s.DisclosureStatus).FirstOrDefaultAsync();
            return status;
        }

        public async Task ValidatePermission(int dmsId, List<string> roles, bool checkStatus)
        {
            if (_user.HasEntityFilter())
            {
                //Guard.Against.NoRecordPermission(await QueryableList.AnyAsync(d => d.DMSId == dmsId && (!checkStatus || d.DMSDisclosureStatus.CanEdit)));
                Guard.Against.NoRecordPermission(await QueryableList.AnyAsync(d => d.DMSId == dmsId && (!checkStatus || !d.DMSDisclosureStatus.LockRecord)));
            }

            Guard.Against.NoRecordPermission(await ValidateRole(roles));
        }

        //public async Task<List<PatImageInv>> GetInventionImages(int dmsId)
        //{
        //    var patImages = await _cpiDbContext.GetReadOnlyRepositoryAsync<PatImageInv>().QueryableList.Where(i => i.Invention.DMSId == dmsId).ToListAsync();
        //    return patImages;
        //}


        private async Task<bool> ValidateRole(List<string> roles)
        {
            return await ValidatePermission(SystemType.DMS, roles, null);
        }

        public async Task<int> GetUserReviewerId(CPiEntityType reviewerType)
        {
            if (await ValidateRole(CPiPermissions.Reviewer))
                return await UserEntityFilters.Where(e => e.UserId == UserId && e.CPiUser.EntityFilterType == reviewerType).Select(e => e.EntityId).FirstOrDefaultAsync();

            return 0;
        }

        public async Task<int> GetUserPreviewerId(CPiEntityType previewerType)
        {
            if (await ValidateRole(CPiPermissions.Previewer))
                return await UserEntityFilters.Where(e => e.UserId == UserId && e.CPiUser.EntityFilterType == previewerType).Select(e => e.EntityId).FirstOrDefaultAsync();

            return 0;
        }

        public async Task<int> GetUserInventorId()
        {
            if (await ValidateRole(CPiPermissions.Inventor))
                return await UserEntityFilters.Where(e => e.UserId == UserId && e.CPiUser.EntityFilterType == CPiEntityType.Inventor).Select(e => e.EntityId).FirstOrDefaultAsync();

            return 0;
        }

        public async Task<bool> IsUserDefaultInventor(int dmsId)
        {
            //USER ACCOUNT IS LINKED TO INVENTOR USING ENTITY FILTER
            var inventorId = await GetUserInventorId();
            if (inventorId > 0)
                return await _cpiDbContext.GetRepository<DMSInventor>().QueryableList.AnyAsync(d => d.DMSId == dmsId && d.InventorID == inventorId && d.IsDefaultInventor);

            return false;
        }

        public async Task<bool> IsUserInventorInDMS(int dmsId)
        {
            //USER ACCOUNT IS LINKED TO INVENTOR USING ENTITY FILTER
            var inventorId = await GetUserInventorId();
            if (inventorId > 0)
                return await _cpiDbContext.GetRepository<DMSInventor>().QueryableList.AnyAsync(d => d.DMSId == dmsId && d.InventorID == inventorId);

            return false;
        }

        public async Task<bool> IsUserReviewerInDMS(int dmsId)
        {
            var disclosure = await GetByIdAsync(dmsId);
            var reviewerType = _user.GetEntityFilterType();
            var reviewerId = await GetUserReviewerId(reviewerType);

            if (reviewerId > 0)
            {
                var settings = await _settings.GetSetting();
                if (settings.IsDefaultReviewerOn)
                {
                    return await _cpiDbContext.GetRepository<DMSEntityReviewer>().QueryableList
                                                .AnyAsync(r => r.EntityType == CPiEntityType.None && r.EntityId == null
                                                                && r.ReviewerType == reviewerType && r.ReviewerId == reviewerId);
                }
                else
                {
                    return await _cpiDbContext.GetRepository<DMSEntityReviewer>().QueryableList
                                                .AnyAsync(r => ((r.EntityType == CPiEntityType.Client && r.EntityId == disclosure.ClientID) ||
                                                                    (r.EntityType == CPiEntityType.Owner && r.EntityId == disclosure.OwnerID))
                                                                && r.ReviewerType == reviewerType && r.ReviewerId == reviewerId);
                }
            }

            return false;
        }

        public IQueryable<DMSPreview> GetPreviews(int dmsId)
        {
            if (_user.HasEntityFilter())
                return _cpiDbContext.GetReadOnlyRepositoryAsync<DMSPreview>().QueryableList.Where(e => e.DMSId == dmsId && QueryableList.Any(d => d.DMSId == e.DMSId));
            else
                return _cpiDbContext.GetReadOnlyRepositoryAsync<DMSPreview>().QueryableList.Where(e => e.DMSId == dmsId);
        }
        public IQueryable<DMSReview> GetReviews(int dmsId)
        {
            if (_user.HasEntityFilter())
                return _cpiDbContext.GetReadOnlyRepositoryAsync<DMSReview>().QueryableList.Where(e => e.DMSId == dmsId && QueryableList.Any(d => d.DMSId == e.DMSId));
            else
                return _cpiDbContext.GetReadOnlyRepositoryAsync<DMSReview>().QueryableList.Where(e => e.DMSId == dmsId);
        }

        public IQueryable<DMSValuation> GetValuations(int dmsId)
        {
            if (_user.HasEntityFilter())
                return _cpiDbContext.GetReadOnlyRepositoryAsync<DMSValuation>().QueryableList.Where(e => e.DMSId == dmsId && QueryableList.Any(d => d.DMSId == e.DMSId));
            else
                return _cpiDbContext.GetReadOnlyRepositoryAsync<DMSValuation>().QueryableList.Where(e => e.DMSId == dmsId);
        }

        public IQueryable<DMSDisclosureStatusHistory> GetStatusHistory(int dmsId)
        {
            if (_user.HasEntityFilter())
                return _cpiDbContext.GetReadOnlyRepositoryAsync<DMSDisclosureStatusHistory>().QueryableList.AsNoTracking().Where(e => e.DMSId == dmsId && QueryableList.Any(d => d.DMSId == e.DMSId));
            else
                return _cpiDbContext.GetReadOnlyRepositoryAsync<DMSDisclosureStatusHistory>().QueryableList.AsNoTracking().Where(e => e.DMSId == dmsId);
        }

        public IQueryable<DMSRecommendationHistory> GetRecommendationHistory(int dmsId)
        {
            if (_user.HasEntityFilter())
                return _cpiDbContext.GetReadOnlyRepositoryAsync<DMSRecommendationHistory>().QueryableList.Where(e => e.DMSId == dmsId && QueryableList.Any(d => d.DMSId == e.DMSId));
            else
                return _cpiDbContext.GetReadOnlyRepositoryAsync<DMSRecommendationHistory>().QueryableList.Where(e => e.DMSId == dmsId);
        }


        public async Task<List<(int ActionTypeId, int ActionValueId, bool Preview, bool IncludeAttachments)>> CheckWorkflowAction(int dmsId, string triggerType)
        {
            var actionList = new List<(int ActionTypeId, int ActionValueId, bool Preview, bool IncludeAttachments)>();
            var workflowActions = new List<DMSWorkflowAction>();
            triggerType = triggerType.ToLower();
            WorkflowTriggerType triggerTypeFilter;
            if (Enum.TryParse(triggerType, true, out triggerTypeFilter))
            {
                if (Enum.IsDefined(typeof(WorkflowTriggerType), triggerTypeFilter))
                {
                    workflowActions = await _cpiDbContext.GetRepository<DMSWorkflowAction>().QueryableList
                        .Where(d => d.DMSWorkflow.ActiveSwitch && d.DMSWorkflow.TriggerTypeId == (int)triggerTypeFilter)
                        .Include(d => d.DMSWorkflow).ToListAsync();
                }
            }
            var disclosure = await QueryableList.AsNoTracking().Where(d => d.DMSId == dmsId).FirstOrDefaultAsync();
            workflowActions = workflowActions.Where(d => string.IsNullOrEmpty(d.DMSWorkflow.ClientFilter) || (d.DMSWorkflow.ClientFilter != null && d.DMSWorkflow.ClientFilter.Contains("|" + disclosure.ClientID.ToString() + "|"))).ToList();

            if (workflowActions.Count > 0)
            {
                //client specific will override the base
                foreach (var item in workflowActions.Where(wf => !string.IsNullOrEmpty(wf.DMSWorkflow.ClientFilter)).ToList())
                {
                    workflowActions.RemoveAll(bf => string.IsNullOrEmpty(bf.DMSWorkflow.ClientFilter) && bf.ActionTypeId == item.ActionTypeId);
                }

                //trigger value filter
                int triggerValueId = 0;
                if (triggerTypeFilter == WorkflowTriggerType.StatusChanged)
                {
                    triggerValueId = await DisclosureStatuses.Where(d => d.DisclosureStatus == disclosure.DisclosureStatus)
                                                .Select( d => d.DisclosureStatusId).FirstOrDefaultAsync();                    
                }
                else if (triggerTypeFilter == WorkflowTriggerType.Recommendation)
                {
                    triggerValueId = await _cpiDbContext.GetReadOnlyRepositoryAsync<DMSRecommendation>().QueryableList.Where(r => r.Recommendation == disclosure.Recommendation).Select(r => r.RecommendationId).FirstOrDefaultAsync();
                }

                if (triggerValueId > 0)
                {
                    workflowActions.RemoveAll(d => d.DMSWorkflow.TriggerValueId != triggerValueId);
                }

                if ((triggerTypeFilter == WorkflowTriggerType.StatusChanged || triggerTypeFilter == WorkflowTriggerType.Recommendation) && triggerValueId == 0) 
                {
                    return actionList;
                }

                foreach (var act in workflowActions)
                {
                    if (act.ActionTypeId == (int)Entities.DMS.WorkflowActionType.CreateAction)
                    {
                        await GenerateWorkflowAction(dmsId, act.ActionValueId);
                    }
                    else if (act.ActionTypeId == (int)Entities.DMS.WorkflowActionType.CloseAction)
                    {
                        await CloseWorkflowAction(dmsId, act.ActionValueId);
                    }
                    else
                    {
                        actionList.Add((act.ActionTypeId, act.ActionValueId, act.Preview, act.IncludeAttachments));
                    }
                }
            }
            
            return actionList;
        }
        public async Task GenerateWorkflowAction(int dmsId, int actionTypeId)
        {
            var disclosure = await GetByIdAsync(dmsId);
            if (disclosure == null) return;

            var actionType = await _cpiDbContext.GetRepository<DMSActionType>().QueryableList.Where(at => at.ActionTypeID == actionTypeId).FirstOrDefaultAsync();
            if (actionType == null) return;

            var dupActionDue = await _cpiDbContext.GetRepository<DMSActionDue>().QueryableList.Where(a => a.DMSId == dmsId && a.BaseDate.Date == DateTime.Now.Date && a.ActionType == actionType.ActionType).FirstOrDefaultAsync();

            if (dupActionDue == null)
            {
                //Generate action
                DMSActionDue actionDue = new DMSActionDue() { DMSId = disclosure.DMSId, DisclosureNumber = disclosure.DisclosureNumber, ActionType = actionType.ActionType, BaseDate = DateTime.Now.Date, ResponsibleID = null, CreatedBy = "Auto-Gen", UpdatedBy = _user.GetUserName(), DateCreated = DateTime.Now, LastUpdate = DateTime.Now };

                var dueDates = new List<DMSDueDate>();               
                var actionParams = new List<DMSActionParameter>();
                //actionDue is based on an ActionType
                //get ActionParameters
                if (actionType != null)
                    actionParams = await _cpiDbContext.GetReadOnlyRepositoryAsync<DMSActionParameter>().QueryableList
                                        .Where(ap => ap.ActionTypeID == actionType.ActionTypeID)
                                        .ToListAsync();

                if (actionParams.Any())
                    //generate DueDates based on ActionParameters
                    dueDates = actionParams.Select(ap => new DMSDueDate()
                    {
                        ActId = actionDue.ActId,
                        ActionDue = ap.ActionDue,
                        DueDate = actionDue.BaseDate.AddDays((double)ap.Dy).AddMonths(ap.Mo).AddYears(ap.Yr),
                        DateTaken = actionDue.ResponseDate,
                        Indicator = ap.Indicator,
                        CreatedBy = actionDue.UpdatedBy,
                        DateCreated = actionDue.LastUpdate,
                        UpdatedBy = actionDue.UpdatedBy,
                        LastUpdate = actionDue.LastUpdate
                    }).ToList();
                else
                    //generate DueDate based on actionDue
                    dueDates.Add(new DMSDueDate()
                    {
                        ActId = actionDue.ActId,
                        ActionDue = actionDue.ActionType,
                        DueDate = actionDue.BaseDate,
                        DateTaken = actionDue.ResponseDate,
                        Indicator = "Due Date",
                        CreatedBy = actionDue.UpdatedBy,
                        DateCreated = actionDue.LastUpdate,
                        UpdatedBy = actionDue.UpdatedBy,
                        LastUpdate = actionDue.LastUpdate
                    });
                actionDue.DueDates = dueDates;

                _cpiDbContext.GetRepository<DMSActionDue>().Add(actionDue);  
                await _cpiDbContext.SaveChangesAsync();
                _cpiDbContext.Detach(actionDue);
            }
        }

        public async Task CloseWorkflowAction(int dmsId, int actionTypeId)
        {
            var disclosure = await GetByIdAsync(dmsId);
            if (disclosure == null) return;

            if (actionTypeId != 0)
            {
                var actionType = await _cpiDbContext.GetRepository<DMSActionType>().QueryableList.Where(at => at.ActionTypeID == actionTypeId).FirstOrDefaultAsync();
                if (actionType == null) return;

                var actionDue = await _cpiDbContext.GetRepository<DMSActionDue>().QueryableList
                                        .Where(a => a.DMSId == dmsId && a.ActionType == actionType.ActionType && a.ResponseDate == null)
                                        .FirstOrDefaultAsync();

                if (actionDue != null)
                {
                    _cpiDbContext.GetRepository<DMSActionDue>().Attach(actionDue);
                    actionDue.ResponseDate = DateTime.Now.Date;
                    actionDue.UpdatedBy = _user.GetUserName();
                    actionDue.LastUpdate = DateTime.Now;

                    var dueDates = await _cpiDbContext.GetRepository<DMSDueDate>().QueryableList
                                        .Where(d => d.ActId == actionDue.ActId && d.DateTaken == null)
                                        .ToListAsync();
                    _cpiDbContext.GetRepository<DMSDueDate>().Attach(dueDates);
                    foreach (var dueDate in dueDates)
                    {
                        dueDate.DateTaken = DateTime.Now.Date;
                        dueDate.LastUpdate = actionDue.LastUpdate;
                        dueDate.UpdatedBy = actionDue.UpdatedBy;
                    }

                    await _cpiDbContext.SaveChangesAsync();
                    _cpiDbContext.Detach(dueDates);
                    _cpiDbContext.Detach(actionDue);
                }
            }
            else if (actionTypeId == 0)
            {
                //Close all actions
                var actionDues = await _cpiDbContext.GetRepository<DMSActionDue>().QueryableList
                                        .Where(a => a.DMSId == dmsId && a.ResponseDate == null)
                                        .ToListAsync();
                _cpiDbContext.GetRepository<DMSActionDue>().Attach(actionDues);
                foreach (var actionDue in actionDues)
                {
                    actionDue.ResponseDate = DateTime.Now.Date;
                    actionDue.LastUpdate = DateTime.Now;
                    actionDue.UpdatedBy = _user.GetUserName();

                    var dueDates = await _cpiDbContext.GetRepository<DMSDueDate>().QueryableList
                                        .Where(d => d.ActId == actionDue.ActId && d.DateTaken == null)
                                        .ToListAsync();
                    _cpiDbContext.GetRepository<DMSDueDate>().Attach(dueDates);
                    foreach (var dueDate in dueDates)
                    {
                        dueDate.DateTaken = DateTime.Now.Date;
                        dueDate.LastUpdate = actionDue.LastUpdate;
                        dueDate.UpdatedBy = actionDue.UpdatedBy;
                    }
                    await _cpiDbContext.SaveChangesAsync();
                    _cpiDbContext.Detach(dueDates);
                    _cpiDbContext.Detach(actionDue);
                }
            }            
        }

        public async Task CheckRequiredOnSubmission(int dmsId)
        {
            //Check if there are any required questions
            var questionGroups = await _cpiDbContext.GetReadOnlyRepositoryAsync<DMSQuestion>().QueryableList
                                            .Where(q => q.DMSId == dmsId 
                                                    && q.DMSQuestionGuide.ActiveSwitch && q.DMSQuestionGuide.RequiredOnSubmission 
                                                    && string.IsNullOrEmpty(q.Answer))
                                            .Select(q => q.DMSQuestionGuide.DMSQuestionGroup.GroupName)
                                            .Distinct().ToListAsync();
            if (questionGroups.Count > 0)
            {
                throw new ValueNotAllowedException($"Please answer question(s) in {questionGroups.FirstOrDefault()} tab.");
            }
        }

        public async Task CopyDisclosure(int oldDMSId, int newDMSId, string userName, bool copyCaseInfo, bool copyInventors, bool copyAbstract, bool copyRemarks, bool copyKeywords, bool copyImages, string copiedQuestions)
        {
            await _cpiDbContext.ExecuteSqlRawAsync($"procDMSDisclosureCopy @OldDMSId={oldDMSId},@NewDMSId={newDMSId},@CreatedBy='{userName}',@CopyCaseInfo={copyCaseInfo},@CopyInventors={copyInventors},@CopyAbstract={copyAbstract},@CopyRemarks={copyRemarks},@CopyKeywords={copyKeywords},@CopyImages={copyImages},@CopiedQuestions='{copiedQuestions}'");
        }

        public async Task RefreshCopySetting(List<DisclosureCopySetting> added, List<DisclosureCopySetting> deleted)
        {
            if (added.Count > 0)
                _cpiDbContext.GetRepository<DisclosureCopySetting>().Add(added);

            if (deleted.Count > 0)
                _cpiDbContext.GetRepository<DisclosureCopySetting>().Delete(deleted);
            await _cpiDbContext.SaveChangesAsync();
        }

        public async Task UpdateCopySetting(DisclosureCopySetting setting)
        {
            var existing = await _cpiDbContext.GetRepository<DisclosureCopySetting>().GetByIdAsync(setting.CopySettingId);
            if (existing != null)
            {
                existing.Copy = setting.Copy;
                _cpiDbContext.GetRepository<DisclosureCopySetting>().Update(existing);
                await _cpiDbContext.SaveChangesAsync();
            }
        }

        public async Task AddCopySettings(List<DisclosureCopySetting> settings)
        {
            if (settings.Count > 0)
            {
                _cpiDbContext.GetRepository<DisclosureCopySetting>().Add(settings);
                await _cpiDbContext.SaveChangesAsync();
            }
        }

        public async Task<CPiUserSetting> GetMainCopySettings(string userId)
        {
            var setting = await _cpiDbContext.GetRepository<CPiSetting>().QueryableList.Where(d => d.Name == "DMSCopySetting").AsNoTracking().FirstOrDefaultAsync();
            if (setting == null)
            {
                setting = new CPiSetting { Name = "DMSCopySetting", Policy = "*" };
                _cpiDbContext.GetRepository<CPiSetting>().Add(setting);
                await _cpiDbContext.SaveChangesAsync();
            }
            return await _cpiDbContext.GetRepository<CPiUserSetting>().QueryableList.Where(u => u.UserId == userId && u.SettingId == setting.Id).AsNoTracking().FirstOrDefaultAsync();
        }

        public async Task UpdateMainCopySettings(CPiUserSetting userSetting)
        {
            if (userSetting.Id > 0)
                _cpiDbContext.GetRepository<CPiUserSetting>().Update(userSetting);
            else
                _cpiDbContext.GetRepository<CPiUserSetting>().Add(userSetting);
            await _cpiDbContext.SaveChangesAsync();
        }

        public async Task<int> GetMainCopySettingId()
        {
            var setting = await _cpiDbContext.GetRepository<CPiSetting>().QueryableList.Where(d => d.Name == "DMSCopySetting").AsNoTracking().FirstOrDefaultAsync();
            if (setting != null)
            {
                return setting.Id;
            }
            else
            {
                setting = new CPiSetting { Name = "DMSCopySetting", Policy = "*" };
                _cpiDbContext.GetRepository<CPiSetting>().Add(setting);
                await _cpiDbContext.SaveChangesAsync();
                return setting.Id;
            }
        }

        public async Task CopyToClearance(int dmsId, int pacId, bool copyKeywords)
        {
            var disclosure = await GetByIdAsync(dmsId);
            Guard.Against.NoRecordPermission(disclosure != null);

            var clearance = await _cpiDbContext.GetReadOnlyRepositoryAsync<PacClearance>().QueryableList.Where(d => d.PacId == pacId).FirstOrDefaultAsync();
            Guard.Against.NoRecordPermission(clearance != null);

            //Copy Inventors from DMS to Pat Clearance Requestors
            var inventors = await _cpiDbContext.GetReadOnlyRepositoryAsync<DMSInventor>().QueryableList.Where(d => d.DMSId == disclosure.DMSId).ToListAsync();
            if (inventors.Any())
            {
                var requestorList = new List<PacInventor>();
                foreach(var inventor in inventors)
                {
                    var newRequestor = new PacInventor()
                    {
                        PacId = clearance.PacId,
                        InventorID = inventor.InventorID,
                        OrderOfEntry = inventor.OrderOfEntry,
                        Remarks = inventor.Remarks,
                        CreatedBy = clearance.CreatedBy,
                        UpdatedBy = clearance.UpdatedBy,
                        DateCreated = clearance.DateCreated,
                        LastUpdate = clearance.LastUpdate
                    };
                    requestorList.Add(newRequestor);
                }

                if (requestorList.Any())
                {
                    _cpiDbContext.GetRepository<PacInventor>().Add(requestorList);
                    await _cpiDbContext.SaveChangesAsync();
                }
            }

            if (copyKeywords)
            {
                var keywords = await _cpiDbContext.GetReadOnlyRepositoryAsync<DMSKeyword>().QueryableList.Where(d => d.DMSId == disclosure.DMSId).ToListAsync();
                if(keywords.Any())
                {
                    var newKeywordList = new List<PacKeyword>();
                    foreach(var keyword in keywords)
                    {
                        var newKeyword = new PacKeyword()
                        {
                            PacId = clearance.PacId,
                            Keyword = keyword.Keyword,
                            OrderOfEntry = keyword.OrderOfEntry,
                            CreatedBy = clearance.CreatedBy,
                            UpdatedBy = clearance.UpdatedBy,
                            DateCreated = clearance.DateCreated,
                            LastUpdate = clearance.LastUpdate
                        };
                        newKeywordList.Add(newKeyword);
                    }
                    if (newKeywordList.Any())
                    {
                        _cpiDbContext.GetRepository<PacKeyword>().Add(newKeywordList);
                        await _cpiDbContext.SaveChangesAsync();
                    }

                }               
            }

            var patentPortfolio1 = await _cpiDbContext.GetRepository<PacQuestion>().QueryableList
                                                    .Where(d => d.PacId == clearance.PacId
                                                        && d.PacQuestionGuide.PacQuestionGroup.GroupName.Contains("Patent Portfolio")
                                                        && d.PacQuestionGuide.Question.Contains("Have any Invention Records been submitted?")
                                                    )                                                    
                                                    .FirstOrDefaultAsync();
            if (patentPortfolio1 != null)
            {                
                patentPortfolio1.Answer = "Yes";
                _cpiDbContext.GetRepository<PacQuestion>().Update(patentPortfolio1);
                await _cpiDbContext.SaveChangesAsync();
            }                

            var patentPortfolio2 = await _cpiDbContext.GetRepository<PacQuestion>().QueryableList
                                                    .Where(d => d.PacId == clearance.PacId
                                                        && d.PacQuestionGuide.PacQuestionGroup.GroupName.Contains("Patent Portfolio")
                                                        && d.PacQuestionGuide.Question.Contains("If yes, please provide the disclosure number(s)")
                                                    )
                                                    .FirstOrDefaultAsync();

            if (patentPortfolio2 != null)
            {                
                patentPortfolio2.Answer = disclosure.DisclosureNumber;
                _cpiDbContext.GetRepository<PacQuestion>().Update(patentPortfolio2);
                await _cpiDbContext.SaveChangesAsync();
            }

        }

        public async Task RefreshCopyClearanceSetting(List<DisclosureCopyClearanceSetting> added, List<DisclosureCopyClearanceSetting> deleted)
        {
            if (added.Count > 0)
                _cpiDbContext.GetRepository<DisclosureCopyClearanceSetting>().Add(added);

            if (deleted.Count > 0)
                _cpiDbContext.GetRepository<DisclosureCopyClearanceSetting>().Delete(deleted);
            await _cpiDbContext.SaveChangesAsync();
        }

        public async Task UpdateCopyClearanceSetting(DisclosureCopyClearanceSetting setting)
        {
            var existing = await _cpiDbContext.GetRepository<DisclosureCopyClearanceSetting>().GetByIdAsync(setting.CopySettingId);
            if (existing != null)
            {
                existing.Copy = setting.Copy;
                _cpiDbContext.GetRepository<DisclosureCopyClearanceSetting>().Update(existing);
                await _cpiDbContext.SaveChangesAsync();
            }
        }

        public async Task<string> GetCPiUserName(string userId)
        {
            return await _cpiDbContext.GetReadOnlyRepositoryAsync<CPiUser>().QueryableList.Where(u => u.Id == userId).Select(u => u.FullName).FirstOrDefaultAsync();            
        }

        public async Task<Disclosure> GetInventorAwardInfo(int DMSId)
        {
            var dmsAwardInfo = await _cpiDbContext.GetRepository<Disclosure>().QueryableList.Where(d => d.DMSId == DMSId)
                                                    .Include(d => d.Inventors)
                                                    .Include(d => d.Awards)
                                                    .FirstOrDefaultAsync();
            return dmsAwardInfo;
        }

        public async Task<bool> IsESignatureCompleted(int dmsId)
        {
            var settings = await _settings.GetSetting();
            var disclosure = await GetByIdAsync(dmsId);                    
            if (settings.IsSharePointIntegrationOn)
            {
                return await _cpiDbContext.GetRepository<SharePointFileSignature>().QueryableList.AsNoTracking()
                                                            .AnyAsync(d => d.SignatureCompleted == true && (d.SignatureFileId == (disclosure.SignatureFileId ?? 0)) && !string.IsNullOrEmpty(d.SignedDocDriveItemId));
            }
            else
            {
                return await _cpiDbContext.GetRepository<DocFileSignature>().QueryableList.AsNoTracking()
                                                            .AnyAsync(d => d.SignatureCompleted == true && (d.SignatureFileId == (disclosure.SignatureFileId ?? 0)) && d.SignedDocFileId > 0);
            }            
        }
    }
}

