using AutoMapper;
using R10.Core.Entities.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Interfaces;
using R10.Web.Api.Models;
using R10.Web.Helpers;
using R10.Web.Extensions;

namespace R10.Web.Areas
{
    public class AutoMapperPatentProfileConfig : Profile
    {
        public AutoMapperPatentProfileConfig()
        {
            CreateMap<Invention, InventionSearchResultViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(i => i.Client.ClientCode));

            CreateMap<Invention, InventionSearchResultExportViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(i => i.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(i => i.Client.ClientName))
                .ForMember(vm => vm.Attorney1Name, domain => domain.MapFrom(i => i.Attorney1.AttorneyName))
                .ForMember(vm => vm.Attorney2Name, domain => domain.MapFrom(i => i.Attorney2.AttorneyName))
                .ForMember(vm => vm.Attorney3Name, domain => domain.MapFrom(i => i.Attorney3.AttorneyName))
                .ForMember(vm => vm.Attorney4Name, domain => domain.MapFrom(i => i.Attorney4.AttorneyName))
                .ForMember(vm => vm.Attorney5Name, domain => domain.MapFrom(i => i.Attorney5.AttorneyName))
                .ForMember(vm => vm.Priority, domain => domain.MapFrom(i => i.Priorities.OrderBy(p => p.FilDate).FirstOrDefault()))
                .ForMember(vm => vm.Abstract, domain => domain.MapFrom(i => i.Abstracts.OrderBy(a => a.OrderOfEntry).FirstOrDefault().Abstract))
                .ForMember(vm => vm.Owners, domain => domain.MapFrom(i => i.Owners.OrderBy(o => o.OrderOfEntry).Select(o => o.Owner.OwnerName).ToList()))
                .ForMember(vm => vm.Inventors, domain => domain.MapFrom(i => i.Inventors.OrderBy(iv => iv.OrderOfEntry).Select(iv => iv.InventorInvInventor.Inventor).ToList()));
            CreateMap<InventionSearchResultExportViewModel, InventionSearchResultExportOutputViewModel>();

            CreateMap<Invention, InventionDetailViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(i => i.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(i => i.Client.ClientName))
                .ForMember(vm => vm.OwnerCode, domain => domain.MapFrom(i => i.Owners.FirstOrDefault().Owner.OwnerCode))
                .ForMember(vm => vm.OwnerName, domain => domain.MapFrom(i => i.Owners.FirstOrDefault().Owner.OwnerName))
                .ForMember(vm => vm.OwnerID, domain => domain.MapFrom(i => i.Owners.FirstOrDefault().OwnerID))
                //.ForMember(vm => vm.OwnerID, opt => opt.Ignore())
                .ForMember(vm => vm.Attorney1Code, domain => domain.MapFrom(i => i.Attorney1.AttorneyCode))
                .ForMember(vm => vm.Attorney1Name, domain => domain.MapFrom(i => i.Attorney1.AttorneyName))
                .ForMember(vm => vm.Attorney2Code, domain => domain.MapFrom(i => i.Attorney2.AttorneyCode))
                .ForMember(vm => vm.Attorney2Name, domain => domain.MapFrom(i => i.Attorney2.AttorneyName))
                .ForMember(vm => vm.Attorney3Code, domain => domain.MapFrom(i => i.Attorney3.AttorneyCode))
                .ForMember(vm => vm.Attorney3Name, domain => domain.MapFrom(i => i.Attorney3.AttorneyName))
                .ForMember(vm => vm.Attorney4Code, domain => domain.MapFrom(i => i.Attorney4.AttorneyCode))
                .ForMember(vm => vm.Attorney4Name, domain => domain.MapFrom(i => i.Attorney4.AttorneyName))
                .ForMember(vm => vm.Attorney5Code, domain => domain.MapFrom(i => i.Attorney5.AttorneyCode))
                .ForMember(vm => vm.Attorney5Name, domain => domain.MapFrom(i => i.Attorney5.AttorneyName));

            CreateMap<InventionDetailViewModel, Invention>()
                .ForMember(i => i.Client, opt => opt.Ignore())
                .ForMember(i => i.Attorney1, opt => opt.Ignore())
                .ForMember(i => i.Attorney2, opt => opt.Ignore())
                .ForMember(i => i.Attorney3, opt => opt.Ignore())
                .ForMember(i => i.Attorney4, opt => opt.Ignore())
                .ForMember(i => i.Attorney5, opt => opt.Ignore())
                .ForMember(i => i.CountryApplications, opt => opt.Ignore())
                .ForMember(i => i.Inventors, opt => opt.Ignore())
                .ForMember(i => i.Owners, opt => opt.Ignore())
                .ForMember(i => i.Keywords, opt => opt.Ignore())
                .ForMember(i => i.Abstracts, opt => opt.Ignore())
                .ForMember(i => i.Priorities, opt => opt.Ignore())
                .ForMember(i => i.InventionRelatedDisclosures, opt => opt.Ignore())
                .ForMember(i => i.Products, opt => opt.Ignore())
                .ForMember(i => i.ActionDueInvs, opt => opt.Ignore())
                .ForMember(i => i.CostTrackings, opt => opt.Ignore());

