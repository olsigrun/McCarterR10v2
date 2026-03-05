using AutoMapper;
using R10.Core.Entities;
using R10.Core.Entities.ForeignFiling;
using R10.Core.Entities.Patent;
using R10.Web.Areas.ForeignFiling.Helpers;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas
{
    public class AutoMapperForeignFilingProfileConfig : Profile
    {
        public AutoMapperForeignFilingProfileConfig()
        {
            AutoMapperForeignFilingProfileConfig_Init(new MapperOptions());
        }

        public AutoMapperForeignFilingProfileConfig(MapperOptions mapperOptions)
        {
            AutoMapperForeignFilingProfileConfig_Init(mapperOptions);
        }

        private void AutoMapperForeignFilingProfileConfig_Init(MapperOptions mapperOptions)
        {
            //List<CaseTypeViewModel>? caseTypes = null;
            string? colDelim = null;
            string? rowDelim = null;
            string? userId = null;

            CreateMap<PatDueDate, ClientListViewModel>()
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.Client.ClientName ?? ""));

            //PortfolioReview/Instructions
            CreateMap<PatDueDate, InstructionViewModel>()
                .ForMember(vm => vm.InvId, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.InvId))
                .ForMember(vm => vm.AppId, domain => domain.MapFrom(d => d.PatActionDue.AppId))
                .ForMember(vm => vm.ActId, domain => domain.MapFrom(d => d.PatActionDue.ActId))
                .ForMember(vm => vm.DueId, domain => domain.MapFrom(d => d.DDId))
                .ForMember(vm => vm.FFDueId, domain => domain.MapFrom(d => d.FFDue == null ? 0 : d.FFDue.DueId))
                .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.RespOffice))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.SubCase))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.CaseType))
                .ForMember(vm => vm.ApplicationStatus, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.ApplicationStatus))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => (d.PatActionDue.CountryApplication.AppTitle ?? "") == "" ? (d.PatActionDue.CountryApplication.Invention.InvTitle ?? "") : d.PatActionDue.CountryApplication.AppTitle))
                .ForMember(vm => vm.Inventors, domain => domain.MapFrom(d => string.Join(", ", d.PatActionDue.CountryApplication.Inventors.Select(i => i.InventorAppInventor.Inventor))))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.Client.ClientName))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.ClientRef))
                .ForMember(vm => vm.Abstract, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.Abstracts
                                                        .Select(a => new InvAbstract()
                                                        {
                                                            Language = a.LanguageName,
                                                            Abstract = a.Abstract
                                                        }).ToList()))
                .ForMember(vm => vm.AppNumber, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.AppNumber ?? ""))
                .ForMember(vm => vm.PatNumber, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PatNumber ?? ""))
                .ForMember(vm => vm.ExpDate, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.ExpDate))
                .ForMember(vm => vm.ClientInstructionType, domain => domain.MapFrom(d => d.FFDue.ClientInstructionType))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.FFDue.ClientInstrxType.ClientDescription ?? ""))
                .ForMember(vm => vm.ClientInstrxRemarks, domain => domain.MapFrom(d => d.FFDue.ClientInstrxRemarks ?? ""))                
                .ForMember(vm => vm.HasPatLicensee, options => {
                    if (mapperOptions.IsLicenseesOn)
                        options.MapFrom(d => d.PatActionDue.CountryApplication.Licensees.Any());
                    })
                .ForMember(vm => vm.HasPatProducts, options => {
                    if (mapperOptions.IsProductsOn)
                        options.MapFrom(d => d.PatActionDue.CountryApplication.Products.Any());
                    })
                .ForMember(vm => vm.HasCountries, domain => domain.MapFrom(d => d.FFDue.FFDueCountries.Any()))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(d => d.PatActionDue.ActionType))
                //use coallesce operator instead of string.IsNullOrEmpty()
                //.ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => string.IsNullOrEmpty(d.PatActionDue.FFInstrxTypeAction.ActionDue) ? d.ActionDue : d.PatActionDue.FFInstrxTypeAction.ActionDue))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => (d.PatActionDue.FFInstrxTypeAction.ActionDue ?? "") == "" ? d.ActionDue : d.PatActionDue.FFInstrxTypeAction.ActionDue))
                .ForMember(vm => vm.PatentScore, options => {
                    if (mapperOptions.IsPatentScoreOn)
                        options.MapFrom(d => d.PatActionDue.CountryApplication.PatentScore.AverageScore);
                    })
                .ForMember(vm => vm.CostEstimatorId, domain => domain.MapFrom(d => (userId ?? "") == "" ? 0 :  d.PatCostEstimators.Where(c => c.UserId == userId).Select(c => c.KeyId).FirstOrDefault()))
                .ForMember(vm => vm.tStamp, domain => domain.MapFrom(d => d.FFDue.tStamp));

            //PortfolioReview/Instructions Report
            CreateMap<PatDueDate, FFInstructionReportViewModel>()
                .ForMember(vm => vm.DueId, domain => domain.MapFrom(d => d.DDId))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.SubCase))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.CaseType))
                .ForMember(vm => vm.ApplicationStatus, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.ApplicationStatus))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => (d.PatActionDue.CountryApplication.AppTitle ?? "") == "" ? (d.PatActionDue.CountryApplication.Invention.InvTitle ?? "") : d.PatActionDue.CountryApplication.AppTitle))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.Client.ClientName))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.ClientRef))
                .ForMember(vm => vm.Inventors, domain => domain.MapFrom(d => string.Join(", ", d.PatActionDue.CountryApplication.Inventors.Select(i => i.InventorAppInventor.Inventor))))
                .ForMember(vm => vm.Abstract, domain => domain.MapFrom(d => string.Join("\r\n", d.PatActionDue.CountryApplication.Invention.Abstracts
                                                        .Select(a => a.LanguageName + " " +
                                                                     a.Abstract
                                                        ))))
                .ForMember(vm => vm.AppNumber, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.AppNumber))
                .ForMember(vm => vm.PatNumber, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PatNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.FilDate))
                .ForMember(vm => vm.IssDate, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.IssDate))
                .ForMember(vm => vm.ExpDate, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.ExpDate))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => (d.PatActionDue.FFInstrxTypeAction.ActionDue ?? "") == "" ? d.ActionDue : d.PatActionDue.FFInstrxTypeAction.ActionDue))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.FFDue.ClientInstrxType.ClientDescription ?? ""))
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(d => d.FFDue.ClientInstructionDate))
                .ForMember(vm => vm.DesCountries, domain => domain.MapFrom(d => string.Join(", ", d.FFDue.FFDueCountries.Select(c => c.Country))))
                .ForMember(vm => vm.HasPatProducts, options => {
                    if (mapperOptions.IsProductsOn)
                        options.MapFrom(d => d.PatActionDue.CountryApplication.Products.Any());
                    })
                .ForMember(vm => vm.HasPatLicensee, options => {
                    if (mapperOptions.IsLicenseesOn)
                        options.MapFrom(d => d.PatActionDue.CountryApplication.Licensees.Any());
                    })
                .ForMember(vm => vm.Products, options => {
                    if (mapperOptions.IsProductsOn)
                        options.MapFrom(d => d.PatActionDue.CountryApplication == null ? "" :
                                        string.Join(", ", d.PatActionDue.CountryApplication.Products.Select(p => p.Product.ProductName))
                                        );
                    else
                        options.MapFrom(d => "");
                })
                .ForMember(vm => vm.Licensees, options => {
                    if (mapperOptions.IsLicenseesOn)
                        options.MapFrom(d => d.PatActionDue.CountryApplication.Licensees
                                                                .Select(l => new LicenseeExport()
                                                                {
                                                                    Licensee = l.Licensee,
                                                                    Licensor = l.Licensor,
                                                                    LicenseNo = l.LicenseNo,
                                                                    LicenseStart = l.LicenseStart,
                                                                    LicenseExpire = l.LicenseExpire,
                                                                    LicenseRemarks = l.Remarks
                                                                }).ToList());
                })
                .ForMember(vm => vm.PatentScore, options => {
                    if (mapperOptions.IsPatentScoreOn)
                        options.MapFrom(d => d.PatActionDue.CountryApplication.PatentScore.AverageScore);
                    });

            //PortfolioReview/Instructions Export to Excel
            CreateMap<PatDueDate, TicklerExport>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.SubCase))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.CaseType))
                .ForMember(vm => vm.ApplicationStatus, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.ApplicationStatus))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => (d.PatActionDue.CountryApplication.AppTitle ?? "") == "" ? (d.PatActionDue.CountryApplication.Invention.InvTitle ?? "") : d.PatActionDue.CountryApplication.AppTitle))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.ClientRef))
                .ForMember(vm => vm.Inventors, domain => domain.MapFrom(d => string.Join(", ", d.PatActionDue.CountryApplication.Inventors.Select(i => i.InventorAppInventor.Inventor))))
                .ForMember(vm => vm.Abstract, domain => domain.MapFrom(d => string.Join("\r\n", d.PatActionDue.CountryApplication.Invention.Abstracts
                                                        .Select(a => a.LanguageName + " " +
                                                                     a.Abstract
                                                        ))))
                .ForMember(vm => vm.AppNumber, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.AppNumber))
                .ForMember(vm => vm.PatNumber, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PatNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.FilDate))
                .ForMember(vm => vm.IssDate, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.IssDate))
                .ForMember(vm => vm.ExpDate, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.ExpDate))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => (d.PatActionDue.FFInstrxTypeAction.ActionDue ?? "") == "" ? d.ActionDue : d.PatActionDue.FFInstrxTypeAction.ActionDue))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.FFDue.ClientInstrxType.ClientDescription ?? ""))
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(d => d.FFDue.ClientInstructionDate))
                .ForMember(vm => vm.ClientInstrxRemarks, domain => domain.MapFrom(d => d.FFDue.ClientInstrxRemarks ?? ""))
                .ForMember(vm => vm.DesCountries, domain => domain.MapFrom(d => string.Join(", ", d.FFDue.FFDueCountries.Select(c => c.Country))))
                .ForMember(vm => vm.Products, options => {
                    if (mapperOptions.IsProductsOn)
                        options.MapFrom(d => d.PatActionDue.CountryApplication.Products == null ? "" :
                                        string.Join(", ", d.PatActionDue.CountryApplication.Products.Select(p => p.Product.ProductName))
                                        );
                    else
                        options.MapFrom(d => "");
                    })
                .ForMember(vm => vm.Licensees, options => {
                    if (mapperOptions.IsLicenseesOn)
                        options.MapFrom(d => d.PatActionDue.CountryApplication.Licensees == null ? "" :
                                            string.Join($"{rowDelim}\r\n", d.PatActionDue.CountryApplication.Licensees
                                                                .Select(l =>
                                                                    (l.Licensee ?? "") + $"{colDelim} " +
                                                                    (l.Licensor ?? "") + $"{colDelim} " +
                                                                    (l.LicenseNo ?? "") + $"{colDelim} " +
                                                                    l.LicenseStart.FormatToDisplay() + $"{colDelim} " +
                                                                    l.LicenseExpire.FormatToDisplay()))
                                            );
                    else
                        options.MapFrom(d => "");
                })
                .ForMember(vm => vm.PatentScore, options => {
                    if (mapperOptions.IsPatentScoreOn)
                        options.MapFrom(d => d.PatActionDue.CountryApplication.PatentScore.AverageScore);
                    });

            //Reminder Report
            CreateMap<PatDueDate, FFReminderReportViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.SubCase))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => (d.PatActionDue.CountryApplication.AppTitle ?? "") == "" ? (d.PatActionDue.CountryApplication.Invention.InvTitle ?? "") : d.PatActionDue.CountryApplication.AppTitle))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.Client.ClientName))
                .ForMember(vm => vm.AppNo, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.AppNumber))
                .ForMember(vm => vm.PubNo, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PubNumber))
                .ForMember(vm => vm.PatNo, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PatNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.FilDate))
                .ForMember(vm => vm.PubDate, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PubDate))
                .ForMember(vm => vm.IssDate, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.IssDate))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.ClientRef))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => (d.PatActionDue.FFInstrxTypeAction.ActionDue ?? "") == "" ? d.ActionDue : d.PatActionDue.FFInstrxTypeAction.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDate))
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(d => d.FFDue.ClientInstructionDate))
                .ForMember(vm => vm.ClientInstructionType, domain => domain.MapFrom(d => d.FFDue.ClientInstructionType ?? ""))
                .ForMember(vm => vm.ClientInstructionDesc, domain => domain.MapFrom(d => d.FFDue.ClientInstrxType.ClientDescription ?? ""));

            //Action Closing
            CreateMap<PatDueDate, FFActionCloseViewModel>()
                .ForMember(vm => vm.AppId, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.AppId))
                .ForMember(vm => vm.ActId, domain => domain.MapFrom(d => d.ActId))
                .ForMember(vm => vm.DueId, domain => domain.MapFrom(d => d.DDId))
                .ForMember(vm => vm.FFDueId, domain => domain.MapFrom(d => d.FFDue == null ? 0 : d.FFDue.DueId))
                .ForMember(vm => vm.RespOffice, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.RespOffice))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PatCountry.CountryName))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.SubCase))
                .ForMember(vm => vm.CaseType, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.CaseType))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => (d.PatActionDue.CountryApplication.AppTitle ?? "") == "" ? (d.PatActionDue.CountryApplication.Invention.InvTitle ?? "") : d.PatActionDue.CountryApplication.AppTitle))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.Client.ClientName))
                .ForMember(vm => vm.ClientRef, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Invention.ClientRef))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => (d.PatActionDue.FFInstrxTypeAction.ActionDue ?? "") == "" ? d.ActionDue : d.PatActionDue.FFInstrxTypeAction.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.DueDate))
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(d => d.FFDue.ClientInstructionDate))
                .ForMember(vm => vm.ClientInstructionType, domain => domain.MapFrom(d => d.FFDue.ClientInstructionType ?? ""))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.FFDue.ClientInstrxType.ClientDescription ?? ""))
                .ForMember(vm => vm.DesCountries, domain => domain.MapFrom(l => string.Join(", ", l.FFDue.PatDueDate.FFDue.FFDueCountries.Select(c => c.Country))))
                .ForMember(vm => vm.Exclude, domain => domain.MapFrom(d => d.FFDue.Exclude ?? false))
                .ForMember(vm => vm.tStamp, domain => domain.MapFrom(d => d.FFDue.tStamp));

            //Action Closing Log
            CreateMap<FFActionCloseLogDue, FFActionCloseLogDueViewModel>()
                .ForMember(vm => vm.AppId, domain => domain.MapFrom(d => d.PatDueDate.PatActionDue.CountryApplication.AppId))
                .ForMember(vm => vm.ActId, domain => domain.MapFrom(d => d.PatDueDate.ActId))
                .ForMember(vm => vm.DueId, domain => domain.MapFrom(d => d.PatDueDate.DDId))
                .ForMember(vm => vm.FFDueId, domain => domain.MapFrom(d => d.PatDueDate.FFDue.DueId))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.PatDueDate.PatActionDue.CountryApplication.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.PatDueDate.PatActionDue.CountryApplication.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(d => d.PatDueDate.PatActionDue.CountryApplication.SubCase))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(d => (d.PatDueDate.PatActionDue.FFInstrxTypeAction.ActionDue ?? "") == "" ? d.PatDueDate.ActionDue : d.PatDueDate.PatActionDue.FFInstrxTypeAction.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(d => d.PatDueDate.DueDate))
                .ForMember(vm => vm.ClientInstruction, domain => domain.MapFrom(d => d.PatDueDate.FFDue.ClientInstrxType.ClientDescription ?? ""))
                .ForMember(vm => vm.ClientReceiptLetterSentDate, domain => domain.MapFrom(d => d.PatDueDate.FFDue.ClientReceiptLetterSentDate))
                .ForMember(vm => vm.ClientInstructionSentToAgent, domain => domain.MapFrom(d => d.PatDueDate.FFDue.ClientInstructionSentToAssoc))
                .ForMember(vm => vm.Countries, domain => domain.MapFrom(d => string.Join(", ", d.PatDueDate.FFDue.PatDueDate.FFDue.FFDueCountries.Select(c => c.Country))))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.PatDueDate.PatActionDue.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(d => d.PatDueDate.PatActionDue.CountryApplication.Agent.AgentCode));

            //Client Confirmation Report
            CreateMap<FFActionCloseLogDue, FFClientConfirmationReportViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.SubCase))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(l => (l.PatDueDate.PatActionDue.CountryApplication.AppTitle ?? "") == "" ? (l.PatDueDate.PatActionDue.CountryApplication.Invention.InvTitle ?? "") : l.PatDueDate.PatActionDue.CountryApplication.AppTitle))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.Invention.Client.ClientName))
                .ForMember(vm => vm.AppNo, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.AppNumber))
                .ForMember(vm => vm.PubNo, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.PubNumber))
                .ForMember(vm => vm.PatNo, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.PatNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.FilDate))
                .ForMember(vm => vm.PubDate, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.PubDate))
                .ForMember(vm => vm.IssDate, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.IssDate))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(l => (l.PatDueDate.PatActionDue.FFInstrxTypeAction.ActionDue ?? "") == "" ? l.PatDueDate.ActionDue : l.PatDueDate.PatActionDue.FFInstrxTypeAction.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(l => l.PatDueDate.DueDate))
                .ForMember(vm => vm.ClientInstructionType, domain => domain.MapFrom(l => l.SentInstructionType))
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(l => l.SentInstructionDate))
                .ForMember(vm => vm.ClientInstructionDesc, domain => domain.MapFrom(l => l.SentInstrxType.ClientDescription))
                .ForMember(vm => vm.DesCountries, domain => domain.MapFrom(l => string.Join(", ", l.PatDueDate.FFDue.FFDueCountries.Select(c => c.Country))));

            //Agent Responsibility Report
            CreateMap<FFActionCloseLogDue, FFAgentConfirmationReportViewModel>()
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.CaseNumber))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.Country))
                .ForMember(vm => vm.SubCase, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.SubCase))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(l => (l.PatDueDate.PatActionDue.CountryApplication.AppTitle ?? "") == "" ? (l.PatDueDate.PatActionDue.CountryApplication.Invention.InvTitle ?? "") : l.PatDueDate.PatActionDue.CountryApplication.AppTitle))
                .ForMember(vm => vm.AgentCode, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.Agent.AgentCode))
                .ForMember(vm => vm.AgentRef, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.AgentRef))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.ClientName, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.Invention.Client.ClientName))
                .ForMember(vm => vm.AppNo, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.AppNumber))
                .ForMember(vm => vm.PubNo, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.PubNumber))
                .ForMember(vm => vm.PatNo, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.PatNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.FilDate))
                .ForMember(vm => vm.PubDate, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.PubDate))
                .ForMember(vm => vm.IssDate, domain => domain.MapFrom(l => l.PatDueDate.PatActionDue.CountryApplication.IssDate))
                .ForMember(vm => vm.ActionDue, domain => domain.MapFrom(l => (l.PatDueDate.PatActionDue.FFInstrxTypeAction.ActionDue ?? "") == "" ? l.PatDueDate.ActionDue : l.PatDueDate.PatActionDue.FFInstrxTypeAction.ActionDue))
                .ForMember(vm => vm.DueDate, domain => domain.MapFrom(l => l.PatDueDate.DueDate))
                .ForMember(vm => vm.ClientInstructionType, domain => domain.MapFrom(l => l.SentInstructionType))
                .ForMember(vm => vm.ClientInstructionDate, domain => domain.MapFrom(l => l.SentInstructionDate))
                .ForMember(vm => vm.ClientInstructionDesc, domain => domain.MapFrom(l => l.SentInstrxType.ClientDescription))
                .ForMember(vm => vm.DesCountries, domain => domain.MapFrom(l => string.Join(", ", l.PatDueDate.FFDue.FFDueCountries.Select(c => c.Country))));

            //Generate Applications
            CreateMap<FFDueCountry, FFGenAppViewModel>()
                .ForMember(vm => vm.InvId, domain => domain.MapFrom(d => d.FFDue.PatDueDate.PatActionDue.CountryApplication.InvId))
                .ForMember(vm => vm.AppId, domain => domain.MapFrom(d => d.FFDue.PatDueDate.PatActionDue.CountryApplication.AppId))
                .ForMember(vm => vm.CloseDate, domain => domain.MapFrom(d => d.FFDue.CloseDate))
                .ForMember(vm => vm.CaseNumber, domain => domain.MapFrom(d => d.FFDue.PatDueDate.PatActionDue.CountryApplication.CaseNumber))
                .ForMember(vm => vm.ParentCountry, domain => domain.MapFrom(d => d.FFDue.PatDueDate.PatActionDue.CountryApplication.Country))
                .ForMember(vm => vm.ParentCaseType, domain => domain.MapFrom(d => d.FFDue.PatDueDate.PatActionDue.CountryApplication.CaseType))
                .ForMember(vm => vm.Title, domain => domain.MapFrom(d => (d.FFDue.PatDueDate.PatActionDue.CountryApplication.AppTitle ?? "") == "" ? (d.FFDue.PatDueDate.PatActionDue.CountryApplication.Invention.InvTitle ?? "") : d.FFDue.PatDueDate.PatActionDue.CountryApplication.AppTitle))
                .ForMember(vm => vm.ClientCode, domain => domain.MapFrom(d => d.FFDue.PatDueDate.PatActionDue.CountryApplication.Invention.Client.ClientCode))
                .ForMember(vm => vm.AppNumber, domain => domain.MapFrom(d => d.FFDue.PatDueDate.PatActionDue.CountryApplication.AppNumber))
                .ForMember(vm => vm.FilDate, domain => domain.MapFrom(d => d.FFDue.PatDueDate.PatActionDue.CountryApplication.FilDate))
                .ForMember(vm => vm.PatNumber, domain => domain.MapFrom(d => d.FFDue.PatDueDate.PatActionDue.CountryApplication.PatNumber))
                .ForMember(vm => vm.IssDate, domain => domain.MapFrom(d => d.FFDue.PatDueDate.PatActionDue.CountryApplication.IssDate))
                .ForMember(vm => vm.Exclude, domain => domain.MapFrom(d => (d.Exclude ?? false)))
                .ForMember(vm => vm.DesCaseType, domain => domain.MapFrom(d => d.Source == "All" ?
                                                                                //use client evaluation to retrieve casetype for "All" if country has no "ORD" case type.
                                                                                //below does not work in .net 6
                                                                                //caseTypes.Where(c => c.Country == d.Country).Select(c => c.CaseType ?? "ORD").FirstOrDefault() : 
                                                                                "ORD" :
                                                                                d.FFDue.PatDueDate.PatActionDue.CountryApplication.PatCountryLaw.PatDesCaseTypes.Where(t =>
                                                                                    t.IntlCode == d.FFDue.PatDueDate.PatActionDue.CountryApplication.Country &&
                                                                                    t.CaseType == d.FFDue.PatDueDate.PatActionDue.CountryApplication.CaseType &&
                                                                                    t.DesCountry == d.Country
                                                                                    ).Select(t => t.DesCaseType).FirstOrDefault() ?? "ORD"))

                .ForMember(d => d.FFDue, opt => opt.Ignore())
                .ForMember(d => d.DesCountry, opt => opt.Ignore());


            CreateMap<FFInstrxChangeLog, InstrxChangeLogViewModel>()
                .ForMember(vm => vm.ClientInstructionSourceDescription, domain => domain.MapFrom(l =>
                    l.ClientInstructionSource == "E" ? "Portfolio Review" :
                    l.ClientInstructionSource == "I" ? "Instructions" :
                    l.ClientInstructionSource == "D" ? "Decision Management" : l.ClientInstructionSource));

            CreateMap<FFInstrxTypeActionDetail, FFInstructionTypeActionDueViewModel>()
                .ForMember(vm => vm.InstructionType, domain => domain.MapFrom(i => i.InstructionType))
                .ForMember(vm => vm.ClientDescription, domain => domain.MapFrom(i => i.FFInstrxType.ClientDescription))
                .ForMember(vm => vm.ActionType, domain => domain.MapFrom(i => i.FFInstrxTypeAction.ActionType))
                .ForMember(vm => vm.GetCountries, domain => domain.MapFrom(i => i.FFInstrxType.GetCountries));

            CreateMap<PatDueDate, InstructionTypeViewModel>()
                .ForMember(vm => vm.InstructionType, domain => domain.MapFrom(d => d.FFDue.ClientInstructionType))
                .ForMember(vm => vm.ClientDescription, domain => domain.MapFrom(d => d.FFDue.ClientInstrxType.ClientDescription ?? ""));

            CreateMap<PatDueDate, CountryLookupViewModel>()
                .ForMember(vm => vm.CountryID, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PatCountry.CountryID))
                .ForMember(vm => vm.Country, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.Country))
                .ForMember(vm => vm.CountryName, domain => domain.MapFrom(d => d.PatActionDue.CountryApplication.PatCountry.CountryName ?? ""));

            CreateMap<FFActionCloseLog, FFActionCloseLogViewModel>();

            CreateMap<PatCountryLaw, CaseTypeViewModel>();

            CreateMap<FFInstrxType, FFInstrxTypeSearchResultViewModel>();
        }
    }
}
