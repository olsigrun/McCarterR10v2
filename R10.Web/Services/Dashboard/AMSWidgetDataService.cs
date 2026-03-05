using AutoMapper.QueryableExtensions;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using Microsoft.Extensions.Logging;
using Newtonsoft.Json.Linq;
using R10.Core.DTOs;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Web.Areas.AMS.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using R10.Web.Models;
using R10.Web.Models.DashboardViewModels;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Linq.Expressions;
using System.Security.Claims;
using System.Text;
using System.Threading.Tasks;

namespace R10.Web.Services
{
    public class AMSWidgetDataService : WidgetDataService, IAMSWidgetDataService
    {
        private readonly IAMSMainService _amsMainService;
        private readonly IAMSDueService _amsDueService;
        private readonly IChildEntityService<AMSMain, AMSProduct> _amsProductService;
        private readonly IChildEntityService<Invention, PatKeyword> _keywordService;
        private readonly IParentEntityService<PatCountry, PatAreaCountry> _patCountryService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly ISystemSettings<AMSSetting> _amsSettings;
        private readonly ClaimsPrincipal _user;

        public AMSWidgetDataService(
            ICPiDbContext dbContext,
            IAMSMainService amsMainService,
            IAMSDueService amsDueService,
            IChildEntityService<AMSMain, AMSProduct> amsProductService,
            IChildEntityService<Invention, PatKeyword> keywordService,
            IParentEntityService<PatCountry, PatAreaCountry> patCountryService,
            IStringLocalizer<SharedResource> localizer,
            ISystemSettings<AMSSetting> amsSettings,
            ClaimsPrincipal user) : base(dbContext)
        {
            _amsMainService = amsMainService;
            _amsDueService = amsDueService;
            _amsProductService = amsProductService;
            _keywordService = keywordService;
            _patCountryService = patCountryService;
            _localizer = localizer;
            _amsSettings = amsSettings;
            _user = user;
        }

        private Expression<Func<AMSDue, bool>> GetClientFilterExpression(List<string> clientFilter)
        {
            if (_user.IsAMSIntegrated())
                return d => (clientFilter.Count == 0 || clientFilter.Contains(d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode));
            else
                return d => (clientFilter.Count == 0 || clientFilter.Contains(d.AMSMain.CPIClient));
        }

        private Expression<Func<AMSDue, string>> GetClientGroupByExpression()
        {
            if (_user.IsAMSIntegrated())
                return d => d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient.ToUpper() : d.AMSMain.CountryApplication.Invention.Client.ClientCode.ToUpper();
            else
                return d => d.AMSMain.CPIClient.ToUpper();
        }

