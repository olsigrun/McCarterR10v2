using AutoMapper;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Areas.Trademark.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core;
using R10.Web.Api.Models;
using R10.Web.Helpers;
using R10.Web.Extensions;
using R10.Web.Services;

namespace R10.Web.Areas
{
    public class AutoMapperTrademarkProfileConfig : Profile
    {
        public AutoMapperTrademarkProfileConfig()
        {
            CreateMap<TmkTrademarkClass, TmkTrademarkClassViewModel>();
            //    .ForMember(vm => vm.ClassDesc, domain => domain.MapFrom(c => c.TmkStandardGood.Class + " " + c.TmkStandardGood.ClassType));

            CreateMap<TmkTrademarkClassViewModel, TmkTrademarkClass>()
                .ForMember(c => c.TmkTrademark, opt => opt.Ignore())
                .ForMember(c => c.TmkStandardGood, opt => opt.Ignore())
                .ForMember(c => c.ClassId, vm => vm.MapFrom(c => c.TmkStandardGood.ClassId));

            CreateMap<TmkStandardGood, TmkStandardGoodListViewModel>()
                .ForMember(vm => vm.ClassDesc, domain => domain.MapFrom(c => c.Class + " " + c.ClassType));


            CreateMap<TmkTrademark, TmkTrademarkDetailViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(t => t.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(t => t.Client.ClientName))
                .ForMember(vm => vm.ClientContact, domain => domain.MapFrom(t => t.Client.ClientContacts.FirstOrDefault(c => c.Default).Contact.ContactName))
                .ForMember(vm => vm.OwnerID, domain => domain.MapFrom(t => t.Owners.FirstOrDefault().Owner.OwnerID))
                .ForMember(vm => vm.OwnerCode, domain => domain.MapFrom(t => t.Owners.FirstOrDefault().Owner.OwnerCode))
                .ForMember(vm => vm.OwnerName, domain => domain.MapFrom(t => t.Owners.FirstOrDefault().Owner.OwnerName))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(t => t.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(t => t.Agent.AgentName))
                .ForMember(vm => vm.Attorney1Code, domain => domain.MapFrom(t => t.Attorney1.AttorneyCode))
                .ForMember(vm => vm.Attorney2Code, domain => domain.MapFrom(t => t.Attorney2.AttorneyCode))
                .ForMember(vm => vm.Attorney3Code, domain => domain.MapFrom(t => t.Attorney3.AttorneyCode))
                .ForMember(vm => vm.Attorney4Code, domain => domain.MapFrom(t => t.Attorney4.AttorneyCode))
                .ForMember(vm => vm.Attorney5Code, domain => domain.MapFrom(t => t.Attorney5.AttorneyCode))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(t => t.TmkCountry.CountryName))
                .ForMember(vm => vm.LockRecord, domain => domain.MapFrom(t => t.TmkCaseType.LockTmkRecord))
                .ForMember(vm => vm.IsActive, domain => domain.MapFrom(t => t.TmkTrademarkStatus.ActiveSwitch))

                // below very costly, pulls all fields in the parent, even if Automapper.ProjectTo is used
                //.ForMember(vm => vm.ParentCase, domain => domain.MapFrom(t => t.ParentTmkId == null || t.ParentTmkId == 0 ? "" :
                //   (t.ParentTrademark.CaseNumber + "/" + t.ParentTrademark.Country +
                //   (t.ParentTrademark.SubCase.Length == 0 ? "" : "/" + t.ParentTrademark.SubCase) +
                //   "/" + t.ParentTrademark.CaseType)))
                //.ForMember(vm => vm.ImageFile, domain => domain.MapFrom(t => t.Images.FirstOrDefault(i => i.IsDefault).ImageFile));
                .ForMember(vm => vm.IsIntentToUse, domain => domain.MapFrom(t => t.IntentToUse))
                .ForMember(vm => vm.TrademarkClasses, domain => domain.MapFrom(t => t.TrademarkClasses.Select(c => new GoodsExportViewModel { Class = c.TmkStandardGood.Class, ClassType = c.TmkStandardGood.ClassType }).ToList()));

