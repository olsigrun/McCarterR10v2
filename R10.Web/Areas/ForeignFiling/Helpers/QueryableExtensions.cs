using AutoMapper;
using Kendo.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.Patent;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.Helpers
{
    public static class QueryableExtensions
    {
        public static MapperConfiguration GetForeingFilingMapperConfig(this PatSetting patSetting)
        {
            return new MapperConfiguration(cfg => 
            { 
                cfg.AddProfile(new AutoMapperForeignFilingProfileConfig(new MapperOptions()
                {
                    IsProductsOn = patSetting.IsProductsOn,
                    IsLicenseesOn = patSetting.IsLicenseesOn,
                    IsPatentScoreOn = patSetting.IsProductsOn
                })); 
            });
        }

        public static IQueryable<PatDueDate> AddCriteria(this IQueryable<PatDueDate> ffDue, List<QueryFilterViewModel> mainSearchFilters)
        {
            //exlcude HideToClient instruction types in portfolio review
            //set hidden IncludeHiddenInstructionTypes on Instructions _SearchTabContent
            var includeHiddenInstructionTypesFilter = mainSearchFilters.FirstOrDefault(f => f.Property == "IncludeHiddenInstructionTypes");
            var includeHiddenInstructionTypes = includeHiddenInstructionTypesFilter != null;

            if (!includeHiddenInstructionTypes)
                ffDue = ffDue.Where(d => d.FFDue == null || string.IsNullOrEmpty(d.FFDue.ClientInstructionType) || !d.FFDue.ClientInstrxType.HideToClient);
            if (includeHiddenInstructionTypesFilter != null)
                mainSearchFilters.Remove(includeHiddenInstructionTypesFilter);

            var includeInstructedFilter = mainSearchFilters.FirstOrDefault(f => f.Property == "IncludeInstructed");
            var includeInstructed = includeInstructedFilter != null;

            if (!includeInstructed)
                ffDue = ffDue.Where(ExcludeInstructed());
            if (includeInstructedFilter != null)
                mainSearchFilters.Remove(includeInstructedFilter);

            var caseNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryApplication.CaseNumber");
            if (caseNumber != null)
            {
                ffDue = ffDue.Where(d => EF.Functions.Like(d.PatActionDue.CountryApplication.CaseNumber, caseNumber.Value));
                mainSearchFilters.Remove(caseNumber);
            }

            var appNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryApplication.AppNumber");
            if (appNumber != null)
            {
                ffDue = ffDue.Where(d => EF.Functions.Like(d.PatActionDue.CountryApplication.AppNumber, appNumber.Value));
                mainSearchFilters.Remove(appNumber);
            }

            var patNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryApplication.PatNumber");
            if (patNumber != null)
            {
                ffDue = ffDue.Where(d => EF.Functions.Like(d.PatActionDue.CountryApplication.PatNumber, patNumber.Value));
                mainSearchFilters.Remove(patNumber);
            }

            //ActionDue is overriden by FFInstrxTypeAction.ActionDue
            var actionDue = mainSearchFilters.FirstOrDefault(f => f.Property == "ActionDue");
            if (actionDue != null)
            {
                ffDue = ffDue.Where(d => EF.Functions.Like(d.PatActionDue.FFInstrxTypeAction.ActionDue ?? d.ActionDue, actionDue.Value));
                mainSearchFilters.Remove(actionDue);
            }

            if (mainSearchFilters.Count > 0)
            {
                var clientCode = mainSearchFilters.FirstOrDefault(f => f.Property == "Invention.Client.ClientCode");
                if (clientCode != null)
                {
                    var clients = clientCode.GetValueList();

                    //multi select client code
                    if (clients.Any())
                        ffDue = ffDue.Where(d => clients.Contains(d.PatActionDue.CountryApplication.Invention.Client.ClientCode));
                    else
                        ffDue = ffDue.Where(d => EF.Functions.Like(d.PatActionDue.CountryApplication.Invention.Client.ClientCode, clientCode.Value));

                    mainSearchFilters.Remove(clientCode);
                }

                var countryOp = mainSearchFilters.GetFilterOperator("CountryOp");
                var country = mainSearchFilters.FirstOrDefault(f => f.Property == "CountryApplication.Country");
                if (country != null)
                {
                    country.Operator = countryOp;
                    var countries = country.GetValueList();

                    if (countries.Count > 0)
                    {
                        if (country.Operator == "eq")
                            ffDue = ffDue.Where(d => countries.Contains(d.PatActionDue.CountryApplication.Country));
                        else
                            ffDue = ffDue.Where(d => !countries.Contains(d.PatActionDue.CountryApplication.Country));
                    }
                    else
                        ffDue = ffDue.Where(d => EF.Functions.Like(d.PatActionDue.CountryApplication.Country, country.Value));

                    mainSearchFilters.Remove(country);
                }

                if (mainSearchFilters.Any())
                    ffDue = QueryHelper.BuildCriteria<PatDueDate>(ffDue, mainSearchFilters);
            }

            return ffDue;
        }

        public static Expression<Func<PatDueDate, bool>> ExcludeInstructed()
        {
            return d => string.IsNullOrEmpty(d.FFDue.ClientInstructionType) || d.FFDue.ClientInstrxType.Remind;
        }

        public static IQueryable<PatDueDate> AddSort(this IQueryable<PatDueDate> data, SortDescriptor sort)
        {
            switch (sort.Member)
            {
                case "CaseNumber":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.PatActionDue.CountryApplication.CaseNumber).ThenBy(d => d.PatActionDue.CountryApplication.PatCountry.CountryName).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.PatActionDue.CountryApplication.CaseNumber).ThenBy(d => d.PatActionDue.CountryApplication.PatCountry.CountryName).ThenBy(d => d.DueDate);

                    break;

                case "Country":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.PatActionDue.CountryApplication.Country).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.PatActionDue.CountryApplication.Country).ThenBy(d => d.DueDate);

                    break;

                case "CountryName":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.PatActionDue.CountryApplication.PatCountry.CountryName).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.PatActionDue.CountryApplication.PatCountry.CountryName).ThenBy(d => d.DueDate);

                    break;

                case "SubCase":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.PatActionDue.CountryApplication.SubCase).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.PatActionDue.CountryApplication.SubCase).ThenBy(d => d.DueDate);

                    break;

                case "CaseType":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.PatActionDue.CountryApplication.CaseType).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.PatActionDue.CountryApplication.CaseType).ThenBy(d => d.DueDate);

                    break;

                case "ApplicationStatus":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.PatActionDue.CountryApplication.ApplicationStatus).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.PatActionDue.CountryApplication.ApplicationStatus).ThenBy(d => d.DueDate);

                    break;

                case "ClientCode":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.PatActionDue.CountryApplication.Invention.Client.ClientCode).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.PatActionDue.CountryApplication.Invention.Client.ClientCode).ThenBy(d => d.DueDate);

                    break;

                case "ClientName":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.PatActionDue.CountryApplication.Invention.Client.ClientName).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.PatActionDue.CountryApplication.Invention.Client.ClientName).ThenBy(d => d.DueDate);

                    break;

                case "ClientRef":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.PatActionDue.CountryApplication.Invention.ClientRef).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.PatActionDue.CountryApplication.Invention.ClientRef).ThenBy(d => d.DueDate);

                    break;

                case "Title":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => string.IsNullOrEmpty(d.PatActionDue.CountryApplication.AppTitle) ?
                                                    d.PatActionDue.CountryApplication.Invention.InvTitle :
                                                    d.PatActionDue.CountryApplication.AppTitle).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => string.IsNullOrEmpty(d.PatActionDue.CountryApplication.AppTitle) ?
                                                    d.PatActionDue.CountryApplication.Invention.InvTitle :
                                                    d.PatActionDue.CountryApplication.AppTitle).ThenBy(d => d.DueDate);

                    break;

                case "AppNumber":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.PatActionDue.CountryApplication.AppNumber).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.PatActionDue.CountryApplication.AppNumber).ThenBy(d => d.DueDate);

                    break;

                case "PatNumber":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.PatActionDue.CountryApplication.PatNumber).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.PatActionDue.CountryApplication.PatNumber).ThenBy(d => d.DueDate);

                    break;

                case "ExpDate":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.PatActionDue.CountryApplication.ExpDate).ThenBy(d => d.DueDate);
                    else
                        data = data.OrderByDescending(d => d.PatActionDue.CountryApplication.ExpDate).ThenBy(d => d.DueDate);

                    break;

                case "DueDate":
                    if (sort.SortDirection == ListSortDirection.Ascending)
                        data = data.OrderBy(d => d.DueDate).ThenBy(d => d.PatActionDue.CountryApplication.CaseNumber).ThenBy(d => d.PatActionDue.CountryApplication.PatCountry.CountryName);
                    else
                        data = data.OrderByDescending(d => d.DueDate).ThenBy(d => d.PatActionDue.CountryApplication.CaseNumber).ThenBy(d => d.PatActionDue.CountryApplication.PatCountry.CountryName);

                    break;

                default:
                    var sortExpression = ExpressionHelper.GetPropertyExpression<PatDueDate>(sort.Member);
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
