using AutoMapper;
using Microsoft.EntityFrameworkCore;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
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
    public class AutoMapperAMSProfileConfig : Profile
    {
        public AutoMapperAMSProfileConfig()
        {
            AutoMapperAMSProfileConfig_Init(new AMSMapperOptions());
        }

        public AutoMapperAMSProfileConfig(AMSMapperOptions mapperOptions)
        {
            AutoMapperAMSProfileConfig_Init(mapperOptions);
        }

        private void AutoMapperAMSProfileConfig_Init(AMSMapperOptions mapperOptions)
        {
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

            //Annuity Search page
            CreateMap<AMSMain, AMSMainSearchResultViewModel>()
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.CPITitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.CPIClient));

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

            //PortfolioReview/Instructions
            CreateMap<AMSDue, AMSInstructionViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CPIOwner))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSMain.CPIInventors))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => 
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 : 
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1))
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
                        (!(d.AMSMain.Client.UseDecisionMgt ?? false) || decisionMakerClients.Contains(d.AMSMain.CPIClient)));
                    else if (mapperOptions.HasRespOfficeFilter)
                        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID) && decisionMakerCpiCodes.Contains(d.AMSMain.CPIClientCode));
                    else
                        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID));
                })
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ? 0 : GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) || (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientInstructionType, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.Client.UseDecisionMgt ?? false) ? 
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstructionType :
                            d.ClientInstructionType);
                    else
                        options.MapFrom(d => d.ClientInstructionType);
                })
                .ForMember(vm => vm.ClientInstruction, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.Client.UseDecisionMgt ?? false) ? 
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().AMSInstrxType.ClientDescription ?? "" :
                            d.ClientInstrxType.ClientDescription ?? "");
                    else
                        options.MapFrom(d => d.ClientInstrxType.ClientDescription ?? "");
                })
                .ForMember(vm => vm.ClientInstrxRemarks, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ?
                            (d.AMSMain.Client.UseDecisionMgt ?? false) ? 
                                d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstrxRemarks ?? "" :
                                d.ClientInstrxRemarks ?? "" :
                            "");
                    else
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ? d.ClientInstrxRemarks ?? "" : "");
                })
                .ForMember(vm => vm.UseDecisionMgt, options => {
                    if (mapperOptions.HasDecisionMgt)
                        options.MapFrom(d => (d.AMSMain.Client.UseDecisionMgt ?? false) ? true : false); //avoid type conversion error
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
                .ForMember(vm => vm.HasPatProducts, domain => domain.MapFrom(d => isProductsOn ?? false ? d.AMSMain.AMSProducts.Any() : false))
                .ForMember(vm => vm.HasPatLicensee, domain => domain.MapFrom(d => isLicenseesOn ?? false ? d.AMSMain.AMSLicensees.Any() : false))
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(d => d.AnnID))
                .ForMember(vm => vm.tStamp, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.Client.UseDecisionMgt ?? false) ?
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
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CPIOwner))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSMain.CPIInventors))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1))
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
                        (!(d.AMSMain.Client.UseDecisionMgt ?? false) || decisionMakerClients.Contains(d.AMSMain.CPIClient)));
                    else if (mapperOptions.HasRespOfficeFilter)
                        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID) && decisionMakerCpiCodes.Contains(d.AMSMain.CPIClientCode));
                    else
                        options.MapFrom(d => !family.Any(dueId => dueId == d.DueID));
                })
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ? 0 : GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) || (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientInstructionType, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstructionType :
                            d.ClientInstructionType);
                    else
                        options.MapFrom(d => d.ClientInstructionType);
                })
                .ForMember(vm => vm.ClientInstruction, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().AMSInstrxType.ClientDescription ?? "" :
                            d.ClientInstrxType.ClientDescription ?? "");
                    else
                        options.MapFrom(d => d.ClientInstrxType.ClientDescription ?? "");
                })
                .ForMember(vm => vm.ClientInstrxRemarks, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ?
                            (d.AMSMain.Client.UseDecisionMgt ?? false) ?
                                d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstrxRemarks ?? "" :
                                d.ClientInstrxRemarks ?? "" :
                            "");
                    else
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ? d.ClientInstrxRemarks ?? "" : "");
                })
                .ForMember(vm => vm.CPIInstructionType, domain => domain.MapFrom(d => d.CPIInstructionType ?? ""))
                .ForMember(vm => vm.IsInstructed, domain => domain.MapFrom(d => string.IsNullOrEmpty(d.ClientInstructionType) && !string.IsNullOrEmpty(d.CPIInstructionType) && d.CPIInstructionType != "HOLD"))
                .ForMember(vm => vm.IsNP, domain => domain.MapFrom(d => (d.PaidThru ?? "") == "NP"))
                .ForMember(vm => vm.HasPatProducts, domain => domain.MapFrom(d => isProductsOn ?? false ? d.AMSMain.AMSProducts.Any() : false))
                .ForMember(vm => vm.HasPatLicensee, domain => domain.MapFrom(d => isLicenseesOn ?? false ? d.AMSMain.AMSLicensees.Any() : false))
                .ForMember(vm => vm.tStamp, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().tStamp :
                            d.tStamp);
                    else
                        options.MapFrom(d => d.tStamp);
                })
                .ForMember(vm => vm.Products, domain => domain.MapFrom(d => isProductsOn ?? false ?
                                    string.Join(", ", d.AMSMain.AMSProducts.Select(p => p.Product.ProductName)) : ""
                                    ))
                .ForMember(vm => vm.Licensees, domain => domain.MapFrom(d => d.AMSMain.AMSLicensees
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
                .ForMember(vm => vm.ClientShowCostToExpiration, domain => domain.MapFrom(d =>
                                                            d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)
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
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CPIOwner))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSMain.CPIInventors))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1))
                .ForMember(vm => vm.CPIAbstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSMain.AMSAbstract.Abstract)))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ? 0 : GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) || (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientInstruction, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().AMSInstrxType.ClientDescription ?? "" :
                            d.ClientInstrxType.ClientDescription ?? "");
                    else
                        options.MapFrom(d => d.ClientInstrxType.ClientDescription ?? "");
                })
                .ForMember(vm => vm.ClientInstrxRemarks, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ?
                            (d.AMSMain.Client.UseDecisionMgt ?? false) ?
                                d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstrxRemarks ?? "" :
                                d.ClientInstrxRemarks ?? "" :
                            "");
                    else
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ? d.ClientInstrxRemarks ?? "" : "");
                })
                .ForMember(vm => vm.Products, domain => domain.MapFrom(d => !(isProductsOn ?? false) || d.AMSMain.AMSProducts == null ? "" :
                                    string.Join(", ", d.AMSMain.AMSProducts.Select(p => p.Product.ProductName))
                                    ))
                .ForMember(vm => vm.Licensees, domain => domain.MapFrom(d => !(isLicenseesOn ?? false) || d.AMSMain.AMSLicensees == null ? "" :
                                        string.Join($"{rowDelim}\r\n", d.AMSMain.AMSLicensees
                                                            .Select(l =>
                                                                (l.Licensee ?? "") + $"{colDelim} " +
                                                                (l.Licensor ?? "") + $"{colDelim} " +
                                                                (l.LicenseNo ?? "") + $"{colDelim} " +
                                                                l.LicenseStart.FormatToDisplay() + $"{colDelim} " +
                                                                l.LicenseExpire.FormatToDisplay()))
                                        ))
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
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CPIOwner))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSMain.CPIInventors))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1))
                .ForMember(vm => vm.CPIAbstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSMain.AMSAbstract.Abstract)))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) ? 0 : GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => family.Any(dueId => dueId == d.DueID) || (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientInstruction, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().AMSInstrxType.ClientDescription ?? "" :
                            d.ClientInstrxType.ClientDescription ?? "");
                    else
                        options.MapFrom(d => d.ClientInstrxType.ClientDescription ?? "");
                })
                .ForMember(vm => vm.ClientInstrxRemarks, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ?
                            (d.AMSMain.Client.UseDecisionMgt ?? false) ?
                                d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstrxRemarks ?? "" :
                                d.ClientInstrxRemarks ?? "" :
                            "");
                    else
                        options.MapFrom(d => (hasClientInstructionRemarks ?? false) ? d.ClientInstrxRemarks ?? "" : "");
                })
                .ForMember(vm => vm.Products, domain => domain.MapFrom(d => d.AMSMain.AMSProducts
                                                            .Select(p => new ProductData()
                                                            {
                                                                Product = p.Product.ProductName
                                                            }).ToList()));

            //instructions log web api
            CreateMap<AMSInstrxCPiLogDetail, InstructionData>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSDue.AMSMain.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSDue.AMSMain.SubCase))
                .ForMember(vm => vm.PaymentType, domain => domain.MapFrom(d => d.AMSDue.PaymentType))
                .ForMember(vm => vm.AnnuityYear, domain => domain.MapFrom(d => d.AMSDue.AnnuityYear))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.AMSDue.AnnuityDueDate))
                .ForMember(vm => vm.Instruction, domain => domain.MapFrom(d => d.SentInstrxType.ClientDescription))
                .ForMember(vm => vm.InstructionDate, domain => domain.MapFrom(d => d.AMSInstrxCPiLog.SendDate));

            CreateMap<AMSDue, AMSInstructionSortFieldsViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient))
                .ForMember(vm => vm.Instructable, opt => opt.MapFrom(o => isInstructable ?? false))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)));

            CreateMap<AMSDue, AMSInstructionsToCPiViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.ClientInstrxType.ClientDescription))
                .ForMember(vm => vm.ClientInstrxRemarks, domain => domain.MapFrom(d => (hasClientInstructionRemarks ?? false) ? d.ClientInstrxRemarks : ""))
                .ForMember(vm => vm.CPITaxSchedule, domain => domain.MapFrom(d => d.AMSMain.CPITaxSchedule))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.CPIInvoiceAmount == 0 ? "*" : d.CPIInvoicePaidDate != null ? "P" : ""))
                .ForMember(vm => vm.IsInstructable, opt => opt.MapFrom(d => IsInstructable(d.AnnuityDueDate, d.CPIPaymentDate, d.AMSMain.CPIStopDate, d.CPIGraceDate, d.AMSMain.CPICaseType, d.AMSMain.CPIIssDate, d.AMSMain.Country, d.AMSMain.CPIStatus, d.AMSMain.CPITaxStartDate)))
                .ForMember(vm => vm.IsInGracePeriod, opt => opt.MapFrom(d => IsInGracePeriod(d.CPIGraceDate, d.CPIPaymentDate)))
                //todo: map only if lawfirm
                .ForMember(vm => vm.PayBeforeSending, domain => domain.MapFrom(d => d.AMSMain.Client.PayBeforeSending))
                .ForMember(vm => vm.IsClientPaymentNeeded, opt => opt.MapFrom(d => IsClientPaymentNeeded(d.ClientInstructionType, d.AMSMain.Client.PayBeforeSending ?? false)))
                //todo: map only if isSendRemindersToAttorney
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.AMSMain.CPIAttorney))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.AMSMain.Attorney.AttorneyName));

            CreateMap<AMSDue, SendToCPiDataViewModel>()
                .ForMember(vm => vm.DueID, domain => domain.MapFrom(d => d.DueID))
                .ForMember(vm => vm.Client, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.DocNo, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.CtryWipo, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.PayType, domain => domain.MapFrom(d => d.PaymentType))
                .ForMember(vm => vm.DueYear, domain => domain.MapFrom(d => ((DateTime)d.AnnuityDueDate).Year))
                .ForMember(vm => vm.DueMonth, domain => domain.MapFrom(d => ((DateTime)d.AnnuityDueDate).Month))
                .ForMember(vm => vm.DueDay, domain => domain.MapFrom(d => ((DateTime)d.AnnuityDueDate).Day))
                .ForMember(vm => vm.AppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.PubNo, domain => domain.MapFrom(d => d.AMSMain.CPIPubNo))
                .ForMember(vm => vm.PatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.Tarif, domain => domain.MapFrom(d => d.AMSMain.CPITaxSchedule.Left(2)))
                .ForMember(vm => vm.Instruct, domain => domain.MapFrom(d => d.ClientInstructionType));

            CreateMap<SendToCPiDataViewModel, SendToCPiData>();

            CreateMap<SendToCPiDataViewModel, AMSInstrxCPiLogDetail>()
                .ForMember(domain => domain.DueId, vm => vm.MapFrom(d => d.DueID))
                .ForMember(domain => domain.ClientInstructionLogId, vm => vm.MapFrom(d => d.ClientInstructionLogId))
                .ForMember(domain => domain.SentInstructionType, vm => vm.MapFrom(d => d.Instruct))
                .ForMember(domain => domain.SentInstructionDate, vm => vm.MapFrom(d => d.ClientInstructionDate))
                .ForMember(domain => domain.CPITaxSchedule, vm => vm.MapFrom(d => d.Tarif));

            //send to cpi log detail
            CreateMap<AMSInstrxCPiLogDetail, AMSInstrxCPiLogDetailViewModel>()
                .ForMember(vm => vm.AnnId, domain => domain.MapFrom(d => d.AMSDue.AnnID))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSDue.AMSMain.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSDue.AMSMain.SubCase))
                .ForMember(vm => vm.AnnuityDueDate, domain => domain.MapFrom(d => d.AMSDue.AnnuityDueDate))
                .ForMember(vm => vm.ClientReceiptLetterSentDate, domain => domain.MapFrom(d => d.AMSDue.ClientReceiptLetterSentDate))
                .ForMember(vm => vm.ClientInstructionSentToAgent, domain => domain.MapFrom(d => d.AMSDue.ClientInstructionSentToAgent))
                .ForMember(vm => vm.SentInstruction, domain => domain.MapFrom(d => d.SentInstrxType.ClientDescription))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.AMSDue.PaymentType, d.AMSDue.CPIInvoiceAmount, d.AMSDue.CPIReviewAmount, d.AMSDue.CPIReminderFaxAmount, d.AMSDue.CPISettleAmount, (d.AMSDue.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.AMSDue.ServiceFee : 0, (hasVAT ?? false) ? d.AMSDue.VATAmount : 0)))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.AMSDue.CPIInvoiceAmount == 0 ? "*" : d.AMSDue.CPIInvoicePaidDate != null ? "P" : ""));

            CreateMap<AMSMain, CountryLookupViewModel>()
                .ForMember(vm => vm.CountryID, domain => domain.MapFrom(d => d.PatCountry.CountryID))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName ?? ""));

            CreateMap<AMSMain, ClientListViewModel>()
                .ForMember(vm => vm.ClientID, opt => opt.Ignore())
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.CPIClient))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.Client.ClientName ?? ""));

            CreateMap<AMSMain, ClientRefListViewModel>()
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.CPIInvClientRef : d.CPIClientRef1));

            CreateMap<AMSMain, AgentListViewModel>()
                .ForMember(vm => vm.AgentID, opt => opt.Ignore())
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(d => d.CPIAgent))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(d => d.Agent.AgentName ?? ""));

            CreateMap<AMSMain, AttorneyListViewModel>()
                .ForMember(vm => vm.AttorneyID, opt => opt.Ignore())
                .ForMember(vm => vm.AttorneyCode, domain => domain.MapFrom(d => d.CPIAttorney))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.Attorney.AttorneyName ?? ""));

            CreateMap<AMSMain, OwnerListViewModel>()
                .ForMember(vm => vm.OwnerID, opt => opt.Ignore())
                .ForMember(vm => vm.OwnerCode, opt => opt.Ignore())
                .ForMember(vm => vm.OwnerName, domain => domain.MapFrom(d => d.CPIOwner ?? ""));

            CreateMap<AMSMain, AMSMainDetailViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.CPIInvClientRef : d.CPIClientRef1))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.Client.ClientName ?? ""))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(d => d.Agent.AgentName ?? ""))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.Attorney.AttorneyName ?? ""))
                .ForMember(vm => vm.Abstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSAbstract.Abstract)))
                .ForMember(vm => vm.AbstractSource, domain => domain.MapFrom(d => d.AMSAbstract.SourceData))
                .ForMember(vm => vm.HasProducts, domain => domain.MapFrom(d => isProductsOn ?? false ? d.AMSProducts.Any() : false))
                .ForMember(vm => vm.HasLicensees, domain => domain.MapFrom(d => isLicenseesOn ?? false ? d.AMSLicensees.Any() : false));

            CreateMap<AMSMainDetailViewModel, AMSMain>()
                .ForMember(d => d.AMSDue, opt => opt.Ignore())
                .ForMember(d => d.AMSProjection, opt => opt.Ignore())
                .ForMember(d => d.AMSAbstract, opt => opt.Ignore())
                .ForMember(d => d.PatApplicationStatus, opt => opt.Ignore())
                .ForMember(d => d.CountryApplication, opt => opt.Ignore())
                .ForMember(d => d.Client, opt => opt.Ignore())
                .ForMember(d => d.Agent, opt => opt.Ignore())
                .ForMember(d => d.Attorney, opt => opt.Ignore())
                .ForMember(d => d.PatCountry, opt => opt.Ignore());

            CreateMap<AMSMain, QEAmsMainViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.CPIInvClientRef : d.CPIClientRef1))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.Client.ClientName ?? ""))
                .ForMember(vm => vm.AgentName, domain => domain.MapFrom(d => d.Agent.AgentName ?? ""))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.Attorney.AttorneyName ?? ""))
                .ForMember(vm => vm.Abstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSAbstract.Abstract)))
                .ForMember(vm => vm.AbstractSource, domain => domain.MapFrom(d => d.AMSAbstract.SourceData))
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
                .ForMember(vm => vm.Products, domain => domain.MapFrom(d => isProductsOn ?? false ?
                                    string.Join(", ", d.AMSProducts.Select(p => p.Product.ProductName)) : ""
                                    ))
                .ForMember(vm => vm.Licensees, domain => domain.MapFrom(m => isLicenseesOn ?? false ? (m.AMSLicensees
                                                        .Select(l => new QEAmsLicenseeViewModel()
                                                        {
                                                            Licensee = l.Licensee,
                                                            Licensor = l.Licensor,
                                                            LicenseNo = l.LicenseNo,
                                                            LicenseStart = l.LicenseStart,
                                                            LicenseExpire = l.LicenseExpire,
                                                        }).ToList()).ToHtmlTable() : ""));

            CreateMap<AMSDue, CountryLookupViewModel>()
                .ForMember(vm => vm.CountryID, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryID))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName ?? ""));

            CreateMap<AMSDue, ClientListViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClient))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.Client.ClientName ?? ""));

            CreateMap<AMSDue, AttorneyListViewModel>()
                .ForMember(vm => vm.AttorneyID, opt => opt.Ignore())
                .ForMember(vm => vm.AttorneyCode, domain => domain.MapFrom(d => d.AMSMain.CPIAttorney))
                .ForMember(vm => vm.AttorneyName, domain => domain.MapFrom(d => d.AMSMain.Attorney.AttorneyName ?? ""));

            CreateMap<AMSDue, AMSInstructionTypeViewModel>()
                .ForMember(vm => vm.InstructionType, domain => domain.MapFrom(d => d.ClientInstructionType))
                .ForMember(vm => vm.ClientDescription, domain => domain.MapFrom(d => d.ClientInstrxType.ClientDescription ?? ""));

            CreateMap<AMSDue, AMSInstructionCostViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.ClientInstructionType, options => {
                    if (mapperOptions.IsDecisionManagementUser)
                        options.MapFrom(d => (d.AMSMain.CountryApplication == null ? d.AMSMain.Client.UseDecisionMgt ?? false : d.AMSMain.CountryApplication.Invention.Client.UseDecisionMgt ?? false) ?
                            d.AMSInstrxDecisionMgt.Where(dm => dm.ContactID == mapperOptions.ContactID).FirstOrDefault().ClientInstructionType :
                            d.ClientInstructionType);
                    else
                        options.MapFrom(d => d.ClientInstructionType);
                });

            //ANNUITY COST FLAG
            //CASE d.CPIInvoiceAmount WHEN 0 THEN '*' ELSE CASE WHEN d.CPIInvoicePaidDate IS NULL THEN '' ELSE 'P' END END AS AnnuityCostFlag
            CreateMap<AMSDue, AMSDueListViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                //ANNUITY COST DOES NOT INCLUDE SERVICE FEE AND VAT
                .ForMember(vm => vm.AnnuityCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), 0, 0)))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.CPIInvoiceAmount == 0 ? "*" : d.CPIInvoicePaidDate != null ? "P" : ""))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.ClientInstrxType.ClientDescription))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.tStamp, domain => domain.MapFrom(d => d.tStamp));

            CreateMap<AMSDue, AMSDueSearchResultViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                //ANNUITY COST DOES NOT INCLUDE SERVICE FEE AND VAT
                .ForMember(vm => vm.AnnuityCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), 0, 0)))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.CPIInvoiceAmount == 0 ? "*" : d.CPIInvoicePaidDate != null ? "P" : ""));

            CreateMap<AMSDue, AMSDueDetailViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1))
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
                .ForMember(vm => vm.PayBeforeSending, domain => domain.MapFrom(d => d.AMSMain.Client.PayBeforeSending))
                .ForMember(vm => vm.UseDecisionMgt, options => {
                    if (mapperOptions.HasDecisionMgt)
                        options.MapFrom(d => (d.AMSMain.Client.UseDecisionMgt ?? false) ? true : false); //avoid type conversion error
                    else
                        options.MapFrom(d => false);
                })
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) ? 0 : d.CostToExpiration));

            CreateMap<AMSDue, QEAmsDueViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient ?? ""))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.Client.ClientName ?? ""))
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
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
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

            CreateMap<AMSInstrxChangeLog, AMSInstrxChangeLogViewModel>()
                .ForMember(vm => vm.SentToCPiDate, domain => domain.MapFrom(l => l.AMSInstrxCPiLogDetail.AMSInstrxCPiLog.SendDate))
                .ForMember(vm => vm.ClientInstructionSourceDescription, domain => domain.MapFrom(l => 
                    l.ClientInstructionSource == "E" ? "Portfolio Review" :
                    l.ClientInstructionSource == "I" ? "Instructions" :
                    l.ClientInstructionSource == "D" ? "Decision Management" : l.ClientInstructionSource));

            //COST PROJECTION REPORT
            CreateMap<AMSProjection, AMSCostProjectionReportViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient ?? ""))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CPIOwner))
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
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.HasPatLicensee, domain => domain.MapFrom(d => false))
                .ForMember(vm => vm.Licensees, domain => domain.MapFrom(d => d.AMSMain.AMSLicensees
                                                            .Where(l => (false))
                                                            .Select(l => new LicenseeExport()
                                                            {
                                                                Licensee = l.Licensee,
                                                                Licensor = l.Licensor,
                                                                LicenseNo = l.LicenseNo,
                                                                LicenseStart = l.LicenseStart,
                                                                LicenseExpire = l.LicenseExpire,
                                                                LicenseRemarks = l.Remarks
                                                            })))
                .ForMember(vm => vm.ClientShowCostToExpiration, domain => domain.MapFrom(d =>
                                                            d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)
                                                            ));

            //COST Summary REPORT
            CreateMap<AMSProjection, AMSCostSummaryReportViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient ?? ""))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CPIOwner))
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
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientShowCostToExpiration, domain => domain.MapFrom(d =>
                                                            d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)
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
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CPIOwner))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.AMSMain.CPIAttorney))
                .ForMember(vm => vm.CPIAppPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo == null || d.AMSMain.CPIPatNo == "" ? d.AMSMain.CPIAppNo : d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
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
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.CPIInvoiceAmount == 0 ? "*" : d.CPIInvoicePaidDate != null ? "P" : ""))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) ? 0 : d.CostToExpiration));

            //Product Index REPORT
            CreateMap<AMSProduct, AMSProductIndexReportViewModel>()
                .ForMember(vm => vm.Product, domain => domain.MapFrom(d => d.Product.ProductName))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry == null ? "" : d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.Status, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.Client == null ? "" : d.AMSMain.Client.ClientName))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CPIClientRef1))
                .ForMember(vm => vm.Attorney, domain => domain.MapFrom(d => d.AMSMain.CPIAttorney))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => d.AMSMain.CPITitle))
                .ForMember(vm => vm.OwnerName, domain => domain.MapFrom(d => d.AMSMain.CPIOwner))
                .ForMember(vm => vm.Products, domain => domain.MapFrom(d => d.AMSMain.AMSProducts.Any(a => a.AnnID == d.AnnID && d.ProductId != a.ProductId) ? string.Join(", ", d.AMSMain.AMSProducts.Where(a => a.AnnID == d.AnnID && d.ProductId != a.ProductId).Select(i => i.Product.ProductName)) : ""));

            //REMINDER REPORT
            CreateMap<AMSDue, AMSReminderReportViewModel>()
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.AMSMain.CPIAttorney))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSMain.CPIIssDate))
                .ForMember(vm => vm.TotalCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), (hasServiceFee ?? false) ? d.ServiceFee : 0, (hasVAT ?? false) ? d.VATAmount : 0)))
                .ForMember(vm => vm.AnnuityCostFlag, domain => domain.MapFrom(d => d.CPIInvoiceAmount == 0 ? "*" : d.CPIInvoicePaidDate != null ? "P" : ""))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.ClientInstrxType.ClientDescription))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) ? 0 : d.CostToExpiration))
                .ForMember(vm => vm.ClientShowCostToExpiration, domain => domain.MapFrom(d =>
                                                            d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)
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
                .ForMember(vm => vm.PayBeforeSending, domain => domain.MapFrom(d => d.AMSMain.Client.PayBeforeSending))
                .ForMember(vm => vm.AnnuityCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), 0, 0)))
                .ForMember(vm => vm.CostToExpiration, opt => opt.MapFrom(d => (d.AMSMain.Client != null && !(d.AMSMain.Client.ShowCostToExpiration ?? false)) ? 0 : d.CostToExpiration));

            //Main Print Screen
            CreateMap<AMSDue, AMSMainPrintScreenViewModel>()
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient ))
                .ForMember(vm => vm.CPIClientName, domain => domain.MapFrom(d => d.AMSMain.Client.ClientName ?? ""))
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSMain.CPIOwner))
                .ForMember(vm => vm.CPIAgent, domain => domain.MapFrom(d => d.AMSMain.CPIAgent))
                .ForMember(vm => vm.CPIAgentName, domain => domain.MapFrom(d => d.AMSMain.Agent.AgentName ?? ""))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.AMSMain.CPIAttorney))
                .ForMember(vm => vm.CPIAttorneyName, domain => domain.MapFrom(d => d.AMSMain.Attorney.AttorneyName ?? ""))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPubNo, domain => domain.MapFrom(d => d.AMSMain.CPIPubNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIFilDate, domain => domain.MapFrom(d => d.AMSMain.CPIFilDate))
                .ForMember(vm => vm.CPIPubDate, domain => domain.MapFrom(d => d.AMSMain.CPIPubDate))
                .ForMember(vm => vm.CPIIssDate, domain => domain.MapFrom(d => d.AMSMain.CPIIssDate))
                .ForMember(vm => vm.CPIExpireDate, domain => domain.MapFrom(d => d.AMSMain.CPIExpireDate))
                .ForMember(vm => vm.CPIEPOCerNo, domain => domain.MapFrom(d => d.AMSMain.CPIEPOCerNo))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.AMSMain.CPIClientRef1))
                .ForMember(vm => vm.CPIClientRef2, domain => domain.MapFrom(d => d.AMSMain.CPIClientRef2))
                .ForMember(vm => vm.CPITaxSchedule, domain => domain.MapFrom(d => d.AMSMain.CPITaxSchedule))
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
                .ForMember(vm => vm.AnnuityCost, opt => opt.MapFrom(d => GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), 0, 0)))
                ;

            //Main Print Screen
            CreateMap<AMSMain, AMSMainPrintScreenViewModel>()
                .ForMember(vm => vm.CPIClientName, domain => domain.MapFrom(d => d.Client.ClientName ?? ""))
                .ForMember(vm => vm.CPIAgentName, domain => domain.MapFrom(d => d.Agent.AgentName ?? ""))
                .ForMember(vm => vm.CPIAttorneyName, domain => domain.MapFrom(d => d.Attorney.AttorneyName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.CPIClientRef1))
                .ForMember(vm => vm.AbstractSourceData, domain => domain.MapFrom(d => d.AMSAbstract.SourceData))
                .ForMember(vm => vm.Abstract, domain => domain.MapFrom(d => WebUtility.HtmlDecode(d.AMSAbstract.Abstract)));

            //CLIENT CONFIRMATION REPORT
            CreateMap<AMSInstrxCPiLogDetail, AMSClientConfirmationReportViewModel>()
                .ForMember(vm => vm.AnnID, domain => domain.MapFrom(d => d.AMSDue.AnnID))
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSDue.AMSMain.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSDue.AMSMain.SubCase))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIClient))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSDue.AMSMain.Client.ClientName ?? ""))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIOwner))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIInventors))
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
                .ForMember(vm => vm.CPIAgent, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIAgent))
                .ForMember(vm => vm.CPIAgentRef, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIAgentRef))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIClient))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSDue.AMSMain.Client.ClientName ?? ""))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIOwner, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIOwner))
                .ForMember(vm => vm.CPIInventors, domain => domain.MapFrom(d => d.AMSDue.AMSMain.CPIInventors))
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

            //VAT RATE
            CreateMap<AMSVATRate, AMSVATRateSetupViewModel>()
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatCountry.CountryName));

            //AMS PRODUCT
            CreateMap<AMSProduct, ProductViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.AnnID))
                .ForMember(vm => vm.ProductName, domain => domain.MapFrom(m => m.Product.ProductName));

            CreateMap<ProductViewModel, AMSProduct>()
               .ForMember(m => m.AnnID, domain => domain.MapFrom(vm => vm.ParentId));

            CreateMap<AMSProduct, ProductLatestTopSaleViewModel>()
                .ForMember(vm => vm.ParentId, domain => domain.MapFrom(m => m.AnnID))
                .ForMember(vm => vm.ProductName, domain => domain.MapFrom(m => m.Product.ProductName))
                .ForMember(vm => vm.CurrencyType, domain => domain.MapFrom(m => m.Product.ProductLatestTopSale.CurrencyType))
                .ForMember(vm => vm.Yr, domain => domain.MapFrom(m => m.Product.ProductLatestTopSale.Yr))
                .ForMember(vm => vm.Total, domain => domain.MapFrom(m => m.Product.ProductLatestTopSale.Total));

            CreateMap<AMSInstrxCPiLog, AMSInstrxCPiLogViewModel>();

            //Decision Mangement Instruction Conflict Report
            CreateMap<AMSDue, AMSDecisionManagementConflictReportViewModel>()
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.AMSMain.Client.ClientName ?? ""))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1))
                .ForMember(vm => vm.CPIClientCode, domain => domain.MapFrom(d => d.AMSMain.CPIClientCode))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.AMSMain.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.AMSMain.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.AMSMain.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.AMSMain.SubCase))
                .ForMember(vm => vm.CPICaseType, domain => domain.MapFrom(d => d.AMSMain.CPICaseType))
                .ForMember(vm => vm.CPIStatus, domain => domain.MapFrom(d => d.AMSMain.CPIStatus))
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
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
                .ForMember(vm => vm.CPITitle, domain => domain.MapFrom(d => d.AMSMain.CPITitle ?? ""))
                .ForMember(vm => vm.CPIAgent, domain => domain.MapFrom(d => d.AMSMain.CPIAgent))
                .ForMember(vm => vm.CPIAgentRef, domain => domain.MapFrom(d => d.AMSMain.CPIAgentRef))
                .ForMember(vm => vm.CPIClient, domain => domain.MapFrom(d => d.AMSMain.CPIClient))
                .ForMember(vm => vm.CPIClientRef, domain => domain.MapFrom(d =>
                            clientRefFld == AMSClientRefFieldOptions.ClientRef2.ToString() ? d.AMSMain.CPIClientRef2 :
                            clientRefFld == AMSClientRefFieldOptions.CPIInvClientRef.ToString() ? d.AMSMain.CPIInvClientRef : d.AMSMain.CPIClientRef1))
                .ForMember(vm => vm.CPIAttorney, domain => domain.MapFrom(d => d.AMSMain.CPIAttorney))
                .ForMember(vm => vm.CPIAppNo, domain => domain.MapFrom(d => d.AMSMain.CPIAppNo))
                .ForMember(vm => vm.CPIPatNo, domain => domain.MapFrom(d => d.AMSMain.CPIPatNo))
                .ForMember(vm => vm.CPIPubNo, domain => domain.MapFrom(d => d.AMSMain.CPIPubNo));
        }
    }
}
