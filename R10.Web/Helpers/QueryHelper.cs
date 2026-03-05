using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core;
using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Reflection;
using System.Threading.Tasks;
using AutoMapper;
using AutoMapper.QueryableExtensions;
using R10.Web.Areas;

namespace R10.Web.Helpers
{
    public static class QueryHelper
    {
        #region Automapper helpers to fix version 11.0.1 breaking changes
        public static MapperConfiguration MapperConfig = new MapperConfiguration(cfg => {
            cfg.AddProfile(new AutoMapperAMSProfileConfig());
            cfg.AddProfile(new AutoMapperClearanceProfileConfig());
            cfg.AddProfile(new AutoMapperDMSProfileConfig());
            cfg.AddProfile(new AutoMapperForeignFilingProfileConfig());
            cfg.AddProfile(new AutoMapperGeneralMatterProfileConfig());
            cfg.AddProfile(new AutoMapperPatClearanceProfileConfig());
            cfg.AddProfile(new AutoMapperPatentProfileConfig());
            cfg.AddProfile(new AutoMapperRMSProfileConfig());
            cfg.AddProfile(new AutoMapperSharedProfileConfig());
            cfg.AddProfile(new AutoMapperTrademarkProfileConfig());
            cfg.AddProfile(new AutoMapperAdminProfileConfig());
        });

        public static IQueryable<T> ProjectTo<T>(this IQueryable queryable)
        {
            return queryable.ProjectTo<T>(MapperConfig);
        }

        public static IQueryable<T> ProjectTo<T>(this IQueryable queryable, object parameters)
        {
            return queryable.ProjectTo<T>(MapperConfig, parameters);
        }
        #endregion

        public static IQueryable BuildQueryablePicklist<T>(IQueryable<T> source, string property, string filter, FilterType filterType = FilterType.StartsWith, string requiredRelation = "", bool distinct = true)
        {
            var propertyExpression = ExpressionHelper.GetStringPropertyExpression<T>(property);
            if ((propertyExpression) == null)
                return null;

            var result = ApplyFilter(source, property, filter, filterType, requiredRelation, distinct).OrderBy(propertyExpression) as IQueryable<T>;

            if (distinct)
                return result.Select(propertyExpression).Distinct().OrderBy(s=> s);
            else
                return result.Select(propertyExpression).OrderBy(s=> s);

        }

        public static IQueryable<string> BuildQueryableStringPicklist<T>(IQueryable<T> source, string property, string filter, FilterType filterType = FilterType.StartsWith, string requiredRelation = "", bool distinct = true)
        {
            var propertyExpression = ExpressionHelper.GetStringPropertyExpression<T>(property);
            if ((propertyExpression) == null)
                return null;

            var result = ApplyFilter(source, property, filter, filterType, requiredRelation, distinct).OrderBy(propertyExpression) as IQueryable<T>;

            if (distinct)
                return result.Select(propertyExpression).Distinct().OrderBy(s => s);
            else
                return result.Select(propertyExpression).OrderBy(s => s);

        }

        public async static Task<List<T>> GetPicklistDataAsync<T>(IQueryable<T> source, string property, string filter, FilterType filterType = FilterType.StartsWith, string requiredRelation = "")
        {
            return await source
                            .BuildCriteria(property, filter, filterType, requiredRelation)
                            .OrderBy(property)
                            .Select<T>(property)
                            .Distinct()
                            .ToListAsync();
        }

        public static IQueryable<T> BuildCriteria<T>(this IQueryable<T> source, string property, string filter, FilterType filterType = FilterType.StartsWith, string requiredRelation = "")
        {
            var result = ApplyFilter(source, property, filter, filterType, requiredRelation, true);

            if (typeof(T).GetProperty(property)?.PropertyType == typeof(string))
            {
                result = result.Where(ExpressionHelper.BuildNotEmptyStringPredicate<T>(property));
            }

            return result;
        }

        public static IQueryable<T> BuildCriteria<T>(this IQueryable<T> source, List<QueryFilterViewModel> mainSearchFilters)
        {
            ApplyDefaultCriteriaSettings(mainSearchFilters);

            foreach (var filter in mainSearchFilters)
            {
                if (filter.Property.StartsWith("MultiSelect_"))
                {
                    var parsedFilterValue = filter.GetValueListForLoop();
                    source = source.Where(ExpressionHelper.BuildLoopNestedPredicate<T>(filter.Property.Replace("MultiSelect_", ""), parsedFilterValue, false, filter.Operator));
                }                    
                else if (filter.Property.Contains(".") && !filter.Property.StartsWith("MultiSelect_"))
                    source = source.Where(ExpressionHelper.BuildNestedPredicate<T>(filter.Property, filter.Value, false, filter.Operator));
                else
                    source = source.Where(ExpressionHelper.BuildPredicate<T>(filter.Property, filter.Value, false, filter.Operator));
            }
            return source;
        }

