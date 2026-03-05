using Microsoft.Extensions.DependencyInjection;
using R10.Core.Entities;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Patent;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Core.Services;
using R10.Infrastructure.Data;
using R10.Infrastructure.Data.DMS;
using R10.Web.Areas.DMS.Services;
using R10.Web.Interfaces;
using R10.Web.Services;

namespace R10.Web.Extensions
{
    public static class DMSServiceCollectionExtensions
    {
        public static IServiceCollection AddDisclosure(this IServiceCollection services)
        {
            
            
            //services.AddScoped<IDMSKeywordViewModelService, DMSKeywordViewModelService>();
            //services.AddScoped<IDMSKeywordRepository, DMSKeywordRepository>();
            //services.AddScoped<IDMSAbstractViewModelService, DMSAbstractViewModelService>();      // per Carlo, only one DMS abstract
            //services.AddScoped<IDMSAbstractRepository, DMSAbstractRepository>();                  // per Carlo, only one DMS abstract
            //services.AddScoped<IDMSInventorViewModelService, DMSInventorViewModelService>();
            //services.AddScoped<IDMSInventorRepository, DMSInventorRepository>();
           
            //services.AddScoped<IDMSRelatedApplicationRepository, DMSRelatedApplicationRepository>();

            //services.AddScoped<IDMSReviewViewModelService, DMSReviewViewModelService>();                                    // old version
            //services.AddScoped<IDMSReviewerViewModelService, DMSReviewerViewModelService>();
            //services.AddScoped<IDMSUserReviewerViewModelService, DMSUserReviewerViewModelService>();

            //services.AddScoped<IDMSReviewRepository_old, DMSReviewRepository_old>();                                        // old version
            services.AddScoped<IAsyncRepository<DMSReview>, EFRepository<DMSReview>>();
            services.AddScoped<IAsyncRepository<DMSValuation>, EFRepository<DMSValuation>>();
            services.AddScoped<IAsyncRepository<CPiUser>, EFRepository<CPiUser>>();
            //services.AddScoped<IDMSReviewService_old, DMSReviewService_old>();


            //// new review
            //services.AddScoped<IDMSReviewRepository, DMSReviewRepository>();
            //services.AddScoped<IDMSReviewService, DMSReviewService>(); 


            // main disclosure
            //services.AddScoped<IDisclosureRepository, DisclosureRepository>();
            services.AddScoped<IDisclosureService, DisclosureService>();
            services.AddScoped<IDisclosureViewModelService, DisclosureViewModelService>();

            services.AddScoped<IDMSInventorService, DMSInventorService>();
            services.AddScoped<IEntityService<DMSInventor>, AuxService<DMSInventor>>();
            services.AddScoped<IEntityService<PatInventorDMSAward>, AuxService<PatInventorDMSAward>>();
            services.AddScoped<IParentEntityService<Disclosure, PatInventorDMSAward>, ParentEntityService<Disclosure, PatInventorDMSAward>>();
            services.AddScoped<IParentEntityService<PatInventor, PatInventorDMSAward>, ParentEntityService<PatInventor, PatInventorDMSAward>>();                       

            // actions
            services.AddScoped<IDMSActionDueViewModelService, DMSActionDueViewModelService>();
            services.AddScoped<IActionDueService<DMSActionDue, DMSDueDate>, DMSActionDueService>();
            services.AddScoped<IDueDateService<DMSActionDue, DMSDueDate>, DMSDueDateService>();
            services.AddScoped<IEntityService<DMSDueDateDelegation>, AuxService<DMSDueDateDelegation>>();

            // keywords
            services.AddScoped<IChildEntityService<Disclosure, DMSKeyword>, DMSDisclosureChildService<DMSKeyword>>();

            // preview
            services.AddScoped<IDisclosurePreviewViewModelService, DisclosurePreviewViewModelService>();
            services.AddScoped<IDMSPreviewService, DMSPreviewService>();

            // reviews
            //services.AddScoped<IDMSReviewRepository, DMSReviewRepository>();
            services.AddScoped<IDMSReviewService, DMSReviewService>();
            services.AddScoped<IDisclosureReviewViewModelService, DisclosureReviewViewModelService>();

            // related invention
            services.AddScoped<IChildEntityService<Disclosure, InventionRelatedDisclosure>, DMSDisclosureChildService<InventionRelatedDisclosure>>();

            // related disclosure
            services.AddScoped<IChildEntityService<Disclosure, DisclosureRelatedDisclosure>, DMSDisclosureChildService<DisclosureRelatedDisclosure>>();

            // questions
            services.AddScoped<IChildEntityService<Disclosure, DMSQuestion>, DMSDisclosureChildService<DMSQuestion>>();

            //discussions
            services.AddScoped<IChildEntityService<Disclosure, DMSDiscussion>, DMSDisclosureChildService<DMSDiscussion>>();
            services.AddScoped<IParentEntityService<DMSDiscussion, DMSDiscussionReply>, ParentEntityService<DMSDiscussion, DMSDiscussionReply>>();
                        
            // auxiliary
            services.AddScoped<IViewModelService<DMSIndicator>, ViewModelService<DMSIndicator>>();
            services.AddScoped<IEntityService<DMSIndicator>, AuxService<DMSIndicator>>();

            services.AddScoped<IViewModelService<DMSActionType>, ViewModelService<DMSActionType>>();
            services.AddScoped<IParentEntityService<DMSActionType, DMSActionParameter>, ParentEntityService<DMSActionType, DMSActionParameter>>();

            services.AddScoped<IViewModelService<DMSDisclosureStatus>, ViewModelService<DMSDisclosureStatus>>();
            services.AddScoped<IEntityService<DMSDisclosureStatus>, AuxService<DMSDisclosureStatus>>();

            services.AddScoped<IViewModelService<DMSRating>, ViewModelService<DMSRating>>();
            services.AddScoped<IEntityService<DMSRating>, AuxService<DMSRating>>();

            services.AddScoped<IViewModelService<DMSRecommendation>, ViewModelService<DMSRecommendation>>();
            services.AddScoped<IEntityService<DMSRecommendation>, AuxService<DMSRecommendation>>();

            // workflow
            services.AddScoped<IDMSWorkflowService, DMSWorkflowService>();
            services.AddScoped<IAsyncRepository<DMSWorkflow>, EFRepository<DMSWorkflow>>();
            services.AddScoped<IViewModelService<DMSWorkflow>, ViewModelService<DMSWorkflow>>();

            // questionnaire
            services.AddScoped<IDMSQuestionnaireService, DMSQuestionnaireService>();
            services.AddScoped<IAsyncRepository<DMSQuestionGroup>, EFRepository<DMSQuestionGroup>>();
            services.AddScoped<IViewModelService<DMSQuestionGroup>, ViewModelService<DMSQuestionGroup>>();

            // valuation matrix
            services.AddScoped<IDMSValuationMatrixService, DMSValuationMatrixService>();
            services.AddScoped<IAsyncRepository<DMSValuationMatrix>, EFRepository<DMSValuationMatrix>>();
            services.AddScoped<IViewModelService<DMSValuationMatrix>, ViewModelService<DMSValuationMatrix>>();


            //services.AddScoped<IDMSReviewerSettingService, DMSReviewerSettingService>();
            services.AddScoped<IDMSEntityReviewerService, DMSEntityReviewerService>();

            // dms image
            services.AddScoped<IDMSImageViewModelService, DMSImageViewModelService>();

            // dms action image - per Carlo, there should be no image for dms action          


            //settings
            services.AddScoped<ISystemSettings<DMSSetting>, SystemSettings<DMSSetting>>();

            return services;
        }
    }
}
