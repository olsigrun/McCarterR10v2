using AutoMapper;
using R10.Core.Entities;
using R10.Core.Entities.Clearance;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Clearance.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core;
using R10.Web.Api.Models;
using R10.Web.Helpers;

namespace R10.Web.Areas
{
    public class AutoMapperClearanceProfileConfig : Profile
    {
        public AutoMapperClearanceProfileConfig()
        {
            // clearance
            CreateMap<TmcClearance, TmcClearanceDetailViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(c => c.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(c => c.Client.ClientName))
                .ForMember(vm => vm.AttorneyCode, domain => domain.MapFrom(c => c.Attorney.AttorneyCode))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(c => c.Attorney.AttorneyName))
                .ForMember(vm => vm.IsActive, domain => domain.MapFrom(c => c.TmcClearanceStatus.ActiveSwitch));

            CreateMap<TmcClearanceDetailViewModel, TmcClearance>()
                .ForMember(t => t.Client, opt => opt.Ignore())
                .ForMember(t => t.Attorney, opt => opt.Ignore())
                //.ForMember(t => t.Images, opt => opt.Ignore())
                .ForMember(i => i.RelatedTrademarks, opt => opt.Ignore());

            CreateMap<TmcClearance, TmcClearanceSearchResultViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(c => c.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(c => c.Client.ClientName))
                .ForMember(vm => vm.TrademarkTagline, domain => domain.MapFrom(c => c.TmcQuestions.Any(q => q.TmcQuestionGuide.TmcQuestionGroup.OrderOfEntry == 1 
                                                                                                        && q.TmcQuestionGuide.OrderOfEntry == 1) ?
                                            c.TmcQuestions.Where(q => q.TmcQuestionGuide.TmcQuestionGroup.OrderOfEntry == 1 && q.TmcQuestionGuide.OrderOfEntry == 1).Select(q => q.Answer ?? "").FirstOrDefault() : ""
                                        ));

            // questionnaire
            CreateMap<TmcQuestion, TmcQuestionViewModel>()
                .ForMember(vm => vm.Answer, domain => domain.MapFrom(q => q.Answer ?? ""))
                .ForMember(vm => vm.QuestionGuide, domain => domain.MapFrom(q => q.TmcQuestionGuide.Question))
                .ForMember(vm => vm.AnswerType, domain => domain.MapFrom(q => q.TmcQuestionGuide.AnswerType))
                .ForMember(vm => vm.RequiredOnSubmission, domain => domain.MapFrom(q => q.TmcQuestionGuide.RequiredOnSubmission))
                .ForMember(vm => vm.Placeholder, domain => domain.MapFrom(q => q.TmcQuestionGuide.Placeholder ?? ""));
            CreateMap<TmcQuestionViewModel, TmcQuestion>()
                .ForMember(q => q.TmcQuestionGuide, opt => opt.Ignore())
                .ForMember(q => q.Clearance, opt => opt.Ignore());

            // keyword
            CreateMap<TmcKeyword, KeywordViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.TmcId));
            CreateMap<KeywordViewModel, TmcKeyword>()
                .ForMember(domain => domain.TmcId, vm => vm.MapFrom(v => v.ParentId))
                .ForMember(domain => domain.Clearance, opt => opt.Ignore());

            // list item
            CreateMap<TmcList, ClearanceListItemViewModel>();
            CreateMap<ClearanceListItemViewModel, TmcList>()
                 .ForMember(vm => vm.Clearance, opt => opt.Ignore());

            // image
            //CreateMap<TmcImage, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.Clearance))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.Clearance))
            //    .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(c => c.FileHandler.UserFileName))
            //    .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(c => c.ImageType.ImageTypeName))
            //    .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(c => Helpers.ImageHelper.GetThumbnailIcon(c)));
            //CreateMap<ImageViewModel, TmcImage>()
            //    .ForMember(i => i.Clearance, opt => opt.Ignore());

            // related trademark
            CreateMap<TmcRelatedTrademark, RelatedTrademarkViewModel>()
                .ForMember(vm => vm.RelatedCaseNumber, domain => domain.MapFrom(i => i.ClearanceTrademark.CaseNumber))
                .ForMember(vm => vm.TrademarkStatus, domain => domain.MapFrom(i => i.ClearanceTrademark.TrademarkStatus))
                .ForMember(vm => vm.TrademarkStatusDate, domain => domain.MapFrom(i => i.ClearanceTrademark.TrademarkStatusDate))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(i => i.ClearanceTrademark.Client.ClientCode))
                .ForMember(vm => vm.TrademarkName, domain => domain.MapFrom(i => i.ClearanceTrademark.TrademarkName));
            CreateMap<RelatedTrademarkViewModel, TmcRelatedTrademark>();

            // workflow
            CreateMap<TmcWorkflow, TmcWorkflowSearchViewModel>();
            CreateMap<TmcWorkflow, TmcWorkflowDetailViewModel>()
                .ForMember(sm => sm.WorkflowActions, opt => opt.Ignore());

            CreateMap<TmcWorkflowAction, TmcWorkflowActionViewModel>();
            CreateMap<TmcWorkflowActionViewModel, TmcWorkflowAction>()
                .ForMember(sm => sm.Workflow, opt => opt.Ignore());


            // clearance review
            CreateMap<TmcClearance, TmcReviewSearchResultViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(c => c.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(c => c.Client.ClientName))
                .ForMember(vm => vm.MarkName, domain => domain.MapFrom(c =>
                                        c.TmcQuestions.Any(q => q.TmcQuestionGuide.TmcQuestionGroup.OrderOfEntry == 1 && q.TmcQuestionGuide.OrderOfEntry == 1) ?
                                            c.TmcQuestions.Where(q => q.TmcQuestionGuide.TmcQuestionGroup.OrderOfEntry == 1 && q.TmcQuestionGuide.OrderOfEntry == 1).Select(q => q.Answer).FirstOrDefault() :
                                            ""
                                        ));            
        }

    }


}