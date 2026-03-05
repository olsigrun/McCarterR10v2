using AutoMapper;
using R10.Core.Entities;
using R10.Core.Entities.RMS;
using R10.Core.Entities.Trademark;
using R10.Web.Areas.RMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using static R10.Web.Areas.RMS.Helpers.Delegates;
using R10.Core;
using R10.Web.Services;

namespace R10.Web.Areas
{
    public class AutoMapperRMSProfileConfig : Profile
    {
        public AutoMapperRMSProfileConfig()
        {
            const string RenewalIndicator = "Ren/Due";

            bool? isProductsOn = null;
            bool? isLicenseesOn = null;
            string? colDelim = null;
            string? rowDelim = null;
            GetTrademarkRenewalDate? GetTrademarkRenewalDate = null;
            string? userId = null;

            CreateMap<RMSReminderSetup, RMSReminderSetupViewModel>()
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.Country ?? ""))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(d => d.CaseType ?? ""))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkCountry.CountryName))
                .ForMember(vm => vm.Description, domain => domain.MapFrom(d => d.TmkCaseType.Description));

            CreateMap<RMSReminderSetupDoc, RMSReminderSetupDocViewModel>()
                .ForMember(vm => vm.DocName, domain => domain.MapFrom(d => d.RMSDoc.Name))
                .ForMember(vm => vm.DocDescription, domain => domain.MapFrom(d => d.RMSDoc.Description))
                .ForMember(vm => vm.RMSReminderSetup, opt => opt.Ignore());

            CreateMap<RMSReminderSetupDocViewModel, RMSReminderSetupDoc>()
                .ForMember(domain => domain.DocId, vm => vm.MapFrom(d => d.RMSDoc.DocId))
                .ForMember(domain => domain.RMSDoc, opt => opt.Ignore());

            CreateMap<RMSReminderSetupDoc, DefaultRequiredDocViewModel>()
                .ForMember(vm => vm.DocId, domain => domain.MapFrom(d => d.DocId))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.RMSReminderSetup.Country))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(d => d.RMSReminderSetup.CaseType))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.RMSReminderSetup.ActionType))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.RMSReminderSetup.ActionDue));

            CreateMap<RMSInstrxTypeActionDetail, RMSInstrxTypeActionDetailViewModel>()
                .ForMember(vm => vm.ClientDescription, domain => domain.MapFrom(d => d.RMSInstrxType.ClientDescription))
                .ForMember(vm => vm.Description, domain => domain.MapFrom(d => d.RMSInstrxType.Description))
                .ForMember(vm => vm.RMSInstrxTypeAction, opt => opt.Ignore());

            CreateMap<RMSInstrxTypeActionDetailViewModel, RMSInstrxTypeActionDetail>()
                .ForMember(domain => domain.InstructionType, vm => vm.MapFrom(d => d.RMSInstrxType.InstructionType))
                .ForMember(domain => domain.RMSInstrxType, opt => opt.Ignore());

            CreateMap<RMSDueDocUploadLog, RMSDueDocUploadLogViewModel>()
                .ForMember(vm => vm.DocFileName, domain => domain.MapFrom(d => string.IsNullOrEmpty(d.DocFileName) ? d.ReasonForChange : d.DocFileName))
                .ForMember(vm => vm.DocName, domain => domain.MapFrom(d => d.RMSDueDoc.RMSDoc.Name))
                .ForMember(vm => vm.DocDescription, domain => domain.MapFrom(d => d.RMSDueDoc.RMSDoc.Description));

            CreateMap<TmkDueDate, ClientListViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Client.ClientName ?? ""));

            //PortfolioReview/Instructions
            CreateMap<TmkDueDate, RMSInstructionViewModel>()
                .ForMember(vm => vm.TmkId, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TmkId))
                .ForMember(vm => vm.ActId, domain => domain.MapFrom(d => d.ActId))
                .ForMember(vm => vm.DueId, domain => domain.MapFrom(d => d.DDId))
                .ForMember(vm => vm.RMSDueId, domain => domain.MapFrom(d => d.RMSDue == null ? 0 : d.RMSDue.DueId))
                .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.RespOffice))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.SubCase))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.CaseType))
                //.ForMember(vm => vm.TrademarkStatus, domain => domain.MapFrom(d => d.TmkTrademark.TrademarkStatus))
                .ForMember(vm => vm.TrademarkName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TrademarkName ?? ""))
                //.ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.TmkTrademark.CountryApplication == null ? d.TmkTrademark.CPIOwner :
                //                    string.Join(", ", d.TmkTrademark.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                //                    ))
                //.ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.TmkTrademark.CountryApplication == null ? d.TmkTrademark.CPIInventors :
                //                    string.Join(", ", d.TmkTrademark.CountryApplication.Inventors.Select(i => i.InventorAppInventor.Inventor))
                //                    ))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Client.ClientName))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.ClientRef))
                //.ForMember(vm => vm.OwnerName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Owners.FirstOrDefault().Owner.OwnerName))
                //multiple tmk owners
                .ForMember(vm => vm.OwnerName, domain => domain.MapFrom(d => string.Join("; ", d.TmkActionDue.TmkTrademark.Owners
                                                        .Select(o => o.Owner.OwnerName))))
                .ForMember(vm => vm.Goods, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TrademarkClasses
                                                        .Select(c => new TrademarkClass() 
                                                        { 
                                                            Class = c.TmkStandardGood.Class, 
                                                            ClassType = c.TmkStandardGood.ClassType, 
                                                            Goods = c.Goods 
                                                        }).ToList()))
                //.ForMember(vm => vm.CPIPrioNo, domain => domain.MapFrom(d => d.TmkTrademark.CPIPrioNo))
                //.ForMember(vm => vm.CPIPrioDate, domain => domain.MapFrom(d => d.TmkTrademark.CPIPrioDate))
                //.ForMember(vm => vm.CPIPrioCountry, domain => domain.MapFrom(d => d.TmkTrademark.CPIPrioCountry))
                //.ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.TmkTrademark.CPIAppNo))
                .ForMember(vm => vm.RegNumber, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.RegNumber))
                .ForMember(vm => vm.RegDate, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.RegDate))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDate))
                //TODO: CHECK RESPOFFICE MODIFY PERMISSION
                //.ForMember(vm => vm.Instructable, options => {
                //    if (mapperOptions.IsDecisionManagementUser)
                //        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID) &&
                //        (!(d.TmkTrademark.CountryApplication == null ? d.TmkTrademark.Client.UseDecisionMgt ?? false : d.TmkTrademark.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ||
                //        decisionMakerClients.Contains((d.TmkTrademark.CountryApplication == null ? d.TmkTrademark.CPIClient : d.TmkTrademark.CountryApplication.Invention.Client.ClientCode))));
                //    else if (mapperOptions.HasRespOfficeFilter)
                //        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID) && decisionMakerCpiCodes.Contains(d.TmkTrademark.CPIClientCode));
                //    else
                //        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID));
                //})
                //.ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ? 0 : GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                //.ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientInstructionType, options => {
                    //if (mapperOptions.IsDecisionManagementUser)
                    //    options.MapFrom(d => (d.TmkTrademark.CountryApplication == null ? d.TmkTrademark.Client.UseDecisionMgt ?? false : d.TmkTrademark.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                    //        d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstructionType :
                    //        d.ClientInstructionType);
                    //else
                        options.MapFrom(d => d.RMSDue.ClientInstructionType ?? "");
                })
                //.ForMember(vm => vm.ClientInstruction, options => {
                //    //if (mapperOptions.IsDecisionManagementUser)
                //    //    options.MapFrom(d => (d.TmkTrademark.CountryApplication == null ? d.TmkTrademark.Client.UseDecisionMgt ?? false : d.TmkTrademark.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                //    //        d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().AMSInstrxType.ClientDescription ?? "" :
                //    //        d.ClientInstrxType.ClientDescription ?? "");
                //    //else
                //        options.MapFrom(d => d.RMSDue.ClientInstrxType.ClientDescription ?? "");
                //})
                //.ForMember(vm => vm.ClientInstrxRemarks, options => {
                //    if (mapperOptions.IsDecisionManagementUser)
                //        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ?
                //            (d.TmkTrademark.CountryApplication == null ? d.TmkTrademark.Client.UseDecisionMgt ?? false : d.TmkTrademark.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                //                d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstrxRemarks ?? "" :
                //                d.ClientInstrxRemarks ?? "" :
                //            "");
                //    else
                //        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ? d.ClientInstrxRemarks ?? "" : "");
                //})
                .ForMember(vm => vm.ClientInstrxRemarks, options => options.MapFrom(d => d.RMSDue.ClientInstrxRemarks ?? ""))
                //.ForMember(vm => vm.UseDecisionMgt, options => {
                //    if (mapperOptions.HasDecisionMgt)
                //        options.MapFrom(d => (d.TmkTrademark.CountryApplication == null ? d.TmkTrademark.Client.UseDecisionMgt ?? false : d.TmkTrademark.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                //            true : false); //avoid type conversion error
                //    else
                //        options.MapFrom(d => false);
                //})
                //.ForMember(vm => vm.HasDecisionMgtConflict, options => {
                //    if (mapperOptions.HasDecisionMgt)
                //        options.MapFrom(d => decisionMgtConflicts.Contains(d.DueID));
                //    else
                //        options.MapFrom(d => false);
                //})
                //.ForMember(vm => vm.CPIInstructionType, domain => domain.MapFrom(d => d.CPIInstructionType ?? ""))
                //.ForMember(vm => vm.IsInstructed, domain => domain.MapFrom(d => string.IsNullOrEmpty(d.ClientInstructionType) && !string.IsNullOrEmpty(d.CPIInstructionType) && d.CPIInstructionType != "HOLD"))
                .ForMember(vm => vm.HasTmkLicensee, domain => domain.MapFrom(d => isLicenseesOn ?? false ? d.TmkActionDue.TmkTrademark.Licensees.Any() : false))
                .ForMember(vm => vm.HasTmkProducts, domain => domain.MapFrom(d => isProductsOn ?? false ? d.TmkActionDue.TmkTrademark.TmkProducts.Any() : false))
                //.ForMember(vm => vm.ImageFile, domain => domain.MapFrom(d => d.TmkTrademark.Images.FirstOrDefault(i => i.IsDefault).ImageFile))
                //.ForMember(vm => vm.ThumbnailFile, domain => domain.MapFrom(d => d.TmkTrademark.Images.FirstOrDefault(i => i.IsDefault).ThumbnailFile))

                .ForMember(vm => vm.DefaultImage, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Images
                    .Where(img => img.IsDefault == true)
                    .OrderByDescending(img => img.IsDefault)
                    .Select(img => new DefaultImageViewModel()
                    {
                        ImageId = img.DocId,
                        ImageFile = img.DocFileName,
                        ImageTitle = img.DocName,
                        ImageTypeName = img.DocType != null ? img.DocType.DocTypeName : "",
                        ThumbnailFile = img.ThumbFileName,
                        IsPublic = !(img.IsPrivate ?? false),
                        System = SystemType.Trademark,
                        ScreenCode = "tmk",
                        Key = d.TmkActionDue.TmkTrademark.TmkId
                    }).FirstOrDefault()))

                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.TmkActionDue.ActionType))
                .ForMember(vm => vm.RMSDueDocs, domain => domain.MapFrom(d => d.RMSDueDocs
                                                                        .Where(doc => doc.RMSDoc.IsEnabled)
                                                                        .Select(doc => new RMSDueDocDetail()
                                                                        {
                                                                            DueDocId = doc.DueDocId,
                                                                            DDId = doc.DDId,
                                                                            DocId = doc.DocId,
                                                                            IsRequired = doc.IsRequired,
                                                                            IsUploaded = doc.IsUploaded,
                                                                            //DateUploaded = doc.DateUploaded,
                                                                            //DateCreated = doc.DateCreated,
                                                                            //CreatedBy = doc.CreatedBy,
                                                                            //LastUpdate = doc.LastUpdate,
                                                                            //UpdatedBy = doc.UpdatedBy,
                                                                            //tStamp= doc.tStamp
                                                                        })))
                .ForMember(vm => vm.HasUploadedDocs, domain => domain.MapFrom(d => d.RMSDueDocs.Any(doc => doc.RMSDueDocsUploadLogs.Any())))
                .ForMember(vm => vm.tStamp, options => {
                    //if (mapperOptions.IsDecisionManagementUser)
                    //    options.MapFrom(d => (d.TmkTrademark.CountryApplication == null ? d.TmkTrademark.Client.UseDecisionMgt ?? false : d.TmkTrademark.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                    //        d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().tStamp :
                    //        d.tStamp);
                    //else
                        options.MapFrom(d => d.RMSDue.tStamp);
                })
                .ForMember(vm => vm.SharePointRecKey, domain => domain.MapFrom(d => SharePointViewModelService.BuildRecKey(d.TmkActionDue.TmkTrademark.CaseNumber, d.TmkActionDue.Country, d.TmkActionDue.SubCase)))
                .ForMember(vm => vm.CostEstimatorId, domain => domain.MapFrom(d => (userId ?? "") == "" ? 0 : d.TmkCostEstimators.Where(c => c.UserId == userId).Select(c => c.KeyId).FirstOrDefault()));

            //Tickler Export
            CreateMap<TmkDueDate, TicklerExport>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.SubCase))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.CaseType))
                .ForMember(vm => vm.TrademarkName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TrademarkName ?? ""))
                //.ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.TmkTrademark.CountryApplication == null ? d.TmkTrademark.CPIOwner :
                //                    string.Join(", ", d.TmkTrademark.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                //                    ))
                //.ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.TmkTrademark.CountryApplication == null ? d.TmkTrademark.CPIInventors :
                //                    string.Join(", ", d.TmkTrademark.CountryApplication.Inventors.Select(i => i.InventorAppInventor.Inventor))
                //                    ))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Client.ClientName))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.ClientRef))
                //.ForMember(vm => vm.OwnerName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Owners.FirstOrDefault().Owner.OwnerName))
                //multiple tmk owners
                .ForMember(vm => vm.OwnerName, domain => domain.MapFrom(d => string.Join("\r\n", d.TmkActionDue.TmkTrademark.Owners
                                                        .Select(o => o.Owner.OwnerName))))
                .ForMember(vm => vm.Goods, domain => domain.MapFrom(d => string.Join("\r\n", d.TmkActionDue.TmkTrademark.TrademarkClasses
                                                        .Select(c => c.TmkStandardGood.Class + " " +
                                                                     c.TmkStandardGood.ClassType + " " + c.Goods
                                                        ))))
                .ForMember(vm => vm.RegNumber, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.RegNumber))
                .ForMember(vm => vm.RegDate, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.RegDate))
                .ForMember(vm => vm.ClientInstruction, options => {
                    //if (mapperOptions.IsDecisionManagementUser)
                    //    options.MapFrom(d => (d.TmkTrademark.CountryApplication == null ? d.TmkTrademark.Client.UseDecisionMgt ?? false : d.TmkTrademark.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                    //        d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().AMSInstrxType.ClientDescription ?? "" :
                    //        d.ClientInstrxType.ClientDescription ?? "");
                    //else
                    options.MapFrom(d => d.RMSDue.ClientInstrxType.ClientDescription ?? "");
                })
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(d => d.RMSDue.ClientInstructionDate))
                .ForMember(vm => vm.ClientInstrxRemarks, domain => domain.MapFrom(d => d.RMSDue.ClientInstrxRemarks ?? ""))
                .ForMember(vm => vm.ImageFile, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Images.FirstOrDefault(i => (bool)i.IsDefault).DocFileName))

                .ForMember(vm => vm.Products, domain => domain.MapFrom(d => !(isProductsOn ?? false) || d.TmkActionDue.TmkTrademark.TmkProducts == null ? "" :
                                    string.Join(", ", d.TmkActionDue.TmkTrademark.TmkProducts.Select(p => p.Product.ProductName))
                                    ))
                .ForMember(vm => vm.Licensees, domain => domain.MapFrom(d => !(isLicenseesOn ?? false) || d.TmkActionDue.TmkTrademark.Licensees == null ? "" :
                                        string.Join($"{rowDelim}\r\n", d.TmkActionDue.TmkTrademark.Licensees
                                                            .Select(l =>
                                                                (l.Licensee ?? "") + $"{colDelim} " +
                                                                (l.Licensor ?? "") + $"{colDelim} " +
                                                                (l.LicenseNo ?? "") + $"{colDelim} " +
                                                                l.LicenseStart.FormatToDisplay() + $"{colDelim} " +
                                                                l.LicenseExpire.FormatToDisplay()))
                                        ));

            //Action Closing
            CreateMap<TmkDueDate, RMSActionCloseViewModel>()
                .ForMember(vm => vm.TmkId, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TmkId))
                .ForMember(vm => vm.ActId, domain => domain.MapFrom(d => d.ActId))
                .ForMember(vm => vm.DueId, domain => domain.MapFrom(d => d.DDId))
                .ForMember(vm => vm.RMSDueId, domain => domain.MapFrom(d => d.RMSDue == null ? 0 : d.RMSDue.DueId))
                .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.RespOffice))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.SubCase))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.CaseType))
                .ForMember(vm => vm.TrademarkName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TrademarkName ?? ""))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Client.ClientName))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.ClientRef))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDate))
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(d => d.RMSDue.ClientInstructionDate))
                .ForMember(vm => vm.ClientInstructionType, domain => domain.MapFrom(d => d.RMSDue.ClientInstructionType ?? ""))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.RMSDue.ClientInstrxType.ClientDescription ?? ""))
                .ForMember(vm => vm.IsRenewal, domain => domain.MapFrom(d => d.Indicator == RenewalIndicator && d.RMSDue.ClientInstrxType.CloseAction))
                .ForMember(vm => vm.HasManualNextRenewalDate, domain => domain.MapFrom(d => d.Indicator == RenewalIndicator && d.RMSDue.NextRenewalDate != null))
                .ForMember(vm => vm.NextRenewalDate, domain => domain.MapFrom(d => d.Indicator != RenewalIndicator || !d.RMSDue.ClientInstrxType.CloseAction ? null :
                    d.RMSDue.NextRenewalDate != null ? d.RMSDue.NextRenewalDate :
                    GetTrademarkRenewalDate(new TmkTrademarkRenewalParameters()
                    {
                        TmkId = d.TmkActionDue.TmkTrademark.TmkId,
                        Country = d.TmkActionDue.TmkTrademark.Country,
                        CaseType = d.TmkActionDue.TmkTrademark.CaseType,
                        FilDate = d.TmkActionDue.TmkTrademark.FilDate,
                        PubDate = d.TmkActionDue.TmkTrademark.PubDate,
                        RegDate = d.TmkActionDue.TmkTrademark.RegDate,
                        PriDate = d.TmkActionDue.TmkTrademark.PriDate,
                        ParentFilDate = d.TmkActionDue.TmkTrademark.ParentFilDate,
                        AllowanceDate = d.TmkActionDue.TmkTrademark.AllowanceDate,
                        LastRenewalDate = d.TmkActionDue.TmkTrademark.NextRenewalDate
                    })))
                .ForMember(vm => vm.Exclude, domain => domain.MapFrom(d => d.RMSDue.Exclude ?? false))
                .ForMember(vm => vm.CanInstructionClose, domain => domain.MapFrom(d => d.RMSDue.ClientInstrxType.CloseAction))
                .ForMember(vm => vm.tStamp, domain => domain.MapFrom(d => d.RMSDue.tStamp));

            //Action Closing Log
            CreateMap<RMSActionCloseLogDue, RMSActionCloseLogDueViewModel>()
                .ForMember(vm => vm.TmkId, domain => domain.MapFrom(d => d.TmkDueDate.TmkActionDue.TmkTrademark.TmkId))
                .ForMember(vm => vm.ActId, domain => domain.MapFrom(d => d.TmkDueDate.ActId))
                .ForMember(vm => vm.DueId, domain => domain.MapFrom(d => d.TmkDueDate.DDId))
                .ForMember(vm => vm.RMSDueId, domain => domain.MapFrom(d => d.TmkDueDate.RMSDue.DueId))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.TmkDueDate.TmkActionDue.TmkTrademark.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.TmkDueDate.TmkActionDue.TmkTrademark.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.TmkDueDate.TmkActionDue.TmkTrademark.SubCase))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.TmkDueDate.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.TmkDueDate.DueDate))
                .ForMember(vm => vm.ClientInstruction, options => {
                    options.MapFrom(d => d.TmkDueDate.RMSDue.ClientInstrxType.ClientDescription ?? "");
                })
                .ForMember(vm => vm.ClientReceiptLetterSentDate, domain => domain.MapFrom(d => d.TmkDueDate.RMSDue.ClientReceiptLetterSentDate))
                .ForMember(vm => vm.ClientInstructionSentToAgent, domain => domain.MapFrom(d => d.TmkDueDate.RMSDue.ClientInstructionSentToAssoc))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.TmkDueDate.TmkActionDue.TmkTrademark.Client.ClientCode))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(d => d.TmkDueDate.TmkActionDue.TmkTrademark.Agent.AgentCode));

            CreateMap<TmkDueDate, RMSActionCloseLogDue>()
                .ForMember(vm => vm.DueId, domain => domain.MapFrom(d => d.DDId))
                .ForMember(vm => vm.ClientInstructionLogId, domain => domain.MapFrom(d => d.RMSDue.ClientInstructionLogId ?? 0))
                .ForMember(vm => vm.SentInstructionDate, domain => domain.MapFrom(d => (DateTime)d.RMSDue.ClientInstructionDate))
                .ForMember(vm => vm.SentInstructionType, domain => domain.MapFrom(d => d.RMSDue.ClientInstructionType))
                .ForMember(vm => vm.NextRenewalDate, domain => domain.MapFrom(d => d.Indicator != RenewalIndicator || !d.RMSDue.ClientInstrxType.CloseAction ? null :
                    d.RMSDue.NextRenewalDate != null ? d.RMSDue.NextRenewalDate :
                    GetTrademarkRenewalDate(new TmkTrademarkRenewalParameters()
                    {
                        TmkId = d.TmkActionDue.TmkTrademark.TmkId,
                        Country = d.TmkActionDue.TmkTrademark.Country,
                        CaseType = d.TmkActionDue.TmkTrademark.CaseType,
                        FilDate = d.TmkActionDue.TmkTrademark.FilDate,
                        PubDate = d.TmkActionDue.TmkTrademark.PubDate,
                        RegDate = d.TmkActionDue.TmkTrademark.RegDate,
                        PriDate = d.TmkActionDue.TmkTrademark.PriDate,
                        ParentFilDate = d.TmkActionDue.TmkTrademark.ParentFilDate,
                        AllowanceDate = d.TmkActionDue.TmkTrademark.AllowanceDate,
                        LastRenewalDate = d.TmkActionDue.TmkTrademark.NextRenewalDate
                    })))
                .ForMember(vm => vm.TmkDueDate, domain => domain.MapFrom(d => new TmkDueDate()
                    {
                        DDId = d.DDId,
                        ActId = d.ActId,
                        TmkActionDue = new TmkActionDue() { ActId = d.TmkActionDue.ActId, TmkId = d.TmkActionDue.TmkId }
                    }))
                .ForMember(vm => vm.CloseAction, domain => domain.MapFrom(d => d.RMSDue.ClientInstrxType.CloseAction));

            //Client Confirmation Report
            CreateMap<RMSActionCloseLogDue, RMSClientConfirmationReportViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.SubCase))
                .ForMember(vm => vm.TrademarkName, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.TrademarkName))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.Client.ClientName))
                .ForMember(vm => vm.AppNo, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.AppNumber))
                .ForMember(vm => vm.PubNo, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.PubNumber))
                .ForMember(vm => vm.RegNo, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.RegNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.FilDate))
                .ForMember(vm => vm.PubDate, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.PubDate))
                .ForMember(vm => vm.RegDate, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.RegDate))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(l => l.TmkDueDate.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(l => l.TmkDueDate.DueDate))
                .ForMember(vm => vm.ClientInstructionType, domain => domain.MapFrom(l => l.SentInstructionType))
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(l => l.SentInstructionDate))
                .ForMember(vm => vm.ClientInstructionDesc, domain => domain.MapFrom(l => l.SentInstrxType.ClientDescription));

            //Agent Responsibility Report
            CreateMap<RMSActionCloseLogDue, RMSAgentConfirmationReportViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.SubCase))
                .ForMember(vm => vm.TrademarkName, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.TrademarkName))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.Agent.AgentCode))
                .ForMember(vm => vm.AgentRef, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.AgentRef))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.Client.ClientName))
                .ForMember(vm => vm.AppNo, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.AppNumber))
                .ForMember(vm => vm.PubNo, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.PubNumber))
                .ForMember(vm => vm.RegNo, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.RegNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.FilDate))
                .ForMember(vm => vm.PubDate, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.PubDate))
                .ForMember(vm => vm.RegDate, domain => domain.MapFrom(l => l.TmkDueDate.TmkActionDue.TmkTrademark.RegDate))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(l => l.TmkDueDate.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(l => l.TmkDueDate.DueDate))
                .ForMember(vm => vm.ClientInstructionType, domain => domain.MapFrom(l => l.SentInstructionType))
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(l => l.SentInstructionDate))
                .ForMember(vm => vm.ClientInstructionDesc, domain => domain.MapFrom(l => l.SentInstrxType.ClientDescription));

            //Reminder Report
            CreateMap<TmkDueDate, RMSReminderReportViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.SubCase))
                .ForMember(vm => vm.TrademarkName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TrademarkName ?? ""))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Client.ClientName))
                .ForMember(vm => vm.AppNo, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.AppNumber))
                .ForMember(vm => vm.PubNo, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.PubNumber))
                .ForMember(vm => vm.RegNo, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.RegNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.FilDate))
                .ForMember(vm => vm.PubDate, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.PubDate))
                .ForMember(vm => vm.RegDate, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.RegDate))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.ClientRef))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => d.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDate))
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(d => d.RMSDue.ClientInstructionDate))
                .ForMember(vm => vm.ClientInstructionType, domain => domain.MapFrom(d => d.RMSDue.ClientInstructionType ?? ""))
                .ForMember(vm => vm.ClientInstructionDesc, domain => domain.MapFrom(d => d.RMSDue.ClientInstrxType.ClientDescription ?? ""));

            //Tickler Report
            CreateMap<TmkDueDate, RMSInstructionReportViewModel>()
                .ForMember(vm => vm.DueId, domain => domain.MapFrom(d => d.DDId))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.SubCase ?? ""))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.CaseType))
                .ForMember(vm => vm.TrademarkName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TrademarkName ?? ""))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Client.ClientCode ?? ""))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.ClientRef ?? ""))
                //.ForMember(vm => vm.OwnerName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Owners.FirstOrDefault().Owner.OwnerName ?? ""))
                //multiple tmk owners
                .ForMember(vm => vm.OwnerName, domain => domain.MapFrom(d => string.Join("\r\n", d.TmkActionDue.TmkTrademark.Owners
                                                        .Select(o => o.Owner.OwnerName))))
                .ForMember(vm => vm.Goods, domain => domain.MapFrom(d => string.Join("\r\n", d.TmkActionDue.TmkTrademark.TrademarkClasses
                                                        .Select(c => c.TmkStandardGood.Class + " " +
                                                                     c.TmkStandardGood.ClassType + " " + c.Goods
                                                        ))))
                .ForMember(vm => vm.RegNumber, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.RegNumber ?? ""))
                .ForMember(vm => vm.RegDate, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.RegDate))
                .ForMember(vm => vm.ClientInstruction, options => options.MapFrom(d => d.RMSDue.ClientInstrxType.ClientDescription ?? ""))

                .ForMember(vm => vm.ImageFile, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Images.FirstOrDefault(i => (bool)i.IsDefault).DocFileName))

                .ForMember(vm => vm.HasTmkLicensee, domain => domain.MapFrom(d => isLicenseesOn ?? false ? d.TmkActionDue.TmkTrademark.Licensees.Any() : false))
                .ForMember(vm => vm.HasTmkProducts, domain => domain.MapFrom(d => isProductsOn ?? false ? d.TmkActionDue.TmkTrademark.TmkProducts.Any() : false))
                .ForMember(vm => vm.Products, domain => domain.MapFrom(d => !(isProductsOn ?? false) || d.TmkActionDue.TmkTrademark.TmkProducts == null ? "" :
                                    string.Join(", ", d.TmkActionDue.TmkTrademark.TmkProducts.Select(p => p.Product.ProductName))
                                    ))
                .ForMember(vm => vm.Licensees, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Licensees
                                                            .Where(l => (isLicenseesOn ?? false))
                                                            .Select(l => new LicenseeExport()
                                                            {
                                                                Licensee = l.Licensee,
                                                                Licensor = l.Licensor,
                                                                LicenseNo = l.LicenseNo,
                                                                LicenseStart = l.LicenseStart,
                                                                LicenseExpire = l.LicenseExpire,
                                                                LicenseRemarks = l.Remarks
                                                            }).ToList()));

            CreateMap<RMSInstrxChangeLog, RMSInstrxChangeLogViewModel>()
                //.ForMember(vm => vm.SentToCPiDate, domain => domain.MapFrom(l => l.RMSInstrxCPiLogDetail.RMSInstrxCPiLog.SendDate))
                .ForMember(vm => vm.ClientInstructionSourceDescription, domain => domain.MapFrom(l =>
                    l.ClientInstructionSource == "E" ? "Portfolio Review" :
                    l.ClientInstructionSource == "I" ? "Instructions" :
                    l.ClientInstructionSource == "D" ? "Decision Management" : l.ClientInstructionSource));

            CreateMap<RMSInstrxTypeActionDetail, RMSInstructionTypeActionDueViewModel>()
                .ForMember(vm => vm.InstructionType, domain => domain.MapFrom(i => i.InstructionType))
                .ForMember(vm => vm.ClientDescription, domain => domain.MapFrom(i => i.RMSInstrxType.ClientDescription))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(i => i.RMSInstrxTypeAction.ActionType));

            CreateMap<TmkDueDate, RMSInstructionTypeViewModel>()
                .ForMember(vm => vm.InstructionType, domain => domain.MapFrom(d => d.RMSDue.ClientInstructionType))
                .ForMember(vm => vm.ClientDescription, domain => domain.MapFrom(d => d.RMSDue.ClientInstrxType.ClientDescription ?? ""));

            CreateMap<TmkDueDate, CountryLookupViewModel>()
                .ForMember(vm => vm.CountryID, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryID))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName ?? ""));

            CreateMap<RMSActionCloseLog, RMSActionCloseLogViewModel>();

            CreateMap<RMSInstrxType, RMSInstrxTypeSearchResultViewModel>();
        }
    }
}
