using Microsoft.EntityFrameworkCore;
using Newtonsoft.Json.Linq;
using R10.Core.DTOs;
using R10.Core.Entities.GeneralMatter;
using R10.Core.Entities.Trademark;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Interfaces;
using R10.Web.Models.DashboardViewModels;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Services
{
    public class GeneralMatterWidgetDataService : WidgetDataService, IGeneralMatterWidgetDataService
    {

        private readonly IGMMatterService _gmMatterService;
        protected readonly IChildEntityService<GMMatter, GMProduct> _gmProductService;
        private readonly IChildEntityService<GMMatter, GMMatterOtherParty> _matterOtherPartyService;
        private readonly ISystemSettings<GMSetting> _gmSettings;
        private readonly ICostTrackingService<GMCostTrack> _costTrackingService;

        public GeneralMatterWidgetDataService(ICPiDbContext dbContext,
            IGMMatterService gmMatterService,
            IChildEntityService<GMMatter, GMProduct> gmProductService,
            IChildEntityService<GMMatter, GMMatterOtherParty> matterOtherPartyService,
            ISystemSettings<GMSetting> gmSettings,
            ICostTrackingService<GMCostTrack> costTrackingService
            ) : base(dbContext)
        {
            _gmMatterService = gmMatterService;
            _gmProductService = gmProductService;
            _matterOtherPartyService = matterOtherPartyService;
            _gmSettings = gmSettings;
            _costTrackingService = costTrackingService;
        }        

        
        public async Task<IEnumerable<ChartDTO>> LitigationCases(UserWidgetViewModel widget)
        {
            var today = DateTime.Today;
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            List<ChartDTO> dataList = new List<ChartDTO>();
            try
            {
                dataList.AddRange(await _gmMatterService.QueryableList
                                    .Where(g => (g.TerminationEndDate >= today || g.TerminationEndDate == null)
                                            && (!clientFilter.Any() || clientFilter.Contains(g.Client.ClientID))
                                        )
                                    .GroupBy(grp => new { MatterType = grp.MatterType })
                                    .Where(g => g.Key.MatterType == "Litigation")
                                    .Select(t => new ChartDTO()
                                    {
                                        Category = t.Key.MatterType,
                                        Value = t.Count()
                                    })
                                    .ToListAsync());

                var otherCount = await _gmMatterService.QueryableList
                                    .Where(g => (g.TerminationEndDate >= today || g.TerminationEndDate == null) && (g.MatterType != "Litigation" || g.MatterType == null)
                                            && (!clientFilter.Any() || clientFilter.Contains(g.Client.ClientID))
                                        )                                    
                                    .CountAsync();

                var data = new ChartDTO() { Category = "Other Matters", Value = otherCount };                
                dataList.Add(data);

                return dataList;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<object>> PortfolioByStatus(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var explode = widget.CPiUserWidget.GetSetting<string>("Explode") ?? "";
            var activeSwitch = widget.CPiUserWidget.GetSetting<int?>("ActiveSwitch");
            var includeInactive = activeSwitch == null ? false : (activeSwitch == -1);

            var matters = _gmMatterService.QueryableList.Where(t => (includeInactive || t.GMMatterStatus.ActiveSwitch == true)
                                                            && (!clientFilter.Any() || clientFilter.Contains(t.Client.ClientID))
                                                        );

            if (!widget.IsExport)
            {
                try
                {
                    var data = await matters.GroupBy(ca => ca.MatterStatus)
                                            .Select(g => new ChartDTO()
                                            {
                                                Category = g.Key,
                                                Value = Decimal.Round(Convert.ToDecimal(g.Count() * 100.00) / Convert.ToDecimal(matters.Count()), 2),  
                                                Explode = g.First().MatterStatus == explode
                                            })
                                            .ToListAsync();
                    if (data.Count() > 10)
                    {
                        var data1 = data.Where(t => t.Value >= 1).ToList();
                        var data2Value = data.Where(t1 => t1.Value < 1).Sum(d => d.Value);
                        if (data2Value > 0)
                        {
                            var data2Explode = data.Where(t1 => t1.Value < 1).Max(t1 => t1.Explode);
                            var data2 = new List<ChartDTO>()
                            {
                                new ChartDTO()
                                {
                                    Category = "Other",
                                    Value = data2Value,
                                    Explode = data2Explode
                                }
                            };
                            return data1.Union(data2);
                        }                       
                    }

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
                    var data = await matters
                        .Select(t => new GMPortfolioByStatusExportViewModel()
                        {
                            CaseNumber = t.CaseNumber,                        
                            SubCase = t.SubCase,
                            MatterType = t.MatterType,
                            MatterTitle = t.MatterTitle,
                            Status = t.MatterStatus,
                            EffectiveOpenDate = t.EffectiveOpenDate,
                            TerminationEndDate = t.TerminationEndDate,
                            ResultRoyalty = t.ResultRoyalty
                        }).ToListAsync();

                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }

        }

        public async Task<IEnumerable<ChartDTO>> KeyMattersByProducts(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            try
            {
                var data = await _gmProductService.QueryableList
                                        .Where(a => a.Matter.GMMatterStatus.ActiveSwitch == true)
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

        public async Task<ChartDTO> TotalAgreements(UserWidgetViewModel widget)
        {
            int count = 0;
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");            

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();                

                count = await _gmMatterService.QueryableList
                                        .Where(gm => gm.GMMatterStatus.ActiveSwitch == true 
                                                && gm.MatterType.ToLower() == "agreement"
                                                && (gm.TerminationEndDate == null || gm.TerminationEndDate > DateTime.Today)
                                                && (!clientFilter.Any() || clientFilter.Contains(gm.Client.ClientID))
                                            )
                                        .CountAsync();
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Active Cases", Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<ChartDTO> TotalPortfolioCount(UserWidgetViewModel widget)
        {
            int count = 0;
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");          
            var matterTypes = widget.CPiUserWidget.GetSetting<JArray>("GMMatterTypes");
            
            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                //Exclude matter types
                var matterTypesFilter = matterTypes == null ? new List<int>() : matterTypes.Select(a => (int)a).ToList();

                count = await _gmMatterService.QueryableList
                                        .Where(gm => gm.GMMatterStatus.ActiveSwitch == true
                                                && (!matterTypesFilter.Any() || !matterTypesFilter.Contains(gm.GMMatterType.MatterTypeID))
                                                && (!clientFilter.Any() || clientFilter.Contains(gm.Client.ClientID))
                                            )
                                        .CountAsync();
            }
            catch (Exception e)
            {
                var err = e.Message;
            }

            return new ChartDTO() { Category = "Active Cases", Value = count, Color = string.IsNullOrEmpty(widget.CPiUserWidget.CPiWidget.SeriesColors) ? "green" : widget.CPiUserWidget.CPiWidget.SeriesColors };
        }

        public async Task<IEnumerable<object>> InactiveCasesByClient(UserWidgetViewModel widget)
        {
            var inactiveStatuses = widget.CPiUserWidget.GetSetting<JArray>("Statuses");
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");

            var inactiveStatusFilter = inactiveStatuses == null ? new List<int>() : inactiveStatuses.Select(a => (int)a).ToList();
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            if (!widget.IsExport)
            {
                try
                {
                    var data = await _gmMatterService.QueryableList
                                        .Where(mat => !mat.GMMatterStatus.ActiveSwitch && mat.ClientID != null
                                                && (!clientFilter.Any() || clientFilter.Contains(mat.Client.ClientID))
                                                && (!countryFilter.Any() || mat.Countries.Any(ctry => countryFilter.Contains(ctry.GMCountry.CountryID)))
                                                && (!inactiveStatusFilter.Any() || inactiveStatusFilter.Contains(mat.GMMatterStatus.MatterStatusID))
                                               )
                                        .GroupBy(grp => new { grp.Client.ClientCode, grp.Client.ClientName, grp.MatterStatus })
                                        .Select(g => new AttorneyCaseStatusViewModel()
                                        {
                                            Category = g.Key.ClientName,
                                            Color = g.Key.ClientCode,
                                            Group = g.Key.MatterStatus,
                                            Value = g.Count()
                                        })
                                        .ToListAsync();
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
                    var data = await _gmMatterService.QueryableList
                                        .Where(mat => !mat.GMMatterStatus.ActiveSwitch && mat.ClientID != null
                                                && (!clientFilter.Any() || clientFilter.Contains(mat.Client.ClientID))
                                                && (!countryFilter.Any() || mat.Countries.Any(ctry => countryFilter.Contains(ctry.GMCountry.CountryID)))
                                                && (!inactiveStatusFilter.Any() || inactiveStatusFilter.Contains(mat.GMMatterStatus.MatterStatusID))
                                               )
                                        .Select(t => new GMPortfolioByStatusExportViewModel()
                                        {
                                            CaseNumber = t.CaseNumber,
                                            SubCase = t.SubCase,
                                            MatterType = t.MatterType,
                                            MatterTitle = t.MatterTitle,
                                            Status = t.MatterStatus,
                                            EffectiveOpenDate = t.EffectiveOpenDate,
                                            TerminationEndDate = t.TerminationEndDate,
                                            ResultRoyalty = t.ResultRoyalty
                                        })
                                        .ToListAsync();
                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
        }

        public async Task<IEnumerable<object>> NumberOfAgreementsExpiring(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var yearRange = widget.CPiUserWidget.GetSetting<int>("YearRange") != 0 ? widget.CPiUserWidget.GetSetting<int>("YearRange") : 1;

            var yearStart = DateTime.Now.Year;
            var yearEnd = DateTime.Now.Year + yearRange;

            var matters = _gmMatterService.QueryableList.Where(mat => mat.GMMatterStatus.ActiveSwitch && mat.MatterType.ToLower() == "agreement"
                                                            && ((DateTime)mat.TerminationEndDate).Year >= yearStart && ((DateTime)mat.TerminationEndDate).Year < yearEnd
                                                            && (!clientFilter.Any() || clientFilter.Contains(mat.Client.ClientID))
                                                            && (!attyFilter.Any() || mat.Attorneys.Any(atty => attyFilter.Contains(atty.AttorneyID)))
                                                            );

            if (!widget.IsExport)
            {
                try
                {
                    var data = await matters.GroupBy(ca => ((DateTime)ca.TerminationEndDate).Year.ToString())
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key,
                                            Value = g.Count()
                                        })
                                        .ToListAsync();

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
                    var data = await matters.Select(t => new GMPortfolioByStatusExportViewModel()
                    {
                        CaseNumber = t.CaseNumber,
                        SubCase = t.SubCase,
                        MatterType = t.MatterType,
                        MatterTitle = t.MatterTitle,
                        Status = t.MatterStatus,
                        EffectiveOpenDate = t.EffectiveOpenDate,
                        TerminationEndDate = t.TerminationEndDate,
                        ResultRoyalty = t.ResultRoyalty
                    }).ToListAsync();

                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
        }

        public async Task<IEnumerable<object>> PortfolioByMatterType(UserWidgetViewModel widget)
        {
            var settings = widget.CPiUserWidget.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

            //Exclude these
            var matterTypes = widget.CPiUserWidget.GetSetting<JArray>("MatterTypes");
            var matterTypesFilter = matterTypes == null ? new List<int>() : matterTypes.Select(a => (int)a).ToList();

            //Exclude these
            var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();

            bool showInactive = settings.Property("ShowInactive") != null ? settings["ShowInactive"].Value<bool>() : false;

            if (!widget.IsExport)
            {
                try
                {
                    var dataList = await _gmMatterService.QueryableList
                                            .Where(mat => (showInactive || mat.GMMatterStatus.ActiveSwitch) && !string.IsNullOrEmpty(mat.MatterType)
                                                        && (!clientFilter.Any() || clientFilter.Contains(mat.ClientID ?? 0))
                                                        && (!matterTypesFilter.Any() || !matterTypesFilter.Contains(mat.GMMatterType.MatterTypeID))
                                                        && (!countryFilter.Any() || !mat.Countries.Any(ctry => countryFilter.Contains(ctry.GMCountry.CountryID)) || !mat.Countries.Any())
                                                    )
                                            .GroupBy(ca => new { ca.MatterType, ca.MatterStatus})
                                            .Select(g => new ChartDTO()
                                            {
                                                Category = g.Key.MatterStatus,
                                                Group = g.Key.MatterType,
                                                Value = g.Count()
                                            })
                                            .ToListAsync();
                    return dataList;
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
                    var data = await _gmMatterService.QueryableList
                                            .Where(mat => (showInactive || mat.GMMatterStatus.ActiveSwitch) && !string.IsNullOrEmpty(mat.MatterType)
                                                        && (!clientFilter.Any() || clientFilter.Contains(mat.ClientID ?? 0))
                                                        && (!matterTypesFilter.Any() || !matterTypesFilter.Contains(mat.GMMatterType.MatterTypeID))
                                                        && (!countryFilter.Any() || !mat.Countries.Any(ctry => countryFilter.Contains(ctry.GMCountry.CountryID)) || !mat.Countries.Any())
                                                    )
                                            .Select(t => new GMPortfolioByStatusExportViewModel()
                                            {
                                                CaseNumber = t.CaseNumber,
                                                SubCase = t.SubCase,
                                                MatterType = t.MatterType,
                                                MatterTitle = t.MatterTitle,
                                                Status = t.MatterStatus,
                                                EffectiveOpenDate = t.EffectiveOpenDate,
                                                TerminationEndDate = t.TerminationEndDate,
                                                ResultRoyalty = t.ResultRoyalty
                                            }).ToListAsync();

                    return data;
                }
                catch (Exception e)
                {
                    var err = e.Message;
                    return null;
                }
            }
        }

        public async Task<IEnumerable<ChartDTO>> TopLicensee(UserWidgetViewModel widget)
        {            
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");

            try
            {
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();

                var data = await _matterOtherPartyService.QueryableList
                                        .Where(lc => lc.GMMatter.GMMatterStatus.ActiveSwitch && lc.GMMatter.MatterType.ToLower() == "license"                                             && lc.OtherPartyType.ToLower() == "licensee"
                                            && (!clientFilter.Any() || clientFilter.Contains(lc.GMMatter.Client.ClientID))
                                        )
                                        .GroupBy(grp => grp.OtherParty)
                                        .Select(lc => new ChartDTO()
                                        {
                                            Category = lc.Key,
                                            Value = lc.Count()
                                        })
                                        .OrderByDescending(o => o.Value)
                                        .Take(5)
                                        .ToListAsync();

                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<ChartDTO>> CostYearToDate(UserWidgetViewModel widget)
        {
            var patSettings = await _gmSettings.GetSetting();

            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            //var countries = widget.CPiUserWidget.GetSetting<JArray>("Countries");
            var costtypes = widget.CPiUserWidget.GetSetting<JArray>("CostTypes");

            var today = DateTime.Today;
            var firstDay = today.FirstDayOfYear();
            DateTime endDate = today.LastDayOfYear();
            if (!string.IsNullOrEmpty(patSettings.FiscalCalendarYearStart) && !string.IsNullOrEmpty(patSettings.FiscalCalendarYearEnd))
            {
                firstDay = DateTime.ParseExact(patSettings.FiscalCalendarYearStart + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);
                endDate = DateTime.ParseExact(patSettings.FiscalCalendarYearEnd + "/" + DateTime.Today.Year.ToString(), "MM/dd/yyyy", CultureInfo.InvariantCulture);

                //Calculate FY
                if (firstDay > endDate && today <= endDate)
                {
                    firstDay = firstDay.AddYears(-1);
                }
                else if (firstDay > endDate && today > endDate)
                {
                    endDate = endDate.AddYears(1);
                }
            }

            try
            {                
                //var countryFilter = countries == null ? new List<int>() : countries.Select(a => (int)a).ToList();
                var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
                var costtypeFilter = costtypes == null ? new List<int>() : costtypes.Select(a => (int)a).ToList();

                var costTrackings = _costTrackingService.QueryableList
                                    .Where(c => c.InvoiceAmount > 0 && c.InvoiceDate >= firstDay && c.InvoiceDate <= today
                                    );
                if (clientFilter.Any())
                {
                    costTrackings = costTrackings.Where(c => clientFilter.Contains(c.GMMatter.ClientID ?? 0));
                }
                //if (countryFilter.Any())
                //{
                //    costTrackings = costTrackings.Where(c => countryFilter.Any(cf => c.GMMatter.Countries.Any(g => g.GMCountry.CountryID == cf)));
                //}
                if (costtypeFilter.Any())
                {
                    costTrackings = costTrackings.Where(c => costtypeFilter.Contains(c.GMCostType.CostTypeID));
                }

                var totalCost = costTrackings.Sum(c => c.InvoiceAmount);
                var data = await costTrackings
                                    .GroupBy(grp => new { CostType = grp.CostType })
                                    .Select(t => new ChartDTO()
                                    {
                                        Category = t.Key.CostType,
                                        Value = Decimal.Round(Convert.ToDecimal((Double)t.Sum(c => c.InvoiceAmount) * 100.00) / totalCost, 2),
                                    })
                                    .ToListAsync();
                return data;
            }
            catch (Exception e)
            {
                var err = e.Message;
                return null;
            }
        }

        public async Task<IEnumerable<object>> NumberOfLicensesExpiring(UserWidgetViewModel widget)
        {
            var clients = widget.CPiUserWidget.GetSetting<JArray>("Clients");
            var clientFilter = clients == null ? new List<int>() : clients.Select(a => (int)a).ToList();
            var attorneys = widget.CPiUserWidget.GetSetting<JArray>("Attorneys");
            var attyFilter = attorneys == null ? new List<int>() : attorneys.Select(a => (int)a).ToList();
            var yearRange = widget.CPiUserWidget.GetSetting<int>("YearRange") != 0 ? widget.CPiUserWidget.GetSetting<int>("YearRange") : 1;

            var yearStart = DateTime.Now.Year;
            var yearEnd = DateTime.Now.Year + yearRange;

            var matters = _gmMatterService.QueryableList.Where(mat => mat.GMMatterStatus.ActiveSwitch && mat.MatterType.ToLower() == "license"
                                                            && ((DateTime)mat.TerminationEndDate).Year >= yearStart && ((DateTime)mat.TerminationEndDate).Year < yearEnd
                                                            && (!clientFilter.Any() || clientFilter.Contains(mat.Client.ClientID))
                                                            && (!attyFilter.Any() || mat.Attorneys.Any(atty => attyFilter.Contains(atty.AttorneyID)))
                                                            );

            if (!widget.IsExport)
            {
                try
                {
                    var data = await matters.GroupBy(ca => ((DateTime)ca.TerminationEndDate).Year.ToString())
                                        .Select(g => new ChartDTO()
                                        {
                                            Category = g.Key,
                                            Value = g.Count()
                                        })
                                        .ToListAsync();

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
                    var data = await matters.Select(t => new GMPortfolioByStatusExportViewModel()
                    {
                        CaseNumber = t.CaseNumber,
                        SubCase = t.SubCase,
                        MatterType = t.MatterType,
                        MatterTitle = t.MatterTitle,
                        Status = t.MatterStatus,
                        EffectiveOpenDate = t.EffectiveOpenDate,
                        TerminationEndDate = t.TerminationEndDate,
                        ResultRoyalty = t.ResultRoyalty
                    }).ToListAsync();

                    return data;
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
