using AutoMapper;
using R10.Core;
using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Web.Api.Models;
using R10.Web.Areas.GeneralMatter.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas
{
    public class AutoMapperGeneralMatterProfileConfig : Profile
    {
        public AutoMapperGeneralMatterProfileConfig()
        {
            CreateMap<GMMatter, GMMatterSearchResultViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(gm => gm.Client.ClientCode))
            .ForMember(vm => vm.Countries, domain => domain.MapFrom(t => String.Join(", ", t.Countries.OrderBy(o => o.Country).Select(o => $"{o.Country}"))));

            CreateMap<GMMatter, GMMatterSearchResultExportViewModel>()
             .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(gm => gm.Client.ClientCode))
             .ForMember(vm => vm.ClientName, domain => domain.MapFrom(gm => gm.Client.ClientName))
             .ForMember(vm => vm.AgentName, domain => domain.MapFrom(gm => gm.Agent.AgentName))
             .ForMember(vm => vm.AllCountries, domain => domain.MapFrom(gm => gm.Countries.Select(c => c.Country).ToList()))
             .ForMember(vm => vm.AllAttorneys, domain => domain.MapFrom(gm => gm.Attorneys.Select(a => a.Attorney.AttorneyName).ToList()))
             .ForMember(vm => vm.ActionDues, domain => domain.MapFrom(gm => gm.ActionsDue.Where(gm => gm.DueDates.Any(dd => dd.DateTaken == null && dd.Indicator != "Reminder" && dd.DueDate >= DateTime.Now.Date))
               .SelectMany(gm => gm.DueDates, (parent, child) => new ActionDueExportViewModel { ActionType = parent.ActionType, ActionDue = child.ActionDue, DateTaken = child.DateTaken, DueDate = child.DueDate, Indicator = child.Indicator }).ToList()));
            CreateMap<GMMatterSearchResultExportViewModel, GMMatterSearchResultExportOutputViewModel>();

            CreateMap<GMMatter, GMMatterDetailViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(gm => gm.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(gm => gm.Client.ClientName))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(gm => gm.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(gm => gm.Agent.AgentName))
                .ForMember(vm => vm.IsActive, domain => domain.MapFrom(gm => gm.GMMatterStatus.ActiveSwitch))
                .ForMember(vm => vm.ParentCase, domain => domain.MapFrom(gm => (gm.ParentMatId ?? 0) == 0 ? "" : $"{gm.ParentCase.CaseNumber}/{gm.ParentCase.SubCase}/{gm.ParentCase.MatterType}"));

            CreateMap<GMMatterDetailViewModel, GMMatter>()
                .ForMember(m => m.Client, opt => opt.Ignore())
                .ForMember(m => m.Agent, opt => opt.Ignore())
                .ForMember(m => m.GMMatterType, opt => opt.Ignore())
                .ForMember(m => m.GMMatterStatus, opt => opt.Ignore())
                .ForMember(m => m.Attorneys, opt => opt.Ignore())
                .ForMember(m => m.Countries, opt => opt.Ignore())
                .ForMember(m => m.Patents, opt => opt.Ignore())
                .ForMember(m => m.OtherParties, opt => opt.Ignore());

            CreateMap<GMMatterCountry, GMMatterCountryViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(o => o.GMCountry.CountryName))
                .ForMember(vm => vm.GMCountry, opt => opt.Ignore())
                .ForMember(vm => vm.GMMatter, opt => opt.Ignore());
            CreateMap<GMMatterCountryViewModel, GMMatterCountry>()
                 .ForMember(m => m.GMCountry, opt => opt.Ignore())
                 .ForMember(m => m.GMMatter, opt => opt.Ignore());

            CreateMap<GMMatterAttorney, GMMatterAttorneyViewModel>();
                //.ForMember(vm => vm.AttorneyCode, domain => domain.MapFrom(o => o.Attorney.AttorneyCode))
                //.ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(o => o.Attorney.AttorneyName));
            CreateMap<GMMatterAttorneyViewModel, GMMatterAttorney>()
                 .ForMember(m => m.Attorney, opt => opt.Ignore())
                 .ForMember(m => m.GMMatter, opt => opt.Ignore());

            CreateMap<GMMatterOtherParty, GMMatterOtherPartyViewModel>()
                .ForMember(vm => vm.ContactPerson, domain => domain.MapFrom(o => o.GMOtherParty.ContactPerson))
                 .ForMember(m => m.GMOtherParty, opt => opt.Ignore())
                 .ForMember(m => m.GMOtherPartyType, opt => opt.Ignore())
                 .ForMember(m => m.GMMatter, opt => opt.Ignore());
            CreateMap<GMMatterOtherPartyViewModel, GMMatterOtherParty>()
                 .ForMember(m => m.GMOtherParty, opt => opt.Ignore())
                 .ForMember(m => m.GMOtherPartyType, opt => opt.Ignore())
                 .ForMember(m => m.GMMatter, opt => opt.Ignore());

            CreateMap<GMMatterKeyword, KeywordViewModel>()
               .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.MatId));
            CreateMap<KeywordViewModel, GMMatterKeyword>()
                .ForMember(domain => domain.MatId, vm => vm.MapFrom(v => v.ParentId))
                .ForMember(domain => domain.GMMatter, opt => opt.Ignore());

            CreateMap<GMOtherParty, GMOtherPartyViewModel>()
                 .ForMember(vm => vm.CountryName, domain => domain.MapFrom(c => c.AddressCountry.CountryName))
                 .ForMember(vm => vm.POCountryName, domain => domain.MapFrom(c => c.POAddressCountry.CountryName));

            CreateMap<GMAreaCountry, CountryAreaViewModel>()
                //.ForMember(vm => vm.Area, domain => domain.MapFrom(d => new AreaLookupViewModel { AreaID = d.AreaID, Area = d.GMArea.Area, Description = d.GMArea.Description }))
                .ForMember(vm => vm.Area, domain => domain.MapFrom(d => d.GMArea.Area))
                .ForMember(vm => vm.AreaDescription, domain => domain.MapFrom(d => d.GMArea.Description))
                .ForMember(vm => vm.CountryLookup, domain => domain.MapFrom(d => new CountryLookupViewModel { CountryID = d.GMCountry.CountryID, Country = d.Country, CountryName = d.GMCountry.CountryName }));

            CreateMap<CountryAreaViewModel, GMAreaCountry>()
                //.ForMember(domain => domain.AreaID, vm => vm.MapFrom(v => v.Area.AreaID))
                .ForMember(domain => domain.GMArea, opt => opt.Ignore())
                .ForMember(domain => domain.GMCountry, opt => opt.Ignore());

            CreateMap<GMActionType, ActionTypeSearchResultViewModel>();
            CreateMap<GMActionType, ActionTypeViewModel>()
                  .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.GMCountry.CountryName))
                  .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(d => d.Responsible.AttorneyCode))
                  .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(d => d.Responsible.AttorneyName));

            CreateMap<GMActionType, ActionDueRetroParam>()
                .ForMember(vm => vm.ActionTypeID, domain => domain.MapFrom(d => d.ActionTypeID));
            CreateMap<GMActionParameter, ActionDueRetroParam>()
                .ForMember(vm => vm.ActionTypeID, domain => domain.MapFrom(d => d.ActionTypeID))
                .ForMember(vm => vm.ActParamId, domain => domain.MapFrom(d => d.ActParamId))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.ActionDue))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.ActionType.ActionType))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.ActionType.Country));

            // images
            //CreateMap<GMMatterImage, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.GeneralMatter))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.GeneralMatter))
            //    .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(d => d.FileHandler.UserFileName))
            //    .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(d => d.ImageType.ImageTypeName))
            //    .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(d => Helpers.ImageHelper.GetThumbnailIcon(d)));

            //CreateMap<GMMatterImageAct, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.Action))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.Action))
            //    .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(d => d.FileHandler.UserFileName))
            //    .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(d => d.ImageType.ImageTypeName))
            //    .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(d => Helpers.ImageHelper.GetThumbnailIcon(d)));

            //CreateMap<GMMatterImageCost, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.CostTracking))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.CostTracking))
            //    .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(d => d.FileHandler.UserFileName))
            //    .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(d => d.ImageType.ImageTypeName))
            //    .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(d => Helpers.ImageHelper.GetThumbnailIcon(d)));

            //CreateMap<ImageViewModel, GMMatterImage>()
            //    .ForMember(g => g.GMMatter, opt => opt.Ignore());

            //CreateMap<ImageViewModel, GMMatterImageAct>()
            //   .ForMember(i => i.GMActionDue, opt => opt.Ignore());

            //CreateMap<ImageViewModel, GMMatterImageCost>()
            // .ForMember(i => i.GMCostTrack, opt => opt.Ignore());

            //cost tracking
            CreateMap<GMCostTrack, GMCostTrackingSearchResultViewModel>();
            CreateMap<GMCostTrack, GMCostTrackingDetailViewModel>()
            .ForMember(vm => vm.MatterType, domain => domain.MapFrom(ct => ct.GMMatter.MatterType))
            .ForMember(vm => vm.MatterStatus, domain => domain.MapFrom(ct => ct.GMMatter.MatterStatus))
            .ForMember(vm => vm.MatterTitle, domain => domain.MapFrom(ct => ct.GMMatter.MatterTitle))
            .ForMember(vm => vm.EffectiveOpenDate, domain => domain.MapFrom(ct => ct.GMMatter.EffectiveOpenDate))
            .ForMember(vm => vm.TerminationEndDate, domain => domain.MapFrom(ct => ct.GMMatter.TerminationEndDate))
            .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(ct => ct.Agent.AgentCode))
            .ForMember(vm => vm.AgentName, domain => domain.MapFrom(ct => ct.Agent.AgentName))
            .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(ct => ct.GMMatter.RespOffice))
            .ForMember(vm => vm.BillingAttorneyCode, domain => domain.MapFrom(ct => ct.BillingAttorney.AttorneyCode))
            .ForMember(vm => vm.BillingAttorneyName, domain => domain.MapFrom(ct => ct.BillingAttorney.AttorneyName))
            //.ForMember(vm => vm.BillingUserName, domain => domain.MapFrom(ct => ct.CPiUser.FullName))
            ;

            CreateMap<GMCostTrackingDetailViewModel, GMCostTrack>()
                .ForMember(ct => ct.GMMatter, opt => opt.Ignore())
                .ForMember(ct => ct.Agent, opt => opt.Ignore())
                .ForMember(ct => ct.GMCostType, opt => opt.Ignore())
                .ForMember(ct => ct.GMCurrencyType, opt => opt.Ignore())
                .ForMember(ct => ct.BillingAttorney, opt => opt.Ignore());

            CreateMap<GMMatter, GMCostTrackingMatterInfoViewModel>()
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(ct => ct.Agent.AgentName))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(ct => ct.Agent.AgentCode));

            //actions due
            CreateMap<GMActionDue, GMActionDueSearchResultViewModel>()
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDates.OrderBy(dd => dd.DueDate).FirstOrDefault().DueDate))
                .ForMember(vm => vm.MatterStatus, domain => domain.MapFrom(ad => ad.GMMatter.MatterStatus));

            CreateMap<GMActionDue, GMActionDueDetailViewModel>()
                .ForMember(vm => vm.MatterType, domain => domain.MapFrom(ad => ad.GMMatter.MatterType))
                .ForMember(vm => vm.MatterStatus, domain => domain.MapFrom(ad => ad.GMMatter.MatterStatus))
                .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(ad => ad.Responsible.AttorneyCode))
                .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(ad => ad.Responsible.AttorneyName))
                .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(ad => ad.GMMatter.RespOffice));

            CreateMap<GMActionDueDetailViewModel, GMActionDue>()
                .ForMember(ad => ad.GMMatter, opt => opt.Ignore())
                .ForMember(ad => ad.Responsible, opt => opt.Ignore());

            CreateMap<GMDueDate, ActionDueViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.GMActionDue.MatId))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.GMActionDue.ActionType))
                .ForMember(vm => vm.ResponsibleID, domain => domain.MapFrom(d => d.GMActionDue.ResponsibleID))
                .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(d => d.GMActionDue.Responsible.AttorneyCode))
                .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(d => d.GMActionDue.Responsible.AttorneyName))
                .ForMember(vm => vm.DueDateAttorneyCode, domain => domain.MapFrom(d => d.DueDateAttorney.AttorneyCode))
                .ForMember(vm => vm.DueDateAttorneyName, domain => domain.MapFrom(d => d.DueDateAttorney == null ? "" : d.DueDateAttorney.AttorneyName))
                .ForMember(vm => vm.ComputerGenerated, domain => domain.MapFrom(d => d.GMActionDue.ComputerGenerated))
                .ForMember(vm => vm.DeDocketId, domain => domain.MapFrom(d => d.DeDocketOutstanding.DeDocketId))
                .ForMember(vm => vm.Instruction, domain => domain.MapFrom(d => d.DeDocketOutstanding.Instruction))
                .ForMember(vm => vm.OldInstruction, domain => domain.MapFrom(d => d.DeDocketOutstanding.Instruction))
                .ForMember(vm => vm.DeDocketRemarks, domain => domain.MapFrom(d => d.DeDocketOutstanding.DeDocketRemarks))
                .ForMember(vm => vm.InstructedBy, domain => domain.MapFrom(d => d.DeDocketOutstanding.InstructedBy))
                .ForMember(vm => vm.InstructionDate, domain => domain.MapFrom(d => d.DeDocketOutstanding.InstructionDate))
                .ForMember(vm => vm.InstructionCompleted, domain => domain.MapFrom(d => d.DeDocketOutstanding != null ? d.DeDocketOutstanding.InstructionCompleted : false))
                .ForMember(vm => vm.DeDocketCreatedBy, domain => domain.MapFrom(d => d.DeDocketOutstanding.CreatedBy))
                .ForMember(vm => vm.DeDocketDateCreated, domain => domain.MapFrom(d => d.DeDocketOutstanding.DateCreated))
                .ForMember(vm => vm.FileId, domain => domain.MapFrom(d => d.DeDocketOutstanding.FileId))
                .ForMember(vm => vm.DocFile, domain => domain.MapFrom(d => d.DeDocketOutstanding.DocFile))
                .ForMember(vm => vm.CaseInfo, domain => domain.MapFrom(d => "(" + (d.GMActionDue.GMMatter.CaseNumber ?? "") + (String.IsNullOrEmpty(d.GMActionDue.GMMatter.SubCase) ? "" : ", " + d.GMActionDue.GMMatter.SubCase) + ")"))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => d.GMActionDue.GMMatter.MatterTitle))
                .ForMember(vm => vm.HasDeDocketInstruction, domain => domain.MapFrom(d => d.DueDateDeDockets.Any()));

            CreateMap<ActionDueViewModel, GMDueDate>()
                .ForMember(d => d.GMActionDue, opt => opt.Ignore())
                .ForMember(d => d.GMIndicator, opt => opt.Ignore())
                .ForMember(d => d.DueDateAttorney, opt => opt.Ignore())
                .ForMember(d => d.DeDocketOutstanding, opt => opt.MapFrom(vm => new GMDueDateDeDocketOutstanding
                  {
                      DeDocketId = vm.DeDocketId ?? 0,
                      DDId = vm.DDId,
                      Instruction = vm.Instruction,
                      OldInstruction = vm.OldInstruction,
                      DeDocketRemarks = vm.DeDocketRemarks,
                      InstructionCompleted = vm.InstructionCompleted ?? false,
                      InstructedBy = vm.InstructedBy,
                      InstructionDate = vm.InstructionDate,
                      CreatedBy = vm.DeDocketCreatedBy,
                      DateCreated = vm.DateCreated,
                      FileId = vm.FileId,
                      DocFile = vm.DocFile
                }));

            CreateMap<GMDueDateDelegation, DueDateDelegationViewModelDetail>();
            CreateMap<GMDueDate, DueDateDelegationViewModel>()
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDate))
                .ForMember(vm => vm.Indicator, domain => domain.MapFrom(d => d.GMIndicator.Indicator))
                .ForMember(vm => vm.DueDateAttorney, domain => domain.MapFrom(d => d.DueDateAttorney.AttorneyName))
                .ForMember(vm => vm.Remarks, domain => domain.MapFrom(d => d.Remarks));
            CreateMap<GMActionDue, DueDateDelegationViewModel>()
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.ActionType))
                .ForMember(vm => vm.BaseDate, domain => domain.MapFrom(d => d.BaseDate))
                .ForMember(vm => vm.ResponsibleAttorney, domain => domain.MapFrom(d => d.Responsible != null ? d.Responsible.AttorneyName : ""))
                .ForMember(vm => vm.Remarks, domain => domain.MapFrom(d => d.Remarks));


            CreateMap<GMProduct, ProductViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.MatId))
                .ForMember(vm => vm.ProductName, domain => domain.MapFrom(m => m.Product.ProductName));

            CreateMap<ProductViewModel, GMProduct>()
               .ForMember(m => m.MatId, domain => domain.MapFrom(vm => vm.ParentId));

            CreateMap<GMMatterAttorney, GMMatterAttorneyViewModel>()
                  .ForMember(m => m.Attorney, domain => domain.MapFrom(vm => new AttorneyListViewModel {AttorneyID=vm.AttorneyID,AttorneyCode=vm.Attorney.AttorneyCode,AttorneyName=vm.Attorney.AttorneyName }));
            CreateMap<GMMatterOtherPartyPatent, GMMatterOtherPartyPatentViewModel>();
            CreateMap<GMMatterOtherPartyTrademark, GMMatterOtherPartyTrademarkViewModel>();
            
            CreateMap<GMWorkflow, GMWorkflowSearchViewModel>()
                .ForMember(vm => vm.ScreenName, domain => domain.MapFrom(m => m.SystemScreen.ScreenName));

            CreateMap<GMWorkflowAction, GMWorkflowActionViewModel>();
            CreateMap<GMWorkflow, GMWorkflowDetailViewModel>()
                .ForMember(vm => vm.ScreenName, domain => domain.MapFrom(m => m.SystemScreen.ScreenName));

            CreateMap<GMMatter, GMActionDueMatterInfoViewModel>();
            CreateMap<GMActionDueMatterInfoViewModel, GMActionDueDetailViewModel>();
            CreateMap<GMCostTrackingMatterInfoViewModel, GMCostTrackingDetailViewModel>();

            CreateMap<GMActionDueMatterInfoViewModel, CountryLookupViewModel>();
            CreateMap<GMCostTrackingMatterInfoViewModel, CountryLookupViewModel>();
            CreateMap<GMBudgetManagement, GMBudgetManagementViewModel>();
            CreateMap<GMBudgetManagementViewModel, GMBudgetManagement>()
                .ForMember(vm => vm.GMCostType, opt => opt.Ignore())
                .ForMember(vm => vm.GMCountry, opt => opt.Ignore());
            CreateMap<DueDateDeDocket, GMDueDateDeDocket>();

            //General Matter Web Api
            CreateMap<GMMatter, MatterData>();
            
            CreateMap<ExtendDueDateViewModel, GMDueDateExtension>();
        }
    }
}
