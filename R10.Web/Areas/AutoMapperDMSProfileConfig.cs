using AutoMapper;
using R10.Core.Entities.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Identity;
using R10.Web.Extensions;
using R10.Core.Interfaces;
using R10.Web.Helpers;
using R10.Core;

namespace R10.Web.Areas
{
    public class AutoMapperDMSProfileConfig : Profile
    {
        public AutoMapperDMSProfileConfig()
        {
            int? userReviewerType = null;
            int? userReviewerId = null;
            string userId = "";
            int? userPreviewerType = null;
            int? userPreviewerId = null;

            // main
            CreateMap<Disclosure, DisclosureSearchResultViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.Client.ClientCode));
                //EXCLUDE FOR FASTER SEARCHING
                //.ForMember(vm => vm.Inventors, opt => opt.Ignore());
                //.ForMember(vm => vm.Inventors, domain => domain.MapFrom(d => String.Join("; ", d.Inventors.Select(i => i.PatInventor.Inventor))));

            CreateMap<Disclosure, DisclosureDetailViewModel>()
                .ForMember(vm => vm.AttorneyCode, domain => domain.MapFrom(d => d.Attorney.AttorneyCode))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.Client.ClientName))
                .ForMember(vm => vm.OwnerCode, domain => domain.MapFrom(d => d.Owner.OwnerCode))
                .ForMember(vm => vm.OwnerName, domain => domain.MapFrom(d => d.Owner.OwnerName))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.Attorney.AttorneyName))
                .ForMember(vm => vm.Status, domain => domain.MapFrom(d => new DisclosureStatusViewModel() { 
                    //CanEdit = d.DMSDisclosureStatus.CanEdit,
                    CanSubmit = d.DMSDisclosureStatus.CanSubmit,
                    //CanRevertToEdit = d.DMSDisclosureStatus.CanRevertToEdit,
                    //CanRevertToEdit = d.DMSDisclosureStatus.CanRevertToEdit,
                    CanReview = d.DMSDisclosureStatus.CanReview,
                    LockRecord = d.DMSDisclosureStatus.LockRecord
                }))
                .ForMember(vm => vm.AverageRating, domain => domain.MapFrom(ca => ca.AverageRating.AverageRating))
                .ForMember(vm => vm.OldDisclosureStatus, domain => domain.MapFrom(d => d.DisclosureStatus));

            //CreateMap<DisclosureDetailViewModel, Disclosure>()
            //    .ForMember(d => d.Images, opt => opt.Ignore());

            // inventors
            CreateMap<DMSInventor, DisclosureInventorViewModel>()                
               .ForMember(vm => vm.InventorDetail, domain => domain.MapFrom(m => m.PatInventor))               
               .ForMember(vm => vm.OldInventorID, domain => domain.MapFrom(m => m.PatInventor.InventorID));

            CreateMap<PatInventor, DMSInventorListViewModel>()
               .ForMember(vm => vm.Email, domain => domain.MapFrom(m => m.EMail));

            CreateMap<DisclosureInventorViewModel, DMSInventor>()
                .ForMember(domain => domain.InventorID, vm => vm.MapFrom(v => v.InventorDetail.InventorID))
                .ForMember(domain => domain.PatInventor, opt => opt.Ignore());

            // disclosure preview
            CreateMap<Disclosure, DMSPreviewSearchResultViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.Client.ClientName))
                .ForMember(vm => vm.Inventors, domain => domain.MapFrom(d => string.Join("; ", d.Inventors.Select(i => i.PatInventor.Inventor))))
                .ForMember(vm => vm.Preview, domain => domain.MapFrom(d =>
                                        d.Previews.Any(r => (r.PreviewerId == 0 && r.PreviewerType == 0 && r.UserId == userId) 
                                                        || (r.PreviewerId == userPreviewerId && r.PreviewerType == (CPiEntityType)(userPreviewerType ?? 0) && r.UserId == userId)
                                                    ) ?
                                        (userPreviewerId == 0 && !string.IsNullOrEmpty(userId)) ?                                            
                                            d.Previews.Where(r => r.PreviewerId == 0 && r.PreviewerType == CPiEntityType.None && r.UserId == userId)
                                                        .Select(r => new DMSPreviewViewModel()
                                                        {
                                                            DMSPreviewId = r.DMSPreviewId,
                                                            PreviewerType = r.PreviewerType,
                                                            PreviewerId = r.PreviewerId,                                                            
                                                            Remarks = r.Remarks,
                                                            tStamp = r.tStamp,
                                                            UserId = r.UserId
                                                        }).FirstOrDefault() :
                                            d.Previews.Where(r => r.PreviewerId == userPreviewerId && r.PreviewerType == (CPiEntityType)(userPreviewerType ?? 0) && r.UserId == userId)
                                                        .Select(r => new DMSPreviewViewModel()
                                                        {
                                                            DMSPreviewId = r.DMSPreviewId,
                                                            PreviewerType = r.PreviewerType,
                                                            PreviewerId = r.PreviewerId,                                                            
                                                            Remarks = r.Remarks,
                                                            tStamp = r.tStamp,
                                                            UserId = r.UserId
                                                        }).FirstOrDefault() :
                                        new DMSPreviewViewModel()));

            // disclosure review
            CreateMap<Disclosure, DMSReviewSearchResultViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.Client.ClientName))
                .ForMember(vm => vm.Review, domain => domain.MapFrom(d =>
                                    d.Reviews.Any(r => (r.ReviewerId == 0 && r.ReviewerType == 0 && r.UserId == userId) || (r.ReviewerId == userReviewerId && r.ReviewerType == (CPiEntityType)(userReviewerType ?? 0) && r.UserId == null) ) ?
                                        (userReviewerId == 0 && !string.IsNullOrEmpty(userId)) ?
                                            //new DMSReviewViewModel() { RatingValue = d.Reviews.Average(r => r.Rating.RatingValue) } :
                                            d.Reviews.Where(r => r.ReviewerId == 0 && r.ReviewerType == CPiEntityType.None && r.UserId == userId)
                                                        .Select(r => new DMSReviewViewModel()
                                                        {
                                                            DMSReviewId = r.DMSReviewId,
                                                            ReviewerType = r.ReviewerType,
                                                            ReviewerId = r.ReviewerId,
                                                            RatingValue = r.Rating.RatingValue,
                                                            Remarks = r.Remarks,
                                                            tStamp = r.tStamp,
                                                            UserId = r.UserId
                                                        }).FirstOrDefault() :
                                            d.Reviews.Where(r => r.ReviewerId == userReviewerId && r.ReviewerType == (CPiEntityType)(userReviewerType ?? 0))
                                                        .Select(r => new DMSReviewViewModel()
                                                        {
                                                            DMSReviewId = r.DMSReviewId,
                                                            ReviewerType = r.ReviewerType,
                                                            ReviewerId = r.ReviewerId,
                                                            RatingValue = r.Rating.RatingValue,
                                                            Remarks = r.Remarks,
                                                            tStamp = r.tStamp,
                                                            UserId = r.UserId
                                                        }).FirstOrDefault() :
                                        new DMSReviewViewModel() { RatingValue = 0.00 }))
                .ForMember(vm => vm.Inventors, domain => domain.MapFrom(d => string.Join("; ", d.Inventors.Select(i => i.PatInventor.Inventor))))
                .ForMember(vm => vm.AverageRating, domain => domain.MapFrom(ca => ca.AverageRating.AverageRating));

            // disclosure review - old valuation grid
            CreateMap<DMSValuation, DMSValuationViewModel>()
                .ForMember(vm => vm.ReviewerName, domain => domain.MapFrom(r => r.ReviewerType == CPiEntityType.Inventor ? r.Inventor.Inventor : r.ReviewerType == CPiEntityType.ContactPerson ? r.Contact.ContactName : ""))
                .ForMember(vm => vm.Category, domain => domain.MapFrom(r => r.ValuationMatrices.Category))
                .ForMember(vm => vm.Rating, domain => domain.MapFrom(r => r.Rates.Rating ?? ""))
                .ForMember(vm => vm.Weight, domain => domain.MapFrom(r => r.Weight ?? ""))
                .ForMember(vm => vm.CategoryInUse, domain => domain.MapFrom(r => r.ValuationMatrices.ActiveSwitch))
                .ForMember(vm => vm.RatingInUse, domain => domain.MapFrom(r => r.ValuationMatrices.DMSValuationMatrixRates.Any(rt => rt.InUse)))
                .ForMember(vm => vm.RatingSystem, domain => domain.MapFrom(r => r.ValuationMatrices.RatingSystem));

            // disclosure review - valuation spreadsheet
            CreateMap<DMSValuation, DMSValuationSpreadSheetViewModel>()
                .ForMember(vm => vm.ReviewerName, domain => domain.MapFrom(r => r.ReviewerType == CPiEntityType.Inventor ? r.Inventor.Inventor : r.ReviewerType == CPiEntityType.ContactPerson ? r.Contact.ContactName : ""))
                .ForMember(vm => vm.Category, domain => domain.MapFrom(r => r.ValuationMatrices.Category))
                .ForMember(vm => vm.Rating, domain => domain.MapFrom(r => r.Rates.Rating ?? ""))
                .ForMember(vm => vm.Weight, domain => domain.MapFrom(r => r.Weight ?? ""))
                .ForMember(vm => vm.CategoryInUse, domain => domain.MapFrom(r => r.ValuationMatrices.ActiveSwitch))
                .ForMember(vm => vm.RatingInUse, domain => domain.MapFrom(r => r.ValuationMatrices.DMSValuationMatrixRates.Any(rt => rt.InUse)))
                .ForMember(vm => vm.RatingSystem, domain => domain.MapFrom(r => r.ValuationMatrices.RatingSystem))
                .ForMember(vm => vm.RatingOpts, domain => domain.MapFrom(r => r.ValuationMatrices.DMSValuationMatrixRates
                                                                                                    .Select(d => new DMSValuationSpreadSheetRatingOpt()
                                                                                                    {
                                                                                                        RateId = d.RateId,
                                                                                                        Rating = d.Rating,
                                                                                                        WeightMin = d.WeightMin,
                                                                                                        WeightMax = d.WeightMax
                                                                                                    })))
                .ForMember(vm => vm.CanEdit, domain => domain.MapFrom(r => r.UserId == userId));

            CreateMap<Disclosure, DMSReviewExportViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.Client.ClientName))
                .ForMember(vm => vm.Inventors, domain => domain.MapFrom(d => string.Join("; ", d.Inventors.Select(i => i.PatInventor.Inventor))));

            CreateMap<Disclosure, DMSPreviewExportViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.Client.ClientName))
                .ForMember(vm => vm.Inventors, domain => domain.MapFrom(d => string.Join("; ", d.Inventors.Select(i => i.PatInventor.Inventor))));

            // questionnaire
            CreateMap<DMSQuestion, DisclosureQuestionViewModel>()
                .ForMember(vm => vm.Answer, domain => domain.MapFrom(q => q.Answer ?? ""))
                .ForMember(vm => vm.QuestionGuide, domain => domain.MapFrom(q => q.DMSQuestionGuide.Question))
                .ForMember(vm => vm.AnswerType, domain => domain.MapFrom(q => q.DMSQuestionGuide.AnswerType))
                .ForMember(vm => vm.RequiredOnSubmission, domain => domain.MapFrom(q => q.DMSQuestionGuide.RequiredOnSubmission))
                .ForMember(vm => vm.Placeholder, domain => domain.MapFrom(q => q.DMSQuestionGuide.Placeholder ?? ""));
            CreateMap<DisclosureQuestionViewModel, DMSQuestion>()
                .ForMember(q => q.DMSQuestionGuide, opt => opt.Ignore())
                .ForMember(q => q.Disclosure, opt => opt.Ignore());

            // actions
            CreateMap<DMSActionDue, DMSActionDueDetailViewModel>()
               .ForMember(vm => vm.DisclosureStatus, domain => domain.MapFrom(ad => ad.Disclosure.DisclosureStatus))
               .ForMember(vm => vm.DisclosureNumber, domain => domain.MapFrom(ad => ad.Disclosure.DisclosureNumber))
               .ForMember(vm => vm.DisclosureDate, domain => domain.MapFrom(ad => ad.Disclosure.DisclosureDate))
               .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(ad => ad.Responsible.AttorneyCode))
               .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(ad => ad.Responsible.AttorneyName));

            CreateMap<DMSActionDueDetailViewModel, DMSActionDue>()
                .ForMember(ad => ad.Disclosure, opt => opt.Ignore())
                .ForMember(ad => ad.Responsible, opt => opt.Ignore());

            CreateMap<DMSDueDate, ActionDueViewModel>()
               .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.DMSActionDue.DMSId))
               .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.DMSActionDue.ActionType))
               .ForMember(vm => vm.ResponsibleID, domain => domain.MapFrom(d => d.DMSActionDue.ResponsibleID))
               .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(d => d.DMSActionDue.Responsible.AttorneyCode))
               .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(d => d.DMSActionDue.Responsible.AttorneyName))
               .ForMember(vm => vm.DueDateAttorneyCode, domain => domain.MapFrom(d => d.DueDateAttorney.AttorneyCode))
               .ForMember(vm => vm.DueDateAttorneyName, domain => domain.MapFrom(d => d.DueDateAttorney == null ? "" : d.DueDateAttorney.AttorneyName))
               .ForMember(vm => vm.CaseInfo, domain => domain.MapFrom(d => "(" + (d.DMSActionDue.Disclosure.DisclosureNumber??"") + ")"))
               .ForMember(vm => vm.Title, domain => domain.MapFrom(d => d.DMSActionDue.Disclosure.DisclosureTitle));

            CreateMap<ActionDueViewModel, DMSDueDate>()
                .ForMember(vm => vm.DMSActionDue, opt => opt.Ignore())
                .ForMember(vm => vm.DMSIndicator, opt => opt.Ignore())
                .ForMember(vm => vm.DueDateAttorney, opt => opt.Ignore());

            CreateMap<DMSDueDateDelegation, DueDateDelegationViewModelDetail>();
            CreateMap<DMSDueDate, DueDateDelegationViewModel>()
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDate))
                .ForMember(vm => vm.Indicator, domain => domain.MapFrom(d => d.DMSIndicator.Indicator))
                .ForMember(vm => vm.DueDateAttorney, domain => domain.MapFrom(d => d.DueDateAttorney.AttorneyName))
                .ForMember(vm => vm.Remarks, domain => domain.MapFrom(d => d.Remarks));
            CreateMap<DMSActionDue, DueDateDelegationViewModel>()
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.ActionType))
                .ForMember(vm => vm.BaseDate, domain => domain.MapFrom(d => d.BaseDate))
                .ForMember(vm => vm.ResponsibleAttorney, domain => domain.MapFrom(d => d.Responsible != null ? d.Responsible.AttorneyName : ""))
                .ForMember(vm => vm.Remarks, domain => domain.MapFrom(d => d.Remarks));


            CreateMap<DMSActionDue, DMSActionDueSearchResultViewModel>()
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDates.OrderBy(dd => dd.DueDate).FirstOrDefault().DueDate))
                .ForMember(vm => vm.DisclosureStatus, domain => domain.MapFrom(ad => ad.Disclosure.DisclosureStatus));

            CreateMap<Disclosure, DMSActionDueDiscInfoViewModel>();
            CreateMap<DMSActionDue, DMSActionDueDiscInfoViewModel>();
            CreateMap<DMSActionDueDiscInfoViewModel, DMSActionDueDetailViewModel>();

            // keywords
            CreateMap<DMSKeyword, KeywordViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.DMSId));
            CreateMap<KeywordViewModel, DMSKeyword>()
                .ForMember(domain => domain.DMSId, vm => vm.MapFrom(v => v.ParentId))
                .ForMember(domain => domain.Disclosure, opt => opt.Ignore());

            // related invention & ctryapp
            CreateMap<InventionRelatedDisclosure, DisclosureRelatedInventionViewModel>()
               .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.Invention.CaseNumber))
               .ForMember(vm => vm.DisclosureStatus, domain => domain.MapFrom(d => d.Invention.DisclosureStatus))
               .ForMember(vm => vm.InvTitle, domain => domain.MapFrom(d => d.Invention.InvTitle))
               .ForMember(vm => vm.Owner, domain => domain.MapFrom(d => d.Invention.Owners.FirstOrDefault().Owner.OwnerCode))
               .ForMember(vm => vm.Attorney1, domain => domain.MapFrom(d => d.Invention.Attorney1.AttorneyCode))
               .ForMember(vm => vm.Attorney2, domain => domain.MapFrom(d => d.Invention.Attorney2.AttorneyCode))
               .ForMember(vm => vm.Attorney3, domain => domain.MapFrom(d => d.Invention.Attorney3.AttorneyCode));

            CreateMap<CountryApplication, DisclosureRelatedApplicationViewModel>();

            // auxiliary
            CreateMap<DMSActionType, ActionTypeSearchResultViewModel>();
            CreateMap<DMSActionType, ActionTypeViewModel>()
                .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(d => d.Responsible.AttorneyCode))
                .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(d => d.Responsible.AttorneyName));

            CreateMap<DMSActionType, ActionDueRetroParam>()
                .ForMember(vm => vm.ActionTypeID, domain => domain.MapFrom(d => d.ActionTypeID));
            CreateMap<DMSActionParameter, ActionDueRetroParam>()
                .ForMember(vm => vm.ActionTypeID, domain => domain.MapFrom(d => d.ActionTypeID))
                .ForMember(vm => vm.ActParamId, domain => domain.MapFrom(d => d.ActParamId))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.ActionDue))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.ActionType.ActionType));

            // images
            //CreateMap<DMSImage, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.DMS))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.DMS))
            //    .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(d => d.FileHandler.UserFileName))
            //    .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(d => d.ImageType.ImageTypeName))
            //    .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(d => Helpers.ImageHelper.GetThumbnailIcon(d)));

            //CreateMap<ImageViewModel, DMSImage>()
            //   .ForMember(a => a.Disclosure, opt => opt.Ignore());

            //CreateMap<ImageViewModel, DMSImageAct>()
            // .ForMember(i => i.DMSActionDue, opt => opt.Ignore());

            CreateMap<DMSEntityReviewer, DMSReviewerViewModel>()
                .ForMember(vm => vm.Reviewer, domain => domain.MapFrom(r => new DMSReviewerLookupViewModel { ReviewerId = r.ReviewerId, ReviewerName = r.ReviewerType == CPiEntityType.Inventor ? r.Inventor.Inventor : r.Contact.ContactName }))
                .ForMember(vm => vm.ReviewerType, domain => domain.MapFrom(r => new DMSReviewerTypeViewModel { EntityType = r.ReviewerType, EntityName = r.ReviewerType.GetDisplayName() }));
            CreateMap<DMSReviewerViewModel, DMSEntityReviewer>()
                .ForMember(m => m.ReviewerType, vm => vm.MapFrom(v => v.ReviewerType.EntityType))
                .ForMember(m => m.ReviewerId, vm => vm.MapFrom(v => v.Reviewer.ReviewerId));

            CreateMap<DMSReview, DMSReviewViewModel>()
                .ForMember(vm => vm.ReviewerName, domain => domain.MapFrom(r => r.ReviewerType == CPiEntityType.Inventor ? r.Inventor.Inventor : r.Contact.ContactName))
                .ForMember(vm => vm.RatingValue, domain => domain.MapFrom(r => r.Rating.RatingValue));

            CreateMap<DMSPreview, DMSPreviewViewModel>()
                .ForMember(vm => vm.PreviewerName, domain => domain.MapFrom(r => r.PreviewerType == CPiEntityType.Inventor ? r.Inventor.Inventor : r.Contact.ContactName));

            CreateMap<ContactPerson, DMSReviewerLookupViewModel>()
                .ForMember(vm => vm.ReviewerId, domain => domain.MapFrom(d => d.ContactID))
                .ForMember(vm => vm.ReviewerName, domain => domain.MapFrom(d => d.ContactName ?? ""));

            CreateMap<PatInventor, DMSReviewerLookupViewModel>()
                .ForMember(vm => vm.ReviewerId, domain => domain.MapFrom(d => d.InventorID))
                .ForMember(vm => vm.ReviewerName, domain => domain.MapFrom(d => d.Inventor ?? ""));

            // workflow
            CreateMap<DMSWorkflow, DMSWorkflowSearchViewModel>();
            CreateMap<DMSWorkflow, DMSWorkflowDetailViewModel>();              
            CreateMap<DMSWorkflowDetailViewModel, DMSWorkflow>();

            CreateMap<DMSWorkflowAction, DMSWorkflowActionViewModel>();
            CreateMap<DMSWorkflowActionViewModel, DMSWorkflowAction>()
                .ForMember(sm => sm.DMSWorkflow, opt => opt.Ignore());
            
            CreateMap<ExtendDueDateViewModel, DMSDueDateExtension>();

        }
    }
}
