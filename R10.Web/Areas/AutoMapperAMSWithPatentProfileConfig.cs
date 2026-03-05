using AutoMapper;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Web.Api.Models;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Models.DashboardViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Threading.Tasks;
using static R10.Web.Areas.AMS.Helpers.Delegates;

namespace R10.Web.Areas
{
    public class AutoMapperAMSWithPatentProfileConfig : Profile
    {
        /*
         * DATA FROM PATENT:
         * CPITitle
         * CPIOwner
         * CPIInventors
         * CPIClient
         * ClientRef
         * CPIAgent
         * CPIAttorney
         */
        public AutoMapperAMSWithPatentProfileConfig()
        {
            AutoMapperAMSWithPatentProfileConfig_Init(new AMSMapperOptions());
        }

        public AutoMapperAMSWithPatentProfileConfig(AMSMapperOptions mapperOptions)
        {
            AutoMapperAMSWithPatentProfileConfig_Init(mapperOptions);
        }

        private void AutoMapperAMSWithPatentProfileConfig_Init(AMSMapperOptions mapperOptions)
        {
            string? clientRefTbl = null;
            string? clientRefFld = null;
            List<int>? family = null;
            List<string>? decisionMakerCpiCodes = null;
            List<string>? decisionMakerClients = null;
            List<int>? decisionMgtConflicts = null;
            bool? hasServiceFee = null;
            bool? hasVAT = null;
            bool? hasClientInstructionRemarks = null;
            bool? isInstructable = null;
            bool? isProductsOn = null;
            bool? isLicenseesOn = null;
            string? colDelim = null;
            string? rowDelim = null;

            GetAnnuityCost? GetAnnuityCost = null;
            IsInGracePeriod? IsInGracePeriod = null;
            IsInstructable? IsInstructable = null;
            IsClientPaymentNeeded? IsClientPaymentNeeded = null;
            GetNewStatus? GetNewStatus = null;

            //PortfolioReview/Instructions
            CreateMap<AMSDue, AMSInstructionViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.AppId, domain => domain.MapFrom(d => d.AMSMain.CountryApplication.AppId))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIOwner :
                                    string.Join(", ", d.AMSMain.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                                    ))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIInventors :
                                    string.Join(", ", d.AMSMain.CountryApplication.Inventors.Select(i => i.InventorAppInventor.Inventor))
                                    ))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 : 
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIAbstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSMain.AMSAbstract.Abstract)))
                .ForMember(vm => vm.CPIPrioNo, domain => domain.MapFrom(d => d.AMSMain.CPIPrioNo))
                .ForMember(vm => vm.CPIPrioDate, domain => domain.MapFrom(d => d.AMSMain.CPIPrioDate))
                .ForMember(vm => vm.CPIPrioCountry, domain => domain.MapFrom(d => d.AMSMain.CPIPrioCountry))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.Instructable, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID) && 
                        (!(d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ||
                        decisionMakerClients.Contains((d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))));
                    else if (mapperOptions.HasRespOfficeFilter)
                        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID) && decisionMakerCpiCodes.Contains(d.AMSMain.CPIClientCode));
                    else
                        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID));
                })
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ? 0 : GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) || 
                            (d.AMSMain.CountryApplication == null ?
                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                            ) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientInstructionType, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstructionType :
                            d.ClientInstructionType);
                    else
                        options.MapFrom(d => d.ClientInstructionType);
                })
                .ForMember(vm => vm.ClientInstruction, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ? 
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().AMSInstrxType.ClientDescription ?? "" :
                            d.ClientInstrxType.ClientDescription ?? "");
                    else
                        options.MapFrom(d => d.ClientInstrxType.ClientDescription ?? "");
                })
                .ForMember(vm => vm.ClientInstrxRemarks, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ?
                            (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ? 
                                d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstrxRemarks ?? "" :
                                d.ClientInstrxRemarks ?? "" : 
                            "");
                    else
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ? d.ClientInstrxRemarks ?? "" : "");
                })
                .ForMember(vm => vm.UseDecisionMgt, options => {
                    if (mapperOptions.HasDecisionMgt)
                        options.MapFrom(d => (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                            true : false); //avoid type conversion error
                    else
                        options.MapFrom(d => false);
                })
                .ForMember(vm => vm.HasDecisionMgtConflict, options => {
                    if (mapperOptions.HasDecisionMgt)
                        options.MapFrom(d => decisionMgtConflicts.Contains(d.DueID));
                    else
                        options.MapFrom(d => false);
                })
                .ForMember(vm => vm.CPIInstructionType, domain => domain.MapFrom(d => d.CPIInstructionType ?? ""))
                .ForMember(vm => vm.IsInstructed, domain => domain.MapFrom(d => string.IsNullOrEmpty(d.ClientInstructionType) && !string.IsNullOrEmpty(d.CPIInstructionType) && d.CPIInstructionType != "HOLD"))
                .ForMember(vm => vm.IsNP, domain => domain.MapFrom(d => (d.PaidThru ?? "") == "NP"))
                .ForMember(vm => vm.HasPatProducts, domain => domain.MapFrom(d => isProductsOn ?? false ? d.AMSMain.CountryApplication.Products.Any() : false))
                .ForMember(vm => vm.HasPatLicensee, domain => domain.MapFrom(d => isLicenseesOn ?? false ? d.AMSMain.CountryApplication.Licensees.Any() : false))
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? 0 : d.AMSMain.CountryApplication.AppId))
                .ForMember(vm => vm.PatentScore, options => {
                    if (mapperOptions.IsPatentScoreOn)
                        options.MapFrom(d => d.AMSMain.CountryApplication == null ? 0 : d.AMSMain.CountryApplication.PatentScore.AverageScore);
                })
                .ForMember(vm => vm.tStamp, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().tStamp :
                            d.tStamp);
                    else
                        options.MapFrom(d => d.tStamp);
                });

            //PortfolioReview/Instructions Report
            CreateMap<AMSDue, AMSInstructionReportViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.AppId, domain => domain.MapFrom(d => d.AMSMain.CountryApplication.AppId))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIOwner :
                                    string.Join(", ", d.AMSMain.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                                    ))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIInventors :
                                    string.Join(", ", d.AMSMain.CountryApplication.Inventors.Select(i => i.InventorAppInventor.Inventor))
                                    ))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIAbstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSMain.AMSAbstract.Abstract)))
                .ForMember(vm => vm.CPIPrioNo, domain => domain.MapFrom(d => d.AMSMain.CPIPrioNo))
                .ForMember(vm => vm.CPIPrioDate, domain => domain.MapFrom(d => d.AMSMain.CPIPrioDate))
                .ForMember(vm => vm.CPIPrioCountry, domain => domain.MapFrom(d => d.AMSMain.CPIPrioCountry))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.Instructable, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID) &&
                        (!(d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ||
                        decisionMakerClients.Contains((d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))));
                    else if (mapperOptions.HasRespOfficeFilter)
                        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID) && decisionMakerCpiCodes.Contains(d.AMSMain.CPIClientCode));
                    else
                        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID));
                })
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ? 0 : GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ||
                            (d.AMSMain.CountryApplication == null ?
                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                            ) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientInstructionType, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstructionType :
                            d.ClientInstructionType);
                    else
                        options.MapFrom(d => d.ClientInstructionType);
                })
                .ForMember(vm => vm.ClientInstruction, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().AMSInstrxType.ClientDescription ?? "" :
                            d.ClientInstrxType.ClientDescription ?? "");
                    else
                        options.MapFrom(d => d.ClientInstrxType.ClientDescription ?? "");
                })
                .ForMember(vm => vm.ClientInstrxRemarks, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ?
                            (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                                d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstrxRemarks ?? "" :
                                d.ClientInstrxRemarks ?? "" :
                            "");
                    else
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ? d.ClientInstrxRemarks ?? "" : "");
                })
                .ForMember(vm => vm.CPIInstructionType, domain => domain.MapFrom(d => d.CPIInstructionType ?? ""))
                .ForMember(vm => vm.IsInstructed, domain => domain.MapFrom(d => string.IsNullOrEmpty(d.ClientInstructionType) && !string.IsNullOrEmpty(d.CPIInstructionType) && d.CPIInstructionType != "HOLD"))
                .ForMember(vm => vm.IsNP, domain => domain.MapFrom(d => (d.PaidThru ?? "") == "NP"))
                .ForMember(vm => vm.HasPatProducts, domain => domain.MapFrom(d => isProductsOn ?? false ? d.AMSMain.CountryApplication.Products.Any() : false))
                .ForMember(vm => vm.HasPatLicensee, domain => domain.MapFrom(d => isLicenseesOn ?? false ? d.AMSMain.CountryApplication.Licensees.Any() : false))
                //.ForMember(vm => vm.tStamp, domain => domain.MapFrom(d => d.tStamp))
                .ForMember(vm => vm.tStamp, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().tStamp :
                            d.tStamp);
                    else
                        options.MapFrom(d => d.tStamp);
                })
                .ForMember(vm => vm.Products, domain => domain.MapFrom(d => !(isProductsOn ?? false) || d.AMSMain.CountryApplication == null ? "" :
                                    string.Join(", ", d.AMSMain.CountryApplication.Products.Select(p => p.Product.ProductName))
                                    ))
                .ForMember(vm => vm.Licensees, domain => domain.MapFrom(d => d.AMSMain.CountryApplication.Licensees
                                                            .Where(l => (isLicenseesOn ?? false))
                                                            .Select(l => new LicenseeExport()
                                                            {
                                                                Licensee = l.Licensee,
                                                                Licensor = l.Licensor,
                                                                LicenseNo = l.LicenseNo,
                                                                LicenseStart = l.LicenseStart,
                                                                LicenseExpire = l.LicenseExpire,
                                                                LicenseRemarks = l.Remarks
                                                            })))
                .ForMember(vm => vm.PatentScore, options => {
                    if (mapperOptions.IsPatentScoreOn)
                        options.MapFrom(d => d.AMSMain.CountryApplication == null ? 0 : d.AMSMain.CountryApplication.PatentScore.AverageScore);
                })
                .ForMember(vm => vm.ClientShowCostToExpiration, domain => domain.MapFrom(d =>
                                                            d.AMSMain.CountryApplication == null ?
                                                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                                                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                                                            ))
                .ForMember(vm => vm.HasDecisionConflict, options => {
                    if (mapperOptions.HasDecisionMgt)
                        options.MapFrom(d => decisionMgtConflicts.Contains(d.DueID));
                    else
                        options.MapFrom(d => false);
                });

            //PortfolioReview/Instructions Export to Excel
            CreateMap<AMSDue, TicklerExport>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIOwner :
                                    string.Join(", ", d.AMSMain.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                                    ))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIInventors :
                                    string.Join(", ", d.AMSMain.CountryApplication.Inventors.Select(i => i.InventorAppInventor.Inventor))
                                    ))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIAbstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSMain.AMSAbstract.Abstract)))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ? 0 : GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ||
                            (d.AMSMain.CountryApplication == null ?
                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                            ) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientInstruction, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().AMSInstrxType.ClientDescription ?? "" :
                            d.ClientInstrxType.ClientDescription ?? "");
                    else
                        options.MapFrom(d => d.ClientInstrxType.ClientDescription ?? "");
                })
                .ForMember(vm => vm.ClientInstrxRemarks, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ?
                            (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                                d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstrxRemarks ?? "" :
                                d.ClientInstrxRemarks ?? "" :
                            "");
                    else
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ? d.ClientInstrxRemarks ?? "" : "");
                })
                .ForMember(vm => vm.Products, domain => domain.MapFrom(d => !(isProductsOn ?? false) || d.AMSMain.CountryApplication == null ? "" :
                                    string.Join(", ", d.AMSMain.CountryApplication.Products.Select(p => p.Product.ProductName))
                                    ))
                .ForMember(vm => vm.Licensees, domain => domain.MapFrom(d => !(isLicenseesOn ?? false) || d.AMSMain.CountryApplication == null ? "" :
                                        string.Join($"{rowDelim}\r\n", d.AMSMain.CountryApplication.Licensees
                                                            .Select(l =>
                                                                (l.Licensee ?? "") + $"{colDelim} " +
                                                                (l.Licensor ?? "") + $"{colDelim} " +
                                                                (l.LicenseNo ?? "") + $"{colDelim} " +
                                                                l.LicenseStart.FormatToDisplay() + $"{colDelim} " +
                                                                l.LicenseExpire.FormatToDisplay()))
                                        ))
                .ForMember(vm => vm.PatentScore, options => {
                    if (mapperOptions.IsPatentScoreOn)
                        options.MapFrom(d => d.AMSMain.CountryApplication == null ? 0 : d.AMSMain.CountryApplication.PatentScore.AverageScore);
                })
                .ForMember(vm => vm.WebLinksUrl, domain =>
                {
                    if (!string.IsNullOrEmpty(mapperOptions.WebLinksBaseUrl))
                        domain.MapFrom(d => $"{mapperOptions.WebLinksBaseUrl}/{d.AnnID}");
                });

            //Web API
            CreateMap<AMSDue, AnnuityDueData>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIOwner :
                                    string.Join(", ", d.AMSMain.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                                    ))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIInventors :
                                    string.Join(", ", d.AMSMain.CountryApplication.Inventors.Select(i => i.InventorAppInventor.Inventor))
                                    ))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIAbstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSMain.AMSAbstract.Abstract)))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ? 0 : GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ||
                            (d.AMSMain.CountryApplication == null ?
                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                            ) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientInstruction, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().AMSInstrxType.ClientDescription ?? "" :
                            d.ClientInstrxType.ClientDescription ?? "");
                    else
                        options.MapFrom(d => d.ClientInstrxType.ClientDescription ?? "");
                })
                .ForMember(vm => vm.ClientInstrxRemarks, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ?
                            (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                                d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstrxRemarks ?? "" :
                                d.ClientInstrxRemarks ?? "" :
                            "");
                    else
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ? d.ClientInstrxRemarks ?? "" : "");
                })
                .ForMember(vm => vm.Products, domain => domain.MapFrom(d => d.AMSMain.CountryApplication.Products
                                                            .Select(p => new ProductData()
                                                            {
                                                                Product = p.Product.ProductName
                                                            }).ToList()))
                .ForMember(vm => vm.Licensees, domain => domain.MapFrom(d => d.AMSMain.CountryApplication.Licensees
                                                            .Select(l => new LicenseeData()
                                                            {
                                                                Licensee = l.Licensee,
                                                                Licensor = l.Licensor,
                                                                LicenseNo = l.LicenseNo,
                                                                LicenseStart = l.LicenseStart,
                                                                LicenseExpire = l.LicenseExpire,
                                                                LicenseRemarks = l.Remarks
                                                            }).ToList()));

            CreateMap<AMSDue, AMSInstructionSortFieldsViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.Instructable, opt => opt.MapFrom(o => isInstructable ?? false))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)));

            CreateMap<AMSDue, AMSInstructionsToCPiViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientName ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.ClientInstrxType.ClientDescription))
                .ForMember(vm => vm.ClientInstrxRemarks, domain => domain.MapFrom(d => (hasClientInstructionRemarks ?? false) ? d.ClientInstrxRemarks : ""))
                .ForMember(vm => vm.CPITaxSchedule, domain => domain.MapFrom(d => d.AMSMain.CPITaxSchedule))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.CPIInvoiceAmount == 0 ? "*" : d.CPIInvoicePaidDate != null ? "P" : ""))
                .ForMember(vm => vm.IsInstructable, opt => opt.MapFrom(d => IsInstructable(d.AnnuityDueDate, d.CPIPaymentDate, d.AMSMain.CPIStopDate, d.CPIGraceDate, d.AMSMain.CPICaseType, d.AMSMain.CPIIssDate, d.AMSMain.Country, d.AMSMain.CPIStatus, d.AMSMain.CPITaxStartDate)))
                .ForMember(vm => vm.IsInGracePeriod, opt => opt.MapFrom(d => IsInGracePeriod(d.CPIGraceDate, d.CPIPaymentDate)))
                //todo: map only if lawfirm
                .ForMember(vm => vm.PayBeforeSending, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.PayBeforeSending : d.AMSMain.CountryApplication.Invention.Client.PayBeforeSending))
                .ForMember(vm => vm.IsClientPaymentNeeded, opt => opt.MapFrom(d => IsClientPaymentNeeded(d.ClientInstructionType, (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.PayBeforeSending : d.AMSMain.CountryApplication.Invention.Client.PayBeforeSending) ?? false)))
                //todo: map only if isSendRemindersToAttorney
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.AMSMain.CPIAttorney))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.AMSMain.Attorney.AttorneyName));


            CreateMap<AMSDue, ClientListViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientName ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""));

            CreateMap<AMSDue, AttorneyListViewModel>()
                .ForMember(vm => vm.AttorneyID, opt => opt.Ignore())
                .ForMember(vm => vm.AttorneyCode, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIAttorney : d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Attorney.AttorneyName ?? "" : d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyName ?? ""));

            CreateMap<AMSMain, ClientListViewModel>()
                .ForMember(vm => vm.ClientID, opt => opt.Ignore())
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIClient : d.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.CountryApplication == null ? d.Client.ClientName ?? "" : d.CountryApplication.Invention.Client.ClientName ?? ""));

            CreateMap<AMSMain, ClientRefListViewModel>()
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.CPIInvClientRef : d.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.CountryApplication.Invention.ClientRef : d.CountryApplication.AppClientRef));

            CreateMap<AMSMain, AgentListViewModel>()
                .ForMember(vm => vm.AgentID, opt => opt.Ignore())
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIAgent : d.CountryApplication.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(d => d.CountryApplication == null ? d.Agent.AgentName ?? "" : d.CountryApplication.Agent.AgentName ?? ""));

            CreateMap<AMSMain, AttorneyListViewModel>()
                .ForMember(vm => vm.AttorneyID, opt => opt.Ignore())
                .ForMember(vm => vm.AttorneyCode, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIAttorney : d.CountryApplication.Invention.Attorney1.AttorneyCode))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.CountryApplication == null ? d.Attorney.AttorneyName ?? "" : d.CountryApplication.Invention.Attorney1.AttorneyName ?? ""));

            CreateMap<AMSMain, AMSMainSearchResultViewModel>()
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPITitle ?? "" : d.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIClient : d.CountryApplication.Invention.Client.ClientCode));

            CreateMap<AMSMain, AMSMainDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName))
                .ForMember(vm => vm.InvId, domain => domain.MapFrom(d => d.CountryApplication == null ? 0 : d.CountryApplication.InvId))
                .ForMember(vm => vm.AppId, domain => domain.MapFrom(d => d.CountryApplication == null ? 0 : d.CountryApplication.AppId))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPITitle ?? "" : d.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIOwner :
                                    string.Join(", ", d.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                                    ))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIInventors :
                                    string.Join(", ", d.CountryApplication.Inventors.OrderBy(ai => ai.OrderOfEntry ).Select(i => i.InventorAppInventor.Inventor))
                                    ))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIClient : d.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.CPIInvClientRef : d.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.CountryApplication.Invention.ClientRef : d.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIAgent, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIAgent : d.CountryApplication.Agent.AgentCode))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIAttorney : d.CountryApplication.Invention.Attorney1.AttorneyCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.CountryApplication == null ? d.Client.ClientName ?? "" : d.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(d => d.CountryApplication == null ? d.Agent.AgentName ?? "" : d.CountryApplication.Agent.AgentName ?? ""))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.CountryApplication == null ? d.Attorney.AttorneyName ?? "" : d.CountryApplication.Invention.Attorney1.AttorneyName ?? ""))
                .ForMember(vm => vm.Abstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSAbstract.Abstract)))
                .ForMember(vm => vm.AbstractSource, domain => domain.MapFrom(d => d.AMSAbstract.SourceData))
                .ForMember(vm => vm.PatAppStatus, domain => domain.MapFrom(d => d.CountryApplication == null ? "" : d.CountryApplication.ApplicationStatus))
                .ForMember(vm => vm.PatCasetype, domain => domain.MapFrom(d => d.CountryApplication == null ? "" : d.CountryApplication.CaseType))
                .ForMember(vm => vm.PatTaxSchedule, domain => domain.MapFrom(d => d.CountryApplication == null ? "" : d.CountryApplication.TaxSchedule))
                .ForMember(vm => vm.HasProducts, domain => domain.MapFrom(d => isProductsOn ?? false ? d.CountryApplication.Products.Any() : false))
                .ForMember(vm => vm.HasLicensees, domain => domain.MapFrom(d => isLicenseesOn ?? false ? d.CountryApplication.Licensees.Any() : false))
                .ForMember(vm => vm.CountryApplicationRespOffice, domain => domain.MapFrom(d => d.CountryApplication == null ? "" : d.CountryApplication.RespOffice));

            CreateMap<AMSMain, QEAmsMainViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPITitle ?? "" : d.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIOwner :
                                    string.Join(", ", d.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                                    ))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIInventors :
                                    string.Join(", ", d.CountryApplication.Inventors.Select(i => i.InventorAppInventor.Inventor))
                                    ))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIClient : d.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.CPIInvClientRef : d.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.CountryApplication.Invention.ClientRef : d.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIAgent, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIAgent : d.CountryApplication.Agent.AgentCode))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIAttorney : d.CountryApplication.Invention.Attorney1.AttorneyCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.CountryApplication == null ? d.Client.ClientName ?? "" : d.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(d => d.CountryApplication == null ? d.Agent.AgentName ?? "" : d.CountryApplication.Agent.AgentName ?? ""))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.CountryApplication == null ? d.Attorney.AttorneyName ?? "" : d.CountryApplication.Invention.Attorney1.AttorneyName ?? ""))
                .ForMember(vm => vm.Abstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSAbstract.Abstract)))
                .ForMember(vm => vm.AbstractSource, domain => domain.MapFrom(d => d.AMSAbstract.SourceData))
                .ForMember(vm => vm.PatAppStatus, domain => domain.MapFrom(d => d.CountryApplication == null ? "" : d.CountryApplication.ApplicationStatus))
                .ForMember(vm => vm.PatCaseType, domain => domain.MapFrom(d => d.CountryApplication == null ? "" : d.CountryApplication.CaseType))
                .ForMember(vm => vm.PatTaxSchedule, domain => domain.MapFrom(d => d.CountryApplication == null ? "" : d.CountryApplication.TaxSchedule))
                .ForMember(vm => vm.Annuities, domain => domain.MapFrom(m => (m.AMSDue
                                                        .Where(d => d.AnnID == m.AnnID && !d.CPIDeleteFlag && !d.IgnoreRecord)
                                                        .Select(d => new QEAmsDueListViewModel()
                                                        {
                                                            AnnuityNoDue = d.AnnuityNoDue,
                                                            AnnuityDueDate = d.AnnuityDueDate,
                                                            AnnuityCost = GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), 0, 0),
                                                            ClientInstruction = d.ClientInstrxType.ClientDescription,
                                                            ClientInstructionDate = d.ClientInstructionDate
                                                        }).ToList()).ToHtmlTable()))
                .ForMember(vm => vm.Products, domain => domain.MapFrom(d => !(isProductsOn ?? false) || d.CountryApplication == null ? "" :
                                    string.Join(", ", d.CountryApplication.Products.Select(p => p.Product.ProductName))
                                    ))
                .ForMember(vm => vm.Licensees, domain => domain.MapFrom(d => !(isLicenseesOn ?? false) || d.CountryApplication == null ? "" : (d.AMSLicensees
                                                        .Select(l => new QEAmsLicenseeViewModel()
                                                        {
                                                            Licensee = l.Licensee,
                                                            Licensor = l.Licensor,
                                                            LicenseNo = l.LicenseNo,
                                                            LicenseStart = l.LicenseStart,
                                                            LicenseExpire = l.LicenseExpire,
                                                        }).ToList()).ToHtmlTable()));            
            
            CreateMap<AMSMain, AmsMainCaseListExportViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.SubCase))
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.CPIClientCode))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.CPITitle))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.CPIAppNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.CPIFilDate))
                .ForMember(vm => vm.CPIPubNo, domain => domain.MapFrom(d => d.CPIPubNo))
                .ForMember(vm => vm.CPIPubDate, domain => domain.MapFrom(d => d.CPIPubDate))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.CPIPatNo))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.CPIIssDate))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.CPIExpireDate));

            CreateMap<AMSMain, CaseListViewModel>()
                .ForMember(vm => vm.Id, domain => domain.MapFrom(d => d.AnnID))
                .ForMember(vm => vm.IdType, domain => domain.MapFrom(d => "main"))
                .ForMember(vm => vm.System, domain => domain.MapFrom(d => SystemType.AMS))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.SubCase))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => d.CPITitle ?? ""))
                .ForMember(vm => vm.Status, domain => domain.MapFrom(d => d.CPIStatus));

            CreateMap<AMSDue, AMSDueDetailViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientName ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSMain.CPIIssDate))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                //ANNUITY COST DOES NOT INCLUDE SERVICE FEE AND VAT
                .ForMember(vm => vm.AnnuityCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), 0, 0)))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.ClientInstrxType.ClientDescription))
                .ForMember(vm => vm.ClientInstrxRemarks, domain => domain.MapFrom(d => (hasClientInstructionRemarks ?? false) ? d.ClientInstrxRemarks : ""))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.CPIInvoiceAmount == 0 ? "*" : d.CPIInvoicePaidDate != null ? "P" : ""))
                .ForMember(vm => vm.PayBeforeSending, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.PayBeforeSending : d.AMSMain.CountryApplication.Invention.Client.PayBeforeSending))
                .ForMember(vm => vm.UseDecisionMgt, options => {
                    if (mapperOptions.HasDecisionMgt)
                        options.MapFrom(d => (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                            true : false); //avoid type conversion error
                    else
                        options.MapFrom(d => false);
                })
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => 
                            (d.AMSMain.CountryApplication == null ?
                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                            ) ? 0 : d.CostToExpiration));

            CreateMap<AMSDue, QEAmsDueViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientName ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSMain.CPIIssDate))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                //ANNUITY COST DOES NOT INCLUDE SERVICE FEE AND VAT
                .ForMember(vm => vm.AnnuityCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), 0, 0)))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.ClientInstrxType.ClientDescription))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.CPIInvoiceAmount == 0 ? "*" : d.CPIInvoicePaidDate != null ? "P" : ""));

            CreateMap<AMSDue, CaseListViewModel>()
                .ForMember(vm => vm.Id, domain => domain.MapFrom(d => d.AnnID))
                .ForMember(vm => vm.IdType, domain => domain.MapFrom(d => "main"))
                .ForMember(vm => vm.System, domain => domain.MapFrom(d => SystemType.AMS))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.Status, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.AnnuityDueDate))
                .ForMember(vm => vm.IsPastDue, domain => domain.MapFrom(d => d.AnnuityDueDate < DateTime.Now.Date ? 1 : 0));

            CreateMap<AMSDue, AmsCaseListExportViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIPubNo, domain => domain.MapFrom(d => d.AMSMain.CPIPubNo))
                .ForMember(vm => vm.CPIPubDate, domain => domain.MapFrom(d => d.AMSMain.CPIPubDate))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSMain.CPIIssDate))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.AnnuityDueDate, domain => domain.MapFrom(d => d.AnnuityDueDate))
                .ForMember(vm => vm.AnnuityCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)));

            //STATUS UPDATE (INTEGRATED ONLY)
            CreateMap<AMSStatusChangeLog, AMSStatusUpdateViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSDue.AMSMain.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSDue.AMSMain.SubCase))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIIssDate))
                .ForMember(vm => vm.AppId, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.AppId))
                .ForMember(vm => vm.AppNumber, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.AppNumber ?? ""))
                .ForMember(vm => vm.PatNumber, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.PatNumber ?? ""))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.FilDate))
                .ForMember(vm => vm.IssDate, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.IssDate))
                .ForMember(vm => vm.ApplicationStatus, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.ApplicationStatus ?? ""))
                .ForMember(vm => vm.UpdateStatus, domain => domain.MapFrom(d => GetNewStatus(d.TriggerInstructionType, d.TriggerInstrxType.ClientApplicationStatus, d.AMSDue.AMSMain.CountryApplication.FilDate, d.AMSDue.AMSMain.CountryApplication.PubDate, d.AMSDue.AMSMain.CountryApplication.IssDate)))
                .ForMember(vm => vm.AnnuityYear, domain => domain.MapFrom(d => d.AMSDue.AnnuityYear))
                .ForMember(vm => vm.PaymentType, domain => domain.MapFrom(d => d.AMSDue.PaymentType))
                .ForMember(vm => vm.AnnuityDueDate, domain => domain.MapFrom(d => d.AMSDue.AnnuityDueDate))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.TriggerInstrxType.ClientDescription))
                .ForMember(vm => vm.Remarks, domain => domain.MapFrom(d => d.Remarks ?? ""))
                .ForMember(vm => vm.AMSMain, opt => opt.Ignore())
                .ForMember(vm => vm.AMSDue, opt => opt.Ignore())
                .ForMember(vm => vm.TriggerInstrxType, opt => opt.Ignore());

            CreateMap<AMSStatusChangeLog, ClientListViewModel>()
                .ForMember(vm => vm.ClientID, opt => opt.Ignore())
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""));

            CreateMap<AMSStatusChangeLog, AgentListViewModel>()
                .ForMember(vm => vm.AgentID, opt => opt.Ignore())
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.Agent.AgentCode))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.Agent.AgentName ?? ""));

            CreateMap<AMSStatusChangeLog, AttorneyListViewModel>()
                .ForMember(vm => vm.AttorneyID, opt => opt.Ignore())
                .ForMember(vm => vm.AttorneyCode, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication.Invention.Attorney1.AttorneyName ?? ""));

            CreateMap<AMSStatusChangeLog, CountryLookupViewModel>()
                .ForMember(vm => vm.CountryID, domain => domain.MapFrom(d => d.AMSDue.AMSMain.PatCountry.CountryID))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSDue.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSDue.AMSMain.PatCountry.CountryName ?? ""));

            //COST PROJECTION REPORT
            CreateMap<AMSProjection, AMSCostProjectionReportViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))                
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientCode ?? ""))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientName ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIOwner :
                                    string.Join(", ", d.AMSMain.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                                    ))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.AMSMain.CPIAttorney))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPubNo, domain => domain.MapFrom(d => d.AMSMain.CPIPubNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIPubDate, domain => domain.MapFrom(d => d.AMSMain.CPIPubDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSMain.CPIIssDate))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.CPIInvoiceAmount == 0 ? "*" : d.CPIInvoicePaidDate != null ? "P" : ""))
                .ForMember(vm => vm.CurrencySymbol, domain => domain.MapFrom(d => d.CurrencyType == null ? "" : d.CurrencyType.Symbol != null ? d.CurrencyType.Symbol : ""))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d =>
                            (d.AMSMain.CountryApplication == null ?
                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                            ) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.HasPatLicensee, domain => domain.MapFrom(d => isLicenseesOn ?? false ? d.AMSMain.CountryApplication.Licensees.Any() : false))
                .ForMember(vm => vm.Licensees, domain => domain.MapFrom(d => d.AMSMain.CountryApplication.Licensees
                                                            .Where(l => (isLicenseesOn ?? false))
                                                            .Select(l => new LicenseeExport()
                                                            {
                                                                Licensee = l.Licensee,
                                                                Licensor = l.Licensor,
                                                                LicenseNo = l.LicenseNo,
                                                                LicenseStart = l.LicenseStart,
                                                                LicenseExpire = l.LicenseExpire,
                                                                LicenseRemarks = l.Remarks
                                                            })))
                .ForMember(vm => vm.ConcatLicensees, domain => domain.MapFrom(d => 
                                                            string.Join(";\n", d.AMSMain.CountryApplication.Licensees.Where(l => isLicenseesOn == null).Select(l=>l.Licensee+", " + l.Licensor + ", " + l.LicenseNo + ", " + l.LicenseStart.FormatToDisplay() + ", " + l.LicenseExpire.FormatToDisplay() + ", " + l.Remarks))
                                                            ))
                .ForMember(vm => vm.ClientShowCostToExpiration, domain => domain.MapFrom(d =>
                                                            d.AMSMain.CountryApplication == null ?
                                                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                                                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                                                            ))
                .ForMember(vm => vm.Rate, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? 0 : d.AMSMain.CountryApplication.PatentScore == null?0: d.AMSMain.CountryApplication.PatentScore.AverageScore));

            //COST Summary REPORT
            CreateMap<AMSProjection, AMSCostSummaryReportViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientCode ?? ""))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientName ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIOwner :
                                    string.Join(", ", d.AMSMain.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                                    ))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.AMSMain.CPIAttorney))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPubNo, domain => domain.MapFrom(d => d.AMSMain.CPIPubNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIPubDate, domain => domain.MapFrom(d => d.AMSMain.CPIPubDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSMain.CPIIssDate))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.CPIInvoiceAmount == 0 ? "*" : d.CPIInvoicePaidDate != null ? "P" : ""))
                .ForMember(vm => vm.CurrencySymbol, domain => domain.MapFrom(d => d.CurrencyType == null ? "" : d.CurrencyType.Symbol != null ? d.CurrencyType.Symbol : ""))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d =>
                            (d.AMSMain.CountryApplication == null ?
                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                            ) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientShowCostToExpiration, domain => domain.MapFrom(d =>
                                                            d.AMSMain.CountryApplication == null ?
                                                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                                                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                                                            ));

            //Payment Confirmation REPORT
            CreateMap<AMSProjection, AMSPaymentConfirmationReportViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientName ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIOwner :
                                    string.Join(", ", d.AMSMain.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                                    ))
                .ForMember(vm => vm.ClientStatus, domain => domain.MapFrom(d => d.AMSMain.CountryApplication.ApplicationStatus))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.AMSMain.CPIAttorney))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIAppPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo==null || d.AMSMain.CPIPatNo==""?d.AMSMain.CPIAppNo:d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIPubNo, domain => domain.MapFrom(d => d.AMSMain.CPIPubNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                //.ForMember(vm => vm.CPIPaymentDate, domain => domain.MapFrom(d => d.CPIPaymentDate))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIPubDate, domain => domain.MapFrom(d => d.AMSMain.CPIPubDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSMain.CPIIssDate))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.CurrencySymbol, domain => domain.MapFrom(d => d.CurrencyType == null ? "" : d.CurrencyType.Symbol != null ? d.CurrencyType.Symbol : ""))
                //.ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                //Exlcude service fee and VAT
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), 0, 0)))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.CPIInvoiceAmount == 0 ? "*" : d.CPIInvoicePaidDate != null ? "P" : "")).ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d =>
                            (d.AMSMain.CountryApplication == null ?
                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                            ) ? 0 : d.CostToExpiration));


            //REMINDER REPORT
            CreateMap<AMSDue, AMSReminderReportViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientName ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.AMSMain.CPIAttorney))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSMain.CPIIssDate))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.CPIInvoiceAmount == 0 ? "*" : d.CPIInvoicePaidDate != null ? "P" : ""))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.ClientInstrxType.ClientDescription))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d =>
                            (d.AMSMain.CountryApplication == null ?
                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                            ) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientShowCostToExpiration, domain => domain.MapFrom(d =>
                                                            d.AMSMain.CountryApplication == null ?
                                                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                                                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                                                            ));

            //Action Due Print Screen
            CreateMap<AMSDue, AMSAnnuityDuePrintScreenViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPubNo, domain => domain.MapFrom(d => d.AMSMain.CPIPubNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIPubDate, domain => domain.MapFrom(d => d.AMSMain.CPIPubDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSMain.CPIIssDate))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.PayBeforeSending, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.PayBeforeSending : d.AMSMain.CountryApplication.Invention.Client.PayBeforeSending))
                .ForMember(vm => vm.AnnuityCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), 0, 0)))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d =>
                            (d.AMSMain.CountryApplication == null ?
                            (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) :
                            (d.AMSMain.CountryApplication.Invention.Client != null && !(d.AMSMain.CountryApplication.Invention.Client.ShowCostToExpiration ?? false))
                            ) ? 0 : d.CostToExpiration));

            //Main Print Screen
            CreateMap<AMSDue, AMSMainPrintScreenViewModel>()
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.CPIClientName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientName ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CPIOwner))
                .ForMember(vm => vm.CPIAgent, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIAgent : d.AMSMain.CountryApplication.Agent.AgentCode))
                .ForMember(vm => vm.CPIAgentName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Agent.AgentName ?? "" : d.AMSMain.CountryApplication.Agent.AgentName ?? ""))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIAttorney : d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode))
                .ForMember(vm => vm.CPIAttorneyName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Attorney.AttorneyName ?? "" : d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyName ?? ""))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPubNo, domain => domain.MapFrom(d => d.AMSMain.CPIPubNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIPubDate, domain => domain.MapFrom(d => d.AMSMain.CPIPubDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSMain.CPIIssDate))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.CPIEPOCerNo, domain => domain.MapFrom(d => d.AMSMain.CPIEPOCerNo))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.PatCaseType, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? "" : d.AMSMain.CountryApplication.CaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.PatAppStatus, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? "" : d.AMSMain.CountryApplication.ApplicationStatus))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIClientRef2, domain => domain.MapFrom(d => d.AMSMain.CPIClientRef2))
                .ForMember(vm => vm.CPITaxSchedule, domain => domain.MapFrom(d => d.AMSMain.CPITaxSchedule))
                .ForMember(vm => vm.PatTaxSchedule, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? "" : d.AMSMain.CountryApplication.TaxSchedule))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSMain.CPIInventors))
                .ForMember(vm => vm.CPILocTitle, domain => domain.MapFrom(d => d.AMSMain.CPILocTitle))
                .ForMember(vm => vm.CPIPrioCountry, domain => domain.MapFrom(d => d.AMSMain.CPIPrioCountry))
                .ForMember(vm => vm.CPIPrioNo, domain => domain.MapFrom(d => d.AMSMain.CPIPrioNo))
                .ForMember(vm => vm.CPIPrioDate, domain => domain.MapFrom(d => d.AMSMain.CPIPrioDate))
                .ForMember(vm => vm.CPIPCTNo, domain => domain.MapFrom(d => d.AMSMain.CPIPCTNo))
                .ForMember(vm => vm.CPIPCTDate, domain => domain.MapFrom(d => d.AMSMain.CPIPCTDate))
                .ForMember(vm => vm.Remarks, domain => domain.MapFrom(d => d.AMSMain.Remarks))
                .ForMember(vm => vm.AbstractSourceData, domain => domain.MapFrom(d => d.AMSMain.AMSAbstract.SourceData))
                .ForMember(vm => vm.Abstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSMain.AMSAbstract.Abstract)))
                .ForMember(vm => vm.CreatedBy, domain => domain.MapFrom(d => d.AMSMain.CreatedBy))
                .ForMember(vm => vm.DateCreated, domain => domain.MapFrom(d => d.AMSMain.DateCreated))
                .ForMember(vm => vm.UpdatedBy, domain => domain.MapFrom(d => d.AMSMain.UpdatedBy))
                .ForMember(vm => vm.LastUpdate, domain => domain.MapFrom(d => d.AMSMain.LastUpdate))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPIEPONatNo, domain => domain.MapFrom(d => d.AMSMain.CPIEPONatNo))
                .ForMember(vm => vm.AnnuityCost, domain => domain.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), 0, 0)))
                ;

            //Main Print Screen
            CreateMap<AMSMain, AMSMainPrintScreenViewModel>()
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPITitle ?? "" : d.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIClient : d.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.CPIClientName, domain => domain.MapFrom(d => d.CountryApplication == null ? d.Client.ClientName ?? "" : d.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.CPIAgent, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIAgent : d.CountryApplication.Agent.AgentCode))
                .ForMember(vm => vm.CPIAgentName, domain => domain.MapFrom(d => d.CountryApplication == null ? d.Agent.AgentName ?? "" : d.CountryApplication.Agent.AgentName ?? ""))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.CountryApplication == null ? d.CPIAttorney : d.CountryApplication.Invention.Attorney1.AttorneyCode))
                .ForMember(vm => vm.CPIAttorneyName, domain => domain.MapFrom(d => d.CountryApplication == null ? d.Attorney.AttorneyName ?? "" : d.CountryApplication.Invention.Attorney1.AttorneyName ?? ""))
                .ForMember(vm => vm.PatCaseType, domain => domain.MapFrom(d => d.CountryApplication == null ? "" : d.CountryApplication.CaseType))
                .ForMember(vm => vm.PatAppStatus, domain => domain.MapFrom(d => d.CountryApplication == null ? "" : d.CountryApplication.ApplicationStatus))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.CPIInvClientRef : d.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.CountryApplication.Invention.ClientRef : d.CountryApplication.AppClientRef))
                .ForMember(vm => vm.PatTaxSchedule, domain => domain.MapFrom(d => d.CountryApplication == null ? "" : d.CountryApplication.TaxSchedule))
                .ForMember(vm => vm.AbstractSourceData, domain => domain.MapFrom(d => d.AMSAbstract.SourceData))
                .ForMember(vm => vm.Abstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSAbstract.Abstract)));

            //CLIENT CONFIRMATION REPORT
            CreateMap<AMSInstrxCPiLogDetail, AMSClientConfirmationReportViewModel>()
                .ForMember(vm => vm.AnnID, domain => domain.MapFrom(d => d.AMSDue.AnnID))
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSDue.AMSMain.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSDue.AMSMain.SubCase))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication == null ? d.AMSDue.AMSMain.CPIClient : d.AMSDue.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication == null ? d.AMSDue.AMSMain.Client.ClientName ?? "" : d.AMSDue.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication == null ? d.AMSDue.AMSMain.CPITitle ?? "" : d.AMSDue.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication == null ? d.AMSDue.AMSMain.CPIOwner :
                                    string.Join(", ", d.AMSDue.AMSMain.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                                    ))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication == null ? d.AMSDue.AMSMain.CPIInventors :
                                    string.Join(", ", d.AMSDue.AMSMain.CountryApplication.Inventors.Select(i => i.InventorAppInventor.Inventor))
                                    ))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPubNo, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIPubNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIPubDate, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIPubDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIIssDate))
                .ForMember(vm => vm.PaymentType, domain => domain.MapFrom(d => d.AMSDue.PaymentType))
                .ForMember(vm => vm.AnnuityDueDate, domain => domain.MapFrom(d => d.AMSDue.AnnuityDueDate))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.AMSDue.PaymentType, d.AMSDue.CPIInvoiceAmount, d.AMSDue.CPIReviewAmount, d.AMSDue.CPIReminderFaxAmount, d.AMSDue.CPISettleAmount, (d.AMSDue.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.AMSDue.ServiceFee : 0, (hasVAT ?? false) ? d.AMSDue.VATAmount : 0)))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.AMSDue.CPIInvoiceAmount == 0 ? "*" : d.AMSDue.CPIInvoicePaidDate != null ? "P" : ""))
                .ForMember(vm => vm.ClientInstructionType, domain => domain.MapFrom(d => d.SentInstructionType))
                .ForMember(vm => vm.ClientInstructionDesc, domain => domain.MapFrom(d => d.SentInstrxType.ClientDescription))
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(d => d.SentInstructionDate));

            //AGENT CONFIRMATION REPORT
            CreateMap<AMSInstrxCPiLogDetail, AMSAgentConfirmationReportViewModel>()
                .ForMember(vm => vm.AnnID, domain => domain.MapFrom(d => d.AMSDue.AnnID))
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSDue.AMSMain.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSDue.AMSMain.SubCase))
                .ForMember(vm => vm.CPIAgent, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication == null ? d.AMSDue.AMSMain.CPIAgent : d.AMSDue.AMSMain.CountryApplication.Agent.AgentCode))
                .ForMember(vm => vm.CPIAgentRef, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIAgentRef))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication == null ? d.AMSDue.AMSMain.CPIClient : d.AMSDue.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication == null ? d.AMSDue.AMSMain.Client.ClientName ?? "" : d.AMSDue.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication == null ? d.AMSDue.AMSMain.CPITitle ?? "" : d.AMSDue.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication == null ? d.AMSDue.AMSMain.CPIOwner :
                                    string.Join(", ", d.AMSDue.AMSMain.CountryApplication.Owners.Select(o => o.Owner.OwnerName))
                                    ))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CountryApplication == null ? d.AMSDue.AMSMain.CPIInventors :
                                    string.Join(", ", d.AMSDue.AMSMain.CountryApplication.Inventors.Select(i => i.InventorAppInventor.Inventor))
                                    ))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPubNo, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIPubNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIPubDate, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIPubDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIIssDate))
                .ForMember(vm => vm.PaymentType, domain => domain.MapFrom(d => d.AMSDue.PaymentType))
                .ForMember(vm => vm.AnnuityDueDate, domain => domain.MapFrom(d => d.AMSDue.AnnuityDueDate))
                .ForMember(vm => vm.ClientInstructionType, domain => domain.MapFrom(d => d.SentInstructionType))
                .ForMember(vm => vm.ClientInstructionDesc, domain => domain.MapFrom(d => d.SentInstrxType.ClientDescription))
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(d => d.SentInstructionDate));

            //Decision Mangement Instruction Conflict Report
            CreateMap<AMSDue, AMSDecisionManagementConflictReportViewModel>()
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.Client.ClientName ?? "" : d.AMSMain.CountryApplication.Invention.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ? 0 : GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)));

            //Payments web api
            CreateMap<AMSDue, PaymentsData>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPITitle ?? "" : d.AMSMain.CountryApplication.AppTitle ?? ""))
                .ForMember(vm => vm.CPIAgent, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIAgent : d.AMSMain.CountryApplication.Agent.AgentCode))
                .ForMember(vm => vm.CPIAgentRef, domain => domain.MapFrom(d => d.AMSMain.CPIAgentRef))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.CPIClientRef, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null || clientRefTbl == AMSClientRefTableOptions.AMS.ToString() ?
                                clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                                clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1 :
                                clientRefTbl == AMSClientRefTableOptions.Invention.ToString() ? d.AMSMain.CountryApplication.Invention.ClientRef : d.AMSMain.CountryApplication.AppClientRef))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIAttorney : d.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIPubNo, domain => domain.MapFrom(d => d.AMSMain.CPIPubNo));
        }
    }
}
