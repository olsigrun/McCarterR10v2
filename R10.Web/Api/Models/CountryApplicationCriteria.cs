using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Api.Models
{
    public class CountryApplicationCriteria : ApiCriteria
    {
        public string? AppNumber { get; set; }
        public string? PatNumber { get; set; }

        public override bool IsValid()
        {
            //required criteria
            if (StartDate == null && EndDate == null && string.IsNullOrEmpty(AppNumber) && string.IsNullOrEmpty(PatNumber))
            {
                ErrorMessage = "Required criteria not found.";
                return false;
            }

            return base.IsValid();
        }

        public override List<QueryFilterViewModel> ToQueryFilter()
        {
            var filters = new List<QueryFilterViewModel>();

            if (StartDate != null)
                filters.Add(new QueryFilterViewModel() { Property = "LastUpdateFrom", Value = StartDate.FormatToSave() });

            if (EndDate != null)
                filters.Add(new QueryFilterViewModel() { Property = "LastUpdateTo", Value = EndDate.FormatToSave() });

            if (!string.IsNullOrEmpty(AppNumber))
                filters.Add(new QueryFilterViewModel() { Property = "AppNumber", Value = AppNumber });

            if (!string.IsNullOrEmpty(PatNumber))
                filters.Add(new QueryFilterViewModel() { Property = "PatNumber", Value = PatNumber });

            return filters;
        }
    }
}
