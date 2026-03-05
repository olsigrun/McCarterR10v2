using AutoMapper;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Entities.PatClearance;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.PatClearance.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core;
using R10.Web.Api.Models;
using R10.Web.Helpers;

namespace R10.Web.Areas
{
    public class AutoMapperPatClearanceProfileConfig : Profile
    {
        public AutoMapperPatClearanceProfileConfig()
        {
            // clearance
            CreateMap<PacClearance, PacClearanceDetailViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(c => c.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(c => c.Client.ClientName))
                .ForMember(vm => vm.AttorneyCode, domain => domain.MapFrom(c => c.Attorney.AttorneyCode))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(c => c.Attorney.AttorneyName))
                .ForMember(vm => vm.IsActive, domain => domain.MapFrom(c => c.PacClearanceStatus.ActiveSwitch));

            CreateMap<PacClearanceDetailViewModel, PacClearance>()
                .ForMember(t => t.Client, opt => opt.Ignore())
                .ForMember(t => t.Attorney, opt => opt.Ignore())
                .ForMember(i => i.Keywords, opt => opt.Ignore());
                //.ForMember(t => t.Images, opt => opt.Ignore());

            CreateMap<PacClearance, PacClearanceSearchResultViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(c => c.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(c => c.Client.ClientName));

            CreateMap<PacKeyword, KeywordViewModel>()
              .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.PacId));
            CreateMap<KeywordViewModel, PacKeyword>()
                .ForMember(domain => domain.PacId, vm => vm.MapFrom(v => v.ParentId))
                .ForMember(domain => domain.Clearance, opt => opt.Ignore());

            // inventors
            CreateMap<PacInventor, ClearanceInventorViewModel>()
               .ForMember(vm => vm.InventorDetail, domain => domain.MapFrom(m => m.PatInventor))               
               .ForMember(vm => vm.OldInventorID, domain => domain.MapFrom(m => m.PatInventor.InventorID));

            CreateMap<PatInventor, PacInventorListViewModel>()
               .ForMember(vm => vm.Email, domain => domain.MapFrom(m => m.EMail));

            CreateMap<ClearanceInventorViewModel, PacInventor>()
                .ForMember(domain => domain.InventorID, vm => vm.MapFrom(v => v.InventorDetail.InventorID))
                .ForMember(domain => domain.PatInventor, opt => opt.Ignore());

            // questionnaire
            CreateMap<PacQuestion, PacQuestionViewModel>()
                .ForMember(vm => vm.Answer, domain => domain.MapFrom(q => q.Answer ?? ""))
                .ForMember(vm => vm.QuestionGuide, domain => domain.MapFrom(q => q.PacQuestionGuide.Question))
                .ForMember(vm => vm.AnswerType, domain => domain.MapFrom(q => q.PacQuestionGuide.AnswerType))
                .ForMember(vm => vm.RequiredOnSubmission, domain => domain.MapFrom(q => q.PacQuestionGuide.RequiredOnSubmission))
                .ForMember(vm => vm.Placeholder, domain => domain.MapFrom(q => q.PacQuestionGuide.Placeholder ?? ""));
            CreateMap<PacQuestionViewModel, PacQuestion>()
                .ForMember(q => q.PacQuestionGuide, opt => opt.Ignore())
                .ForMember(q => q.Clearance, opt => opt.Ignore());            

            // image
            //CreateMap<PacImage, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.PatClearance))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.PatClearance))
            //    .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(c => c.FileHandler.UserFileName))
            //    .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(c => c.ImageType.ImageTypeName))
            //    .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(c => Helpers.ImageHelper.GetThumbnailIcon(c)));
            //CreateMap<ImageViewModel, PacImage>()
            //    .ForMember(i => i.Clearance, opt => opt.Ignore());
            
            // workflow
            CreateMap<PacWorkflow, PacWorkflowSearchViewModel>();
            CreateMap<PacWorkflow, PacWorkflowDetailViewModel>()
                .ForMember(sm => sm.WorkflowActions, opt => opt.Ignore());

            CreateMap<PacWorkflowAction, PacWorkflowActionViewModel>();
            CreateMap<PacWorkflowActionViewModel, PacWorkflowAction>()
                .ForMember(sm => sm.Workflow, opt => opt.Ignore());


            // clearance review
            CreateMap<PacClearance, PacReviewSearchResultViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(c => c.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(c => c.Client.ClientName))
                .ForMember(vm => vm.Keywords, domain => domain.MapFrom(c => string.Join("; ", c.Keywords.Select(kw => kw.Keyword))));
        }

    }


}