        public async Task<object> YearToDateCostSavings(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            
            var amsSettings = await _amsSettings.GetSetting();

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1);
                }
            }

            if (!widget.IsExport)
            {
                try
                {                    
                    var annuities = _amsDueService.QueryableList.Where(d => (d.ClientInstructionType == "A" || d.CPIInstructionType == "A") && (d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= today));

                    if (clientFilter.Count > 0)
                    {
                        if (_user.IsAMSIntegrated())
                            annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                        else
                            annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
                    }

                    decimal data = annuities.Select(d => new
                                        {
                                            d.AnnuityDueDate,
                                            d.PaymentType,
                                            d.CPIInvoiceAmount,
                                            d.CPIReviewAmount,
                                            d.CPIReminderFaxAmount,
                                            d.CPISettleAmount,
                                            d.CPI2ndReminderFaxAmt,
                                            d.ServiceFee,
                                            d.VATAmount
                                        })
                                        .AsEnumerable()                                        
                                        .GroupBy(d => ((DateTime)d.AnnuityDueDate).Year)
                                        .Select(g => new ChartDTO()
                                        {
                                            Group = g.Key.ToString(),
                                            //TODO: ONLY USE INVOICE AMOUNT?
                                            Value = g.Sum(d => _amsDueService.GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? d.ServiceFee : 0, amsSettings.HasVAT ? d.VATAmount : 0))

                                        })
                                        .Where(d => d.Group == today.Year.ToString())
                                        .Select(d => d.Value)
                                        .FirstOrDefault();

                    return new ChartDTO() { Category = "in US Dollars", Value = data, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "red" : widget.CPiUserWidget.CPiWidget.SeriesColors };
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new ChartDTO() { Category = "in US Dollars", Value = 0, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "red" : widget.CPiUserWidget.CPiWidget.SeriesColors };
                }
            }
            else
            {
                try
                {

                    var exportData = await _amsDueService.QueryableList
                                        //TODO: USE CPI INSTRUCTION?
                                        .Where(d => (d.ClientInstructionType == "A" || d.CPIInstructionType == "A") &&
                                        (d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= today))
                                        .Where(GetClientFilterExpression(clientFilter))
                                        .Select(g => new AmsCaseListExportViewModel()
                                        {                                            
                                            CaseNumber = g.AMSMain.CaseNumber,
                                            Country = g.AMSMain.Country,
                                            SubCase = g.AMSMain.SubCase,
                                            CPICaseType = g.AMSMain.CPICaseType,
                                            CPIStatus = g.AMSMain.CPIStatus,
                                            CPITitle = g.AMSMain.CPITitle,
                                            CPIAppNo = g.AMSMain.CPIAppNo,
                                            CPIFilDate = g.AMSMain.CPIFilDate,
                                            CPIPubNo = g.AMSMain.CPIPubNo,
                                            CPIPubDate = g.AMSMain.CPIPubDate,
                                            CPIPatNo = g.AMSMain.CPIPatNo,
                                            CPIIssDate = g.AMSMain.CPIIssDate,
                                            CPIExpireDate = g.AMSMain.CPIExpireDate,
                                            AnnuityDueDate = g.AnnuityDueDate,
                                            AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                            CPIClientCode = g.AMSMain.CPIClientCode
                                        })
                                        .ToListAsync();
                    return exportData;

                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }                
            }

        }            

        public async Task<IEnumerable<object>> AnnuitiesDueThisYearByClient(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1);
                }
            }

            var annuities = _amsDueService.QueryableList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate 
                                                                && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID)))
                                                        .Where(GetClientFilterExpression(clientFilter));
           
            if (!widget.IsExport)
            {
                try
                {
                    var data = annuities.Select(d => new
                                            {
                                                Client = _user.IsAMSIntegrated() ? d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode : d.AMSMain.CPIClient
                                            })
                                            .AsEnumerable()
                                            .Where(d => d.Client != null && d.Client != "")
                                            .GroupBy(grp => grp.Client)                                            
                                            .Select(g => new ChartDTO()
                                            {
                                                Group = g.Key,
                                                Value = g.Count()
                                            })
                                            .ToList();
                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                } 
            }
            else
            {
                try
                {
                    return await annuities.Select(g => new AmsCaseListExportViewModel()
                    {                        
                        CaseNumber = g.AMSMain.CaseNumber,
                        Country = g.AMSMain.Country,
                        SubCase = g.AMSMain.SubCase,
                        CPICaseType = g.AMSMain.CPICaseType,
                        CPIStatus = g.AMSMain.CPIStatus,
                        CPITitle = g.AMSMain.CPITitle,
                        CPIAppNo = g.AMSMain.CPIAppNo,
                        CPIFilDate = g.AMSMain.CPIFilDate,
                        CPIPubNo = g.AMSMain.CPIPubNo,
                        CPIPubDate = g.AMSMain.CPIPubDate,
                        CPIPatNo = g.AMSMain.CPIPatNo,
                        CPIIssDate = g.AMSMain.CPIIssDate,
                        CPIExpireDate = g.AMSMain.CPIExpireDate,
                        AnnuityDueDate = g.AnnuityDueDate,
                        AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                        CPIClientCode = g.AMSMain.CPIClientCode
                    }).ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
        }

        public async Task<IEnumerable<object>> AnnuitiesDueThisYearByCountry(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();

            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1);
                }
            }

            var annuities = _amsDueService.QueryableList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate 
                                                                && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID)))
                                                        .Where(GetClientFilterExpression(clientFilter));

            if (!widget.IsExport)
            {
                try
                {
                    return await annuities.GroupBy(d => d.AMSMain.Country)
                                        .Select(g => new ChartDTO()
                                        {
                                            Group = g.Key,
                                            Value = g.Count()
                                        })
                                        .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
            else
            {
                try
                {                    
                    return await annuities.Select(g => new AmsCaseListExportViewModel()
                                            {                                                
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            })
                                            .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }            
        }

        public async Task<IEnumerable<ChartDTO>> AnnuitiesDueThisYearByRegion(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var regions = widget.CPiUserWidget.GetSetting<JArray>("Regions");

            try
            {
                DateTime today = DateTime.Now.Date;
                DateTime startDate = today.FirstDayOfYear();
                DateTime endDate = today.LastDayOfYear();

                if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
                {
                    startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                    endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                    //Calculate FY
                    if (startDate > endDate && today <= endDate)
                    {
                        startDate = startDate.AddYears(-1);
                    }
                    else if (startDate > endDate && today > endDate)
                    {
                        endDate = endDate.AddYears(1);
                    }
                }

                var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
                var regionFilter = regions == null ? new List<string>() : regions.Select(a => (string)a).Where(a => !string.IsNullOrEmpty(a)).Select(d => d.ToLower()).ToList();

                var tempFilter = await _patCountryService.QueryableList
                                       .Where(c => !regionFilter.Any() || c.PatCountryAreas.Any(ca => regionFilter.Contains(ca.Area.Area.ToLower())))
                                       .Select(c => new { Country = c.Country, Area = c.PatCountryAreas.Select(a => a.Area.Area) })
                                       .SelectMany(ca => ca.Area.Select(a => new { Country = ca.Country, Area = a }))
                                       .Where(d => !regionFilter.Any() || regionFilter.Contains(d.Area.ToLower()))
                                       .ToListAsync();
                var countriesFilter = tempFilter.Select(c => c.Country).Distinct().ToList();

                var annuities = await _amsDueService.QueryableList
                                        .Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                            && (!regionFilter.Any() || countriesFilter.Contains(d.AMSMain.Country)))
                                        .Where(GetClientFilterExpression(clientFilter))
                                        .Select(a => new ChartDTO()
                                        {
                                            Category = a.AMSMain.Country,
                                            Value = a.DueID,
                                            Group = today.Year.ToString()
                                        })
                                        .ToListAsync();

                var joinedData = annuities.Join(tempFilter,
                                        ann => ann.Category,
                                        filter => filter.Country,
                                        (ann, filter) => new ChartDTO() { Category = ann.Category, Group = filter.Area, Value = ann.Value })
                                .ToList();

                var data = joinedData.GroupBy(d => d.Group)
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key,
                                            Value = Math.Round(Convert.ToDecimal(g.Count() * 100.00) / Convert.ToDecimal(joinedData.Count()), 2),
                                            Group = g.Count().ToString("G29")
                                        })
                                        .ToList();
                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<object>> ExpendituresThisYearByClient(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1);
                }
            }

            if (!widget.IsExport)
            {
                try
                {                    
                    var annuities = _amsDueService.QueryableList
                                                    .Where(d => (d.ClientInstructionType == "Y" || d.CPIInstructionType == "PAY")
                                                                    && d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                                    && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                                                );

                    if (clientFilter.Count > 0)
                    {
                        if (_user.IsAMSIntegrated())
                            annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                        else
                            annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
                    }

                    var data = annuities.Select(d => new
                                        {
                                            Client = _user.IsAMSIntegrated() ? d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient : d.AMSMain.CountryApplication.Invention.Client.ClientCode : d.AMSMain.CPIClient,
                                            d.PaymentType,
                                            d.CPIInvoiceAmount,
                                            d.CPIReviewAmount,
                                            d.CPIReminderFaxAmount,
                                            d.CPISettleAmount,
                                            d.CPI2ndReminderFaxAmt,
                                            d.ServiceFee,
                                            d.VATAmount
                                        })
                                        .AsEnumerable()
                                        .Where(d => d.Client != null && d.Client != "")
                                        .GroupBy(grp => new { Client = grp.Client})
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key.Client,
                                            //TODO: ONLY USE INVOICE AMOUNT?
                                            Value = g.Sum(d => _amsDueService.GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? d.ServiceFee : 0, amsSettings.HasVAT ? d.VATAmount : 0)),
                                            Group = today.Year.ToString()
                                        })    
                                        .OrderBy(o => o.Category)
                                        .ToList();
                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
            else
            {
                try
                {
                    return await _amsDueService.QueryableList
                                            .Where(d => (d.ClientInstructionType == "Y" || d.CPIInstructionType == "PAY")
                                                && d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                            )
                                            .Where(GetClientFilterExpression(clientFilter))
                                            .Select(g => new AmsCaseListExportViewModel()
                                            {
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            })
                                            .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
            
        }

        public async Task<IEnumerable<object>> ExpendituresThisYearByCountry(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1);
                }
            }

            if (!widget.IsExport)
            {
                try
                {
                    var annuities = _amsDueService.QueryableList
                                            .Where(d => (d.ClientInstructionType == "Y" || d.CPIInstructionType == "PAY")
                                                && d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                            );

                    if (clientFilter.Count > 0)
                    {
                        if (_user.IsAMSIntegrated())
                            annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                        else
                            annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
                    }

                    var data = annuities.Select(d => new
                                        {
                                            d.AMSMain.Country,
                                            d.PaymentType,
                                            d.CPIInvoiceAmount,
                                            d.CPIReviewAmount,
                                            d.CPIReminderFaxAmount,
                                            d.CPISettleAmount,
                                            d.CPI2ndReminderFaxAmt,
                                            d.ServiceFee,
                                            d.VATAmount
                                        })
                                        .AsEnumerable()                                        
                                        .GroupBy(d => d.Country)
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key,
                                        //TODO: ONLY USE INVOICE AMOUNT?
                                        Value = g.Sum(d => _amsDueService.GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? d.ServiceFee : 0, amsSettings.HasVAT ? d.VATAmount : 0)),
                                            Group = today.Year.ToString()
                                        })
                                        .OrderBy(o => o.Category)
                                        .ToList();
                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
            else
            {
                try
                {
                    return await _amsDueService.QueryableList
                                            .Where(d => (d.ClientInstructionType == "Y" || d.CPIInstructionType == "PAY") 
                                                && d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate 
                                                && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                            )
                                            .Where(GetClientFilterExpression(clientFilter))
                                            .Select(g => new AmsCaseListExportViewModel()
                                            {
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            })
                                            .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
        }

        public async Task<IEnumerable<object>> AnnuitiesInGracePeriod(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();

            var includeInstructedSwitch = widget.CPiUserWidget.GetSetting<int?>("IncludeInstructedSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("IncludeInstructedSwitch");
            var includeInstructed = includeInstructedSwitch == null ? false : (includeInstructedSwitch == -1);

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();

            var today = DateTime.Now.Date;

            var includeCPIInstructed = amsSettings.PortfolioHasCPIInstructed ? true : includeInstructed;

            if (!widget.IsExport)
            {
                try
                {     
                    //var data = await _amsDueService.InstructableList
                    //                .Where(d => d.AnnuityDueDate < today && d.CPIGraceDate != null && string.IsNullOrEmpty(d.CPIInstructionType))
                    //                .ProjectTo<CaseListViewModel>(_user.GetAMSMapperConfig())
                    //                .ToListAsync();

                    //var data = _amsDueService.InstructableList
                    //                .Where(d => d.AnnuityDueDate < today && d.CPIGraceDate != null);

                    //if (!includeInstructed)
                    //{
                    //    data = data.Where(_amsDueService.ExcludeInstructed);
                    //}
                    //else
                    //{
                    //    data = data.Where(d => today.AddBusinessDays(2) <= d.CPIGraceDate);
                    //}
                    //if (!includeCPIInstructed)
                    //    data = data.Where(_amsDueService.ExcludeCPIInstructed);

                    var data = _amsDueService.InGracePeriodList.Where(GetClientFilterExpression(clientFilter));

                    if (!includeInstructed)
                        data = data.Where(await _amsDueService.ExcludeInstructed());

                    if (!includeCPIInstructed)
                        data = data.Where(_amsDueService.ExcludeCPIInstructed);

                    return await data.ProjectTo<CaseListViewModel>(_user.GetAMSMapperConfig()).ToListAsync();;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
            else {
                try
                {
                    //var data = _amsDueService.InstructableList
                    //                .Where(d => d.AnnuityDueDate < today && d.CPIGraceDate != null && string.IsNullOrEmpty(d.CPIInstructionType))
                    //                //.ProjectTo<CaseListViewModel>(_user.GetAMSMapperConfig())
                    //                .Select(g => new AmsCaseListExportViewModel()
                    //                {                                       
                    //                    CaseNumber = g.AMSMain.CaseNumber,
                    //                    Country = g.AMSMain.Country,
                    //                    SubCase = g.AMSMain.SubCase,
                    //                    CPICaseType = g.AMSMain.CPICaseType,
                    //                    CPIStatus = g.AMSMain.CPIStatus,
                    //                    CPITitle = g.AMSMain.CPITitle,
                    //                    CPIAppNo = g.AMSMain.CPIAppNo,
                    //                    CPIFilDate = g.AMSMain.CPIFilDate,
                    //                    CPIPubNo = g.AMSMain.CPIPubNo,
                    //                    CPIPubDate = g.AMSMain.CPIPubDate,
                    //                    CPIPatNo = g.AMSMain.CPIPatNo,
                    //                    CPIIssDate = g.AMSMain.CPIIssDate,
                    //                    CPIExpireDate = g.AMSMain.CPIExpireDate,
                    //                    AnnuityDueDate = g.AnnuityDueDate,
                    //                    AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                    //                    CPIClientCode = g.AMSMain.CPIClientCode
                    //                })
                    //                .ToListAsync();

                    var data = _amsDueService.InGracePeriodList.Where(GetClientFilterExpression(clientFilter));

                    if (!includeInstructed)
                        data = data.Where(await _amsDueService.ExcludeInstructed());

                    if (!includeCPIInstructed)
                        data = data.Where(_amsDueService.ExcludeCPIInstructed);

                    return await data.ProjectTo<AmsCaseListExportViewModel>(amsSettings, _amsDueService.GetAnnuityCost, amsSettings.HasServiceFee, _user.GetAMSMapperConfig()).ToListAsync();                
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }            
        }
                
        public async Task<IEnumerable<ChartDTO>> ProjectedAnnuityCostByClient(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var statusCodeFilter = widget.CPiUserWidget.GetSetting<int>("StatusCode") != 0 ? widget.CPiUserWidget.GetSetting<int>("StatusCode") : 2;

            try
            {
                DateTime today = DateTime.Now.Date;
                DateTime startDate = new DateTime(today.Year, 1, 1); // today.FirstDayOfYear();
                DateTime endDate = new DateTime(startDate.Year + 1, 12, 31); // today.LastDayOfYear();

                if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
                {
                    startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                    endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                    //Calculate FY
                    if (startDate > endDate && today <= endDate)
                    {
                        startDate = startDate.AddYears(-1);
                    }
                    else if (startDate > endDate && today > endDate)
                    {
                        endDate = endDate.AddYears(2);
                    }
                    else
                    {
                        endDate = endDate.AddYears(1);
                    }
                }

                var annuities = _amsDueService.ProjectionList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate);

                if (clientFilter.Count > 0)
                {
                    if (_user.IsAMSIntegrated())
                        annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                    else
                        annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
                }

                if (statusCodeFilter != 2)
                {
                    //status is active for selected year if annuity is already paid
                    if (statusCodeFilter == 1)
                        annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate != null || d.AMSMain.PatApplicationStatus.ActiveSwitch);
                    else
                        annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate == null && !d.AMSMain.PatApplicationStatus.ActiveSwitch);
                }

                return annuities.Select(d => new
                                    {
                                        Client = _user.IsAMSIntegrated() ? d.AMSMain.CountryApplication == null ? d.AMSMain.CPIClient.ToUpper() : d.AMSMain.CountryApplication.Invention.Client.ClientCode.ToUpper() : d.AMSMain.CPIClient.ToUpper(),
                                        d.PaymentType,
                                        d.CPIInvoiceAmount,
                                        d.CPIReviewAmount,
                                        d.CPIReminderFaxAmount,
                                        d.CPISettleAmount,
                                        d.CPI2ndReminderFaxAmt,
                                        d.ServiceFee,
                                        d.VATAmount
                                    })
                                    .AsEnumerable()
                                    .Where(d => d.Client != null && d.Client != "")
                                    .GroupBy(grp => new { Client = grp.Client })
                                    .Select(g => new ChartDTO()
                                    {
                                        Category = g.Key.Client,
                                        //TODO: R8 COST SUMMARY IS USING SERVICE FEE AND VAT FROM AMSDUE
                                        //PROJECTION DATA MAY NOT HAVE MATCHING AMSDUE DATA
                                        Value = g.Sum(d => _amsDueService.GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), 
                                                                                            amsSettings.HasServiceFee ? d.ServiceFee : 0, amsSettings.HasVAT ? d.VATAmount : 0)),
                                        Group = today.Year.ToString()
                                    })
                                    .ToList();
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<object>> ProjectedAnnuityCostByCountry(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var statusCodeFilter = widget.CPiUserWidget.GetSetting<int>("StatusCode") != 0 ? widget.CPiUserWidget.GetSetting<int>("StatusCode") : 2;

            DateTime today = DateTime.Now.Date;
            DateTime startDate = new DateTime(today.Year, 1, 1); // today.FirstDayOfYear();
            DateTime endDate = new DateTime(startDate.Year + 1, 12, 31); // today.LastDayOfYear();                                                                        

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(2);
                }
                else
                {
                    endDate = endDate.AddYears(1);
                }
            }
                        
            var annuities = _amsDueService.ProjectionList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate 
                                                                    && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                                                );

            if (clientFilter.Count > 0)
            {
                if (_user.IsAMSIntegrated())
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                else
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
            }

            if (statusCodeFilter != 2)
            {
                //status is active for selected year if annuity is already paid
                if (statusCodeFilter == 1)
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate != null || d.AMSMain.PatApplicationStatus.ActiveSwitch);
                else
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate == null && !d.AMSMain.PatApplicationStatus.ActiveSwitch);
            }

            if (!widget.IsExport)
            {
                try
                {
                    return annuities.Select(d => new
                                        {
                                            d.AMSMain.Country,
                                            d.PaymentType,
                                            d.CPIInvoiceAmount,
                                            d.CPIReviewAmount,
                                            d.CPIReminderFaxAmount,
                                            d.CPISettleAmount,
                                            d.CPI2ndReminderFaxAmt,
                                            d.ServiceFee,
                                            d.VATAmount
                                        })
                                        .AsEnumerable()
                                        .GroupBy(d => d.Country)
                                        .Select(g => new ChartDTO()
                                        {
                                            Group = g.Key,
                                            Value = g.Sum(d => _amsDueService.GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? d.ServiceFee : 0, amsSettings.HasVAT ? d.VATAmount : 0))
                                        })
                                        .ToList();                    
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
            else
            {
                try
                {
                    return await annuities.Select(g => new AmsCaseListExportViewModel()
                                            {
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            })
                                            .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
        }

        public async Task<IEnumerable<ChartDTO>> AveragePatentLifeByClient(UserWidgetViewModel widget)
        {
            var setting = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = setting == null ? new List<string>() : setting.Select(a => (string)a).ToList();

            try
            {
                DateTime today = DateTime.Now.Date;

                var annuities = _amsMainService.QueryableList;

                if (clientFilter.Count > 0)
                {
                    if (_user.IsAMSIntegrated())
                        annuities = annuities.Where(m => clientFilter.Contains(m.CountryApplication == null ? m.CPIClient : m.CountryApplication.Invention.Client.ClientCode));
                    else
                        annuities = annuities.Where(m => clientFilter.Contains(m.CPIClient));
                }
                
                var data = annuities.Where(m => m.CPIIssDate != null && m.CPIExpireDate != null)
                    .Select(m => new 
                    { 
                        Client = _user.IsAMSIntegrated() ? m.CountryApplication == null ? m.CPIClient : m.CountryApplication.Invention.Client.ClientCode : m.CPIClient, 
                        IssYear = ((DateTime)m.CPIIssDate).Year,
                        EndYear = m.PatApplicationStatus.ActiveSwitch == false && m.CPIStatus.ToLower() != "expired" ?
                                        m.AMSDue.GroupBy(d => d.AnnID).Select(g => g.Max(d => ((DateTime)d.AnnuityDueDate).Year)).FirstOrDefault() :
                                        ((DateTime)m.CPIExpireDate).Year
                    })
                    .AsEnumerable()
                    .Where(a => a.EndYear <= today.Year && a.EndYear >= (today.Year - 5))
                    .GroupBy(a => new { Client = a.Client, EndYear = a.EndYear })
                    .OrderBy(g => g.Key.EndYear)
                    .Select(g => new ChartDTO()
                    {
                        Category = g.Key.EndYear.ToString(),
                        Value = g.Average(a => (Decimal)(a.EndYear - a.IssYear)),
                        Group = g.Key.Client
                    })
                    .ToList();

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }
       
        public async Task<IEnumerable<AMSTotalAnnuitiesDueCostViewModel>> TotalAnnuitiesDueCostThisYearByArea(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var annuityCodeSetting = new List<string>();
            var defaultAnnuityCode = "";
            if (!string.IsNullOrEmpty(amsSettings.CPIClientCodeInvCurrency))
            {
                annuityCodeSetting = amsSettings.CPIClientCodeInvCurrency.Split('|').ToList();
                defaultAnnuityCode = annuityCodeSetting.ElementAt(0).Split(';')[0];
            }
            
            var annuityCode = string.IsNullOrEmpty(widget.CPiUserWidget.GetSetting<string>("AnnuityCode")) && annuityCodeSetting.Count < 2 ? defaultAnnuityCode : widget.CPiUserWidget.GetSetting<string>("AnnuityCode");

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();

            try
            {
                DateTime today = DateTime.Now.Date;
                DateTime startDate = today.FirstDayOfYear();
                DateTime endDate = today.LastDayOfYear();

                if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
                {
                    startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                    endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                    //Calculate FY
                    if (startDate > endDate && today <= endDate)
                    {
                        startDate = startDate.AddYears(-1);
                    }
                    else if (startDate > endDate && today > endDate)
                    {
                        endDate = endDate.AddYears(1);
                    }
                }

                var annuities = _amsDueService.PortfolioReviewList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate 
                                                                        && (string.IsNullOrEmpty(annuityCode) || d.AMSMain.CPIClientCode == annuityCode)
                                                                    );

                if (clientFilter.Count > 0)
                {
                    if (_user.IsAMSIntegrated())
                        annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                    else
                        annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
                }

                if (annuities.Count() > 0)
                {
                    return annuities.Select(d => new
                                        {
                                            d.AMSMain.Country,
                                            d.AMSMain.PatCountry.CountryName,
                                            d.PaymentType,
                                            d.CPIInvoiceAmount,
                                            d.CPIReviewAmount,
                                            d.CPIReminderFaxAmount,
                                            d.CPISettleAmount,
                                            d.CPI2ndReminderFaxAmt,
                                            d.ServiceFee,
                                            d.VATAmount
                                        })
                                        .AsEnumerable()
                                        .GroupBy(d => new { d.Country, d.CountryName })
                                        .Select(g => new AMSTotalAnnuitiesDueCostViewModel()
                                        {
                                            Country = g.Key.Country,
                                            CountryName = g.Key.CountryName,
                                            TotalAnnuities = g.Count(),
                                            TotalCost = g.Sum(d => _amsDueService.GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? d.ServiceFee : 0, amsSettings.HasVAT ? d.VATAmount : 0))
                                        })
                                        .ToList();
                }                    
                
                return new List<AMSTotalAnnuitiesDueCostViewModel>() { new AMSTotalAnnuitiesDueCostViewModel { Country = null, CountryName = null, TotalAnnuities = 0, TotalCost = 0 } };
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<object> ProjectedAnnuityCostIn2Years(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);            
            var projectionYears = widget.CPiUserWidget.GetSetting<int>("ProjectionYears") != 0 ? widget.CPiUserWidget.GetSetting<int>("ProjectionYears") : 2;
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var statusCodeFilter = widget.CPiUserWidget.GetSetting<int>("StatusCode") != 0 ? widget.CPiUserWidget.GetSetting<int>("StatusCode") : 2;

            DateTime today = DateTime.Now.Date;
            var startDate = today.FirstDayOfYear();
            var endDate = startDate.AddYears(projectionYears).AddDays(-1);

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                    endDate = endDate.AddYears(projectionYears - 1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1).AddYears(projectionYears - 1);
                }
                else
                {
                    endDate = endDate.AddYears(projectionYears - 1);
                }
            }
           
            var annuities = _amsDueService.ProjectionList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate);

            if (clientFilter.Count > 0)
            {
                if (_user.IsAMSIntegrated())
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                else
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
            }

            if (statusCodeFilter != 2)
            {
                //status is active for selected year if annuity is already paid
                if (statusCodeFilter == 1)
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate != null || d.AMSMain.PatApplicationStatus.ActiveSwitch);
                else
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate == null && !d.AMSMain.PatApplicationStatus.ActiveSwitch);
            }

            if (!widget.IsExport)
            {
                try
                {
                    decimal totalCost = annuities.Select(d => new
                                        {
                                            d.AnnuityDueDate,
                                            d.PaymentType,
                                            d.CPIInvoiceAmount,
                                            d.CPIReviewAmount,
                                            d.CPIReminderFaxAmount,
                                            d.CPISettleAmount,
                                            d.CPI2ndReminderFaxAmt,
                                            d.ServiceFee,
                                            d.VATAmount
                                        })
                                        .AsEnumerable()
                                        .Where(d => d.AnnuityDueDate != null)
                                        .GroupBy(t => ((DateTime)t.AnnuityDueDate).Year)
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key.ToString(),
                                        //TODO: R8 COST SUMMARY IS USING SERVICE FEE AND VAT FROM AMSDUE
                                        //PROJECTION DATA MAY NOT HAVE MATCHING AMSDUE DATA
                                        Value = g.Sum(d => _amsDueService.GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? d.ServiceFee : 0, amsSettings.HasVAT ? d.VATAmount : 0)),
                                            Group = today.Year.ToString()
                                        })
                                        .Sum(d => d.Value);
                   
                    return new ChartDTO() { Category = "in US Dollars", Value = totalCost, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "red" : widget.CPiUserWidget.CPiWidget.SeriesColors };

                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new ChartDTO() { Category = "in US Dollars", Value = 0, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "red" : widget.CPiUserWidget.CPiWidget.SeriesColors };
                }
            }
            else
            {
                try
                {
                    return await annuities.Select(g => new AmsCaseListExportViewModel()
                    {
                        CaseNumber = g.AMSMain.CaseNumber,
                        Country = g.AMSMain.Country,
                        SubCase = g.AMSMain.SubCase,
                        CPICaseType = g.AMSMain.CPICaseType,
                        CPIStatus = g.AMSMain.CPIStatus,
                        CPITitle = g.AMSMain.CPITitle,
                        CPIAppNo = g.AMSMain.CPIAppNo,
                        CPIFilDate = g.AMSMain.CPIFilDate,
                        CPIPubNo = g.AMSMain.CPIPubNo,
                        CPIPubDate = g.AMSMain.CPIPubDate,
                        CPIPatNo = g.AMSMain.CPIPatNo,
                        CPIIssDate = g.AMSMain.CPIIssDate,
                        CPIExpireDate = g.AMSMain.CPIExpireDate,
                        AnnuityDueDate = g.AnnuityDueDate,
                        AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                        CPIClientCode = g.AMSMain.CPIClientCode
                    })
                    .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }    
        }

        public async Task<object> TotalAnnuityCostThisYear(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();

            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);
            
            var includeInstructedSwitch = widget.CPiUserWidget.GetSetting<int?>("IncludeInstructedSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("IncludeInstructedSwitch");
            var includeInstructed = includeInstructedSwitch == null ? false : (includeInstructedSwitch == -1);

            var includeCPIInstructed = amsSettings.PortfolioHasCPIInstructed ? true : includeInstructed;

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1);
                }
            }

            var annuities = _amsDueService.PortfolioReviewList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate
                                                                            && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                                                        );

            //get include instructed business logic from amsdue service
            if (!includeInstructed)
                annuities = annuities.Where(await _amsDueService.ExcludeInstructed());
            if (!includeCPIInstructed)
                annuities = annuities.Where(_amsDueService.ExcludeCPIInstructed);

            if (clientFilter.Count > 0)
            {
                if (_user.IsAMSIntegrated())
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                else
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
            }

            if (!widget.IsExport)
            {
                try
                {
                    decimal data = annuities.Select(d => new
                                        {
                                            d.AMSMain.Country,
                                            d.AMSMain.PatCountry.CountryName,
                                            d.PaymentType,
                                            d.CPIInvoiceAmount,
                                            d.CPIReviewAmount,
                                            d.CPIReminderFaxAmount,
                                            d.CPISettleAmount,
                                            d.CPI2ndReminderFaxAmt,
                                            d.ServiceFee,
                                            d.VATAmount
                                        })
                                        .AsEnumerable()
                                        .GroupBy(d => new { d.Country, d.CountryName })
                                        .Select(g => new ChartDTO()
                                        {
                                            Value = g.Sum(d => _amsDueService.GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? d.ServiceFee : 0, amsSettings.HasVAT ? d.VATAmount : 0))
                                        })
                                        .Sum(t => t.Value);

                    return new ChartDTO() { Category = "in US Dollars", Value = data, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "red" : widget.CPiUserWidget.CPiWidget.SeriesColors };

                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return new ChartDTO() { Category = "in US Dollars", Value = 0, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "red" : widget.CPiUserWidget.CPiWidget.SeriesColors };
                }
            }
            else
            {
                try
                {
                    return await annuities.Select(g => new AmsCaseListExportViewModel()
                                            {                                                
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CPITitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode
                                            })
                                            .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }

        }

        public async Task<IEnumerable<ChartViewModel>> PortfolioRenewalRates(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            
            try
            {
                var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();

                var today = DateTime.Today;
                var fiveYearsAgo = today.FirstDayOfYear().AddYears(-5);
                DateTime endDate = today.LastDayOfYear();

                if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
                {
                    fiveYearsAgo = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                    endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                    //Calculate FY
                    if (fiveYearsAgo > endDate && today <= endDate)
                    {
                        fiveYearsAgo = fiveYearsAgo.AddYears(-6);
                    }
                    else if (fiveYearsAgo > endDate && today > endDate)
                    {
                        fiveYearsAgo = fiveYearsAgo.AddYears(-5);
                    }
                    else
                    {
                        fiveYearsAgo = fiveYearsAgo.AddYears(-5);
                    }
                }

                var paidAnnuities = await _amsDueService.QueryableList
                                        .Where(d => d.AMSMain.CPIDeleteFlag == false
                                            && d.IgnoreRecord == false
                                            && d.CPIDeleteFlag == false
                                            && d.CPIPaymentDate != null
                                            && d.AnnuityDueDate >= fiveYearsAgo
                                            && d.AnnuityDueDate <= today
                                         )
                                        .Where(GetClientFilterExpression(clientFilter))
                                        .GroupBy(grp => grp.AnnuityYear)
                                        .Select(t => new ChartViewModel()
                                        { 
                                            Category = t.Key.ToString(),
                                            Value = t.Count()
                                        })
                                        .ToListAsync();

                var dueAnnuities = await _amsDueService.QueryableList
                                        .Where(d => d.AMSMain.CPIDeleteFlag == false
                                            && d.IgnoreRecord == false
                                            && d.CPIDeleteFlag == false
                                            && d.AnnuityDueDate >= fiveYearsAgo
                                            && d.AnnuityDueDate <= today
                                         )
                                        .Where(GetClientFilterExpression(clientFilter))
                                        .GroupBy(grp => grp.AnnuityYear)
                                        .Select(t => new ChartViewModel()
                                        {
                                            Category = t.Key.ToString(),
                                            Value = t.Count()
                                        })
                                        .ToListAsync();
                
                var data =  paidAnnuities.Join(dueAnnuities, paid => paid.Category, due => due.Category, (paid, due) => new { paid, due })
                            .Select(t => new ChartViewModel()
                            {
                                Category = t.paid.Category.ToString(),
                                Value = Decimal.Round(Convert.ToDecimal((Double)t.paid.Value / (Double)t.due.Value * 100.00), 0),
                                Value1 = t.paid.Value,
                                Value2 = t.due.Value,
                                Group = "Paid"
                            })
                            .Union(paidAnnuities.Join(dueAnnuities, paid => paid.Category, due => due.Category, (paid, due) => new { paid, due })
                            .Select(t => new ChartViewModel()
                            {
                                Category = t.paid.Category.ToString(),
                                Value = Decimal.Round(Convert.ToDecimal(100 - ((Double)t.paid.Value / (Double)t.due.Value * 100.00)), 0),
                                Value1 = t.due.Value - t.paid.Value,
                                Value2 = t.due.Value,
                                Group = "Not Paid"
                            }));               

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<object>> InstructionsNotSend(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var instructions = widget.CPiUserWidget.GetSetting<JArray>("InstructionTypes");

            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
            var instructionFilter = instructions == null ? new List<int>() : instructions.Select(a => (int)a).ToList();

            var data = _amsDueService.InstructionsToCPiList
                                    .Where(d => (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                        && (instructionFilter.Count == 0 || instructionFilter.Contains(d.ClientInstrxType.InstructionId))
                                    )
                                    .Where(GetClientFilterExpression(clientFilter));
            if (!widget.IsExport)
            {
                try
                {

                    return await data.Select(t => new AmsCaseListViewModel()
                                            {
                                                Id = t.DueID,
                                                IdType = "Instructions",
                                                System = "AMS",
                                                CaseNumber = t.AMSMain.CaseNumber,
                                                Country = t.AMSMain.Country,
                                                SubCase = t.AMSMain.SubCase,
                                                Title = t.AMSMain.CountryApplication == null ? t.AMSMain.CPITitle : t.AMSMain.CountryApplication.AppTitle,
                                                DueDate = t.AnnuityDueDate,
                                                IsPastDue = t.AnnuityDueDate < DateTime.Now.Date ? 1 : 0,
                                                Instruction = t.ClientInstrxType.ClientDescription,
                                                InstructionDate = t.ClientInstructionDate
                                            })
                                            .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
            else
            {
                try
                {

                    return await data.Select(g => new AmsInstructionsToCpiExportViewModel()
                                            {
                                                CaseNumber = g.AMSMain.CaseNumber,
                                                Country = g.AMSMain.Country,
                                                SubCase = g.AMSMain.SubCase,
                                                CPICaseType = g.AMSMain.CPICaseType,
                                                CPIStatus = g.AMSMain.CPIStatus,
                                                CPITitle = g.AMSMain.CountryApplication == null ? g.AMSMain.CPITitle : g.AMSMain.CountryApplication.AppTitle,
                                                CPIAppNo = g.AMSMain.CPIAppNo,
                                                CPIFilDate = g.AMSMain.CPIFilDate,
                                                CPIPubNo = g.AMSMain.CPIPubNo,
                                                CPIPubDate = g.AMSMain.CPIPubDate,
                                                CPIPatNo = g.AMSMain.CPIPatNo,
                                                CPIIssDate = g.AMSMain.CPIIssDate,
                                                CPIExpireDate = g.AMSMain.CPIExpireDate,
                                                AnnuityDueDate = g.AnnuityDueDate,
                                                AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                                                CPIClientCode = g.AMSMain.CPIClientCode,
                                                Instruction = g.ClientInstrxType.ClientDescription,
                                                InstructionDate = g.ClientInstructionDate
                                            })
                                            .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }                        
        }

        public async Task<IEnumerable<ChartDTO>> KeyPatentsByProducts(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            try
            {
                var data = await _amsProductService.QueryableList
                                        .Where(a => a.AMSMain.PatApplicationStatus.ActiveSwitch == true)
                                        .GroupBy(g => g.Product.ProductName)
                                        .Select(t => new ChartDTO()
                                        {
                                            Category = "Product",
                                            Value = t.Count(),
                                            Group = t.Key
                                        })
                                        .OrderByDescending(t => t.Value).Take(5)
                                        .ToListAsync();
                var seriesColor = widget.CPiUserWidget.CPiWidget.SeriesColors.Split("|");
                int counter = 0;
                foreach (var item in data)
                {
                    item.Color = seriesColor[counter];
                    counter++;
                }

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<WorldwideCoverageViewModel>> PatentRenewalCoverageThisYear(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();
            
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();

            DateTime today = DateTime.Now.Date;
            DateTime startDate = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();           

            try
            {
                if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
                {
                    startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                    endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                    //Calculate FY
                    if (startDate > endDate && today <= endDate)
                    {
                        startDate = startDate.AddYears(-1);
                    }
                    else if (startDate > endDate && today > endDate)
                    {
                        endDate = endDate.AddYears(1);
                    }
                }
                
                var data = await _amsDueService.QueryableList
                                        .Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate)
                                        .Where(GetClientFilterExpression(clientFilter))
                                        .GroupBy(d => new 
                                        { 
                                            Longitude = (double?)d.AMSMain.PatCountry.Longitude, 
                                            Latitude = (double?)d.AMSMain.PatCountry.Latitude, 
                                            d.AMSMain.Country, 
                                            d.AMSMain.PatCountry.CountryName 
                                        })
                                        .Select(b => new WorldwideCoverageViewModel()
                                        {
                                            Longitude = (double)(b.Key.Longitude == null ? 0 : b.Key.Longitude),
                                            Latitude = (double)(b.Key.Latitude == null ? 0 : b.Key.Latitude),
                                            Country = b.Key.Country,
                                            CountryName = b.Key.CountryName,
                                            Value = b.Count(),
                                            Location = new decimal[] { (decimal)(b.Key.Latitude == null ? 0 : b.Key.Latitude), (decimal)(b.Key.Longitude == null ? 0 : b.Key.Longitude) }
                                        })
                                        .ToListAsync();
                return data;
            }
            catch (Exception ex)
            {
                var err = ex.Message;
                return null;
            }                        
        }

        public async Task<IEnumerable<object>> ProjectedAnnuityCostBreakdown(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var serviceFeeSwitch = widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch") == null ? -1 : widget.CPiUserWidget.GetSetting<int?>("ServiceFeeSwitch");
            var includeServiceFee = serviceFeeSwitch == null ? false : (serviceFeeSwitch == -1);
            var projectionYears = widget.CPiUserWidget.GetSetting<int>("ProjectionYears") != 0 ? widget.CPiUserWidget.GetSetting<int>("ProjectionYears") : 2;
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var statusCodeFilter = widget.CPiUserWidget.GetSetting<int>("StatusCode") != 0 ? widget.CPiUserWidget.GetSetting<int>("StatusCode") : 2;

            DateTime today = DateTime.Now.Date;
            var startDate = today.FirstDayOfYear();
            var endDate = startDate.AddYears(projectionYears).AddDays(-1);

            if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
            {
                startDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (startDate > endDate && today <= endDate)
                {
                    startDate = startDate.AddYears(-1);
                    endDate = endDate.AddYears(projectionYears - 1);
                }
                else if (startDate > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1).AddYears(projectionYears - 1);
                }
                else
                {
                    endDate = endDate.AddYears(projectionYears - 1);
                }
            }

            var annuities = _amsDueService.ProjectionList.Where(d => d.AnnuityDueDate >= startDate && d.AnnuityDueDate <= endDate);

            if (clientFilter.Count > 0)
            {
                if (_user.IsAMSIntegrated())
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CountryApplication == null ? m.AMSMain.CPIClient : m.AMSMain.CountryApplication.Invention.Client.ClientCode));
                else
                    annuities = annuities.Where(m => clientFilter.Contains(m.AMSMain.CPIClient));
            }

            if (statusCodeFilter != 2)
            {
                //status is active for selected year if annuity is already paid
                if (statusCodeFilter == 1)
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate != null || d.AMSMain.PatApplicationStatus.ActiveSwitch);
                else
                    annuities = annuities.Where(d => d.AMSDue.CPIPaymentDate == null && !d.AMSMain.PatApplicationStatus.ActiveSwitch);
            }

            if (!widget.IsExport)
            {
                try
                {
                    var data = annuities.Select(d => new
                                        {
                                            d.AnnuityDueDate,
                                            d.PaymentType,
                                            d.CPIInvoiceAmount,
                                            d.CPIReviewAmount,
                                            d.CPIReminderFaxAmount,
                                            d.CPISettleAmount,
                                            d.CPI2ndReminderFaxAmt,
                                            d.ServiceFee,
                                            d.VATAmount
                                        })
                                        .AsEnumerable()
                                        .Where(d => d.AnnuityDueDate != null)
                                        .GroupBy(t => ((DateTime)t.AnnuityDueDate).Year)
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key.ToString(),
                                            //TODO: R8 COST SUMMARY IS USING SERVICE FEE AND VAT FROM AMSDUE
                                            //PROJECTION DATA MAY NOT HAVE MATCHING AMSDUE DATA
                                            Value = g.Sum(d => _amsDueService.GetAnnuityCost(d.PaymentType, d.CPIInvoiceAmount, d.CPIReviewAmount, d.CPIReminderFaxAmount, d.CPISettleAmount, (d.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? d.ServiceFee : 0, amsSettings.HasVAT ? d.VATAmount : 0)),
                                            Group = g.Key.ToString()
                                        })
                                        .OrderBy(o => o.Category)
                                        .ToList();

                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
            else
            {
                try
                {
                    return await annuities.Select(g => new AmsCaseListExportViewModel()
                    {
                        CaseNumber = g.AMSMain.CaseNumber,
                        Country = g.AMSMain.Country,
                        SubCase = g.AMSMain.SubCase,
                        CPICaseType = g.AMSMain.CPICaseType,
                        CPIStatus = g.AMSMain.CPIStatus,
                        CPITitle = g.AMSMain.CPITitle,
                        CPIAppNo = g.AMSMain.CPIAppNo,
                        CPIFilDate = g.AMSMain.CPIFilDate,
                        CPIPubNo = g.AMSMain.CPIPubNo,
                        CPIPubDate = g.AMSMain.CPIPubDate,
                        CPIPatNo = g.AMSMain.CPIPatNo,
                        CPIIssDate = g.AMSMain.CPIIssDate,
                        CPIExpireDate = g.AMSMain.CPIExpireDate,
                        AnnuityDueDate = g.AnnuityDueDate,
                        AnnuityCost = _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), includeServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0),
                        CPIClientCode = g.AMSMain.CPIClientCode
                    })
                    .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
        }

        public async Task<IEnumerable<object>> OrphanRecords(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();
           
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();

            var today = DateTime.Now.Date;           

            if (!widget.IsExport)
            {
                try
                {                   
                    var data = _amsMainService.QueryableList.Where(d => d.CountryApplication == null && (!clientFilter.Any() || clientFilter.Contains(d.CPIClient)));

                    return await data.ProjectTo<CaseListViewModel>(_user.GetAMSMapperConfig())
                        .OrderBy(o => o.CaseNumber).ThenBy(o => o.Country).ThenBy(o => o.SubCase)
                        .ToListAsync(); ;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
            else
            {
                try
                {
                    var data = _amsMainService.QueryableList.Where(d => d.CountryApplication == null && (!clientFilter.Any() || clientFilter.Contains(d.CPIClient)));

                    return await data.ProjectTo<AmsMainCaseListExportViewModel>(_user.GetAMSMapperConfig())
                        .OrderBy(o => o.CaseNumber).ThenBy(o => o.Country).ThenBy(o => o.SubCase)
                        .ToListAsync();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
        }

        public async Task<IEnumerable<ChartViewModel>> TotalAnnuityPaid(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            
            try
            {
                var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
                var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

                var today = DateTime.Today;
                var fiveYearsAgo = today.FirstDayOfYear().AddYears(-5);
                DateTime endDate = today.LastDayOfYear();

                if (!string.IsNullOrEmpty(amsSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(amsSettings.FiscalCalendarYearEnd))
                {
                    fiveYearsAgo = DateTime.ParseExact(amsSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                    endDate = DateTime.ParseExact(amsSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                    //Calculate FY
                    if (fiveYearsAgo > endDate && today <= endDate)
                    {
                        fiveYearsAgo = fiveYearsAgo.AddYears(-6);
                    }
                    else if (fiveYearsAgo > endDate && today > endDate)
                    {
                        fiveYearsAgo = fiveYearsAgo.AddYears(-5);
                    }
                    else
                    {
                        fiveYearsAgo = fiveYearsAgo.AddYears(-5);
                    }
                }

                var paidAnnuities = _amsDueService.QueryableList
                                        .Where(d => d.AMSMain.CPIDeleteFlag == false
                                            && d.IgnoreRecord == false
                                            && d.CPIDeleteFlag == false
                                            && d.CPIPaymentDate != null
                                            && d.AnnuityDueDate >= fiveYearsAgo
                                            && d.AnnuityDueDate <= today
                                            && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                         )
                                        .Where(GetClientFilterExpression(clientFilter))
                                        .Select(d => new
                                        {
                                            d.AnnuityYear,
                                            d.PaymentType,
                                            d.CPIInvoiceAmount,
                                            d.CPIReviewAmount,
                                            d.CPIReminderFaxAmount,
                                            d.CPISettleAmount,
                                            d.CPI2ndReminderFaxAmt,
                                            d.ServiceFee,
                                            d.VATAmount
                                        })
                                        .AsEnumerable()
                                        .GroupBy(grp => grp.AnnuityYear)
                                        .Select(t => new ChartViewModel()
                                        {
                                            Category = t.Key.ToString(),
                                            Value = t.Sum(g => _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0)),                                   
                                            Group = _localizer["Paid"].ToString()
                                        })
                                        .ToList();

                var notPaidAnnuities = _amsDueService.QueryableList
                                        .Where(d => d.AMSMain.CPIDeleteFlag == false
                                            && d.IgnoreRecord == false
                                            && d.CPIDeleteFlag == false
                                            && d.CPIPaymentDate == null
                                            && d.AnnuityDueDate >= fiveYearsAgo
                                            && d.AnnuityDueDate <= today
                                            && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                         )
                                        .Where(GetClientFilterExpression(clientFilter))
                                        .Select(d => new
                                        {
                                            d.AnnuityYear,
                                            d.PaymentType,
                                            d.CPIInvoiceAmount,
                                            d.CPIReviewAmount,
                                            d.CPIReminderFaxAmount,
                                            d.CPISettleAmount,
                                            d.CPI2ndReminderFaxAmt,
                                            d.ServiceFee,
                                            d.VATAmount
                                        })
                                        .AsEnumerable()
                                        .GroupBy(grp => grp.AnnuityYear)
                                        .Select(t => new ChartViewModel()
                                        {
                                            Category = t.Key.ToString(),
                                            Value = t.Sum(g => _amsDueService.GetAnnuityCost(g.PaymentType, g.CPIInvoiceAmount, g.CPIReviewAmount, g.CPIReminderFaxAmount, g.CPISettleAmount, (g.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? g.ServiceFee : 0, amsSettings.HasVAT ? g.VATAmount : 0)) * (-1),
                                            Group = _localizer["Not Paid"].ToString()
                                        })
                                        .ToList();

                var data = paidAnnuities;
                data.AddRange(notPaidAnnuities);

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<object>> PrepaidClientsWithInstructions(UserWidgetViewModel widget)
        {
            var amsSettings = await _amsSettings.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");

            var clientFilter = clients == null ? new List<string>() : clients.Select(a => (string)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            var data = _amsDueService.InstructionsToCPiList
                                    .Where(d => d.ClientPaymentDate == null 
                                        && (countryFilter.Count == 0 || countryFilter.Contains(d.AMSMain.PatCountry.CountryID))
                                    )
                                    .Where(GetClientFilterExpression(clientFilter));
                                    
            if (!widget.IsExport)
            {
                try
                {

                    return data
                        .Select(t => new
                        {
                            Id = t.DueID,
                            IdType = "Instructions",
                            System = "AMS",
                            CaseNumber = t.AMSMain.CaseNumber,
                            Country = t.AMSMain.Country,
                            SubCase = t.AMSMain.SubCase,
                            Title = t.AMSMain.CountryApplication == null ? t.AMSMain.CPITitle : t.AMSMain.CountryApplication.AppTitle,
                            DueDate = t.AnnuityDueDate,
                            IsPastDue = t.AnnuityDueDate < DateTime.Now.Date ? 1 : 0,
                            Instruction = t.ClientInstrxType.ClientDescription,
                            InstructionDate = t.ClientInstructionDate,
                            ClientInstructionType = t.ClientInstrxType.InstructionType,
                            PayBeforeSending = t.AMSMain.Client.PayBeforeSending
                        })
                        .AsEnumerable()                        
                        .Where(d => _amsDueService.IsClientPaymentNeeded(d.ClientInstructionType, d.PayBeforeSending ?? false) == true)
                        .Select(t => new AmsCaseListViewModel
                        {
                            Id = t.Id,
                            IdType = "Instructions",
                            System = "AMS",
                            CaseNumber = t.CaseNumber,
                            Country = t.Country,
                            SubCase = t.SubCase,
                            Title = t.Title,
                            DueDate = t.DueDate,
                            IsPastDue = t.IsPastDue,
                            Instruction = t.Instruction,
                            InstructionDate = t.InstructionDate                           
                        })
                        .OrderBy(o => o.DueDate).ThenBy(o => o.CaseNumber).ThenBy(o => o.Country).ThenBy(o => o.SubCase)
                        .ToList();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
            else
            {
                try
                {
                    return data
                        .Select(t => new
                        {
                            CaseNumber = t.AMSMain.CaseNumber,
                            Country = t.AMSMain.Country,
                            SubCase = t.AMSMain.SubCase,
                            CPICaseType = t.AMSMain.CPICaseType,
                            CPIStatus = t.AMSMain.CPIStatus,
                            CPITitle = t.AMSMain.CPITitle,
                            CPIAppNo = t.AMSMain.CPIAppNo,
                            CPIFilDate = t.AMSMain.CPIFilDate,
                            CPIPubNo = t.AMSMain.CPIPubNo,
                            CPIPubDate = t.AMSMain.CPIPubDate,
                            CPIPatNo = t.AMSMain.CPIPatNo,
                            CPIIssDate = t.AMSMain.CPIIssDate,
                            CPIExpireDate = t.AMSMain.CPIExpireDate,
                            AnnuityDueDate = t.AnnuityDueDate,
                            AnnuityCost = _amsDueService.GetAnnuityCost(t.PaymentType, t.CPIInvoiceAmount, t.CPIReviewAmount, t.CPIReminderFaxAmount, t.CPISettleAmount, (t.CPI2ndReminderFaxAmt ?? 0), amsSettings.HasServiceFee ? t.ServiceFee : 0, amsSettings.HasVAT ? t.VATAmount : 0),
                            CPIClientCode = t.AMSMain.CPIClient,
                            ClientInstructionType = t.ClientInstrxType.InstructionType,
                            PayBeforeSending = t.AMSMain.Client.PayBeforeSending
                        })
                        .AsEnumerable()
                        .Where(d => _amsDueService.IsClientPaymentNeeded(d.ClientInstructionType, d.PayBeforeSending ?? false) == true)
                        .Select(g => new AmsCaseListExportViewModel()
                        {
                            CaseNumber = g.CaseNumber,
                            Country = g.Country,
                            SubCase = g.SubCase,
                            CPICaseType = g.CPICaseType,
                            CPIStatus = g.CPIStatus,
                            CPITitle = g.CPITitle,
                            CPIAppNo = g.CPIAppNo,
                            CPIFilDate = g.CPIFilDate,
                            CPIPubNo = g.CPIPubNo,
                            CPIPubDate = g.CPIPubDate,
                            CPIPatNo = g.CPIPatNo,
                            CPIIssDate = g.CPIIssDate,
                            CPIExpireDate = g.CPIExpireDate,
                            AnnuityDueDate = g.AnnuityDueDate,
                            AnnuityCost = g.AnnuityCost,
                            CPIClientCode = g.CPIClientCode                           
                        }).OrderBy(o => o.AnnuityDueDate).ThenBy(o => o.CaseNumber).ThenBy(o => o.Country).ThenBy(o => o.SubCase).ToList();
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
        }
    }
}

