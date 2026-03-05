using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.ForeignFiling;
using R10.Web.Areas.ForeignFiling.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces.ForeignFiling;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.Services
{
    public class FFGenAppViewModelService : IFFGenAppViewModelService
    {
        public IQueryable<FFDueCountry> AddCriteria(List<QueryFilterViewModel> mainSearchFilters, IQueryable<FFDueCountry> dueCountries)
        {
            if (mainSearchFilters.Count > 0)
            {
                var parentCountryOp = mainSearchFilters.GetFilterOperator("ParentCountryOp");
                var parentCountry = mainSearchFilters.FirstOrDefault(f => f.Property == "ParentCountry");
                if (parentCountry != null)
                {
                    parentCountry.Operator = parentCountryOp;
                    var parentCountries = parentCountry.GetValueList();

                    if (parentCountries.Count > 0)
                    {
                        if (parentCountry.Operator == "eq")
                            dueCountries = dueCountries.Where(c => parentCountries.Contains(c.FFDue.PatDueDate.PatActionDue.CountryApplication.Country));
                        else
                            dueCountries = dueCountries.Where(c => !parentCountries.Contains(c.FFDue.PatDueDate.PatActionDue.CountryApplication.Country));
                    }
                    else
                        dueCountries = dueCountries.Where(c => EF.Functions.Like(c.FFDue.PatDueDate.PatActionDue.CountryApplication.Country, parentCountry.Value));

                    mainSearchFilters.Remove(parentCountry);
                }

                var countryOp = mainSearchFilters.GetFilterOperator("CountryOp");
                var country = mainSearchFilters.FirstOrDefault(f => f.Property == "Country");
                if (country != null)
                {
                    country.Operator = countryOp;
                    var countries = country.GetValueList();

                    if (countries.Count > 0)
                    {
                        if (country.Operator == "eq")
                            dueCountries = dueCountries.Where(c => countries.Contains(c.Country));
                        else
                            dueCountries = dueCountries.Where(c => !countries.Contains(c.Country));
                    }
                    else
                        dueCountries = dueCountries.Where(c => EF.Functions.Like(c.Country, country.Value));

                    mainSearchFilters.Remove(country);
                }

                var caseNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "CaseNumber");
                if (caseNumber != null)
                {
                    dueCountries = dueCountries.Where(c => EF.Functions.Like(c.FFDue.PatDueDate.PatActionDue.CountryApplication.CaseNumber, caseNumber.Value));
                    mainSearchFilters.Remove(caseNumber);
                }

                var clientCode = mainSearchFilters.FirstOrDefault(f => f.Property == "ClientCode");
                if (clientCode != null)
                {
                    var clients = clientCode.GetValueList();

                    //multi select client code
                    if (clients.Any())
                        dueCountries = dueCountries.Where(c => clients.Contains(c.FFDue.PatDueDate.PatActionDue.CountryApplication.Invention.Client.ClientCode));
                    else
                        dueCountries = dueCountries.Where(c => EF.Functions.Like(c.FFDue.PatDueDate.PatActionDue.CountryApplication.Invention.Client.ClientCode, clientCode.Value));
                    
                    mainSearchFilters.Remove(clientCode);
                }

                if (mainSearchFilters.Any())
                    dueCountries = QueryHelper.BuildCriteria<FFDueCountry>(dueCountries, mainSearchFilters);
            }

            return dueCountries;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<FFDueCountry> dueCountries, List<CaseTypeViewModel> caseTypes)
        {
            //using caseTypes as parameter does not work in .net 6
            //switched to client evaluation below
            //var model = dueCountries.ProjectTo<FFGenAppViewModel>(new {
            //    caseTypes = caseTypes
            //});
            var model = dueCountries.ProjectTo<FFGenAppViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(c => c.CaseNumber).ThenBy(c => c.Country);

            var ids = await model.Select(c => c.DueCountryId).ToArrayAsync();

            var result = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync();

            //switched to client evaluation
            //retrieve casetype for "All" if country has no "ORD" case type.
            result.ForEach(d => {
                d.DesCaseType = d.Source == "All" ? caseTypes.Where(c => c.Country == d.Country).Select(c => c.CaseType ?? "ORD").FirstOrDefault() : d.DesCaseType;
            });

            return new CPiDataSourceResult()
            {
                Data = result,
                Total = ids.Length,
                Ids = ids
            };
        }
    }
}