            CreateMap<TmkTrademarkDetailViewModel, TmkTrademark>()
                .ForMember(t => t.IntentToUse, domain => domain.MapFrom(vm => vm.IsIntentToUse))
                .ForMember(t => t.TmkCountry, opt => opt.Ignore())
                .ForMember(t => t.Client, opt => opt.Ignore())
                .ForMember(t => t.Owners, opt => opt.Ignore())
                .ForMember(t => t.Agent, opt => opt.Ignore())
                .ForMember(t => t.Attorney1, opt => opt.Ignore())
                .ForMember(t => t.Attorney2, opt => opt.Ignore())
                .ForMember(t => t.Attorney3, opt => opt.Ignore())
                .ForMember(t => t.Attorney4, opt => opt.Ignore())
                .ForMember(t => t.Attorney5, opt => opt.Ignore())
                .ForMember(t => t.TrademarkClasses, opt => opt.Ignore())
                .ForMember(t => t.AssignmentsHistory, opt => opt.Ignore())
                .ForMember(t => t.Keywords, opt => opt.Ignore())
                .ForMember(t => t.ActionDues, opt => opt.Ignore())
                .ForMember(t => t.CostTrackings, opt => opt.Ignore())
                .ForMember(t => t.Licensees, opt => opt.Ignore());

            CreateMap<TmkTrademark, TmkTrademarkSearchResultViewModel>()
                     .ForMember(vm => vm.ImageFile, domain => domain.MapFrom(t => t.Images.FirstOrDefault(i => (bool)i.IsDefault).DocFileName))
                     .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(t => t.Images.FirstOrDefault(i => (bool)i.IsDefault).ThumbFileName));
            CreateMap<TmkTrademark, TmkTrademarkSearchResultSharePointViewModel>()
                .ForMember(vm => vm.SharePointRecKey, domain => domain.MapFrom(t => SharePointViewModelService.BuildRecKey(t.CaseNumber, t.Country, t.SubCase)))
                .ForMember(vm => vm.ThumbnailFile, opt => opt.MapFrom(src => "x"));