        public static IQueryable<T> Select<T>(this IQueryable source, string property)
        {
            return source.Select<T>(new string[] { property });
        }

        //TODO: TRY TO FIX --> Returns entire schema of T with only the passed columns populated
        public static IQueryable<T> Select<T>(this IQueryable source, params string[] columns)
        {
            var sourceType = source.ElementType;
            var resultType = typeof(T);
            var parameter = Expression.Parameter(sourceType, "e");
            var bindings = columns.Select(column => Expression.Bind(
                resultType.GetProperty(column), Expression.PropertyOrField(parameter, column)));
            var body = Expression.MemberInit(Expression.New(resultType), bindings);
            var selector = Expression.Lambda(body, parameter);
            return source.Provider.CreateQuery<T>(
                Expression.Call(typeof(Queryable), "Select", new Type[] { sourceType, resultType },
                    source.Expression, Expression.Quote(selector)));
        }

        public static IQueryable<T> OrderBy<T>(this IQueryable<T> source, string property)
        {
            return source.OrderBy(ExpressionHelper.GetPropertyExpression<T>(property));
        }

        public static IQueryable<T> OrderByDescending<T>(this IQueryable<T> source, string property)
        {
            return source.OrderByDescending(ExpressionHelper.GetPropertyExpression<T>(property));
        }       

        private static string BuildFilter(string filter, FilterType filterType) {
            switch (filterType)
            {
                case FilterType.StartsWith:
                    filter = filter + "%";
                    break;
                case FilterType.EndsWith:
                    filter = "%" + filter;
                    break;
                default:
                    filter = "%" + filter + "%";
                    break;
            }
            return filter;
        }

        public static bool IsIEnumerableOfT(Type type)
        {
            return type.GetInterfaces().Any(t => t.IsGenericType && t.GetGenericTypeDefinition() == typeof(IEnumerable<>));
        }

        public static bool PropertyExists<T>(string propertyName)
        {
            return typeof(T).GetProperty(propertyName, BindingFlags.IgnoreCase | BindingFlags.Public | BindingFlags.Instance) != null;
        }

        public static Type GetPropertyType<T>(string propertyName)
        {
            var property = typeof(T).GetProperty(propertyName, BindingFlags.IgnoreCase | BindingFlags.Public | BindingFlags.Instance);
            return property.PropertyType;
        }
      
        private static IQueryable<T> ApplyFilter<T>(IQueryable<T> source, string property, string filter, FilterType filterType = FilterType.StartsWith, string requiredRelation = "", bool distinct = true)
        {
            if (!string.IsNullOrEmpty(filter))
            {
                filter = BuildFilter(filter, filterType);
                source = source.Where(ExpressionHelper.BuildPredicate<T>(property, filter, true)); //includes not null checking
            }
            else
                source = source.Where(ExpressionHelper.BuildNotNullPredicate<T>(property));

            if (!string.IsNullOrEmpty(requiredRelation))
            {
                source = source.Where(Core.ExpressionHelper.BuildAnyPredicate<T>(requiredRelation));
            }
            return source;
        }
        
        private static void ApplyDefaultCriteriaSettings(List<QueryFilterViewModel> mainSearchFilters)
        {
            DateTime dateTime;

            foreach (var filter in mainSearchFilters)
            {
               // filter.Value = filter.Value.Replace("*", "%").Replace("?", "_");

                if (!string.IsNullOrEmpty(filter.Operator))
                    continue;

                var property = filter.Property.ToLower();
                if ((property.EndsWith("from") || property.EndsWith("to")) && DateTime.TryParse(filter.Value, out dateTime))
                {
                    if (property.EndsWith("from"))
                    {
                        filter.Property = property.Substring(0, property.Length - 4);
                        filter.Operator = "gte";
                    }
                    else {
                        filter.Property = property.Substring(0, property.Length - 2);
                        filter.Operator = "lte";
                        dateTime = dateTime.AddDays(1).AddSeconds(-1);
                    }
                    filter.Value = dateTime.ToString();
                }
                else {
                    filter.Operator = "like";
                }

            }
        }

        public static string GetToken(this List<QueryFilterViewModel> mainSearchFilters)
        {
            var token = mainSearchFilters.FirstOrDefault(f => f.Property == "Token");
            if (token != null)
            {
                mainSearchFilters.Remove(token);
                return token.Value;
            }

            return "";
        }

        public static DateTime? GetInstructByDate(this List<QueryFilterViewModel> mainSearchFilters)
        {
            var token = mainSearchFilters.FirstOrDefault(f => f.Property == "InstructByDate");
            if (token != null)
            {
                mainSearchFilters.Remove(token);
                return DateTime.Parse(token.Value);
            }

            return null;
        }
    }
}