            CreateMap<PatPriority, InventionPriorityViewModel>()
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.Country ?? ""))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(c => c.PriorityCountry.CountryName))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(d => d.CaseType ?? ""))
                .ForMember(vm => vm.AppNumber, domain => domain.MapFrom(d => d.AppNumber ?? ""))
                .ForMember(vm => vm.AppNumberPrio, domain => domain.MapFrom(d => d.AppNumber ?? ""))
                .ForMember(vm => vm.PriorityCountry, opt => opt.Ignore())
                .ForMember(vm => vm.PriorityCaseType, opt => opt.Ignore());

            CreateMap<InventionPriorityViewModel, PatPriority>()
                .ForMember(m => m.AppNumber, opt => opt.MapFrom(d => d.AppNumberPrio ?? ""))
                .ForMember(m => m.PriorityCountry, opt => opt.Ignore())
                .ForMember(m => m.PriorityCaseType, opt => opt.Ignore())
                .ForMember(m => m.Invention, opt => opt.Ignore());

            CreateMap<PatAbstract, InventionAbstractViewModel>();
            CreateMap<InventionAbstractViewModel, PatAbstract>();

            CreateMap<PatKeyword, KeywordViewModel>()
               .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.InvId));
            CreateMap<KeywordViewModel, PatKeyword>()
                .ForMember(domain => domain.InvId, vm => vm.MapFrom(v => v.ParentId))
                .ForMember(domain => domain.Invention, opt => opt.Ignore());

            CreateMap<InventionRelatedDisclosure, InventionRelatedDisclosureViewModel>()
                .ForMember(vm => vm.DisclosureNumber, domain => domain.MapFrom(i => i.InventionDisclosure.DisclosureNumber))
                .ForMember(vm => vm.DisclosureStatus, domain => domain.MapFrom(i => i.InventionDisclosure.DisclosureStatus))
                .ForMember(vm => vm.DisclosureDate, domain => domain.MapFrom(i => i.InventionDisclosure.DisclosureDate))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(i => i.InventionDisclosure.Client.ClientCode))
                .ForMember(vm => vm.Recommendation, domain => domain.MapFrom(i => i.InventionDisclosure.Recommendation))
                .ForMember(vm => vm.DiscTitle, domain => domain.MapFrom(i => i.InventionDisclosure.DisclosureTitle));
            CreateMap<InventionRelatedDisclosureViewModel, InventionRelatedDisclosure>();

            //CreateMap<PatInventor, PatInventorSearchResultViewModel>();
            CreateMap<PatInventor, PatInventorDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(c => c.AddressCountry.CountryName))
                .ForMember(vm => vm.POCountryName, domain => domain.MapFrom(c => c.POAddressCountry.CountryName))
                .ForMember(vm => vm.CitizenshipCountryName, domain => domain.MapFrom(c => c.CitizenshipCountry.CountryName))
                .ForMember(vm => vm.UserId, domain => domain.MapFrom(i => i.EntityFilters.Where(ef => ef.EntityId == i.InventorID && ef.CPiUser.UserType == Core.Identity.CPiUserType.Inventor).Select(ef => ef.UserId).FirstOrDefault()))
                .ForMember(vm => vm.IsDMSReviewer, domain => domain.MapFrom(i => i.EntityFilters.Any(ef => ef.EntityId == i.InventorID && ef.CPiUser.UserType == Core.Identity.CPiUserType.Inventor && ef.CPiUser.CPiUserSystemRoles.Any(usr => usr.CPiSystem.IsEnabled && usr.SystemId == SystemType.DMS && usr.RoleId == "Reviewer"))))
                .ForMember(vm => vm.IsPatentUser, domain => domain.MapFrom(i => i.EntityFilters.Any(ef => ef.EntityId == i.InventorID && ef.CPiUser.UserType == Core.Identity.CPiUserType.Inventor && ef.CPiUser.CPiUserSystemRoles.Any(usr => usr.CPiSystem.IsEnabled && usr.SystemId == SystemType.Patent))))
                .ForMember(vm => vm.IsPatClearanceUser, domain => domain.MapFrom(i => i.EntityFilters.Any(ef => ef.EntityId == i.InventorID && ef.CPiUser.UserType == Core.Identity.CPiUserType.Inventor && ef.CPiUser.CPiUserSystemRoles.Any(usr => usr.CPiSystem.IsEnabled && usr.SystemId == SystemType.PatClearance))))
                .ForMember(vm => vm.ManagerInventors, opt => opt.Ignore())
                .ForMember(vm => vm.AddressCountry, opt => opt.Ignore())
                .ForMember(vm => vm.POAddressCountry, opt => opt.Ignore())
                .ForMember(vm => vm.CitizenshipCountry, opt => opt.Ignore())
                .ForMember(vm => vm.InventorInventions, opt => opt.Ignore())
                .ForMember(vm => vm.InventorCountryApplications, opt => opt.Ignore())
                .ForMember(vm => vm.Reviewers, opt => opt.Ignore())
                .ForMember(vm => vm.Reviews, opt => opt.Ignore())
                .ForMember(vm => vm.Valuations, opt => opt.Ignore())
                .ForMember(vm => vm.DisclosureInventors, opt => opt.Ignore())
                .ForMember(vm => vm.InventorAppAwards, opt => opt.Ignore())
                .ForMember(vm => vm.InventorDMSAwards, opt => opt.Ignore())
                .ForMember(vm => vm.PacClearanceInventors, opt => opt.Ignore())
                .ForMember(vm => vm.EntityFilters, opt => opt.Ignore());

            CreateMap<PatAreaCountry, CountryAreaViewModel>()
                //.ForMember(vm => vm.Area, domain => domain.MapFrom(d => new AreaLookupViewModel { AreaID = d.AreaID, Area = d.Area.Area, Description = d.Area.Description }))
                .ForMember(vm => vm.Area, domain => domain.MapFrom(d => d.Area.Area))
                .ForMember(vm => vm.AreaDescription, domain => domain.MapFrom(d => d.Area.Description))
                .ForMember(vm => vm.CountryLookup, domain => domain.MapFrom(d => new CountryLookupViewModel { CountryID = d.AreaCountry.CountryID, Country = d.Country, CountryName = d.AreaCountry.CountryName }));

            CreateMap<CountryAreaViewModel, PatAreaCountry>()
              //  .ForMember(domain => domain.AreaID, vm => vm.MapFrom(v => v.Area.AreaID))
                .ForMember(domain => domain.Area, opt => opt.Ignore())
                .ForMember(domain => domain.AreaCountry, opt => opt.Ignore());

            CreateMap<PatActionType, ActionTypeSearchResultViewModel>();
            CreateMap<PatActionType, ActionTypeViewModel>()
                  .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName))
                  .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(d => d.Responsible.AttorneyCode))
                  .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(d => d.Responsible.AttorneyName));

            CreateMap<PatActionType, ActionDueRetroParam>()
                .ForMember(vm => vm.ActionTypeID, domain => domain.MapFrom(d => d.ActionTypeID));
            CreateMap<PatActionParameter, ActionDueRetroParam>()
                .ForMember(vm => vm.ActionTypeID, domain => domain.MapFrom(d => d.ActionTypeID))
                .ForMember(vm => vm.ActParamId, domain => domain.MapFrom(d => d.ActParamId))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.ActionDue))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.ActionType.ActionType))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.ActionType.Country));

            CreateMap<PatInventorInv, InventorViewModel>()
                .ForMember(vm => vm.InventorDetail, domain => domain.MapFrom(m => m.InventorInvInventor))
                .ForMember(vm => vm.Id, domain => domain.MapFrom(m => m.InventorInvID))
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.InvId));
            CreateMap<InventorViewModel, PatInventorInv>()
                .ForMember(m => m.InventorInvID, domain => domain.MapFrom(vm => vm.Id))
                .ForMember(m => m.InvId, domain => domain.MapFrom(vm => vm.ParentId))
                .ForPath(m => m.InventorInvInventor.InventorID, domain => domain.MapFrom(vm => vm.InventorDetail.InventorID))
                .ForPath(m => m.InventorInvInventor.Inventor, domain => domain.MapFrom(vm => vm.InventorDetail.Inventor));

            CreateMap<PatInventorInv, InventionInventorRemunerationInventorInfoViewModel>()
                .ForMember(vm => vm.Inventor, domain => domain.MapFrom(m => m.InventorInvInventor.Inventor))
                .ForMember(vm => vm.Position, domain => domain.MapFrom(m => m.EmployeePosition == null ? "" : m.EmployeePosition.Position))
                //.ForMember(vm => vm.PositionA, domain => domain.MapFrom(m => m.EmployeePosition == null ? 0 : m.EmployeePosition.PositionA))
                //.ForMember(vm => vm.PositionB, domain => domain.MapFrom(m => m.EmployeePosition == null ? 0 : m.EmployeePosition.PositionB))
                //.ForMember(vm => vm.PositionC, domain => domain.MapFrom(m => m.EmployeePosition == null ? 0 : m.EmployeePosition.PositionC))
                .ForMember(vm => vm.SumABC, domain => domain.MapFrom(m => (int?)(m.PositionA + m.PositionB + m.PositionC)));

            CreateMap<InventionInventorRemunerationInventorInfoViewModel, PatInventorInv>()
                .ForMember(vm => vm.InventorInvInvention, opt => opt.Ignore())
                .ForMember(vm => vm.Remuneration, opt => opt.Ignore())
                .ForMember(vm => vm.Distributions, opt => opt.Ignore())
                .ForMember(vm => vm.EmployeePosition, opt => opt.Ignore());

            CreateMap<PatIRProductSale, InventionInventorRemunerationProductSaleInfoViewModel>();
                //.ForMember(vm => vm.MissingExchangeRate, domain => domain.MapFrom(m => m.PatIRTurnOver == null ? m.UnitPrice*m.Quantity : m.PatIRTurnOver.TurnOver));
                //.ForMember(vm => vm.TurnOver, domain => domain.MapFrom(m => m.UnitPrice*m.Quantity));

            CreateMap<InventionInventorRemunerationProductSaleInfoViewModel, PatIRProductSale>()
                .ForMember(vm => vm.Remuneration, opt => opt.Ignore())
                .ForMember(vm => vm.PatIRTurnOver, opt => opt.Ignore());

            CreateMap<PatIRRemunerationFormulaFactor, FormulaFactorViewModel>();
            CreateMap<PatIRRemunerationValuationMatrix, ValuationMatrixViewModel>();
            CreateMap<PatIRRemunerationValuationMatrixCriteria, ValuationMatrixCriteriaViewModel>();
            
            CreateMap<PatInventorInv, InventionInventorFRRemunerationInventorInfoViewModel>()
                .ForMember(vm => vm.Inventor, domain => domain.MapFrom(m => m.InventorInvInventor.Inventor));
            //.ForMember(vm => vm.Position, domain => domain.MapFrom(m => m.FREmployeePosition == null ? "" : m.FREmployeePosition.Position))
            //.ForMember(vm => vm.PositionA, domain => domain.MapFrom(m => m.EmployeePosition == null ? 0 : m.EmployeePosition.PositionA))
            //.ForMember(vm => vm.PositionB, domain => domain.MapFrom(m => m.EmployeePosition == null ? 0 : m.EmployeePosition.PositionB))
            //.ForMember(vm => vm.PositionC, domain => domain.MapFrom(m => m.EmployeePosition == null ? 0 : m.EmployeePosition.PositionC))
            //.ForMember(vm => vm.SumABC, domain => domain.MapFrom(m => m.FREmployeePosition == null ? 0 : (int?)(m.PositionA + m.PositionB + m.PositionC)));

            CreateMap<InventionInventorFRRemunerationInventorInfoViewModel, PatInventorInv>()
                .ForMember(vm => vm.InventorInvInvention, opt => opt.Ignore())
                .ForMember(vm => vm.FRRemuneration, opt => opt.Ignore())
                .ForMember(vm => vm.FRDistributions, opt => opt.Ignore());
            //.ForMember(vm => vm.FREmployeePosition, opt => opt.Ignore());

            CreateMap<PatIRFRProductSale, InventionInventorFRRemunerationProductSaleInfoViewModel>();
            //.ForMember(vm => vm.MissingExchangeRate, domain => domain.MapFrom(m => m.PatIRFRTurnOver == null ? m.UnitPrice*m.Quantity : m.PatIRFRTurnOver.TurnOver));
            //.ForMember(vm => vm.TurnOver, domain => domain.MapFrom(m => m.UnitPrice*m.Quantity));

            CreateMap<InventionInventorFRRemunerationProductSaleInfoViewModel, PatIRFRProductSale>()
                .ForMember(vm => vm.FRRemuneration, opt => opt.Ignore())
                .ForMember(vm => vm.PatIRFRTurnOver, opt => opt.Ignore());

            CreateMap<PatIRFRRemunerationFormulaFactor, IRFRFormulaFactorViewModel>();
            CreateMap<PatIRFRRemunerationValuationMatrix, IRFRValuationMatrixViewModel>();
            CreateMap<PatIRFRRemunerationValuationMatrixCriteria, IRFRValuationMatrixCriteriaViewModel>();

            CreateMap<PatOwnerInv, OwnerViewModel>()
                .ForMember(vm => vm.Id, domain => domain.MapFrom(m => m.OwnerInvID))
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.InvId))
                .ForMember(vm => vm.OwnerName, domain => domain.MapFrom(m => m.Owner.OwnerName))
                .ForMember(vm => vm.OwnerCode, domain => domain.MapFrom(m => m.Owner.OwnerCode));

            CreateMap<OwnerViewModel, PatOwnerInv>()
                .ForMember(m => m.OwnerInvID, domain => domain.MapFrom(vm => vm.Id))
                .ForMember(m => m.InvId, domain => domain.MapFrom(vm => vm.ParentId));

            CreateMap<PatOwnerApp, OwnerViewModel>()
                .ForMember(vm => vm.Id, domain => domain.MapFrom(m => m.OwnerAppID))
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.AppId))
                .ForMember(vm => vm.OwnerName, domain => domain.MapFrom(m => m.Owner.OwnerName))
                .ForMember(vm => vm.OwnerCode, domain => domain.MapFrom(m => m.Owner.OwnerCode));

            CreateMap<OwnerViewModel, PatOwnerApp>()
                .ForMember(m => m.OwnerAppID, domain => domain.MapFrom(vm => vm.Id))
                .ForMember(m => m.AppId, domain => domain.MapFrom(vm => vm.ParentId));

            CreateMap<PatInventorApp, InventorViewModel>()
                .ForMember(vm => vm.InventorDetail, domain => domain.MapFrom(m => m.InventorAppInventor))
                .ForMember(vm => vm.Id, domain => domain.MapFrom(m => m.InventorIDApp))
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.AppId));
            CreateMap<InventorViewModel, PatInventorApp>()
                .ForMember(m => m.InventorIDApp, domain => domain.MapFrom(vm => vm.Id))
                .ForMember(m => m.AppId, domain => domain.MapFrom(vm => vm.ParentId))
                .ForPath(m => m.InventorAppInventor.InventorID, domain => domain.MapFrom(vm => vm.InventorDetail.InventorID))
                .ForPath(m => m.InventorAppInventor.Inventor, domain => domain.MapFrom(vm => vm.InventorDetail.Inventor));

            CreateMap<CountryApplication, CountryApplicationSearchResultViewModel>();
            CreateMap<CountryApplication, CountryApplicationSearchResultExportViewModel>()
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(a => a.FilDate < new DateTime(1900, 1, 1) ? new DateTime(1899, 12, 31) : a.FilDate))
                .ForMember(vm => vm.InvClientRef, domain => domain.MapFrom(a => a.Invention.ClientRef))
                .ForMember(vm => vm.Priority, domain => domain.MapFrom(a => a.Invention.Priorities.OrderBy(p => p.FilDate).FirstOrDefault()))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(a => a.Invention.Client.ClientName))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(a => a.Agent.AgentName))

                .ForMember(vm => vm.TaxAgentName, domain => domain.MapFrom(a => a.TaxAgent.AgentName))
                .ForMember(vm => vm.LegalRepresentativeName, domain => domain.MapFrom(a => a.LegalRepresentative.AgentName))

                .ForMember(vm => vm.Owners, domain => domain.MapFrom(a => a.Owners.OrderBy(o => o.OrderOfEntry).Select(o => o.Owner.OwnerName).ToList()))
                .ForMember(vm => vm.Attorney1Name, domain => domain.MapFrom(a => a.Invention.Attorney1.AttorneyName))
                .ForMember(vm => vm.Attorney2Name, domain => domain.MapFrom(a => a.Invention.Attorney2.AttorneyName))
                .ForMember(vm => vm.Attorney3Name, domain => domain.MapFrom(a => a.Invention.Attorney3.AttorneyName))
                .ForMember(vm => vm.Attorney4Name, domain => domain.MapFrom(a => a.Invention.Attorney4.AttorneyName))
                .ForMember(vm => vm.Attorney5Name, domain => domain.MapFrom(a => a.Invention.Attorney5.AttorneyName))
                .ForMember(vm => vm.Inventors, domain => domain.MapFrom(a => a.Inventors.OrderBy(iv => iv.OrderOfEntry).Select(iv => iv.InventorAppInventor.Inventor).ToList()))
                .ForMember(vm => vm.ActionDues, domain => domain.MapFrom(a => a.ActionDues.Where(a=> a.DueDates.Any(dd=> dd.DateTaken==null && dd.Indicator !="Reminder" && dd.DueDate >= DateTime.Now.Date))
                  .SelectMany(a=> a.DueDates,(parent,child)=> new ActionDueExportViewModel {ActionType=parent.ActionType,ActionDue=child.ActionDue, DateTaken=child.DateTaken, DueDate = child.DueDate,Indicator=child.Indicator}).ToList()));
            CreateMap<CountryApplicationSearchResultExportViewModel, CountryApplicationSearchResultExportOutputViewModel>();

            CreateMap<CountryApplication, InventionCountryApplicationViewModel>();
            CreateMap<InventionCountryApplicationViewModel, CountryApplicationSearchResultViewModel>();
            CreateMap<CountryApplication, PatIDSMassCopyFamilyDTO>();

            CreateMap<PatCountryLaw, PatCountryLawSearchViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName));

            CreateMap<PatCountryLaw, PatCountryLawDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(d => d.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(d => d.Agent.AgentName))
                .ForMember(vm => vm.CaseTypeDescription, domain => domain.MapFrom(d => d.PatCaseType.Description))
                .ForMember(vm => vm.IsCPiAction, domain => domain.MapFrom(d => d.PatCountryDues.Any(cd => cd.CPIAction)))
                .ForMember(vm => vm.PatCaseType, opt => opt.Ignore())
                .ForMember(vm => vm.Agent, opt => opt.Ignore())
                .ForMember(vm => vm.PatCountry, opt => opt.Ignore())
                .ForMember(sm => sm.CountryApplications, opt => opt.Ignore())
                .ForMember(sm => sm.PatCountryDues, opt => opt.Ignore());

            CreateMap<PatCountryDue, CountryLawRetroParam>();

            CreateMap<PatDesCaseType, PatDesCaseTypeViewModel>()
                .ForMember(vm => vm.DesCountryName, domain => domain.MapFrom(d => d.ChildCountry.CountryName))
                .ForMember(vm => vm.GenApp , domain => domain.MapFrom(d => d.GenApp ?? false))
                .ForMember(vm => vm.PatCountryLaw, opt => opt.Ignore());

            CreateMap<PatTaxBase, PatTaxScheduleSearchResultViewModel>()
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(t => t.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(t => t.Agent.AgentName));
            CreateMap<PatTaxScheduleSearchResultViewModel, PatTaxBase>()
                .ForMember(m => m.Agent, opt => opt.Ignore());

            CreateMap<PatTaxBase, PatTaxScheduleDetailViewModel>()
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(t => t.Agent.AgentName))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(t => t.Agent.AgentCode))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(t => t.PatCountry.CountryName))
                .ForMember(vm => vm.CurrencyName, domain => domain.MapFrom(t => t.PatCurrencyType.Description));

            CreateMap<PatTaxScheduleDetailViewModel, PatTaxBase>();

            CreateMap<PatTaxYear, PatTaxYearViewModel>()
                .ForMember(vm => vm.ExchangeRate, domain => domain.MapFrom(t => t.PatTaxBase.ExchangeRate));
            CreateMap<PatTaxYearViewModel, PatTaxYear>()
                .ForMember(m => m.PatTaxBase, opt => opt.Ignore());

            CreateMap<PatIDSNonPatLiterature, IDSCopyNonPatSourceViewModel>();
            CreateMap<CountryApplicationDTO, CountryApplication>();
            CreateMap<CountryApplicationDTO, PatIDSRelatedCasesInfo>();

            CreateMap<CountryApplication, CountryApplicationDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(ca => ca.PatCountry.CountryName))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(ca => ca.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(ca => ca.Agent.AgentName))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(ca => ca.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(ca => ca.Invention.Client.ClientName))
                .ForMember(vm => vm.OwnerCode, domain => domain.MapFrom(ca => ca.Owners.FirstOrDefault().Owner.OwnerCode))
                .ForMember(vm => vm.OwnerName, domain => domain.MapFrom(ca => ca.Owners.FirstOrDefault().Owner.OwnerName))
                .ForMember(vm => vm.OwnerID, domain => domain.MapFrom(i => i.Owners.FirstOrDefault().OwnerID))
                //.ForMember(vm => vm.OwnerID, opt => opt.Ignore())
                .ForMember(vm => vm.Attorney1, domain => domain.MapFrom(ca => ca.Invention.Attorney1.AttorneyCode))
                .ForMember(vm => vm.Attorney2, domain => domain.MapFrom(ca => ca.Invention.Attorney2.AttorneyCode))
                .ForMember(vm => vm.Attorney3, domain => domain.MapFrom(ca => ca.Invention.Attorney3.AttorneyCode))
                .ForMember(vm => vm.Attorney4, domain => domain.MapFrom(ca => ca.Invention.Attorney4.AttorneyCode))
                .ForMember(vm => vm.Attorney5, domain => domain.MapFrom(ca => ca.Invention.Attorney5.AttorneyCode))
                .ForMember(vm => vm.ParentCase, domain => domain.MapFrom(ca => (ca.ParentAppId ?? 0) == 0 ? "" : $"{ca.ParentCase.CaseNumber}/{ca.ParentCase.Country}/{ca.ParentCase.SubCase}/{ca.ParentCase.CaseType}"))
                // .ForMember(vm => vm.RelatedTerminalDisclaimer, domain => domain.MapFrom(ca => (ca.TerminalDisclaimerAppId ?? 0) == 0 ? "" : $"{ca.RelatedTerminalDisclaimer.CaseNumber}/{ca.RelatedTerminalDisclaimer.Country}/{ca.RelatedTerminalDisclaimer.SubCase}/{ca.RelatedTerminalDisclaimer.CaseType}"))
                //.ForMember(vm => vm.DisclaimerPatNumber, domain => domain.MapFrom(ca => ca.RelatedTerminalDisclaimer.PatNumber))
                .ForMember(vm => vm.GroupArtUnit, domain => domain.MapFrom(ca => ca.IDSRelatedCasesInfo.GroupArtUnit))
                .ForMember(vm => vm.Examiner, domain => domain.MapFrom(ca => ca.IDSRelatedCasesInfo.Examiner))
                .ForMember(vm => vm.AttorneyDocketNo, domain => domain.MapFrom(ca => ca.IDSRelatedCasesInfo.AttorneyDocketNo))
                .ForMember(vm => vm.CustomerNo, domain => domain.MapFrom(ca => ca.IDSRelatedCasesInfo.CustomerNo))
                .ForMember(vm => vm.RelatedCasesId, domain => domain.MapFrom(ca => ca.IDSRelatedCasesInfo.RelatedCasesId))
                //.ForMember(vm => vm.LabelTaxSchedule, domain => domain.MapFrom(ca => ca.PatCountryLaw.LabelTaxSched))
                .ForMember(vm => vm.IsActive, domain => domain.MapFrom(ca => ca.PatApplicationStatus.ActiveSwitch))
                .ForMember(vm => vm.LockRecord, domain => domain.MapFrom(ca => ca.PatCaseType.LockPatRecord))
                .ForMember(vm => vm.Priority, domain => domain.MapFrom(ca => ca.Invention.Priorities
                    .OrderBy(pri => pri.FilDate)
                    .Select(pri => new CountryApplicationPriorityViewModel()
                    {
                        PriorityCountry = pri.Country,
                        PriorityNumber = pri.AppNumber,
                        PriorityDate = pri.FilDate
                    }).FirstOrDefault()))
                .ForMember(vm => vm.PatentScore, domain => domain.MapFrom(ca => ca.PatentScore.AverageScore))

                .ForMember(vm => vm.TaxAgentCode, domain => domain.MapFrom(ca => ca.TaxAgent.AgentCode))
                .ForMember(vm => vm.TaxAgentName, domain => domain.MapFrom(ca => ca.TaxAgent.AgentName))
                .ForMember(vm => vm.LegalRepresentativeCode, domain => domain.MapFrom(ca => ca.LegalRepresentative.AgentCode))
                .ForMember(vm => vm.LegalRepresentativeName, domain => domain.MapFrom(ca => ca.LegalRepresentative.AgentName));

            CreateMap<CountryApplicationDetailViewModel, PatIDSRelatedCasesInfo>();

            CreateMap<CountryApplicationDetailViewModel, CountryApplication>()
                .ForMember(ca => ca.Invention, opt => opt.Ignore())
                .ForMember(ca => ca.PatCountry, opt => opt.Ignore())
                .ForMember(ca => ca.PatApplicationStatus, opt => opt.Ignore())
                .ForMember(ca => ca.Agent, opt => opt.Ignore())
                //.ForMember(ca => ca.IDSRelatedCasesInfo, opt => opt.Ignore())
                .ForMember(ca => ca.AssignmentsHistory, opt => opt.Ignore())
                .ForMember(ca => ca.Inventors, opt => opt.Ignore())
                .ForMember(ca => ca.Owners, opt => opt.Ignore())
                .ForMember(ca => ca.Licensees, opt => opt.Ignore())
                .ForMember(ca => ca.ActionDues, opt => opt.Ignore())
                .ForMember(ca => ca.CostTrackings, opt => opt.Ignore())
                .ForMember(ca => ca.DesignatedCountries, opt => opt.Ignore())
                .ForMember(ca => ca.IDSRelatedCases, opt => opt.Ignore())
                .ForMember(ca => ca.IDSRelatedCasesDTO, opt => opt.Ignore())
                .ForMember(ca => ca.NonPatLiteratures, opt => opt.Ignore())
                .ForMember(ca => ca.RelatedCases, opt => opt.Ignore())
                .ForMember(ca => ca.ChildCases, opt => opt.Ignore())
                .ForMember(ca => ca.PatentScore, opt => opt.Ignore());

            CreateMap<PatCostTrackInv, PatCostTrackingInvSearchResultViewModel>();
            CreateMap<PatCostTrackInv, PatCostTrackingInvDetailViewModel>()
                .ForMember(vm => vm.DisclosureStatus, domain => domain.MapFrom(ct => ct.Invention.DisclosureStatus))
                .ForMember(vm => vm.InvTitle, domain => domain.MapFrom(ct => ct.Invention.InvTitle))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(ct => ct.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(ct => ct.Agent.AgentName))
                .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(ct => ct.Invention.RespOffice))
                .ForMember(vm => vm.BillingAttorneyCode, domain => domain.MapFrom(ct => ct.BillingAttorney.AttorneyCode))
                .ForMember(vm => vm.BillingAttorneyName, domain => domain.MapFrom(ct => ct.BillingAttorney.AttorneyName));

            CreateMap<PatCostTrackingInvDetailViewModel, PatCostTrackInv>()
                .ForMember(ct => ct.Invention, opt => opt.Ignore())
                .ForMember(ct => ct.Agent, opt => opt.Ignore())
                .ForMember(ct => ct.PatCostType, opt => opt.Ignore())
                .ForMember(ct => ct.PatCurrencyType, opt => opt.Ignore())
                .ForMember(ct => ct.BillingAttorney, opt => opt.Ignore());

            CreateMap<Invention, PatCostTrackingInvInvInfoViewModel>();

            CreateMap<PatCostTrackingInvInvInfoViewModel, PatCostTrackingInvDetailViewModel>();

            CreateMap<PatCostTrack, PatCostTrackingSearchResultViewModel>();
            CreateMap<PatCostTrack, PatCostTrackingDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(ct => ct.PatCountry.CountryName))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(ct => ct.CountryApplication.CaseType))
                .ForMember(vm => vm.ApplicationStatus, domain => domain.MapFrom(ct => ct.CountryApplication.ApplicationStatus))
                .ForMember(vm => vm.AppTitle, domain => domain.MapFrom(ct => ct.CountryApplication.AppTitle))
                .ForMember(vm => vm.AppNumber, domain => domain.MapFrom(ct => ct.CountryApplication.AppNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(ct => ct.CountryApplication.FilDate))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(ct => ct.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(ct => ct.Agent.AgentName))
                .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(ct => ct.CountryApplication.RespOffice))
                .ForMember(vm => vm.BillingAttorneyCode, domain => domain.MapFrom(ct => ct.BillingAttorney.AttorneyCode))
                .ForMember(vm => vm.BillingAttorneyName, domain => domain.MapFrom(ct => ct.BillingAttorney.AttorneyName))
                //.ForMember(vm => vm.BillingUserName, domain => domain.MapFrom(ct => ct.CPiUser.FullName))
                ;

            CreateMap<PatCostTrackingDetailViewModel, PatCostTrack>()
                .ForMember(ct => ct.CountryApplication, opt => opt.Ignore())
                .ForMember(ct => ct.Agent, opt => opt.Ignore())
                .ForMember(ct => ct.PatCostType, opt => opt.Ignore())
                .ForMember(ct => ct.PatCurrencyType, opt => opt.Ignore())
                .ForMember(ct => ct.PatCountry, opt => opt.Ignore())
                .ForMember(ct => ct.BillingAttorney, opt => opt.Ignore());

            CreateMap<CountryApplication, PatCostTrackingAppInfoViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(ct => ct.PatCountry.CountryName))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(ct => ct.Agent.AgentName))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(ct => ct.Agent.AgentCode));

            CreateMap<PatActionDue, PatActionDueSearchResultViewModel>()
                //.ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDates.OrderBy(dd => dd.DueDate).FirstOrDefault().DueDate))
                .ForMember(vm => vm.ApplicationStatus, domain => domain.MapFrom(ad => ad.CountryApplication.ApplicationStatus));

            CreateMap<PatActionDue, PatActionDueDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(ad => ad.PatCountry.CountryName))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(ad => ad.CountryApplication.CaseType))
                .ForMember(vm => vm.ApplicationStatus, domain => domain.MapFrom(ad => ad.CountryApplication.ApplicationStatus))
                .ForMember(vm => vm.AppNumber, domain => domain.MapFrom(ad => ad.CountryApplication.AppNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(ad => ad.CountryApplication.FilDate))
                .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(ad => ad.Responsible.AttorneyCode))
                .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(ad => ad.Responsible.AttorneyName))
                .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(ad => ad.CountryApplication.RespOffice))
                .ForMember(vm => vm.InvId, domain => domain.MapFrom(ad => ad.CountryApplication.InvId));

            CreateMap<PatActionDueDetailViewModel, PatActionDue>()
                .ForMember(ad => ad.CountryApplication, opt => opt.Ignore())
                .ForMember(ad => ad.Responsible, opt => opt.Ignore())
                .ForMember(ad => ad.PatCountry, opt => opt.Ignore());

            CreateMap<PatActionDueInv, PatActionDueInvSearchResultViewModel>()
                .ForMember(vm => vm.DisclosureStatus, domain => domain.MapFrom(ad => ad.Invention.DisclosureStatus));

            CreateMap<PatActionDueInv, PatActionDueInvDetailViewModel>()
                .ForMember(vm => vm.DisclosureStatus, domain => domain.MapFrom(ad => ad.Invention.DisclosureStatus))
                .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(ad => ad.Responsible.AttorneyCode))
                .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(ad => ad.Responsible.AttorneyName))
                .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(ad => ad.Invention.RespOffice))
                .ForMember(vm => vm.InvId, domain => domain.MapFrom(ad => ad.Invention.InvId));

            CreateMap<PatActionDueInvDetailViewModel, PatActionDueInv>()
                .ForMember(ad => ad.Invention, opt => opt.Ignore())
                .ForMember(ad => ad.Responsible, opt => opt.Ignore());

            CreateMap<PatDueDateInv, ActionDueViewModel>()
                //.ForMember(vm => vm.ActId, domain => domain.MapFrom(d => d.PatActionDueInv.ActId))
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.PatActionDueInv.InvId))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.PatActionDueInv.ActionType))
                .ForMember(vm => vm.ResponsibleID, domain => domain.MapFrom(d => d.PatActionDueInv.ResponsibleID))
                .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(d => d.PatActionDueInv.Responsible.AttorneyCode))
                .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(d => d.PatActionDueInv.Responsible.AttorneyName))
                .ForMember(vm => vm.DueDateAttorneyCode, domain => domain.MapFrom(d => d.DueDateInvAttorney.AttorneyCode))
                .ForMember(vm => vm.DueDateAttorneyName, domain => domain.MapFrom(d => d.DueDateInvAttorney == null ? "" : d.DueDateInvAttorney.AttorneyName))
                .ForMember(vm => vm.ComputerGenerated, domain => domain.MapFrom(d => d.PatActionDueInv.ComputerGenerated))
                .ForMember(vm => vm.DeDocketId, domain => domain.MapFrom(d => d.DeDocketOutstanding.DeDocketId))
                .ForMember(vm => vm.Instruction, domain => domain.MapFrom(d => d.DeDocketOutstanding.Instruction))
                .ForMember(vm => vm.OldInstruction, domain => domain.MapFrom(d => d.DeDocketOutstanding.Instruction))
                .ForMember(vm => vm.DeDocketRemarks, domain => domain.MapFrom(d => d.DeDocketOutstanding.DeDocketRemarks))
                .ForMember(vm => vm.DeDocketRemarks, domain => domain.MapFrom(d => d.DeDocketOutstanding.DeDocketRemarks))
                .ForMember(vm => vm.InstructedBy, domain => domain.MapFrom(d => d.DeDocketOutstanding.InstructedBy))
                .ForMember(vm => vm.InstructionDate, domain => domain.MapFrom(d => d.DeDocketOutstanding.InstructionDate))
                .ForMember(vm => vm.InstructionCompleted, domain => domain.MapFrom(d => d.DeDocketOutstanding != null ? d.DeDocketOutstanding.InstructionCompleted : false))
                .ForMember(vm => vm.DeDocketCreatedBy, domain => domain.MapFrom(d => d.DeDocketOutstanding.CreatedBy))
                .ForMember(vm => vm.DeDocketDateCreated, domain => domain.MapFrom(d => d.DeDocketOutstanding.DateCreated))
                .ForMember(vm => vm.FileId, domain => domain.MapFrom(d => d.DeDocketOutstanding.FileId))
                .ForMember(vm => vm.DocFile, domain => domain.MapFrom(d => d.DeDocketOutstanding.DocFile))

               .ForMember(vm => vm.CaseInfo, domain => domain.MapFrom(d => "(" + (d.PatActionDueInv.Invention.CaseNumber ?? "") + ")"))
               .ForMember(vm => vm.Title, domain => domain.MapFrom(d => d.PatActionDueInv.Invention.InvTitle));


            CreateMap<ActionDueViewModel, PatDueDateInv>()
                    //.ForMember(d => d.ActId, vw => vw.MapFrom(vw => vw.ActId))
                    .ForMember(d => d.PatActionDueInv, opt => opt.Ignore())
                    .ForMember(d => d.PatIndicator, opt => opt.Ignore())
                    .ForMember(d => d.DueDateInvAttorney, opt => opt.Ignore())
                    .ForMember(d => d.DeDocketOutstanding, opt => opt.MapFrom(vm => new PatDueDateInvDeDocketOutstanding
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

            CreateMap<PatDueDateInvDelegation, DueDateDelegationViewModelDetail>()
                //.ForMember(vm => vm.DelegationId, domain => domain.MapFrom(d => d.DelegationId))
                //.ForMember(vm => vm.ActId, domain => domain.MapFrom(d => d.ActId))
                //.ForMember(vm => vm.DDId, domain => domain.MapFrom(d => d.DDId))
                ;
            CreateMap<PatDueDateInv, DueDateDelegationViewModel>()
                //.ForMember(vm => vm.DDId, domain => domain.MapFrom(d => d.DDId))
                //.ForMember(vm => vm.ActId, domain => domain.MapFrom(d => d.ActId))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDate))
                .ForMember(vm => vm.Indicator, domain => domain.MapFrom(d => d.PatIndicator.Indicator))
                .ForMember(vm => vm.DueDateAttorney, domain => domain.MapFrom(d => d.DueDateInvAttorney.AttorneyName))
                .ForMember(vm => vm.Remarks, domain => domain.MapFrom(d => d.Remarks));
            CreateMap<PatActionDueInv, DueDateDelegationViewModel>()
                //.ForMember(vm => vm.ActId, domain => domain.MapFrom(d => d.ActId))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.ActionType))
                .ForMember(vm => vm.BaseDate, domain => domain.MapFrom(d => d.BaseDate))
                .ForMember(vm => vm.IsOfficeActionDue, domain => domain.MapFrom(d => d.IsOfficeAction))
                .ForMember(vm => vm.ResponsibleAttorney, domain => domain.MapFrom(d => d.Responsible != null ? d.Responsible.AttorneyName : ""))
                .ForMember(vm => vm.Remarks, domain => domain.MapFrom(d => d.Remarks));

            CreateMap<Invention, PatActionDueInvInventionInfoViewModel>();

            CreateMap<PatDueDate, ActionDueViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.PatActionDue.AppId))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.PatActionDue.ActionType))
                .ForMember(vm => vm.ResponsibleID, domain => domain.MapFrom(d => d.PatActionDue.ResponsibleID))
                .ForMember(vm => vm.ResponsibleCode, domain => domain.MapFrom(d => d.PatActionDue.Responsible.AttorneyCode))
                .ForMember(vm => vm.ResponsibleName, domain => domain.MapFrom(d => d.PatActionDue.Responsible.AttorneyName))
                .ForMember(vm => vm.DueDateAttorneyCode, domain => domain.MapFrom(d => d.DueDateAttorney.AttorneyCode))
                .ForMember(vm => vm.DueDateAttorneyName, domain => domain.MapFrom(d => d.DueDateAttorney == null ? "" : d.DueDateAttorney.AttorneyName))
                .ForMember(vm => vm.ComputerGenerated, domain => domain.MapFrom(d => d.PatActionDue.ComputerGenerated))
                .ForMember(vm => vm.DeDocketId, domain => domain.MapFrom(d => d.DeDocketOutstanding.DeDocketId))
                .ForMember(vm => vm.Instruction, domain => domain.MapFrom(d => d.DeDocketOutstanding.Instruction))
                .ForMember(vm => vm.OldInstruction, domain => domain.MapFrom(d => d.DeDocketOutstanding.Instruction))
                .ForMember(vm => vm.DeDocketRemarks, domain => domain.MapFrom(d => d.DeDocketOutstanding.DeDocketRemarks))
                .ForMember(vm => vm.DeDocketRemarks, domain => domain.MapFrom(d => d.DeDocketOutstanding.DeDocketRemarks))
                .ForMember(vm => vm.InstructedBy, domain => domain.MapFrom(d => d.DeDocketOutstanding.InstructedBy))
                .ForMember(vm => vm.InstructionDate, domain => domain.MapFrom(d => d.DeDocketOutstanding.InstructionDate))
                .ForMember(vm => vm.InstructionCompleted, domain => domain.MapFrom(d => d.DeDocketOutstanding != null ? d.DeDocketOutstanding.InstructionCompleted : false))
                .ForMember(vm => vm.DeDocketCreatedBy, domain => domain.MapFrom(d => d.DeDocketOutstanding.CreatedBy))
                .ForMember(vm => vm.DeDocketDateCreated, domain => domain.MapFrom(d => d.DeDocketOutstanding.DateCreated))
                .ForMember(vm => vm.FileId, domain => domain.MapFrom(d => d.DeDocketOutstanding.FileId))
                .ForMember(vm => vm.DocFile, domain => domain.MapFrom(d => d.DeDocketOutstanding.DocFile))

               .ForMember(vm => vm.CaseInfo, domain => domain.MapFrom(d => "(" + (d.PatActionDue.CountryApplication.CaseNumber ?? "") + ", " + (d.PatActionDue.CountryApplication.Country ?? "") + (String.IsNullOrEmpty(d.PatActionDue.CountryApplication.SubCase) ? "" : ", " + d.PatActionDue.CountryApplication.SubCase) + ")"))
               .ForMember(vm => vm.Title, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.AppTitle))
               .ForMember(vm => vm.HasDeDocketInstruction, domain => domain.MapFrom(d => d.DueDateDeDockets.Any()));
               


            CreateMap<ActionDueViewModel, PatDueDate>()
                    .ForMember(d => d.PatActionDue, opt => opt.Ignore())
                    .ForMember(d => d.PatIndicator, opt => opt.Ignore())
                    .ForMember(d => d.DueDateAttorney, opt => opt.Ignore())
                    .ForMember(d => d.DeDocketOutstanding, opt => opt.MapFrom(vm => new PatDueDateDeDocketOutstanding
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
                        FileId=vm.FileId,
                        DocFile=vm.DocFile
                    }));

            CreateMap<PatDueDateDelegation, DueDateDelegationViewModelDetail>();
            CreateMap<PatDueDate, DueDateDelegationViewModel>()
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDate))
                .ForMember(vm => vm.Indicator, domain => domain.MapFrom(d => d.PatIndicator.Indicator))
                .ForMember(vm => vm.DueDateAttorney, domain => domain.MapFrom(d => d.DueDateAttorney.AttorneyName))
                .ForMember(vm => vm.Remarks, domain => domain.MapFrom(d => d.Remarks));
            CreateMap<PatActionDue, DueDateDelegationViewModel>()
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.ActionType))
                .ForMember(vm => vm.BaseDate, domain => domain.MapFrom(d => d.BaseDate))
                .ForMember(vm => vm.IsOfficeActionDue, domain => domain.MapFrom(d => d.IsOfficeAction))
                .ForMember(vm => vm.ResponsibleAttorney, domain => domain.MapFrom(d => d.Responsible != null? d.Responsible.AttorneyName:""))
                .ForMember(vm => vm.Remarks, domain => domain.MapFrom(d => d.Remarks));

            CreateMap<CountryApplication, PatActionDueAppInfoViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(ct => ct.PatCountry.CountryName));

            CreateMap<PatInventorAppAward, PatInventorAwardViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.PatCountryApplication.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.PatCountryApplication.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.PatCountryApplication.SubCase))
                .ForMember(vm => vm.Id, domain => domain.MapFrom(d => d.AppId))
                .ForMember(vm => vm.AwardTypeId, domain => domain.MapFrom(d => d.PatInventorAwardCriteria==null?0:d.PatInventorAwardCriteria.AwardTypeId));

            CreateMap<PatInventorAwardViewModel, PatInventorAppAward>()
               .ForMember(vm => vm.AppId, domain => domain.MapFrom(d => d.Id));

            CreateMap<PatInventorDMSAward, PatInventorAwardViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.Disclosure.DisclosureNumber))
                .ForMember(vm => vm.Id, domain => domain.MapFrom(d => d.DMSId))
                .ForMember(vm => vm.AwardTypeId, domain => domain.MapFrom(d => d.PatInventorAwardCriteria == null ? 0 : d.PatInventorAwardCriteria.AwardTypeId));

            CreateMap<PatInventorAwardViewModel, PatInventorDMSAward>()
               .ForMember(vm => vm.DMSId, domain => domain.MapFrom(d => d.Id));

            CreateMap<PatInventorAwardCriteria, PatInventorAwardCriteriaViewModel>()
                .ForMember(vm => vm.AwardType, domain => domain.MapFrom(d => d.PatInventorAwardType.AwardType));

            // images
            //CreateMap<PatImageInv, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.Invention))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.Invention))
            //    .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(d => d.FileHandler.UserFileName))
            //    .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(d => d.ImageType.ImageTypeName))
            //    .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(d => Helpers.ImageHelper.GetThumbnailIcon(d)));
            //CreateMap<PatImageApp, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.Application))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.Application))
            //    .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(d => d.FileHandler.UserFileName))
            //    .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(d => d.ImageType.ImageTypeName))
            //    .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(d => Helpers.ImageHelper.GetThumbnailIcon(d)));
            //CreateMap<PatImageAct, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.Action))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.Action))
            //    .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(d => d.FileHandler.UserFileName))
            //    .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(d => d.ImageType.ImageTypeName))
            //    .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(d => Helpers.ImageHelper.GetThumbnailIcon(d)));
            //CreateMap<PatImageCost, ImageViewModel>()
            //    .ForMember(vm => vm.ScreenCode, domain => domain.MapFrom(d => ScreenCode.CostTracking))
            //    .ForMember(vm => vm.ScreenImageId, domain => domain.MapFrom(d => d.ImageId.ToString() + "-" + ScreenCode.CostTracking))
            //    .ForMember(vm => vm.UserFileName, domain => domain.MapFrom(d => d.FileHandler.UserFileName))
            //    .ForMember(vm => vm.ImageTypeName, domain => domain.MapFrom(d => d.ImageType.ImageTypeName))
            //    .ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(d => Helpers.ImageHelper.GetThumbnailIcon(d)));


            //CreateMap<ImageViewModel, PatImageApp>()
            //   .ForMember(a => a.CountryApplication, opt => opt.Ignore());
            //CreateMap<ImageViewModel, PatImageAct>()
            //    .ForMember(i => i.PatActionDue, opt => opt.Ignore());
            //CreateMap<ImageViewModel, PatImageCost>()
            //    .ForMember(i => i.PatCostTrack, opt => opt.Ignore());

            CreateMap<CountryApplication, RTSActionSearchDetailViewModel>()
           .ForMember(vm => vm.CountryName, domain => domain.MapFrom(pat => pat.PatCountry.CountryName))
           .ForMember(vm => vm.PLAppId, domain => domain.MapFrom(pat => pat.RTSSearch.PLAppId))
           .ForMember(vm => vm.PLAppNo, domain => domain.MapFrom(pat => pat.RTSSearch.PLAppNo))
           .ForMember(vm => vm.PLFilDate, domain => domain.MapFrom(pat => pat.RTSSearch.PLFilDate));

            //Country Application Web Api
            CreateMap<CountryApplication, CountryApplicationData>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(ca => ca.PatCountry.CountryName))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(ca => ca.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(ca => ca.Agent.AgentName))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(ca => ca.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(ca => ca.Invention.Client.ClientName))
                .ForMember(vm => vm.Attorney1Code, domain => domain.MapFrom(ca => ca.Invention.Attorney1.AttorneyCode))
                .ForMember(vm => vm.Attorney2Code, domain => domain.MapFrom(ca => ca.Invention.Attorney2.AttorneyCode))
                .ForMember(vm => vm.Attorney3Code, domain => domain.MapFrom(ca => ca.Invention.Attorney3.AttorneyCode))
                .ForMember(vm => vm.Attorney4Code, domain => domain.MapFrom(ca => ca.Invention.Attorney4.AttorneyCode))
                .ForMember(vm => vm.Attorney5Code, domain => domain.MapFrom(ca => ca.Invention.Attorney5.AttorneyCode))
                .ForMember(vm => vm.Inventors, domain => domain.MapFrom(ca => ca.Inventors
                    .OrderBy(inv => inv.OrderOfEntry)
                    .Select(inv => new InventorData()
                    {
                        Inventor = inv.InventorAppInventor.Inventor
                    })))
                .ForMember(vm => vm.Owners, domain => domain.MapFrom(ca => ca.Owners
                    .OrderBy(o => o.OrderOfEntry)
                    .Select(o => new OwnerData()
                    {
                        OwnerCode = o.Owner.OwnerCode,
                        OwnerName = o.Owner.OwnerName,
                        Percentage = o.Percentage
                    })))
                .ForMember(vm => vm.ParentCase, domain => domain.MapFrom(ca => (ca.ParentAppId ?? 0) == 0 ? "" : $"{ca.ParentCase.CaseNumber}/{ca.ParentCase.Country}/{ca.ParentCase.SubCase}/{ca.ParentCase.CaseType}"));

            //Cost Tracking Web Api
            CreateMap<PatCostTrack, PatCostTrackingData>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(c => c.PatCountry.CountryName))
                .ForMember(vm => vm.AppTitle, domain => domain.MapFrom(c => c.CountryApplication.AppTitle))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(c => c.CountryApplication.CaseType))
                .ForMember(vm => vm.ApplicationStatus, domain => domain.MapFrom(c => c.CountryApplication.ApplicationStatus))
                .ForMember(vm => vm.AppNumber, domain => domain.MapFrom(c => c.CountryApplication.AppNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(c => c.CountryApplication.FilDate))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(c => c.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(c => c.Agent.AgentName));

            //Actions Web Api
            CreateMap<PatActionDue, ActionDueData>()
                .ForMember(vm => vm.AttorneyCode, domain => domain.MapFrom(a => a.Responsible.AttorneyCode))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(a => a.Responsible.AttorneyName))
                .ForMember(vm => vm.DueDates, domain => domain.MapFrom(a => a.DueDates
                    .OrderByDescending(o => o.DueDate)
                    .Select(d => new DueDateData()
                    {
                        DDId = d.DDId,
                        ActionDue = d.ActionDue,
                        DueDate = d.DueDate,
                        Indicator = d.Indicator,
                        DateTaken = d.DateTaken,
                        AttorneyCode = d.DueDateAttorney.AttorneyCode,
                        AttorneyName = d.DueDateAttorney.AttorneyName,
                        Remarks = d.Remarks
                    })));
            CreateMap<PatDueDate, DueDateData>()
                .ForMember(vm => vm.AttorneyCode, domain => domain.MapFrom(d => d.DueDateAttorney.AttorneyCode))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.DueDateAttorney.AttorneyName));

            // Form Extract
            CreateMap<RTSSearchUSIFW, FormIFWResultsViewModel>()
               .ForMember(vm => vm.PLAppId, domain => domain.MapFrom(i => i.RTSSearch.PLAppId))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(i => i.RTSSearch.PMSCaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(i => i.RTSSearch.PMSCountry))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(i => i.RTSSearch.PMSSubCase))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(i => i.RTSSearch.PMSCaseType))
                .ForMember(vm => vm.AppNo, domain => domain.MapFrom(i => i.RTSSearch.PMSAppNo))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(i => i.RTSSearch.PMSFilDate))
                .ForMember(vm => vm.PatNo, domain => domain.MapFrom(i => i.RTSSearch.PMSPatNo))
                .ForMember(vm => vm.IssDate, domain => domain.MapFrom(i => i.RTSSearch.PMSIssDate))
                .ForMember(vm => vm.ApplicationStatus, domain => domain.MapFrom(i => i.RTSSearch.CountryApplication.ApplicationStatus))
                .ForMember(vm => vm.FormType, domain => domain.MapFrom(i => i.FormIFWDocType.FormIFWFormType.FormType))
                .ForMember(vm => vm.FormName, domain => domain.MapFrom(i => i.FormIFWDocType.FormIFWFormType.FormName));

            CreateMap<RTSSearchUSIFW, FormIFWDetailViewModel>()
               .ForMember(vm => vm.PLAppId, domain => domain.MapFrom(i => i.RTSSearch.PLAppId))
               .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(i => i.RTSSearch.PMSCaseNumber))
               .ForMember(vm => vm.Country, domain => domain.MapFrom(i => i.RTSSearch.PMSCountry))
               .ForMember(vm => vm.SubCase, domain => domain.MapFrom(i => i.RTSSearch.PMSSubCase))
               .ForMember(vm => vm.CaseType, domain => domain.MapFrom(i => i.RTSSearch.PMSCaseType))
               .ForMember(vm => vm.Attorney1, domain => domain.MapFrom(i => i.RTSSearch.CountryApplication.Invention.Attorney1.AttorneyCode))
               .ForMember(vm => vm.Attorney2, domain => domain.MapFrom(i => i.RTSSearch.CountryApplication.Invention.Attorney2.AttorneyCode))
               .ForMember(vm => vm.Attorney3, domain => domain.MapFrom(i => i.RTSSearch.CountryApplication.Invention.Attorney3.AttorneyCode))
               .ForMember(vm => vm.ClientName, domain => domain.MapFrom(i => i.RTSSearch.CountryApplication.Invention.Client.ClientName))
               .ForMember(vm => vm.AppTitle, domain => domain.MapFrom(i => i.RTSSearch.CountryApplication.AppTitle))
               .ForMember(vm => vm.AppNo, domain => domain.MapFrom(i => i.RTSSearch.PMSAppNo))
               .ForMember(vm => vm.FilDate, domain => domain.MapFrom(i => i.RTSSearch.PMSFilDate))
               .ForMember(vm => vm.PatNo, domain => domain.MapFrom(i => i.RTSSearch.PMSPatNo))
               .ForMember(vm => vm.IssDate, domain => domain.MapFrom(i => i.RTSSearch.PMSIssDate))
               .ForMember(vm => vm.PubNo, domain => domain.MapFrom(i => i.RTSSearch.PMSPubNo))
               .ForMember(vm => vm.PubDate, domain => domain.MapFrom(i => i.RTSSearch.PMSPubDate))
               .ForMember(vm => vm.ApplicationStatus, domain => domain.MapFrom(i => i.RTSSearch.CountryApplication.ApplicationStatus))
               .ForMember(vm => vm.FormType, domain => domain.MapFrom(i => i.FormIFWDocType.FormIFWFormType.FormType))
               .ForMember(vm => vm.FormName, domain => domain.MapFrom(i => i.FormIFWDocType.FormIFWFormType.FormName))
               .ForMember(vm => vm.ScanPages, domain => domain.MapFrom(i => i.FormIFWDocType.ScanPages))
               ;

            CreateMap<PatProduct, ProductViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.AppId))
                .ForMember(vm => vm.ProductName, domain => domain.MapFrom(m => m.Product.ProductName));

            CreateMap<ProductViewModel, PatProduct>()
               .ForMember(m => m.AppId, domain => domain.MapFrom(vm => vm.ParentId));

            CreateMap<PatProductInv, ProductViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.InvId))
                .ForMember(vm => vm.ProductName, domain => domain.MapFrom(m => m.Product.ProductName));

            CreateMap<ProductViewModel, PatProductInv>()
               .ForMember(m => m.InvId, domain => domain.MapFrom(vm => vm.ParentId));

            CreateMap<PatProduct, ProductLatestTopSaleViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.AppId))
                .ForMember(vm => vm.ProductName, domain => domain.MapFrom(m => m.Product.ProductName))
                .ForMember(vm => vm.CurrencyType, domain => domain.MapFrom(m => m.Product.ProductLatestTopSale.CurrencyType))
                .ForMember(vm => vm.Yr, domain => domain.MapFrom(m => m.Product.ProductLatestTopSale.Yr))
                .ForMember(vm => vm.Total, domain => domain.MapFrom(m => m.Product.ProductLatestTopSale.Total));


            CreateMap<PatInventor, PatInventorListViewModel>()
                .ForMember(vm => vm.InventorID, domain => domain.MapFrom(m => m.InventorID))
                .ForMember(vm => vm.LastName, domain => domain.MapFrom(m => m.LastName ?? ""))
                .ForMember(vm => vm.FirstName, domain => domain.MapFrom(m => m.FirstName ?? ""))
                .ForMember(vm => vm.MiddleInitial, domain => domain.MapFrom(m => m.MiddleInitial ?? ""))
                .ForMember(vm => vm.Inventor, domain => domain.MapFrom(m => m.Inventor));

            CreateMap<PatIDSRelatedCase, IDSRelatedCaseExportViewModel>();
            CreateMap<PatIDSNonPatLiterature, IDSNonPatLiteratureExportViewModel>();

            CreateMap<PatLicensee, LicenseeViewModel>();
            CreateMap<PatWorkflow, PatWorkflowSearchViewModel>()
                    .ForMember(vm => vm.ScreenName, domain => domain.MapFrom(m => m.SystemScreen.ScreenName));
            CreateMap<PatWorkflow, PatWorkflowDetailViewModel>()
                .ForMember(vm => vm.ScreenName, domain => domain.MapFrom(m => m.SystemScreen.ScreenName));

            CreateMap<PatWorkflowAction, PatWorkflowActionViewModel>();

            CreateMap<PatActionDueAppInfoViewModel, PatActionDueDetailViewModel>();
            CreateMap<PatActionDueInvInventionInfoViewModel, PatActionDueInvDetailViewModel>();
            CreateMap<PatCostTrackingAppInfoViewModel, PatCostTrackingDetailViewModel>();
            CreateMap<PatActionDueAppInfoViewModel, CountryLookupViewModel>();
            CreateMap<PatCostTrackingAppInfoViewModel, CountryLookupViewModel>();
            CreateMap<PatBudgetManagement, PatBudgetManagementViewModel>();
            CreateMap<PatBudgetManagementViewModel, PatBudgetManagement>()
                .ForMember(vm => vm.PatCostType, opt => opt.Ignore())
                .ForMember(vm => vm.PatCountry, opt => opt.Ignore());
            CreateMap<DueDateDeDocket, PatDueDateDeDocket>();
            CreateMap<DueDateDeDocket, PatDueDateInvDeDocket>();

            CreateMap<PatentSearchViewModel, PatentSearchExportViewModel>();

            //Cost Estimator Setup
            CreateMap<PatCEAnnuitySetup, PatCEAnnuitySetupSearchViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName))
                .ForMember(vm => vm.CaseTypes, domain => domain.MapFrom(d => string.IsNullOrEmpty(d.CaseType) ? "" : string.Join(", ", d.CaseType.Split("|", StringSplitOptions.RemoveEmptyEntries).ToList())));
            CreateMap<PatCEAnnuitySetup, PatCEAnnuitySetupDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName))
                .ForMember(vm => vm.ExchangeRate, domain => domain.MapFrom(d => d.PatCurrencyType.ExchangeRate))
                .ForMember(vm => vm.PatCountry, opt => opt.Ignore())
                .ForMember(vm => vm.PatCurrencyType, opt => opt.Ignore());
            CreateMap<PatCEAnnuitySetupDetailViewModel, PatCEAnnuitySetup>()
                .ForMember(vm => vm.PatCountry, opt => opt.Ignore())
                .ForMember(vm => vm.PatCurrencyType, opt => opt.Ignore());

            CreateMap<PatCECountrySetup, PatCECountrySetupSearchViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName));
            CreateMap<PatCECountrySetup, PatCECountrySetupDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName))                
                .ForMember(vm => vm.CaseTypeDescription, domain => domain.MapFrom(d => d.PatCaseType.Description))
                .ForMember(vm => vm.ExchangeRate, domain => domain.MapFrom(d => d.PatCurrencyType.ExchangeRate))
                .ForMember(vm => vm.PatCaseType, opt => opt.Ignore())
                .ForMember(vm => vm.PatCountry, opt => opt.Ignore())
                .ForMember(sm => sm.PatCurrencyType, opt => opt.Ignore());
            CreateMap<PatCECountrySetupDetailViewModel, PatCECountrySetup>()
                .ForMember(vm => vm.PatCaseType, opt => opt.Ignore())
                .ForMember(vm => vm.PatCountry, opt => opt.Ignore())
                .ForMember(vm => vm.PatCurrencyType, opt => opt.Ignore());

            CreateMap<PatCEGeneralSetup, PatCEGeneralSetupSearchViewModel>();
            CreateMap<PatCEGeneralSetup, PatCEGeneralSetupDetailViewModel>();
            CreateMap<PatCEGeneralSetupDetailViewModel, PatCECountrySetup>();

            //Cost Estimator
            CreateMap<PatCostEstimator, PatCostEstimatorSearchViewModel>();

            CreateMap<PatCostEstimator, PatCostEstimatorDetailViewModel>()              
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AppId == 0 ? d.BaseInvention.CaseNumber : d.BaseCountryApplication.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AppId == 0 ? "" : d.BaseCountryApplication.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AppId == 0 ? "" : d.BaseCountryApplication.SubCase))
                .ForMember(vm => vm.PriorityDate, domain => domain.MapFrom(d => d.AppId == 0 ? null : d.BaseCountryApplication.ParentFilDate))
                .ForMember(vm => vm.ApplicationStatus, domain => domain.MapFrom(d => d.AppId == 0 ? "" : d.BaseCountryApplication.ApplicationStatus))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => d.AppId == 0 ? d.BaseInvention.InvTitle : d.BaseCountryApplication.AppTitle));

            CreateMap<PatCostEstimatorDetailViewModel, PatCostEstimator>()
                .ForMember(vm => vm.BaseCountryApplication, opt => opt.Ignore())
                .ForMember(vm => vm.PatCostEstimatorCountries, opt => opt.Ignore());

            CreateMap<PatCostEstimatorCountry, PatCostEstimatorCountryViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(o => o.PatCountry.CountryName))
                .ForMember(vm => vm.PatCountry, opt => opt.Ignore())
                .ForMember(vm => vm.PatCostEstimator, opt => opt.Ignore());
            CreateMap<PatCostEstimatorCountryViewModel, PatCostEstimatorCountry>()
                 .ForMember(m => m.PatCountry, opt => opt.Ignore())
                 .ForMember(m => m.PatCostEstimator, opt => opt.Ignore());

            CreateMap<PatCEQuestionCountry, PatCEQuestionCountryViewModel>()
                .ForMember(vm => vm.Answer, domain => domain.MapFrom(q => q.Answer ?? ""))
                .ForMember(vm => vm.QuestionGuide, domain => domain.MapFrom(q => q.PatCECountryCost.Description))
                .ForMember(vm => vm.AnswerType, domain => domain.MapFrom(q => q.PatCECountryCost.DataType.GetDisplayName()))
                .ForMember(vm => vm.SelectionItems, domain => domain.MapFrom(q => q.PatCECountryCost.PatCECountryCostChilds.Where(d => d.CActiveSwitch == true).OrderBy(o => o.COrderOfEntry).Select(c => c.CDescription).ToList()));
            CreateMap<PatCEQuestionCountryViewModel, PatCEQuestionCountry>()
                .ForMember(q => q.PatCECountryCost, opt => opt.Ignore())
                .ForMember(q => q.CostEstimator, opt => opt.Ignore())
                .ForMember(q => q.PatCECountryCostChild, opt => opt.Ignore());
            CreateMap<PatCEQuestionGeneral, PatCEQuestionGeneralViewModel>()
                .ForMember(vm => vm.Answer, domain => domain.MapFrom(q => q.Answer ?? ""))
                .ForMember(vm => vm.QuestionGuide, domain => domain.MapFrom(q => q.PatCEGeneralCost.Description))
                .ForMember(vm => vm.AnswerType, domain => domain.MapFrom(q => q.PatCEGeneralCost.DataType.GetDisplayName()));
            CreateMap<PatCEQuestionGeneralViewModel, PatCEQuestionGeneral>()
                .ForMember(q => q.PatCEGeneralCost, opt => opt.Ignore())
                .ForMember(q => q.CostEstimator, opt => opt.Ignore());
            //Cost Estimator

            CreateMap<RTSPFSPatentWatchOutput, PatentWatchExportViewModel>();
            CreateMap<RTSPatentWatch, PatentWatchListExportViewModel>();
            CreateMap<ExtendDueDateViewModel, PatDueDateExtension>();
            CreateMap<ExtendDueDateViewModel, PatDueDateInvExtension>();
            CreateMap<RTSBiblioUpdate, RTSCompareExportViewModel>();
        }
    }
}