            CreateMap<TmkTrademark, TmkTrademarkSearchResultExportViewModel>()
                            .ForMember(vm => vm.ClientName, domain => domain.MapFrom(t => t.Client.ClientName))
                            .ForMember(vm => vm.AgentName, domain => domain.MapFrom(t => t.Agent.AgentName))
                            .ForMember(vm => vm.Owners, domain => domain.MapFrom(t => t.Owners.OrderBy(o => o.OrderOfEntry).Select(o => o.Owner.OwnerName).ToList()))
                            .ForMember(vm => vm.Attorney1Name, domain => domain.MapFrom(t => t.Attorney1.AttorneyName))
                            .ForMember(vm => vm.Attorney2Name, domain => domain.MapFrom(t => t.Attorney2.AttorneyName))
                            .ForMember(vm => vm.Attorney3Name, domain => domain.MapFrom(t => t.Attorney3.AttorneyName))
                            .ForMember(vm => vm.Attorney4Name, domain => domain.MapFrom(t => t.Attorney4.AttorneyName))
                            .ForMember(vm => vm.Attorney5Name, domain => domain.MapFrom(t => t.Attorney5.AttorneyName))
                            .ForMember(vm => vm.TrademarkClasses, domain => domain.MapFrom(t => t.TrademarkClasses.Select(c => new GoodsExportViewModel { Class = c.TmkStandardGood.Class, ClassType = c.TmkStandardGood.ClassType, Goods = c.Goods }).ToList()))
                            .ForMember(vm => vm.ActionDues, domain => domain.MapFrom(t => t.ActionDues.Where(t => t.DueDates.Any(dd => dd.DateTaken == null && dd.Indicator != "Reminder" && dd.DueDate >= DateTime.Now.Date))
                              .SelectMany(t => t.DueDates, (parent, child) => new ActionDueExportViewModel { ActionType = parent.ActionType, ActionDue = child.ActionDue, DateTaken = child.DateTaken, DueDate = child.DueDate, Indicator = child.Indicator }).ToList()))
                            .ForMember(vm => vm.ImageFile, domain => domain.MapFrom(t => t.Images.FirstOrDefault(i => (bool)i.IsDefault).DocFileName))
                            .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(t => t.Images.FirstOrDefault(i => (bool)i.IsDefault).ThumbFileName));

            CreateMap<TmkTrademarkSearchResultExportViewModel, TmkTrademarkSearchResultExportOutputViewModel>();


            CreateMap<TmkAreaCountry, CountryAreaViewModel>()
                //.ForMember(vm => vm.Area, domain => domain.MapFrom(d => new AreaLookupViewModel { AreaID = d.AreaID, Area = d.Area.Area, Description = d.Area.Description }))
                .ForMember(vm => vm.Area, domain => domain.MapFrom(d => d.Area.Area))
                .ForMember(vm => vm.AreaDescription, domain => domain.MapFrom(d => d.Area.Description))
                .ForMember(vm => vm.CountryLookup, domain => domain.MapFrom(d => new CountryLookupViewModel { CountryID = d.AreaCountry.CountryID, Country = d.Country, CountryName = d.AreaCountry.CountryName }));

            CreateMap<CountryAreaViewModel, TmkAreaCountry>()
                //.ForMember(domain => domain.AreaID, vm => vm.MapFrom(v => v.Area.AreaID))
                .ForMember(domain => domain.Country, vm => vm.MapFrom(v => v.Country))
                .ForMember(domain => domain.Area, opt => opt.Ignore())
                .ForMember(domain => domain.AreaCountry, opt => opt.Ignore());

            CreateMap<TmkActionType, ActionTypeSearchResultViewModel>();
            CreateMap<TmkActionType, ActionTypeViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkCountry.CountryName))
                .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(d => d.Responsible.AttorneyCode))
                .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(d => d.Responsible.AttorneyName));

            CreateMap<TmkActionType, ActionDueRetroParam>()
                .ForMember(vm => vm.ActionTypeID, domain => domain.MapFrom(d => d.ActionTypeID));
            CreateMap<TmkActionParameter, ActionDueRetroParam>()
                .ForMember(vm => vm.ActionTypeID, domain => domain.MapFrom(d => d.ActionTypeID))
                .ForMember(vm => vm.ActParamId, domain => domain.MapFrom(d => d.ActParamId))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.ActionDue))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.ActionType.ActionType))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.ActionType.Country));

            CreateMap<TmkKeyword, KeywordViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.TmkId));
            CreateMap<KeywordViewModel, TmkKeyword>()
                .ForMember(domain => domain.TmkId, vm => vm.MapFrom(v => v.ParentId))
                .ForMember(domain => domain.TmkTrademark, opt => opt.Ignore());

            CreateMap<TmkConflict, TmkConflictDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(ct => ct.TmkCountry.CountryName))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(ct => ct.TmkTrademark.CaseType))
                .ForMember(vm => vm.TrademarkStatus, domain => domain.MapFrom(ct => ct.TmkTrademark.TrademarkStatus))
                .ForMember(vm => vm.TrademarkName, domain => domain.MapFrom(ct => ct.TmkTrademark.TrademarkName))
                .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(ct => ct.TmkTrademark.RespOffice))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(t => t.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(t => t.Agent.AgentName));

            CreateMap<TmkConflictDetailViewModel, TmkConflict>()
                .ForMember(c => c.TmkTrademark, opt => opt.Ignore())
                .ForMember(c => c.TmkConflictStatus, opt => opt.Ignore())
                .ForMember(c => c.TmkCountry, opt => opt.Ignore());

            CreateMap<TmkTrademark, TmkConflictTmkInfoViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(ct => ct.TmkCountry.CountryName));

            // images
            //CreateMap<TmkImage, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.Trademark))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.Trademark))
            //    .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(d => d.FileHandler.UserFileName))
            //    .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(d => d.ImageType.ImageTypeName))
            //    .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(d => Helpers.ImageHelper.GetThumbnailIcon(d)));

            //CreateMap<TmkImageAct, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.Action))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.Action))
            //    .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(d => d.FileHandler.UserFileName))
            //    .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(d => d.ImageType.ImageTypeName))
            //    .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(d => Helpers.ImageHelper.GetThumbnailIcon(d)));

            //CreateMap<TmkImageCost, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.CostTracking))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.CostTracking))
            //   .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(d => d.FileHandler.UserFileName))
            //   .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(d => d.ImageType.ImageTypeName))
            //   .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(d => Helpers.ImageHelper.GetThumbnailIcon(d)));

            //CreateMap<ImageViewModel, TmkImage>()
            //    .ForMember(i => i.TmkTrademark, opt => opt.Ignore())
            //    .ForMember(i => i.FileHandler, opt => opt.Ignore());

            //CreateMap<ImageViewModel, TmkImageCost>()
            //    .ForMember(i => i.TmkCostTrack, opt => opt.Ignore());
            //CreateMap<ImageViewModel, TmkImageAct>()
            //    .ForMember(i => i.TmkActionDue, opt => opt.Ignore());

            CreateMap<TmkCostTrack, TmkCostTrackingSearchResultViewModel>();
            CreateMap<TmkCostTrack, TmkCostTrackingDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(ct => ct.TmkCountry.CountryName))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(ct => ct.TmkTrademark.CaseType))
                .ForMember(vm => vm.TrademarkStatus, domain => domain.MapFrom(ct => ct.TmkTrademark.TrademarkStatus))
                .ForMember(vm => vm.TrademarkName, domain => domain.MapFrom(ct => ct.TmkTrademark.TrademarkName))
                .ForMember(vm => vm.AppNumber, domain => domain.MapFrom(ct => ct.TmkTrademark.AppNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(ct => ct.TmkTrademark.FilDate))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(ct => ct.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(ct => ct.Agent.AgentName))
                .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(ct => ct.TmkTrademark.RespOffice))
                .ForMember(vm => vm.BillingAttorneyCode, domain => domain.MapFrom(ct => ct.BillingAttorney.AttorneyCode))
                .ForMember(vm => vm.BillingAttorneyName, domain => domain.MapFrom(ct => ct.BillingAttorney.AttorneyName))
                //.ForMember(vm => vm.BillingUserName, domain => domain.MapFrom(ct => ct.CPiUser.FullName))
                ;

            CreateMap<TmkCostTrackingDetailViewModel, TmkCostTrack>()
                .ForMember(ct => ct.TmkTrademark, opt => opt.Ignore())
                .ForMember(ct => ct.Agent, opt => opt.Ignore())
                .ForMember(ct => ct.TmkCostType, opt => opt.Ignore())
                .ForMember(ct => ct.TmkCurrencyType, opt => opt.Ignore())
                .ForMember(ct => ct.TmkCountry, opt => opt.Ignore())
                .ForMember(ct => ct.BillingAttorney, opt => opt.Ignore());

            CreateMap<TmkTrademark, TmkCostTrackingTmkInfoViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(ct => ct.TmkCountry.CountryName))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(ct => ct.Agent.AgentName))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(ct => ct.Agent.AgentCode));

            //country law
            CreateMap<TmkCountryLaw, TmkCountryLawSearchViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkCountry.CountryName));

            CreateMap<TmkCountryLaw, TmkCountryLawDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkCountry.CountryName))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(d => d.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(d => d.Agent.AgentName))
                .ForMember(vm => vm.CaseTypeDescription, domain => domain.MapFrom(d => d.TmkCaseType.Description))
                .ForMember(vm => vm.IsCPiAction, domain => domain.MapFrom(d => d.TmkCountryDues.Any(cd => cd.CPIAction)))
                .ForMember(vm => vm.TmkCaseType, opt => opt.Ignore())
                .ForMember(vm => vm.Agent, opt => opt.Ignore())
                .ForMember(vm => vm.TmkCountry, opt => opt.Ignore())
                .ForMember(sm => sm.TmkCountryDues, opt => opt.Ignore());

            CreateMap<TmkCountryDue, CountryLawRetroParam>();

            CreateMap<TmkDesCaseType, TmkDesCaseTypeViewModel>()
                .ForMember(vm => vm.DesCountryName, domain => domain.MapFrom(d => d.ChildCountry.CountryName))
                .ForMember(vm => vm.GenApp, domain => domain.MapFrom(d => d.GenApp ?? false));

            CreateMap<TmkActionDue, TmkActionDueSearchResultViewModel>()
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDates.OrderBy(dd => dd.DueDate).FirstOrDefault().DueDate))
                .ForMember(vm => vm.TrademarkStatus, domain => domain.MapFrom(ad => ad.TmkTrademark.TrademarkStatus));

            CreateMap<TmkActionDue, TmkActionDueDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(ad => ad.TmkCountry.CountryName))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(ad => ad.TmkTrademark.CaseType))
                .ForMember(vm => vm.TrademarkStatus, domain => domain.MapFrom(ad => ad.TmkTrademark.TrademarkStatus))
                .ForMember(vm => vm.AppNumber, domain => domain.MapFrom(ad => ad.TmkTrademark.AppNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(ad => ad.TmkTrademark.FilDate))
                .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(ad => ad.Responsible.AttorneyCode))
                .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(ad => ad.Responsible.AttorneyName))
                .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(ad => ad.TmkTrademark.RespOffice))
                .ForMember(vm => vm.TrademarkName, domain => domain.MapFrom(ad => ad.TmkTrademark.TrademarkName));

            CreateMap<TmkActionDueDetailViewModel, TmkActionDue>()
                .ForMember(ad => ad.TmkTrademark, opt => opt.Ignore())
                .ForMember(ad => ad.Responsible, opt => opt.Ignore())
                .ForMember(ad => ad.TmkCountry, opt => opt.Ignore());

            CreateMap<TmkDueDate, ActionDueViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.TmkActionDue.TmkId))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.TmkActionDue.ActionType))
                .ForMember(vm => vm.ResponsibleID, domain => domain.MapFrom(d => d.TmkActionDue.ResponsibleID))
                .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(d => d.TmkActionDue.Responsible.AttorneyCode))
                .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(d => d.TmkActionDue.Responsible.AttorneyName))
                .ForMember(vm => vm.DueDateAttorneyCode, domain => domain.MapFrom(d => d.DueDateAttorney.AttorneyCode))
                .ForMember(vm => vm.DueDateAttorneyName, domain => domain.MapFrom(d => d.DueDateAttorney == null ? "" : d.DueDateAttorney.AttorneyName))
                .ForMember(vm => vm.ComputerGenerated, domain => domain.MapFrom(d => d.TmkActionDue.ComputerGenerated))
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
                .ForMember(vm => vm.CaseInfo, domain => domain.MapFrom(d => "(" + (d.TmkActionDue.TmkTrademark.CaseNumber ?? "") + ", " + (d.TmkActionDue.TmkTrademark.Country ?? "") + (String.IsNullOrEmpty(d.TmkActionDue.TmkTrademark.SubCase) ? "" : ", " + d.TmkActionDue.TmkTrademark.SubCase) + ")"))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TrademarkName))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.CaseNumber))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.SubCase))
                .ForMember(vm => vm.HasDeDocketInstruction, domain => domain.MapFrom(d => d.DueDateDeDockets.Any()));

            CreateMap<ActionDueViewModel, TmkDueDate>()
                .ForMember(d => d.TmkActionDue, opt => opt.Ignore())
                .ForMember(d => d.TmkIndicator, opt => opt.Ignore())
                .ForMember(d => d.DueDateAttorney, opt => opt.Ignore())
                .ForMember(d => d.DeDocketOutstanding, opt => opt.MapFrom(vm => new TmkDueDateDeDocketOutstanding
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

            CreateMap<TmkDueDateDelegation, DueDateDelegationViewModelDetail>();
            CreateMap<TmkDueDate, DueDateDelegationViewModel>()
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDate))
                .ForMember(vm => vm.Indicator, domain => domain.MapFrom(d => d.TmkIndicator.Indicator))
                .ForMember(vm => vm.DueDateAttorney, domain => domain.MapFrom(d => d.DueDateAttorney.AttorneyName))
                .ForMember(vm => vm.Remarks, domain => domain.MapFrom(d => d.Remarks));
            CreateMap<TmkActionDue, DueDateDelegationViewModel>()
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.ActionType))
                .ForMember(vm => vm.BaseDate, domain => domain.MapFrom(d => d.BaseDate))
                .ForMember(vm => vm.IsOfficeActionDue, domain => domain.MapFrom(d => d.IsOfficeAction))
                .ForMember(vm => vm.ResponsibleAttorney, domain => domain.MapFrom(d => d.Responsible != null ? d.Responsible.AttorneyName : ""))
                .ForMember(vm => vm.Remarks, domain => domain.MapFrom(d => d.Remarks));


            CreateMap<TmkTrademark, TmkActionDueTmkInfoViewModel>()
                    .ForMember(vm => vm.CountryName, domain => domain.MapFrom(ct => ct.TmkCountry.CountryName));

            CreateMap<TmkTrademark, TLActionSearchDetailViewModel>()
            .ForMember(vm => vm.CountryName, domain => domain.MapFrom(tmk => tmk.TmkCountry.CountryName))
            .ForMember(vm => vm.TLTmkId, domain => domain.MapFrom(tmk => tmk.TLSearch.TLTmkId))
            .ForMember(vm => vm.TLAppNo, domain => domain.MapFrom(tmk => tmk.TLSearch.TLAppNo))
            .ForMember(vm => vm.TLFilDate, domain => domain.MapFrom(tmk => tmk.TLSearch.TLFilDate));

            //Trademark Web Api
            CreateMap<TmkTrademark, TrademarkData>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(tmk => tmk.TmkCountry.CountryName))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(tmk => tmk.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(tmk => tmk.Agent.AgentName))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(tmk => tmk.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(tmk => tmk.Client.ClientName))
                .ForMember(vm => vm.Attorney1Code, domain => domain.MapFrom(tmk => tmk.Attorney1.AttorneyCode))
                .ForMember(vm => vm.Attorney2Code, domain => domain.MapFrom(tmk => tmk.Attorney2.AttorneyCode))
                .ForMember(vm => vm.Attorney3Code, domain => domain.MapFrom(tmk => tmk.Attorney3.AttorneyCode))
                .ForMember(vm => vm.Attorney4Code, domain => domain.MapFrom(tmk => tmk.Attorney4.AttorneyCode))
                .ForMember(vm => vm.Attorney5Code, domain => domain.MapFrom(tmk => tmk.Attorney5.AttorneyCode))
                .ForMember(vm => vm.ClassGoods, domain => domain.MapFrom(tmk => tmk.TrademarkClasses
                    .OrderBy(c => c.DateCreated)
                    .Select(c => new TmkClassData()
                    {
                        Class = c.TmkStandardGood.Class,
                        ClassType = c.TmkStandardGood.ClassType,
                        Goods = c.Goods
                    })));

            CreateMap<TmkProduct, ProductViewModel>()
               .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.TmkId))
               .ForMember(vm => vm.ProductName, domain => domain.MapFrom(m => m.Product.ProductName));

            CreateMap<ProductViewModel, TmkProduct>()
               .ForMember(m => m.TmkId, domain => domain.MapFrom(vm => vm.ParentId));

            CreateMap<TmkProduct, ProductLatestTopSaleViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.TmkId))
                .ForMember(vm => vm.ProductName, domain => domain.MapFrom(m => m.Product.ProductName))
                .ForMember(vm => vm.CurrencyType, domain => domain.MapFrom(m => m.Product.ProductLatestTopSale.CurrencyType))
                .ForMember(vm => vm.Yr, domain => domain.MapFrom(m => m.Product.ProductLatestTopSale.Yr))
                .ForMember(vm => vm.Total, domain => domain.MapFrom(m => m.Product.ProductLatestTopSale.Total));

            CreateMap<TmkWorkflow, TmkWorkflowSearchViewModel>()
                .ForMember(vm => vm.ScreenName, domain => domain.MapFrom(m => m.SystemScreen.ScreenName));

            CreateMap<TmkWorkflowAction, TmkWorkflowActionViewModel>();
            CreateMap<TmkWorkflow, TmkWorkflowDetailViewModel>()
              .ForMember(vm => vm.ScreenName, domain => domain.MapFrom(m => m.SystemScreen.ScreenName));

            CreateMap<TmkActionDueTmkInfoViewModel, TmkActionDueDetailViewModel>();
            CreateMap<TmkCostTrackingTmkInfoViewModel, TmkCostTrackingDetailViewModel>();

            CreateMap<TmkConflict, TmkConflictSearchResultViewModel>();
            CreateMap<TmkConflictTmkInfoViewModel, CountryLookupViewModel>();
            CreateMap<TmkActionDueTmkInfoViewModel, CountryLookupViewModel>();
            CreateMap<TmkCostTrackingTmkInfoViewModel, CountryLookupViewModel>();
            CreateMap<TmkConflictTmkInfoViewModel, TmkConflictDetailViewModel>();
            CreateMap<TmkBudgetManagement, TmkBudgetManagementViewModel>();
            CreateMap<TmkBudgetManagementViewModel, TmkBudgetManagement>()
                .ForMember(vm => vm.TmkCostType, opt => opt.Ignore())
                .ForMember(vm => vm.TmkCountry, opt => opt.Ignore());
            CreateMap<DueDateDeDocket, TmkDueDateDeDocket>();
            CreateMap<TmkLicensee, LicenseeViewModel>();
            CreateMap<TmkOwner, OwnerViewModel>();

            CreateMap<TmkOwner, OwnerViewModel>()
                .ForMember(vm => vm.Id, domain => domain.MapFrom(m => m.TmkOwnerID))
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.TmkID))
                .ForMember(vm => vm.OwnerName, domain => domain.MapFrom(m => m.Owner.OwnerName))
                .ForMember(vm => vm.OwnerCode, domain => domain.MapFrom(m => m.Owner.OwnerCode));

            CreateMap<OwnerViewModel, TmkOwner>()
                .ForMember(m => m.TmkOwnerID, domain => domain.MapFrom(vm => vm.Id))
                .ForMember(m => m.TmkID, domain => domain.MapFrom(vm => vm.ParentId));


            //Cost Estimator Setup            
            CreateMap<TmkCECountrySetup, TmkCECountrySetupSearchViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkCountry.CountryName));
            CreateMap<TmkCECountrySetup, TmkCECountrySetupDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkCountry.CountryName))
                .ForMember(vm => vm.CaseTypeDescription, domain => domain.MapFrom(d => d.TmkCaseType.Description))
                .ForMember(vm => vm.ExchangeRate, domain => domain.MapFrom(d => d.TmkCurrencyType.ExchangeRate))
                .ForMember(vm => vm.TmkCaseType, opt => opt.Ignore())
                .ForMember(vm => vm.TmkCountry, opt => opt.Ignore())
                .ForMember(sm => sm.TmkCurrencyType, opt => opt.Ignore());
            CreateMap<TmkCECountrySetupDetailViewModel, TmkCECountrySetup>()
                .ForMember(vm => vm.TmkCaseType, opt => opt.Ignore())
                .ForMember(vm => vm.TmkCountry, opt => opt.Ignore())
                .ForMember(vm => vm.TmkCurrencyType, opt => opt.Ignore());

            CreateMap<TmkCEGeneralSetup, TmkCEGeneralSetupSearchViewModel>();
            CreateMap<TmkCEGeneralSetup, TmkCEGeneralSetupDetailViewModel>();
            CreateMap<TmkCEGeneralSetupDetailViewModel, TmkCECountrySetup>();

            //Cost Estimator
            CreateMap<TmkCostEstimator, TmkCostEstimatorSearchViewModel>();
            CreateMap<TmkCostEstimator, TmkCostEstimatorDetailViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.BaseTmkTrademark.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.TmkId == 0 ? "" : d.BaseTmkTrademark.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.TmkId == 0 ? "" : d.BaseTmkTrademark.SubCase))
                .ForMember(vm => vm.PriorityDate, domain => domain.MapFrom(d => d.TmkId == 0 ? null : d.BaseTmkTrademark.ParentFilDate))
                .ForMember(vm => vm.TrademarkStatus, domain => domain.MapFrom(d => d.TmkId == 0 ? "" : d.BaseTmkTrademark.TrademarkStatus))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => d.BaseTmkTrademark.TrademarkName));

            CreateMap<TmkCostEstimatorDetailViewModel, TmkCostEstimator>()
                .ForMember(vm => vm.BaseTmkTrademark, opt => opt.Ignore())
                .ForMember(vm => vm.TmkCostEstimatorCountries, opt => opt.Ignore());

            CreateMap<TmkCostEstimatorCountry, TmkCostEstimatorCountryViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(o => o.TmkCountry.CountryName))
                .ForMember(vm => vm.TmkCountry, opt => opt.Ignore())
                .ForMember(vm => vm.TmkCostEstimator, opt => opt.Ignore());
            CreateMap<TmkCostEstimatorCountryViewModel, TmkCostEstimatorCountry>()
                 .ForMember(m => m.TmkCountry, opt => opt.Ignore())
                 .ForMember(m => m.TmkCostEstimator, opt => opt.Ignore());

            CreateMap<TmkCEQuestionCountry, TmkCEQuestionCountryViewModel>()
                .ForMember(vm => vm.Answer, domain => domain.MapFrom(q => q.Answer ?? ""))
                .ForMember(vm => vm.QuestionGuide, domain => domain.MapFrom(q => q.TmkCECountryCost.Description))
                .ForMember(vm => vm.AnswerType, domain => domain.MapFrom(q => q.TmkCECountryCost.DataType.GetDisplayName()))
                .ForMember(vm => vm.SelectionItems, domain => domain.MapFrom(q => q.TmkCECountryCost.TmkCECountryCostChilds.Where(d => d.CActiveSwitch == true).OrderBy(o => o.COrderOfEntry).Select(c => c.CDescription).ToList()));
            CreateMap<TmkCEQuestionCountryViewModel, TmkCEQuestionCountry>()
                .ForMember(q => q.TmkCECountryCost, opt => opt.Ignore())
                .ForMember(q => q.CostEstimator, opt => opt.Ignore())
                .ForMember(q => q.TmkCECountryCostChild, opt => opt.Ignore());
            CreateMap<TmkCEQuestionGeneral, TmkCEQuestionGeneralViewModel>()
                .ForMember(vm => vm.Answer, domain => domain.MapFrom(q => q.Answer ?? ""))
                .ForMember(vm => vm.QuestionGuide, domain => domain.MapFrom(q => q.TmkCEGeneralCost.Description))
                .ForMember(vm => vm.AnswerType, domain => domain.MapFrom(q => q.TmkCEGeneralCost.DataType.GetDisplayName()));
            CreateMap<TmkCEQuestionGeneralViewModel, TmkCEQuestionGeneral>()
                .ForMember(q => q.TmkCEGeneralCost, opt => opt.Ignore())
                .ForMember(q => q.CostEstimator, opt => opt.Ignore());
            CreateMap<ExtendDueDateViewModel, TmkDueDateExtension>();

        }
    }
}
