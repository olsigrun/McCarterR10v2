using Kendo.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.RMS;
using R10.Core.Entities.Trademark;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.Helpers
{
    public static class RMSQueryableExtensions
    {
        public static IQueryable<TmkDueDate> AddCriteria(this IQueryable<TmkDueDate> rmsDue, List<QueryFilterViewModel> mainSearchFilters)
        {
            //show not in use instrx as not instructed
            //instruction type setup
            //rmsDue = rmsDue.Where(d => d.RMSDue == null || string.IsNullOrEmpty(d.RMSDue.ClientInstructionType) || d.RMSDue.ClientInstrxType.InUse);

            //exlcude HideToClient instruction types in portfolio review
            //set hidden IncludeHiddenInstructionTypes on Instructions _SearchTabContent
            var includeHiddenInstructionTypesFilter = mainSearchFilters.FirstOrDefault(f => f.Property == "IncludeHiddenInstructionTypes");
            var includeHiddenInstructionTypes = includeHiddenInstructionTypesFilter != null;

            if (!includeHiddenInstructionTypes)
                rmsDue = rmsDue.Where(d => d.RMSDue == null || string.IsNullOrEmpty(d.RMSDue.ClientInstructionType) || !d.RMSDue.ClientInstrxType.HideToClient);
            if (includeHiddenInstructionTypesFilter != null)
                mainSearchFilters.Remove(includeHiddenInstructionTypesFilter);

            var includeInstructedFilter = mainSearchFilters.FirstOrDefault(f => f.Property == "IncludeInstructed");
            var includeInstructed = includeInstructedFilter != null;

            if (!includeInstructed)
                rmsDue = rmsDue.Where(ExcludeInstructed());
            if (includeInstructedFilter != null)
                mainSearchFilters.Remove(includeInstructedFilter);

            //Instructable includes ACTIVE cases only
            ////include inactive defaults to false
            //var includeInactiveFilter = mainSearchFilters.FirstOrDefault(f => f.Property == "IncludeInactive");
            //var includeInactive = includeInactiveFilter != null;

            //if (!includeInactive)
            //    rmsDue = rmsDue.Where(i => i.TmkActionDue.TmkTrademark.TmkTrademarkStatus.ActiveSwitch);
            //if (includeInactiveFilter != null)
            //    mainSearchFilters.Remove(includeInactiveFilter);

            //ALWAYS EXCLUDE sentToAssoc=true
            //sent to cpi
            //var sentToAssoc = mainSearchFilters.FirstOrDefault(f => f.Property == "SentToAssoc");
            //if (sentToAssoc != null)
            //{
            //    rmsDue = rmsDue.Where(d => (d.RMSDue == null ? false : d.RMSDue.SentToAssoc ?? false) == bool.Parse(sentToAssoc.Value));
            //    mainSearchFilters.Remove(sentToAssoc);
            //}

            var caseNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "TmkTrademark.CaseNumber");
            if (caseNumber != null)
            {
                rmsDue = rmsDue.Where(d => EF.Functions.Like(d.TmkActionDue.TmkTrademark.CaseNumber, caseNumber.Value));
                mainSearchFilters.Remove(caseNumber);
            }

            var trademarkName = mainSearchFilters.FirstOrDefault(f => f.Property == "TmkTrademark.TrademarkName");
            if (trademarkName != null)
            {
                rmsDue = rmsDue.Where(d => EF.Functions.Like(d.TmkActionDue.TmkTrademark.TrademarkName, trademarkName.Value));
                mainSearchFilters.Remove(trademarkName);
            }

            var appNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "TmkTrademark.AppNumber");
            if (appNumber != null)
            {
                rmsDue = rmsDue.Where(d => EF.Functions.Like(d.TmkActionDue.TmkTrademark.AppNumber, appNumber.Value));
                mainSearchFilters.Remove(appNumber);
            }

            var regNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "TmkTrademark.RegNumber");
            if (regNumber != null)
            {
                rmsDue = rmsDue.Where(d => EF.Functions.Like(d.TmkActionDue.TmkTrademark.RegNumber, regNumber.Value));
                mainSearchFilters.Remove(regNumber);
            }

            if (mainSearchFilters.Count > 0)
            {
                var cpiClient = mainSearchFilters.FirstOrDefault(f => f.Property == "TmkTrademark.Client.ClientCode");
                if (cpiClient != null)
                {
                    var clients = cpiClient.GetValueList();

                    //multi select client code
                    if (clients.Any())
                    {
                        rmsDue = rmsDue.Where(d => clients.Contains(d.TmkActionDue.TmkTrademark.Client.ClientCode));

                        mainSearchFilters.Remove(cpiClient);
                    }
                    else
                    {
                        rmsDue = rmsDue.Where(d => EF.Functions.Like(d.TmkActionDue.TmkTrademark.Client.ClientCode, cpiClient.Value));
                        mainSearchFilters.Remove(cpiClient);
                    }
                }

                var countryOp = mainSearchFilters.GetFilterOperator("CountryOp");
                var country = mainSearchFilters.FirstOrDefault(f => f.Property == "TmkTrademark.Country");
                if (country != null)
                {
                    country.Operator = countryOp;
                    var countries = country.GetValueList();

                    if (countries.Count > 0)
                    {
                        if (country.Operator == "eq")
                            rmsDue = rmsDue.Where(i => countries.Contains(i.TmkActionDue.TmkTrademark.Country));
                        else
                            rmsDue = rmsDue.Where(i => !countries.Contains(i.TmkActionDue.TmkTrademark.Country));
                    }
                    else
                        rmsDue = rmsDue.Where(d => EF.Functions.Like(d.TmkActionDue.TmkTrademark.Country, country.Value));

                    mainSearchFilters.Remove(country);
                }

                if (mainSearchFilters.Any())
                    rmsDue = QueryHelper.BuildCriteria<TmkDueDate>(rmsDue, mainSearchFilters);
            }

            return rmsDue;
        }

        public static Expression<Func<TmkDueDate, bool>> ExcludeInstructed()
        {
            return d => string.IsNullOrEmpty(d.RMSDue.ClientInstructionType)
                             || !d.RMSDue.ClientInstrxType.InUse //show not in use instrx as not instructed
                             || d.RMSDue.ClientInstrxType.Remind;
        }

        public static IQueryable<TmkDueDate> AddSort(this IQueryable<TmkDueDate> data, SortDescriptor sort)
        {
            switch (sort.Member)
            {
                case "CaseNumber":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.TmkActionDue.TmkTrademark.CaseNumber).ThenBy(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.TmkActionDue.TmkTrademark.CaseNumber).ThenBy(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName).ThenBy(d => d.DueDate);

                    break;

                case "Country":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.TmkActionDue.TmkTrademark.Country).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.TmkActionDue.TmkTrademark.Country).ThenBy(d => d.DueDate);

                    break;

                case "CountryName":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName).ThenBy(d => d.DueDate);

                    break;

                case "SubCase":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.TmkActionDue.TmkTrademark.SubCase).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.TmkActionDue.TmkTrademark.SubCase).ThenBy(d => d.DueDate);

                    break;

                case "CaseType":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.TmkActionDue.TmkTrademark.CaseType).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.TmkActionDue.TmkTrademark.CaseType).ThenBy(d => d.DueDate);

                    break;

                case "Client":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.TmkActionDue.TmkTrademark.Client.ClientCode).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.TmkActionDue.TmkTrademark.Client.ClientCode).ThenBy(d => d.DueDate);

                    break;

                case "ClientName":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.TmkActionDue.TmkTrademark.Client.ClientName).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.TmkActionDue.TmkTrademark.Client.ClientName).ThenBy(d => d.DueDate);

                    break;

                //Remove OwnerName sorting when tmk is updated to multiple owners
                //case "OwnerName":
                //    if (sort.SortDirection == ListSortDirection.Ascending)
                //        data = data.OrderBy(d => d.TmkActionDue.TmkTrademark.TmkOwner.Owner.OwnerName).ThenBy(d => d.DueDate);
                //    else
                //        data = data.OrderByDescending(d => d.TmkActionDue.TmkTrademark.TmkOwner.Owner.OwnerName).ThenBy(d => d.DueDate);

                //    break;

                case "TrademarkName":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.TmkActionDue.TmkTrademark.TrademarkName).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.TmkActionDue.TmkTrademark.TrademarkName).ThenBy(d => d.DueDate);

                    break;

                case "RegNumber":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.TmkActionDue.TmkTrademark.RegNumber).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.TmkActionDue.TmkTrademark.RegNumber).ThenBy(d => d.DueDate);

                    break;

                case "DueDate":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.DueDate).ThenBy(d => d.TmkActionDue.TmkTrademark.CaseNumber).ThenBy(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName);
                    else
                        data = data.OrderByDescending(d => d.DueDate).ThenBy(d => d.TmkActionDue.TmkTrademark.CaseNumber).ThenBy(d => d.TmkActionDue.TmkTrademark.TmkCountry.CountryName);

                    break;

                default:
                    var sortExpression = ExpressionHelper.GetPropertyExpression<TmkDueDate>(sort.Member);
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(sortExpression).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(sortExpression).ThenBy(d => d.DueDate);

                    break;
            }

            return data;
        }
    }
}
